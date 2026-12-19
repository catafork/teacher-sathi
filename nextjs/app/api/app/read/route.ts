import { asc, eq } from "drizzle-orm";
import { fail, json, teacherOf, teachesClass } from "@/lib/app-api";
import { db } from "@/lib/db";
import { students } from "@/lib/db/schema";
import { readCover, ReaderUnavailable } from "@/lib/reader";
import type { Images } from "@/lib/reading";

/** Claude can take a while on a hard sheet. */
export const maxDuration = 120;

const jpeg = (v: unknown): Buffer | undefined | null => {
  if (v === undefined || v === null) return undefined;
  if (typeof v !== "string") return null;
  const b = Buffer.from(v, "base64");
  return b.length > 100 && b.length < 4_000_000 && b[0] === 0xff && b[1] === 0xd8 ? b : null;
};

/**
 * Reads one scanned sheet: { classId, fullMarks, page, marks, roll, name }, the
 * images as base64 JPEGs (page: the whole cover; the others: the setup's boxes).
 * Answers { studentId, obtained, flags, nameWritten, rollWritten, note }.
 */
export async function POST(request: Request) {
  const t = await teacherOf(request);
  if (t instanceof Response) return t;
  const body = await request.json().catch(() => null);
  const classId = Number(body?.classId), fullMarks = Number(body?.fullMarks);
  if (!Number.isInteger(classId) || !teachesClass(t, classId)) return fail(404, "You do not teach this class.");
  if (!(fullMarks > 0 && fullMarks <= 1000)) return fail(400, "Full marks must be a number above 0.");
  const images: Images = {};
  for (const k of ["page", "marks", "roll", "name"] as const) {
    const b = jpeg(body[k]);
    if (b === null) return fail(400, `The ${k} picture must be a JPEG under 4 MB.`);
    if (b) images[k] = b;
  }
  if (!Object.keys(images).length) return fail(400, "Send at least one picture of the sheet.");
  const list = await db
    .select({ id: students.id, roll: students.roll, rollNo: students.rollNo, name: students.name })
    .from(students)
    .where(eq(students.classId, classId))
    .orderBy(asc(students.rollNo));
  if (!list.length) return fail(409, "This class has no students yet.");
  try {
    const v = await readCover(list, fullMarks, images);
    return json({ studentId: v.studentId, obtained: v.obtained, flags: v.flags, nameWritten: v.nameWritten, rollWritten: v.rollWritten, note: v.note });
  } catch (e) {
    if (e instanceof ReaderUnavailable) return fail(503, e.message);
    console.error("Reading a sheet failed:", e instanceof Error ? e.message : e);
    return fail(502, "The sheet could not be read automatically. It is saved; check it in Review.");
  }
}