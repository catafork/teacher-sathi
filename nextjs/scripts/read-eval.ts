/**
 * Accuracy test for the sheet reader on real photos.
 *
 *   node scripts/read-eval.ts <folder> [--votes 2] [--provider gemini|claude|local] [--model id] [--key KEY]
 *   node scripts/read-eval.ts --image photo.jpg --full 20 --roll 15 --marks 15 [--students students.json] [--votes 1] [--provider gemini|claude|local] [--model id] [--key KEY]
 *
 * Folder mode: the folder holds the photos (.jpg), students.json (the class list:
 * [{ "roll": "PUR080BEL015", "rollNo": 15, "name": "Dipak Kumar Pasman" }, ...])
 * and truth.json: { "fullMarks": 20, "sheets": { "photo.jpg": { "rollNo": 15, "obtained": 15, "name": "Dipak Kumar Pasman" } } }.
 * rollNo and obtained are compared; name is compared only when given (a close match counts).
 * Single-image mode: one photo with its expected roll and marks; --students gives the class
 * list needed to match the sheet to a student (same format as students.json), --full is the
 * exam's full marks.
 * Credentials: GEMINI_API_KEY or ANTHROPIC_API_KEY in the environment, or --key KEY
 * (a key starting with sk-ant- is taken as Claude's, any other as Gemini's; --provider overrides).
 * The local model: run ai/serve.py and pass --provider local; READER_URL sets its address
 * (default http://localhost:8000).
 */
import fs from "node:fs";
import path from "node:path";
import { readCover, readerModel, readerProvider, ReaderUnavailable } from "../lib/reader.ts";
import { nameSimilarity, type ClassStudent } from "../lib/reading.ts";

const args = process.argv.slice(2);
const opt = (name: string) => {
  const i = args.indexOf(`--${name}`);
  return i < 0 ? undefined : args.splice(i, 2)[1];
};
const votes = Number(opt("votes") ?? 1);
const provider = opt("provider");
if (provider) process.env.READER_PROVIDER = provider;
const model = opt("model");
if (model) process.env.READER_MODEL = model;
const key = opt("key");
if (key) {
  if (provider === "claude" || key.startsWith("sk-ant-")) process.env.ANTHROPIC_API_KEY = key;
  else process.env.GEMINI_API_KEY = key;
}

const usage =
  "Usage: node scripts/read-eval.ts <folder> | --image photo.jpg --full N [--roll N] [--marks N] [--students students.json] [--votes N] [--provider gemini|claude|local] [--model id] [--key KEY]";

const readJson = (file: string) => JSON.parse(fs.readFileSync(file, "utf8").replace(/^\uFEFF/, ""));
const loadStudents = (file: string): ClassStudent[] =>
  (readJson(file) as Omit<ClassStudent, "id">[]).map((s, i) => ({ id: i + 1, ...s }));

type Want = { rollNo: number | null; obtained: number | null; name?: string };
type Sheet = { label: string; file: string; students: ClassStudent[]; fullMarks: number; want: Want };
const sheets: Sheet[] = [];

const image = opt("image");
if (image) {
  const studentsFile = opt("students");
  const full = opt("full");
  const roll = opt("roll");
  const marks = opt("marks");
  if (!studentsFile) throw new Error("--image needs --students <students.json>: the class list matches the sheet to a student");
  if (!full) throw new Error("--image needs --full <marks>: the exam's full marks");
  sheets.push({
    label: image,
    file: image,
    students: loadStudents(studentsFile),
    fullMarks: Number(full),
    want: { rollNo: roll === undefined ? null : Number(roll), obtained: marks === undefined ? null : Number(marks) },
  });
} else {
  const dir = args[0];
  if (!dir) throw new Error(usage);
  const students = loadStudents(path.join(dir, "students.json"));
  const truth: { fullMarks: number; sheets: Record<string, Want> } = readJson(path.join(dir, "truth.json"));
  for (const [file, want] of Object.entries(truth.sheets))
    sheets.push({ label: file, file: path.join(dir, file), students, fullMarks: truth.fullMarks, want });
}

let right = 0, flaggedRight = 0, flaggedWrong = 0, silentWrong = 0, unreadable = 0;
let seconds = 0;
for (const sheet of sheets) {
  const t = Date.now();
  let v;
  try {
    v = await readCover(sheet.students, sheet.fullMarks, { page: fs.readFileSync(sheet.file) }, votes);
  } catch (e) {
    if (e instanceof ReaderUnavailable) {
      console.log(`COULD NOT READ  ${sheet.label}: ${e.message}`);
      if (e.kind === "not-set-up") {
        console.log("Set GEMINI_API_KEY or ANTHROPIC_API_KEY, or pass --key KEY.");
        process.exit(2);
      }
      unreadable++;
      continue;
    }
    throw e;
  }
  const dt = (Date.now() - t) / 1000;
  seconds += dt;
  const got = v.studentId == null ? null : sheet.students.find((s) => s.id === v.studentId);
  const gotRoll = got?.rollNo ?? null;
  const rollOk = sheet.want.rollNo == null || gotRoll === sheet.want.rollNo;
  const marksOk = sheet.want.obtained == null || v.obtained === sheet.want.obtained;
  const nameOk = sheet.want.name == null || nameSimilarity(got?.name ?? v.nameWritten, sheet.want.name) >= 0.9;
  const ok = rollOk && marksOk && nameOk;
  const flagged = v.flags.length > 0;
  if (ok && !flagged) right++;
  else if (ok) flaggedRight++;
  else if (flagged) flaggedWrong++;
  else silentWrong++;
  console.log(
    `${ok ? (flagged ? "right, flagged " : "RIGHT          ") : flagged ? "wrong, flagged " : "WRONG, SILENT  "}` +
      `${sheet.label}: roll ${gotRoll} (want ${sheet.want.rollNo}), marks ${v.obtained} (want ${sheet.want.obtained})` +
      (sheet.want.name ? `, name "${got?.name ?? v.nameWritten}" (want "${sheet.want.name}")` : "") +
      `${flagged ? ` flags ${v.flags.join(",")}` : ""}` +
      ` | read "${v.nameWritten}" "${v.rollWritten}" ${v.note ? `| ${v.note}` : ""}` +
      ` | ${dt.toFixed(1)}s`,
  );
}
const n = sheets.length;
const pct = (k: number) => `${((100 * k) / n).toFixed(1)}%`;
console.log(`\n${n} sheets, ${votes} reading(s) each, ${readerProvider()} model ${readerModel()}, ${(seconds / n).toFixed(1)}s per sheet`);
console.log(`right, saved without a check: ${pct(right)}`);
console.log(`right, but sent to Review:    ${pct(flaggedRight)}`);
console.log(`wrong, sent to Review:        ${pct(flaggedWrong)}`);
console.log(`WRONG and saved silently:     ${pct(silentWrong)}`);
if (unreadable) console.log(`could not be read:             ${pct(unreadable)}`);
console.log(`correct in the end (Review catches the rest): ${pct(n - silentWrong)}`);