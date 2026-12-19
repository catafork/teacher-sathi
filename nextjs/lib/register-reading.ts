/**
 * Reading a class's student list off a photo of its register. Pure (no SDK,
 * no Next.js), so it is tested and the browser can use the merge step too.
 */

/** What Claude returns for one photo. */
export type RegisterRaw = {
  students: { roll: string; name: string; sure: boolean }[];
  note: string;
};

/** One row of the review table the admin checks before saving. */
export type ReadRow = { roll: string; name: string; sure: boolean };

export const registerSchema = {
  type: "object",
  properties: {
    students: {
      type: "array",
      items: {
        type: "object",
        properties: {
          roll: { type: "string" },
          name: { type: "string" },
          sure: { type: "boolean" },
        },
        required: ["roll", "name", "sure"],
        additionalProperties: false,
      },
    },
    note: { type: "string" },
  },
  required: ["students", "note"],
  additionalProperties: false,
};

export const registerSystem = `You read class registers (attendance registers and student lists) that a school in Nepal has photographed, and copy out each student's roll number and name. A person checks your list before it is saved, and every mark the school records later is matched against it, so copy exactly and say when you are unsure.`;

export const registerPrompt = `This is a photo of one page of a class register. List every student on it, in order from top to bottom.

For each student:
- roll: the roll number exactly as written, for example "PUR080BEL016" or "16". If the page has both a serial number (S.N.) and a roll or symbol number, use the roll or symbol number. If it has only serial numbers, use those and say so in note.
- name: the name exactly as written, in the same script, with single spaces. Do not correct spellings.
- sure: false if any character of the roll or the name is hard to read, overwritten or guessed; otherwise true.

Leave out headings, dates, attendance ticks, totals and signatures. Leave out a student whose whole row is struck through, and name them in note. Do not add students to fill gaps in the numbering. If this is not a register or list of students, return no students and say what it shows in note. Otherwise keep note short, or empty when there is nothing to add.`;

const clean = (s: unknown) => (typeof s === "string" ? s.trim().replace(/\s+/g, " ") : "");

/**
 * Joins the readings of several photos (pages, or overlapping shots of one
 * page). A row read twice the same way is kept once; a roll read with two
 * different names is kept twice and marked unsure, for the admin to settle.
 */
export function joinReadings(raws: RegisterRaw[]): { rows: ReadRow[]; notes: string[] } {
  const rows: ReadRow[] = [];
  const notes: string[] = [];
  for (const raw of raws) {
    const note = clean(raw?.note);
    if (note && !notes.includes(note)) notes.push(note);
    for (const s of raw?.students ?? []) {
      const roll = clean(s.roll).toUpperCase().replace(/\s+/g, "");
      const name = clean(s.name);
      if (!roll && !name) continue;
      const same = rows.find((r) => r.roll === roll && r.name.toLowerCase() === name.toLowerCase());
      if (same) {
        same.sure &&= s.sure === true;
        continue;
      }
      const row = { roll, name, sure: s.sure === true };
      for (const r of rows) {
        if (roll && r.roll === roll) r.sure = row.sure = false;
      }
      rows.push(row);
    }
  }
  return { rows, notes };
}

/** Students already in the class whose roll is not in the photos, so they are kept. */
export function keepExisting(rows: ReadRow[], existing: { roll: string; name: string }[]): ReadRow[] {
  const read = new Set(rows.map((r) => r.roll));
  return [...rows, ...existing.filter((s) => !read.has(s.roll)).map((s) => ({ roll: s.roll, name: s.name, sure: true }))];
}
