/**
 * Reading an answer-sheet cover with Claude: the request and the checks on its
 * answer. Pure: no network, so it is tested in reading.test.ts. lib/reader.ts
 * makes the call.
 */

export type ClassStudent = { id: number; roll: string; rollNo: number; name: string };

/** What Claude is asked to return, field for field. */
export type Raw = {
  name_written: string;
  roll_written: string;
  student_roll: number | null;
  student_sure: "sure" | "unsure" | "unreadable";
  obtained: number | null;
  full: number | null;
  marks_sure: "sure" | "unsure" | "unreadable";
  note: string;
};

/** The answer after our own checks. Flags use the phone app's names (format.dart). */
export type Verdict = {
  studentId: number | null;
  obtained: number | null;
  flags: string[];
  nameWritten: string;
  rollWritten: string;
  note: string;
};

const sure = { type: "string", enum: ["sure", "unsure", "unreadable"] };
export const schema = {
  type: "object",
  properties: {
    name_written: { type: "string", description: "The student's name exactly as handwritten; empty if not legible" },
    roll_written: {
      type: "string",
      description: "The roll number exactly as handwritten; empty if not legible, crossed out or scribbled over",
    },
    student_roll: {
      type: ["integer", "null"],
      description: "The number before the dot in the class list for the student this sheet belongs to; null if you cannot tell",
    },
    student_sure: sure,
    obtained: { type: ["number", "null"], description: "The marks the teacher gave: the number above the line or before the slash" },
    full: { type: ["number", "null"], description: "The full marks written under the line or after the slash; null if not written" },
    marks_sure: sure,
    note: { type: "string", description: "One short sentence on anything unclear; empty if everything is clear" },
  },
  required: ["name_written", "roll_written", "student_roll", "student_sure", "obtained", "full", "marks_sure", "note"],
  additionalProperties: false,
} as const;

export const system = `You read the cover page of an exam answer sheet from a phone photo, for a teacher entering marks.
The teacher writes the marks near a corner, usually in a circle, as marks obtained over full marks: "15/20", or 15 above a line with 20 under it.
The student writes their name and roll number on the printed cover.
Read only what is written. Handwriting in Nepal often has a "1" with a long lead-in stroke at the top; that is a 1, not a 7.
If something is crossed out, scribbled over or not legible, say so and do not guess: a wrong mark is worse than a mark the teacher types in.
Use the class list to recognise names that are hard to read, but never pick a student only because the list has few names that fit.`;

export type Images = { page?: Buffer; marks?: Buffer; roll?: Buffer; name?: Buffer };

/** The words that go with the images. */
export function prompt(students: ClassStudent[], fullMarks: number, images: Images): string {
  const list = students.map((s) => `${s.rollNo}. ${s.name} (roll ${s.roll})`).join("\n");
  const sample = students.find((s) => /\D/.test(s.roll))?.roll;
  const shown = [
    images.page && "the whole cover",
    images.marks && "the marks area",
    images.roll && "the roll number",
    images.name && "the name",
  ].filter(Boolean);
  return `The images show, in order: ${shown.join(", ")}.
This exam's full marks: ${fullMarks}.
${sample ? `Roll numbers in this class look like ${sample}; only the digits at the end change from student to student.\n` : ""}Class list (number. name (roll)):
${list}

Read this sheet. Find the student using the roll number and the name together. If they point to different students, or you can read neither well enough, set student_sure to "unsure" or "unreadable".`;
}

// ---------------------------------------------------------------- checks

/** 15 from "PUR080BEL015", "015" or "Roll 15"; null when no digits end it. */
export function rollDigits(written: string): number | null {
  const m = written.replace(/[\s.]+$/, "").match(/(\d+)$/);
  return m ? Number(m[1]) : null;
}

const words = (s: string) =>
  s.toLowerCase().replace(/[^a-z ]/g, " ").replace(/\s+/g, " ").trim();

