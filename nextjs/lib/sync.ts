/**
 * What a phone may send in one sync, checked before anything touches the
 * database. Pure, so it is tested (sync.test.ts).
 */

export const STATUSES = ["ok", "flagged", "edited", "absent"] as const;
export type Status = (typeof STATUSES)[number];

export type ExamIn = { id: string; classId: number; subject: string; title: string; fullMarks: number; updatedAt: Date };
export type MarkIn = { examId: string; studentId: number; marks: number | null; status: Status; updatedAt: Date; deleted: boolean };
export type Push = { exams: ExamIn[]; deletedExams: string[]; marks: MarkIn[] };
/** One item the server did not take, so the phone can tell the teacher and stop resending it. */
export type Rejection = { kind: "exam" | "deletedExam" | "mark"; id: string; reason: string };

const MAX_ITEMS = 5000;
const isObj = (v: unknown): v is Record<string, unknown> => typeof v === "object" && v !== null && !Array.isArray(v);
const str = (v: unknown, max: number) => (typeof v === "string" && v.trim() && v.trim().length <= max ? v.trim() : null);
const int = (v: unknown) => (typeof v === "number" && Number.isInteger(v) && v > 0 ? v : null);
export const markKey = (m: { examId: string; studentId: number }) => `${m.examId}/${m.studentId}`;

/** Phone clocks drift: a time from the future is taken as now. */
function time(v: unknown, now: Date): Date | null {
  const t = typeof v === "number" ? v : typeof v === "string" ? Date.parse(v) : NaN;
  if (!Number.isFinite(t) || t < Date.UTC(2020, 0, 1)) return null;
  return t > now.getTime() ? now : new Date(t);
}

/** Marks are whole or half numbers from 0 to the full marks. */
export const validMarks = (m: number, full: number) => m >= 0 && m <= full && Number.isInteger(m * 2);

export function parsePush(body: unknown, now = new Date()): { push: Push; rejected: Rejection[] } | { error: string } {
  if (body === undefined || body === null) return { push: { exams: [], deletedExams: [], marks: [] }, rejected: [] };
  if (!isObj(body)) return { error: "The sync data is not an object." };
  const lists = { exams: body.exams ?? [], deletedExams: body.deletedExams ?? [], marks: body.marks ?? [] };
  for (const [k, v] of Object.entries(lists)) {
    if (!Array.isArray(v)) return { error: `${k} must be a list.` };
    if (v.length > MAX_ITEMS) return { error: `Too many ${k} in one sync; send at most ${MAX_ITEMS}.` };
  }
  const rejected: Rejection[] = [];
  const push: Push = { exams: [], deletedExams: [], marks: [] };

  for (const e of lists.exams as unknown[]) {
    const id = isObj(e) ? str(e.id, 64) : null;
    if (!isObj(e) || !id) {
      rejected.push({ kind: "exam", id: String(isObj(e) ? e.id : ""), reason: "An exam has no id." });
      continue;
    }
    const classId = int(e.classId);
    const subject = str(e.subject, 100);
    const title = str(e.title, 100);
    const fullMarks = typeof e.fullMarks === "number" && e.fullMarks > 0 && e.fullMarks <= 1000 && validMarks(e.fullMarks, e.fullMarks) ? e.fullMarks : null;
    const updatedAt = time(e.updatedAt, now);
    if (!classId || !subject || !title || !fullMarks || !updatedAt) {
      rejected.push({ kind: "exam", id, reason: "The exam needs a class, subject, name, full marks (1-1000) and time." });
      continue;
    }
    push.exams.push({ id, classId, subject, title, fullMarks, updatedAt });
  }

  for (const id of lists.deletedExams as unknown[]) {
    const s = str(id, 64);
    if (s) push.deletedExams.push(s);
    else rejected.push({ kind: "deletedExam", id: String(id), reason: "Not an exam id." });
  }

  const seen = new Map<string, MarkIn>();
  for (const m of lists.marks as unknown[]) {
    const examId = isObj(m) ? str(m.examId, 64) : null;
    const studentId = isObj(m) ? int(m.studentId) : null;
    if (!isObj(m) || !examId || !studentId) {
      rejected.push({ kind: "mark", id: isObj(m) ? `${m.examId}/${m.studentId}` : "", reason: "A mark has no exam or student." });
      continue;
    }
    const id = `${examId}/${studentId}`;
    const updatedAt = time(m.updatedAt, now);
    const deleted = m.deleted === true;
    const status = STATUSES.find((s) => s === m.status);
    const value = m.marks === null || m.marks === undefined ? null : typeof m.marks === "number" ? m.marks : NaN;
    if (!updatedAt) {
      rejected.push({ kind: "mark", id, reason: "The mark has no time." });
      continue;
    }
    if (!deleted) {
      if (!status) {
        rejected.push({ kind: "mark", id, reason: `Unknown status "${String(m.status)}".` });
        continue;
      }
      // A flagged sheet may have marks nobody could read yet.
      const bad = status === "absent" ? value !== null : value === null ? status !== "flagged" : !Number.isFinite(value);
      if (bad) {
        rejected.push({ kind: "mark", id, reason: status === "absent" ? "An absent student has no marks." : "The marks are missing." });
        continue;
      }
    }
    const item: MarkIn = { examId, studentId, marks: deleted ? null : value, status: status ?? "ok", updatedAt, deleted };
    const prev = seen.get(id);
    if (!prev || prev.updatedAt <= updatedAt) seen.set(id, item); // the newest of duplicates
  }
  push.marks = [...seen.values()];
  return { push, rejected };
}

/** Whether a change from the phone replaces what the server has. Ties go to the phone. */
export const newer = (incoming: Date, existing: Date | null | undefined) => !existing || incoming >= existing;