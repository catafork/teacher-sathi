import Link from "next/link";
import { Suspense } from "react";
import { getOverview } from "@/lib/queries";

export default function StartPage() {
  return (
    <main>
      <header>
        <div>
          <h1>Set up your school</h1>
          <p className="muted">Do these once. After that, teachers scan answer sheets in the app and the marks arrive here.</p>
        </div>
      </header>
      <Suspense fallback={<p className="muted">Loading…</p>}>
        <Steps />
      </Suspense>
    </main>
  );
}

async function Steps() {
  const o = await getOverview();
  const steps = [
    {
      done: o.classes > 0,
      title: "Create a class",
      detail: o.classes ? `${o.classes} ${o.classes === 1 ? "class" : "classes"}` : "For example BEL III/I or Class 8 A.",
      href: "/classes",
      action: "Create a class",
    },
    {
      done: o.classes > 0 && o.classesWithoutStudents === 0,
      title: "Add each class's students",
      detail: o.students
        ? `${o.students} students${o.classesWithoutStudents ? `. ${o.classesWithoutStudents} ${o.classesWithoutStudents === 1 ? "class has" : "classes have"} none yet.` : ""}`
        : "Import an Excel or CSV list with roll numbers and names, or type them in.",
      href: "/classes",
      action: "Add students",
    },
    {
      done: o.assignments > 0,
      title: "Invite teachers and give them their classes",
      detail: o.teachers
        ? `${o.teachers} ${o.teachers === 1 ? "teacher" : "teachers"}, ${o.assignments} class ${o.assignments === 1 ? "subject" : "subjects"} given out`
        : "Each teacher gets an email that tells them how to log in to the app.",
      href: "/teachers",
      action: "Invite a teacher",
    },
    {
      done: o.teachersLoggedIn > 0,
      title: "Teachers log in to the app and scan",
      detail: o.teachers
        ? `${o.teachersLoggedIn} of ${o.teachers} ${o.teachers === 1 ? "teacher has" : "teachers have"} logged in.`
        : "They log in with their email and see only their own classes.",
      href: "/teachers",
      action: "See teachers",
    },
  ];
  const next = steps.findIndex((s) => !s.done);
  return (
    <ol className="steps">
      {steps.map((s, i) => (
        <li key={s.title} className={s.done ? "done" : i === next ? "next" : ""}>
          <span className="dot" aria-hidden>{s.done ? "✓" : i + 1}</span>
          <div>
            <h2>{s.title}</h2>
            <p className="muted">{s.detail}</p>
          </div>
          {i === next && <Link className="btn primary" href={s.href}>{s.action}</Link>}
          {s.done && <span className="sr">Done</span>}
        </li>
      ))}
    </ol>
  );
}