export function jaroWinkler(a: string, b: string): number {
  if (a === b) return 1;
  if (!a || !b) return 0;
  const range = Math.max(0, Math.floor(Math.max(a.length, b.length) / 2) - 1);
  const usedB = new Array<boolean>(b.length).fill(false);
  const matchA: string[] = [];
  for (let i = 0; i < a.length; i++) {
    for (let j = Math.max(0, i - range); j < Math.min(b.length, i + range + 1); j++) {
      if (!usedB[j] && a[i] === b[j]) {
        usedB[j] = true;
        matchA.push(a[i]);
        break;
      }
    }
  }
  if (!matchA.length) return 0;
  const matchB = [...b].filter((_, j) => usedB[j]);
  const swaps = matchA.filter((c, i) => c !== matchB[i]).length;
  const m = matchA.length;
  const jaro = (m / a.length + m / b.length + (m - swaps / 2) / m) / 3;
  let prefix = 0;
  while (prefix < Math.min(4, a.length, b.length) && a[prefix] === b[prefix]) prefix++;
  return jaro + prefix * 0.1 * (1 - jaro);
}

/** 0..1, word by word, so a missing middle name costs little. */
export function nameSimilarity(read: string, registered: string): number {
  const r = words(read), g = words(registered);
  if (!r || !g) return 0;
  const rw = r.split(" ");
  let sum = 0, weight = 0;
  for (const t of g.split(" ")) {
    sum += Math.max(...rw.map((w) => jaroWinkler(w, t))) * t.length;
    weight += t.length;
  }
  return Math.max(sum / weight, jaroWinkler(r.replace(/ /g, ""), g.replace(/ /g, "")));
}

/** A name alone must fit this well, and clearly better than anyone else's. */
const NAME_ALONE = 0.9;
const NAME_LEAD = 0.05;

/** Claude's answer, checked against the class list and the exam's rules. */
export function decide(raw: Raw, students: ClassStudent[], fullMarks: number): Verdict {
  const flags = new Set<string>();
  const student = raw.student_roll == null ? undefined : students.find((s) => s.rollNo === raw.student_roll);
  const digits = rollDigits(raw.roll_written);

  if (!student) {
    flags.add("unknown_student");
  } else {
    if (raw.student_sure !== "sure") flags.add("unsure_student");
    if (digits !== null && digits !== student.rollNo) flags.add("roll_name_conflict");
    if (digits === null) {
      // Only the name says who it is: it must be a clear match.
      const sim = nameSimilarity(raw.name_written, student.name);
      const rival = Math.max(0, ...students.filter((s) => s.id !== student.id).map((s) => nameSimilarity(raw.name_written, s.name)));
      if (sim < NAME_ALONE || sim - rival < NAME_LEAD) flags.add("unsure_student");
    }
  }

  let obtained = raw.obtained;
  if (obtained === null || raw.marks_sure === "unreadable") {
    flags.add("unreadable");
  } else {
    if (obtained > fullMarks) flags.add("obtained>full");
    if (obtained < 0 || obtained * 2 !== Math.round(obtained * 2)) flags.add("low_confidence");
    if (raw.marks_sure !== "sure") flags.add("low_confidence");
  }
  if (raw.full !== null && raw.full !== fullMarks) flags.add("full_marks_mismatch");
  if (obtained !== null && (obtained < 0 || obtained > fullMarks)) obtained = null;

  return {
    studentId: student?.id ?? null,
    obtained,
    flags: [...flags],
    nameWritten: raw.name_written,
    rollWritten: raw.roll_written,
    note: raw.note,
  };
}

/** Two independent readings: where they differ, the teacher decides. */
export function agree(a: Verdict, b: Verdict): Verdict {
  const flags = new Set([...a.flags, ...b.flags]);
  if (a.studentId !== b.studentId) flags.add("unsure_student");
  if (a.obtained !== b.obtained) flags.add("low_confidence");
  return { ...a, flags: [...flags] };
}