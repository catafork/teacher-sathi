"use client";

import { useMemo, useState } from "react";
import { byName, distribution, examKey, resultCsv, results, summarise, unique, type ExamFile, type Result } from "../lib/marks.ts";
import { AverageBars, Distribution, pct } from "./charts";

const ALL = "";

function download(name: string, text: string) {
  const url = URL.createObjectURL(new Blob([text], { type: "text/csv;charset=utf-8" }));
  const a = Object.assign(document.createElement("a"), { href: url, download: name.trim() });
  a.click();
  URL.revokeObjectURL(url);
}

/** Results of the exams teachers have sent from the app, by exam and class. */
export function ResultsView({ files }: { files: ExamFile[] }) {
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
  const toCheck = inExam.reduce((n, f) => n + f.toCheck, 0);

  if (files.length === 0) {
    return (
      <section className="empty">
        <h2>No marks yet</h2>
        <p>When a teacher creates an exam in the app and scans the answer sheets, the marks appear here by themselves.</p>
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
      </div>
      {toCheck > 0 && (
        <div className="notice">
          <strong>{toCheck} {toCheck === 1 ? "mark is" : "marks are"} not checked yet.</strong> The app was unsure
          about {toCheck === 1 ? "it" : "them"}; the teacher checks them in Review. They are counted as they were read.
        </div>
      )}
      <Report files={shown} cls={shownClass} pass={pass} onClass={setCls} />
      <Sent files={inExam} />
    </>
  );
}

function Report({ files, cls, pass, onClass }: {
  files: ExamFile[]; cls: string; pass: number; onClass: (c: string) => void;
}) {
  const total = summarise(files, pass);
  const people = results(files, pass);
  const group = cls ? (f: ExamFile) => f.subject : (f: ExamFile) => f.className;
  const bars = unique(files.map(group)).map((label) => {
    const s = summarise(files.filter((f) => group(f) === label), pass);
    return { label, value: s.average, detail: `${s.papers} papers, ${pct(s.passRate)} passed` };
  });
  return (
    <>
      <section className="tiles">
        <div className="tile hero"><span>Average marks</span><b>{pct(total.average)}</b></div>
        <div className="tile"><span>Papers passed</span><b>{pct(total.passRate)}</b><small>of {total.papers} marked papers</small></div>
        <div className="tile"><span>Students</span><b>{people.length}</b></div>
        <div className="tile"><span>Absent</span><b>{total.absent}</b><small>papers</small></div>
        <div className="tile"><span>No marks yet</span><b>{total.missing}</b><small>papers</small></div>
      </section>

      <div className="two">
        <section className="card">
          <h2>Average by {cls ? "subject" : "class"}</h2>
          <AverageBars bars={bars} pass={pass} />
        </section>
        <section className="card">
          <h2>How marks are spread</h2>
          <p className="muted">Number of papers in each 10% band</p>
          <Distribution bins={distribution(files)} pass={pass} />
        </section>
      </div>

      {cls ? <ClassSheet files={files} people={people} pass={pass} />
        : <Matrix files={files} pass={pass} onClass={onClass} />}
      <Support people={people} showClass={!cls} pass={pass} />
    </>
  );
}

const Below = () => <span className="below" title="Below the pass mark"><i aria-hidden>▼</i><span className="sr"> below the pass mark</span></span>;

function Matrix({ files, pass, onClass }: { files: ExamFile[]; pass: number; onClass: (c: string) => void }) {
  const classes = unique(files.map((f) => f.className));
  const subjects = unique(files.map((f) => f.subject));
  return (
    <section className="card">
      <h2>Average by class and subject</h2>
      <p className="muted">Select a class to see every student.</p>
      <div className="scroll">
        <table>
          <thead><tr><th>Class</th>{subjects.map((s) => <th className="num" key={s}>{s}</th>)}</tr></thead>
          <tbody>
            {classes.map((c) => (
              <tr key={c}>
                <th><button className="link" onClick={() => { onClass(c); window.scrollTo({ top: 0 }); }}>{c}</button></th>
                {subjects.map((s) => {
                  const f = files.find((x) => x.className === c && x.subject === s);
                  if (!f) return <td className="num muted" key={s}>Not received</td>;
                  const { average } = summarise([f], pass);
                  return (
                    <td className="num" key={s}>{average !== null && average < pass && <Below />}{pct(average)}</td>
                  );
                })}
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </section>
  );
}

function ClassSheet({ files, people, pass }: { files: ExamFile[]; people: Result[]; pass: number }) {
  const subjects = [...files].sort((a, b) => byName(a.subject, b.subject));
  return (
    <section className="card">
      <div className="row between">
        <h2>Result sheet</h2>
        <button onClick={() => download(`${files[0]?.className ?? "class"} ${files[0]?.exam ?? ""}.csv`, resultCsv(files, people))}>
          Download for Excel
        </button>
      </div>
      <p className="muted"><Below /> is below the pass mark of {pass}%. AB is absent.</p>
      <div className="scroll">
        <table>
          <thead>
            <tr>
              <th>Roll</th><th>Name</th>
              {subjects.map((f) => <th className="num" key={f.id}>{f.subject}<small> /{f.fullMarks}</small></th>)}
              <th className="num">Average</th>
            </tr>
          </thead>
          <tbody>
            {people.map((r) => (
              <tr key={r.key}>
                <td>{r.label}</td><td>{r.name}</td>
                {subjects.map((f) => {
                  const s = r.subjects[f.subject];
                  return (
                    <td className="num" key={f.id}>
                      {s?.percent != null && s.percent < pass && <Below />}
                      {!s ? "–" : s.absent ? "AB" : (s.marks ?? "–")}
                    </td>
                  );
                })}
                <td className="num"><b>{pct(r.average)}</b></td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </section>
  );
}

function Support({ people, showClass, pass }: { people: Result[]; showClass: boolean; pass: number }) {
  const [all, setAll] = useState(false);
  const list = people
    .filter((r) => r.below.length > 0)
    .sort((a, b) => b.below.length - a.below.length || (a.average ?? 0) - (b.average ?? 0));
  return (
    <section className="card">
      <h2>Students who need support</h2>
      {list.length === 0 ? <p className="muted">No student is below {pass}% in any subject.</p> : (
        <>
          <p className="muted">{list.length} of {people.length} students are below {pass}% in at least one subject.</p>
          <div className="scroll">
            <table>
              <thead><tr>{showClass && <th>Class</th>}<th>Roll</th><th>Name</th><th>Below the pass mark in</th><th className="num">Average</th></tr></thead>
              <tbody>
                {(all ? list : list.slice(0, 10)).map((r) => (
                  <tr key={r.key}>
                    {showClass && <td>{r.className}</td>}
                    <td>{r.label}</td><td>{r.name}</td><td>{r.below.join(", ")}</td>
                    <td className="num">{pct(r.average)}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
          {list.length > 10 && <button onClick={() => setAll(!all)}>{all ? "Show fewer" : `Show all ${list.length}`}</button>}
        </>
      )}
    </section>
  );
}

function Sent({ files }: { files: ExamFile[] }) {
  return (
    <details className="card">
      <summary>Sent by teachers for this exam ({files.length})</summary>
      <div className="scroll">
        <table>
          <thead><tr><th>Class</th><th>Subject</th><th>Teacher</th><th className="num">Marked</th><th className="num">Not checked</th><th>Last change</th></tr></thead>
          <tbody>
            {[...files].sort((a, b) => byName(a.className, b.className) || byName(a.subject, b.subject)).map((f) => (
              <tr key={f.id}>
                <td>{f.className}</td><td>{f.subject}</td><td>{f.teacher || "–"}</td>
                <td className="num">{f.students.filter((s) => s.marks !== null || s.absent).length} of {f.students.length}</td>
                <td className="num">{f.toCheck || "–"}</td>
                <td>{new Date(f.updatedAt).toLocaleString("en-GB", { dateStyle: "medium", timeStyle: "short" })}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </details>
  );
}
