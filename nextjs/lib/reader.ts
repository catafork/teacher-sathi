/**
 * Reads answer-sheet covers and register photos with a vision model on the
 * school server: Gemini (GEMINI_API_KEY) or Claude (ANTHROPIC_API_KEY, or on a
 * developer's own computer `ant auth login`). READER_PROVIDER picks one when
 * both are set. Kept free of Next.js imports so scripts/read-eval.ts can run it.
 */
import Anthropic, { CredentialsError, OverloadedError, ServiceUnavailableError } from "@anthropic-ai/sdk";
import { ApiError, FinishReason, GoogleGenAI, MediaResolution, ThinkingLevel } from "@google/genai";
import { agree, decide, prompt, schema, system, type ClassStudent, type Images, type Raw, type Verdict } from "./reading.ts";
import { registerPrompt, registerSchema, registerSystem, type RegisterRaw } from "./register-reading.ts";

export type Provider = "gemini" | "claude";

export function readerProvider(): Provider {
  const p = process.env.READER_PROVIDER;
  if (p === "gemini" || p === "claude") return p;
  return process.env.GEMINI_API_KEY && !process.env.ANTHROPIC_API_KEY ? "gemini" : "claude";
}

const DEFAULT_MODEL: Record<Provider, string> = { gemini: "gemini-4-hydrogen", claude: "claude-opus-5-5" };
export const readerModel = () => process.env.READER_MODEL || DEFAULT_MODEL[readerProvider()];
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

// ---------------------------------------------------------------- readings

async function once(students: ClassStudent[], fullMarks: number, images: Images): Promise<Raw> {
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
  const raws = await Promise.all(Array.from({ length: votes }, () => once(students, fullMarks, images)));
  const verdicts = raws.map((r) => decide(r, students, fullMarks));
  return { ...verdicts.reduce(agree), raw: raws };
}

/** Reads the roll numbers and names off one photo of a class register. */
export async function readRegisterPhoto(photo: Buffer): Promise<RegisterRaw> {
  // A full page can hold 60 rows: allow longer than for one sheet.
  return (await ask({ system: registerSystem, images: [photo], text: registerPrompt, format: registerSchema, timeout: 110_000 })) as RegisterRaw;
}