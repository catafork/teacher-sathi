/**
 * Reads answer-sheet covers and register photos with a vision model on the
 * school server: Gemini (GEMINI_API_KEY), Claude (ANTHROPIC_API_KEY, or on a
 * developer's own computer `ant auth login`), or the local Qwen2-VL server
 * (READER_URL, ai/serve.py). READER_PROVIDER picks one when several are set.
 * Kept free of Next.js imports so scripts/read-eval.ts can run it.
 */
import Anthropic, { CredentialsError, OverloadedError, ServiceUnavailableError } from "@anthropic-ai/sdk";
import { ApiError, FinishReason, GoogleGenAI, MediaResolution, ThinkingLevel } from "@google/genai";
import { agree, decide, prompt, schema, system, type ClassStudent, type Images, type Raw, type Verdict } from "./reading.ts";
import { registerPrompt, registerSchema, registerSystem, type RegisterRaw } from "./register-reading.ts";

export type Provider = "gemini" | "claude" | "local";

export function readerProvider(): Provider {
  const p = process.env.READER_PROVIDER;
  if (p === "gemini" || p === "claude" || p === "local") return p;
  // No cloud key but a local model server configured: read with it.
  if (process.env.READER_URL && !process.env.GEMINI_API_KEY && !process.env.ANTHROPIC_API_KEY) return "local";
  return process.env.GEMINI_API_KEY && !process.env.ANTHROPIC_API_KEY ? "gemini" : "claude";
}

const DEFAULT_MODEL: Record<Provider, string> = {
  gemini: "gemini-4-hydrogen",
  claude: "claude-opus-5-5",
  local: "qwen2-vl-2b",
};
export const readerModel = () => process.env.READER_MODEL || DEFAULT_MODEL[readerProvider()];
/** Where the local model server (ai/serve.py) listens; its default port. */
export const readerUrl = () => process.env.READER_URL || "http://localhost:8000";
/** Independent readings per sheet; 2 catches most misreadings at twice the cost. */
export const readerVotes = () => Math.max(1, Math.min(3, Number(process.env.READER_VOTES) || 1));

/** The model could not be asked: not set up, busy, or it declined the image. */
export class ReaderUnavailable extends Error {
  readonly kind: "not-set-up" | "busy" | "declined";
  constructor(message: string, kind: ReaderUnavailable["kind"]) {
    super(message);
    this.kind = kind;
  }
}
const notSetUp = () => new ReaderUnavailable("Automatic reading is not set up on the school server.", "not-set-up");
const busy = () => new ReaderUnavailable("Automatic reading is busy. The sheet is saved and will be read later.", "busy");
const declined = () => new ReaderUnavailable("The sheet could not be read automatically.", "declined");

/** One question about some JPEGs, answered as JSON that fits [format]. */
type Ask = { system: string; images: Buffer[]; text: string; format: object; timeout: number };

// ---------------------------------------------------------------- Claude

let claude: Anthropic | null = null;

async function askClaude(a: Ask): Promise<unknown> {
  claude ??= new Anthropic({ maxRetries: 3 });
  let r;
  try {
    r = await claude.beta.messages.create(
      {
        model: readerModel(),
        max_tokens: 16000,
        betas: ["server-side-fallback-2026-07-01"],
        fallbacks: "default",
        output_config: { effort: "high", format: { type: "json_schema", schema: a.format as Record<string, unknown> } },
        system: a.system,
        messages: [
          {
            role: "user",
            content: [
              ...a.images.map((b) => ({
                type: "image" as const,
                source: { type: "base64" as const, media_type: "image/jpeg" as const, data: b.toString("base64") },
              })),
              { type: "text" as const, text: a.text },
            ],
          },
        ],
      },
      { timeout: a.timeout },
    );
  } catch (e) {
    if (e instanceof CredentialsError || e instanceof Anthropic.AuthenticationError || e instanceof Anthropic.PermissionDeniedError) {
      throw notSetUp();
    }
    if (
      e instanceof Anthropic.RateLimitError || e instanceof OverloadedError || e instanceof ServiceUnavailableError ||
      e instanceof Anthropic.APIConnectionError || e instanceof Anthropic.InternalServerError
    ) {
      throw busy();
    }
    throw e;
  }
  if (r.stop_reason === "refusal") throw declined();
  return JSON.parse(r.content.flatMap((b) => (b.type === "text" ? [b.text] : [])).join(""));
}

// ---------------------------------------------------------------- Gemini

let gemini: GoogleGenAI | null = null;
const BLOCKED: string[] = [FinishReason.SAFETY, FinishReason.PROHIBITED_CONTENT, FinishReason.SPII, FinishReason.BLOCKLIST];

