/** Works out results from the exams and marks teachers send from the app. */

export type Student = { roll: number; label: string; name: string; marks: number | null; absent: boolean };

/** One exam of one class and subject, with every student of the class. */
export type ExamFile = {
  id: string;
  className: string; // "Class 8 A"
  subject: string;
  exam: string; // title, e.g. "First Terminal"
  fullMarks: number;
  students: Student[];
  teacher: string;
  toCheck: number; // marks the app was unsure about, not yet checked
  updatedAt: number;
};

/** Rows as they come from the database. */
export type ExamRow = {
  id: string; classId: number; className: string; subject: string; title: string;
  fullMarks: number; teacher: string; updatedAt: number;
};
export type StudentRow = { id: number; classId: number; roll: string; rollNo: number; name: string };
export type MarkRow = { examId: string; studentId: number; marks: number | null; status: string; updatedAt: number };

/** Teachers type exam titles on their phones: "first terminal " and "First Terminal" are one exam. */
export const examKey = (title: string) => title.trim().replace(/\s+/g, " ").toLowerCase();

export function toExamFiles(exams: ExamRow[], people: StudentRow[], marks: MarkRow[]): ExamFile[] {
  const names = new Map<string, string>(); // one spelling per exam title: the first seen
  for (const e of [...exams].sort((a, b) => a.updatedAt - b.updatedAt)) {
    if (!names.has(examKey(e.title))) names.set(examKey(e.title), e.title.trim().replace(/\s+/g, " "));
  }
  const byExam = new Map<string, Map<number, MarkRow>>();
  for (const m of marks) {
    if (!byExam.has(m.examId)) byExam.set(m.examId, new Map());
    byExam.get(m.examId)!.set(m.studentId, m);
  }
  return exams.map((e) => {
    const got = byExam.get(e.id) ?? new Map<number, MarkRow>();
    const students = people
      .filter((p) => p.classId === e.classId)
      .map((p) => {
        const m = got.get(p.id);
        const absent = m?.status === "absent";
        return { roll: p.rollNo, label: p.roll, name: p.name, marks: absent ? null : (m?.marks ?? null), absent };
      })
      .sort((a, b) => a.roll - b.roll);
    const latest = Math.max(e.updatedAt, ...[...got.values()].map((m) => m.updatedAt));
    return {
      id: e.id,
      className: e.className,
      subject: e.subject,
      exam: names.get(examKey(e.title))!,
      fullMarks: e.fullMarks,
      students,
      teacher: e.teacher,
      toCheck: [...got.values()].filter((m) => m.status === "flagged").length,
      updatedAt: latest,
    };
  });
}

export const byName = (a: string, b: string) => a.localeCompare(b, "en", { numeric: true });
export const unique = (v: string[]) => [...new Set(v)].sort(byName);

export type Summary = {
  papers: number; // papers with marks
  average: number | null; // percent
  passRate: number | null; // percent of papers
  absent: number;
  missing: number; // no marks and not marked absent
};

export const percents = (files: ExamFile[]) =>
  files.flatMap((f) => f.students.flatMap((s) => (s.marks === null ? [] : [(s.marks / f.fullMarks) * 100])));

export function summarise(files: ExamFile[], pass: number): Summary {
  const p = percents(files);
  const all = files.flatMap((f) => f.students);
  return {
    papers: p.length,
    average: p.length ? p.reduce((a, b) => a + b, 0) / p.length : null,
    passRate: p.length ? (p.filter((v) => v >= pass).length / p.length) * 100 : null,
    absent: all.filter((s) => s.absent).length,
    missing: all.filter((s) => s.marks === null && !s.absent).length,
  };
}

/** Ten bars: 0-9%, 10-19%, ... 90-100%. */
export function distribution(files: ExamFile[]): number[] {
  const bins = new Array<number>(10).fill(0);
  for (const p of percents(files)) bins[Math.min(9, Math.floor(p / 10))]++;
  return bins;
}

export type Result = {
  key: string;
  className: string;
  roll: number;
  label: string;
  name: string;
  subjects: Record<string, { percent: number | null; marks: number | null; absent: boolean }>;
  average: number | null;
  below: string[]; // subjects under the pass mark
};

/** One row per student across subjects. Students are matched by class and roll. */
export function results(files: ExamFile[], pass: number): Result[] {
  const rows = new Map<string, Result>();
  for (const f of files) {
    for (const s of f.students) {
      const key = `${f.className}|${s.roll}`;
      let r = rows.get(key);
      if (!r) {
        r = { key, className: f.className, roll: s.roll, label: s.label, name: s.name, subjects: {}, average: null, below: [] };
        rows.set(key, r);
      }
      const percent = s.marks === null ? null : (s.marks / f.fullMarks) * 100;
      r.subjects[f.subject] = { percent, marks: s.marks, absent: s.absent };
      if (percent !== null && percent < pass) r.below.push(f.subject);
    }
  }
  for (const r of rows.values()) {
    const p = Object.values(r.subjects).flatMap((s) => (s.percent === null ? [] : [s.percent]));
    r.average = p.length ? p.reduce((a, b) => a + b, 0) / p.length : null;
    r.below.sort(byName);
  }
  return [...rows.values()].sort((a, b) => byName(a.className, b.className) || a.roll - b.roll);
}

const cell = (v: string | number) => (/[",\n]/.test(String(v)) ? `"${String(v).replace(/"/g, '""')}"` : String(v));

/** One class's result sheet as CSV that Excel opens: a row per student, a column per subject. */
export function resultCsv(files: ExamFile[], people: Result[]): string {
  const subjects = [...files].sort((a, b) => byName(a.subject, b.subject));
  const rows: (string | number)[][] = [
    ["Roll", "Name", ...subjects.map((f) => `${f.subject} (out of ${f.fullMarks})`), "Average %"],
    ...people.map((r) => [
      r.label,
      r.name,
      ...subjects.map((f) => {
        const s = r.subjects[f.subject];
        return !s ? "" : s.absent ? "AB" : (s.marks ?? "");
      }),
      r.average === null ? "" : Math.round(r.average),
    ]),
  ];
  // The mark at the start tells Excel the file is UTF-8, so names keep their letters.
  return "\uFEFF" + rows.map((r) => r.map(cell).join(",")).join("\r\n") + "\r\n";
}
