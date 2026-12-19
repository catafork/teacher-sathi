/** Reads a class's student list from Excel or CSV rows. Pure, so it is tested. */

export type NewStudent = { roll: string; rollNo: number; name: string };

/**
 * The number the app reads off a sheet: the digits at the end of the roll.
 * "PUR080BEL016" → 16, "16" → 16, "PUR080BEL" → null.
 */
export function rollNumberOf(roll: string): number | null {
  const m = /(\d+)\s*$/.exec(roll);
  if (!m) return null;
  const n = Number.parseInt(m[1], 10);
  return n > 0 ? n : null;
}

const text = (v: unknown) => (v === null || v === undefined ? "" : String(v).trim());

/**
 * Finds the Roll and Name columns by their headings (any row in the first
 * five), else takes the first two columns. Returns every problem at once, so
 * the admin can fix the file in one go.
 */
export function parseRegister(rows: unknown[][]): { students: NewStudent[]; problems: string[] } {
  let start = 0;
  let rollCol = 0;
  let nameCol = 1;
  for (let i = 0; i < Math.min(5, rows.length); i++) {
    const cells = rows[i].map((c) => text(c).toLowerCase());
    const r = cells.findIndex((c) => /roll|symbol/.test(c));
    const n = cells.findIndex((c) => c.includes("name"));
    if (r >= 0 && n >= 0 && r !== n) {
      [start, rollCol, nameCol] = [i + 1, r, n];
      break;
    }
  }

  const students: NewStudent[] = [];
  const problems: string[] = [];
  const byNo = new Map<number, string>();
  const byRoll = new Set<string>();
  rows.slice(start).forEach((row, i) => {
    const line = start + i + 1;
    const roll = text(row[rollCol]).toUpperCase().replace(/\s+/g, "");
    const name = text(row[nameCol]).replace(/\s+/g, " ");
    if (!roll && !name) return;
    if (!roll) return void problems.push(`Row ${line}: ${name} has no roll number.`);
    if (!name) return void problems.push(`Row ${line}: roll ${roll} has no name.`);
    const rollNo = rollNumberOf(roll);
    if (rollNo === null) return void problems.push(`Row ${line}: "${roll}" does not end in a number.`);
    if (byRoll.has(roll)) return void problems.push(`Row ${line}: roll ${roll} appears twice.`);
    const clash = byNo.get(rollNo);
    if (clash) {
      return void problems.push(
        `Row ${line}: ${roll} and ${clash} both end in ${rollNo}. The app reads only the last digits, so they must differ within a class.`,
      );
    }
    byRoll.add(roll);
    byNo.set(rollNo, roll);
    students.push({ roll, rollNo, name });
  });
  if (students.length === 0 && problems.length === 0) problems.push("There are no students in this file.");
  students.sort((a, b) => a.rollNo - b.rollNo);
  return { students, problems };
}

/** Minimal CSV: commas or semicolons, double quotes around a cell when needed. */
export function parseCsv(textIn: string): string[][] {
  const sep = (textIn.split("\n")[0].match(/;/g)?.length ?? 0) > (textIn.split("\n")[0].match(/,/g)?.length ?? 0) ? ";" : ",";
  const rows: string[][] = [];
  let row: string[] = [];
  let cell = "";
  let quoted = false;
  const s = textIn.replace(/^\uFEFF/, "");
  const endCell = () => {
    row.push(cell);
    cell = "";
  };
  for (let i = 0; i < s.length; i++) {
    const c = s[i];
    if (quoted) {
      if (c === '"' && s[i + 1] === '"') {
        cell += '"';
        i++;
      } else if (c === '"') quoted = false;
      else cell += c;
    } else if (c === '"') quoted = true;
    else if (c === sep) endCell();
    else if (c === "\n" || c === "\r") {
      if (c === "\r" && s[i + 1] === "\n") i++;
      endCell();
      rows.push(row);
      row = [];
    } else cell += c;
  }
  if (cell || row.length) {
    endCell();
    rows.push(row);
  }
  return rows;
}
