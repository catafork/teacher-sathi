"use client";

import { useMemo, useState } from "react";
import { byName, examKey, results, unique, type ExamFile, type Result } from "../lib/marks.ts";

const ALL = "";

/** Marksheets for one exam and class: a card per student, printable to PDF. */
export function MarksheetsView({ files }: { files: ExamFile[] }) {
  const [exam, setExam] = useState<string | null>(null);
  const [cls, setCls] = useState(ALL);
  const [pass, setPass] = useState(35);

  const exams = useMemo(() => unique(files.map((f) => f.exam)), [files]);
  const latest = useMemo(
    () => files.reduce<ExamFile | null>((a, f) => (a && a.updatedAt >= f.updatedAt ? a : f), null)?.exam,
    [files],
  );
  const shownExam = exam !== null && exams.includes(exam) ? exam : (latest ?? "");
  const inExam = useMemo(() => files.filter((f) => examKey(f.exam) === examKey(shownExam)), [files, shownExam]);
  const classes = unique(inExam.map((f) => f.className));
  const shownClass = classes.includes(cls) ? cls : ALL;
  const shown = shownClass ? inExam.filter((f) => f.className === shownClass) : inExam;
  const people = useMemo(() => results(shown, pass), [shown, pass]);
  const fullMarks = useMemo(() => new Map(shown.map((f) => [f.subject, f.fullMarks])), [shown]);

  if (files.length === 0) {
    return (
      <section className="empty">
        <h2>No marks yet</h2>
        <p>When a teacher creates an exam in the app and scans the answer sheets, marksheets can be made here.</p>
        <p className="muted">Teachers need a class with students and their subject first: see the Start page.</p>
      </section>
    );
  }

  return (
    <>
      <div className="filters">
        <label>Exam
          <select value={shownExam} onChange={(e) => setExam(e.target.value)}>
            {exams.map((x) => <option key={x}>{x}</option>)}
          </select>
        </label>
        <label>Class
          <select value={shownClass} onChange={(e) => setCls(e.target.value)}>
            <option value={ALL}>All classes</option>
            {classes.map((c) => <option key={c}>{c}</option>)}
          </select>
        </label>
        <label>Pass mark (%)
          <input type="number" min={1} max={100} value={pass}
            onChange={(e) => setPass(Math.max(1, Math.min(100, Math.round(Number(e.target.value)) || 1)))} />
        </label>
        <button className="primary" onClick={() => window.print()}>Print / Save as PDF</button>
      </div>
      <p className="muted small no-print">
        {people.length} {people.length === 1 ? "marksheet" : "marksheets"} for {shownExam}
        {shownClass ? ` · ${shownClass}` : " · all classes"}. Each one prints on its own page.
      </p>
      <div className="sheets">
        {people.map((r) => <Sheet key={r.key} r={r} exam={shownExam} fullMarks={fullMarks} pass={pass} />)}
      </div>
    </>
  );
}

function Sheet({ r, exam, fullMarks, pass }: {
  r: Result; exam: string; fullMarks: Map<string, number>; pass: number;
}) {
  const subjects = Object.keys(r.subjects).sort(byName);
  const total = subjects.reduce((a, s) => a + (r.subjects[s].marks ?? 0), 0);
  const full = subjects.reduce((a, s) => a + (fullMarks.get(s) ?? 0), 0);
  const marked = subjects.some((s) => r.subjects[s].marks !== null);
  const failed = r.below.length > 0;
  return (
    <section className="card sheet">
      <div className="row between">
        <div>
          <h2>{r.name}</h2>
          <p className="muted small">Roll {r.label} · {r.className} · {exam}</p>
        </div>
        <span className={marked && !failed ? "badge ok" : marked ? "badge bad" : "badge"}>
          {!marked ? "No marks" : failed ? "FAIL" : "PASS"}
        </span>
      </div>
      <div className="scroll">
        <table>
          <thead>
            <tr>
              <th>Subject</th><th className="num">Full marks</th><th className="num">Marks</th>
              <th className="num">Percent</th><th>Result</th>
            </tr>
          </thead>
          <tbody>
            {subjects.map((s) => {
              const st = r.subjects[s];
              const percent = st.percent;
              return (
                <tr key={s}>
                  <td>{s}</td>
                  <td className="num">{fullMarks.get(s) ?? "–"}</td>
                  <td className="num">{st.absent ? "AB" : (st.marks ?? "–")}</td>
                  <td className="num">{percent === null ? "–" : `${Math.round(percent)}%`}</td>
                  <td>
                    {st.absent
                      ? <span className="muted">Absent</span>
                      : percent === null
                        ? <span className="muted">No marks</span>
                        : percent < pass
                          ? <span className="badge bad">Fail</span>
                          : <span className="badge ok">Pass</span>}
                  </td>
                </tr>
              );
            })}
            <tr>
              <td><b>Total</b></td>
              <td className="num"><b>{full}</b></td>
              <td className="num"><b>{total}</b></td>
              <td className="num"><b>{r.average === null ? "–" : `${Math.round(r.average)}%`}</b></td>
              <td />
            </tr>
          </tbody>
        </table>
      </div>
    </section>
  );
}