async function askGemini(a: Ask): Promise<unknown> {
  if (!process.env.GEMINI_API_KEY) throw notSetUp();
  gemini ??= new GoogleGenAI({ apiKey: process.env.GEMINI_API_KEY, httpOptions: { retryOptions: { attempts: 3 } } });
  let r;
  try {
    r = await gemini.models.generateContent({
      model: readerModel(),
      contents: [
        {
          role: "user",
          parts: [...a.images.map((b) => ({ inlineData: { mimeType: "image/jpeg", data: b.toString("base64") } })), { text: a.text }],
        },
      ],
      config: {
        systemInstruction: a.system,
        responseMimeType: "application/json",
        responseJsonSchema: a.format,
        thinkingConfig: { thinkingLevel: ThinkingLevel.HIGH },
        // Handwriting needs the fine detail.
        mediaResolution: MediaResolution.MEDIA_RESOLUTION_HIGH,
        maxOutputTokens: 16000,
        httpOptions: { timeout: a.timeout },
      },
    });
  } catch (e) {
    if (e instanceof ApiError) {
      // A wrong or missing key comes back as 400 "API key not valid" as well as 401/403.
      if (e.status === 401 || e.status === 403 || (e.status === 400 && /api key/i.test(e.message))) throw notSetUp();
      if (e.status === 429 || e.status >= 500) throw busy();
    }
    if (e instanceof TypeError || (e instanceof Error && /fetch failed|timed? ?out|aborted/i.test(e.message))) throw busy();
    throw e;
  }
  const finish = r.candidates?.[0]?.finishReason;
  if (r.promptFeedback?.blockReason || (finish && BLOCKED.includes(finish))) throw declined();
  if (finish === FinishReason.MAX_TOKENS) throw new Error("The reading was cut off.");
  return JSON.parse(r.text ?? "");
}

const ask = (a: Ask) => (readerProvider() === "gemini" ? askGemini(a) : askClaude(a));

// ---------------------------------------------------------------- local

/** What ai/serve.py returns for one sheet: structured fields plus register matches. */
type LocalReading = {
  name?: string;
  class?: string;
  roll?: number | string | null;
  subject?: string;
  date?: string;
  marks?: string | number | null;
  name_matched_register?: boolean;
  roll_matched_register?: boolean;
  name_written?: string;
  roll_written?: string;
  valid?: boolean;
  issues?: string[];
  raw_text?: string;
};

/** One call to the local server; any failure means the sheet is saved and read later. */
async function askLocal(endpoint: string, images: Buffer[], extra: Record<string, unknown> = {}): Promise<unknown> {
  try {
    const res = await fetch(readerUrl() + endpoint, {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({ images: images.map((b) => b.toString("base64")), ...extra }),
      signal: AbortSignal.timeout(endpoint === "/register" ? 110_000 : 120_000),
    });
    if (!res.ok) throw busy();
    return await res.json();
  } catch (e) {
    if (e instanceof ReaderUnavailable) throw e;
    throw busy();
  }
}

/** Maps the server's structured record onto the Raw shape decide() checks. */
function toRaw(r: LocalReading, fullMarks: number): Raw {
  const num = (v: unknown) => {
    let s = String(v ?? "");
    const slash = s.indexOf("/");
    if (slash !== -1) s = s.slice(0, slash);
    const trailing = s.match(/(\d+)\s*$/);
    const digits = trailing ? trailing[1] : s.replace(/\D/g, "");
    return digits && Number.isFinite(Number(digits)) ? Number(digits) : null;
  };
  const roll = num(r.roll);
  const marks = num(r.marks);
  const ok = r.valid !== false && marks !== null && marks >= 0;
  return {
    name_written: r.name_written ?? r.name ?? "",
    roll_written: r.roll_written ?? (roll !== null ? String(roll) : ""),
    student_roll: roll,
    student_sure: r.roll_matched_register ? "sure" : roll !== null ? "unsure" : "unreadable",
    obtained: ok ? marks : null,
    full: null,
    marks_sure: ok ? "sure" : "unsure",
    note: (r.issues ?? []).join("; "),
  };
}

async function readLocal(students: ClassStudent[], fullMarks: number, images: Images): Promise<Raw> {
  const pics = [images.page, images.marks, images.roll, images.name].filter((b): b is Buffer => !!b);
  const r = (await askLocal("/read", pics, {
    // Reconcile against the class the sheet belongs to, not the sample register.
    register: { students: students.map((s) => ({ name: s.name, roll: s.rollNo })) },
  })) as LocalReading;
  return toRaw(r, fullMarks);
}

// ---------------------------------------------------------------- readings

async function once(students: ClassStudent[], fullMarks: number, images: Images): Promise<Raw> {
  if (readerProvider() === "local") return readLocal(students, fullMarks, images);
  return (await ask({
    system,
    images: [images.page, images.marks, images.roll, images.name].filter((b): b is Buffer => !!b),
    text: prompt(students, fullMarks, images),
    format: schema,
    timeout: 60_000,
  })) as Raw;
}

/** Reads one sheet. [votes] readings run side by side; any disagreement is flagged. */
export async function readCover(
  students: ClassStudent[],
  fullMarks: number,
  images: Images,
  votes = readerVotes(),
): Promise<Verdict & { raw: Raw[] }> {
  // The local model is one reader: repeated calls add no signal, so read once.
  const n = readerProvider() === "local" ? 1 : votes;
  const raws = await Promise.all(Array.from({ length: n }, () => once(students, fullMarks, images)));
  const verdicts = raws.map((r) => decide(r, students, fullMarks));
  return { ...verdicts.reduce(agree), raw: raws };
}

/** Reads the roll numbers and names off one photo of a class register. */
export async function readRegisterPhoto(photo: Buffer): Promise<RegisterRaw> {
  if (readerProvider() === "local") {
    const r = (await askLocal("/register", [photo], { prompt: registerPrompt })) as RegisterRaw;
    return {
      students: (r.students ?? []).map((s) => ({ roll: String(s.roll ?? ""), name: String(s.name ?? ""), sure: s.sure === true })),
      note: String(r.note ?? ""),
    };
  }
  // A full page can hold 60 rows: allow longer than for one sheet.
  return (await ask({ system: registerSystem, images: [photo], text: registerPrompt, format: registerSchema, timeout: 110_000 })) as RegisterRaw;
}
