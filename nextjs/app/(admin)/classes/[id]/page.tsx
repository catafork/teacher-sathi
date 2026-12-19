import Link from "next/link";
import { notFound } from "next/navigation";
import { Suspense } from "react";
import { getClass } from "@/lib/queries";
import { ActButton, ActionForm } from "../../../ui";
import { addStudent, deleteClass, removeStudent, unassign } from "../../actions";
import { RegisterImport } from "./register-import";
import { RegisterPhoto } from "./register-photo";

export default function ClassPage({ params }: PageProps<"/classes/[id]">) {
  return (
    <main>
      <p><Link href="/classes">← Classes</Link></p>
      <Suspense fallback={<p className="muted">Loading…</p>}>
        <ClassDetail params={params} />
      </Suspense>
    </main>
  );
}

async function ClassDetail({ params }: { params: Promise<{ id: string }> }) {
  const id = Number((await params).id);
  const c = Number.isInteger(id) ? await getClass(id) : null;
  if (!c) notFound();
  return (
    <>
      <header>
        <h1>{c.title}</h1>
        <ActButton
          action={deleteClass.bind(null, c.id)}
          label="Delete class"
          confirm={`Delete ${c.title}? Its ${c.students.length} students and their marks are deleted too.`}
        />
      </header>

      <section className="card">
        <h2>Teachers</h2>
        {c.teaching.length ? (
          <ul className="plain">
            {c.teaching.map((t) => (
              <li key={t.id}>
                <b>{t.subject}</b>: {t.teacher} <span className="muted">{t.email}</span>{" "}
                <ActButton action={unassign.bind(null, t.id)} label="Remove" confirm={`Take ${t.subject} in ${c.title} away from ${t.teacher}?`} />
              </li>
            ))}
          </ul>
        ) : (
          <p className="muted">No teacher yet.</p>
        )}
        <p><Link href="/teachers">Invite a teacher or give one this class →</Link></p>
      </section>

      <section className="card">
        <h2>Students {c.students.length > 0 && <span className="muted">({c.students.length})</span>}</h2>
        <RegisterImport classId={c.id} hasStudents={c.students.length > 0} />
        <RegisterPhoto classId={c.id} existing={c.students.map((s) => ({ roll: s.roll, name: s.name }))} />
        <details>
          <summary>Add one student</summary>
          <ActionForm action={addStudent.bind(null, c.id)} submit="Add" className="form inline">
            <label>Roll number<input name="roll" required placeholder="PUR080BEL016" /></label>
            <label>Name<input name="name" required placeholder="Sita Sharma" /></label>
          </ActionForm>
        </details>
        {c.students.length > 0 && (
          <div className="scroll">
            <table>
              <thead>
                <tr><th className="num" title="What the app reads off the sheet">No.</th><th>Roll</th><th>Name</th><th /></tr>
              </thead>
              <tbody>
                {c.students.map((s) => (
                  <tr key={s.id}>
                    <td className="num">{s.rollNo}</td>
                    <td>{s.roll}</td>
                    <td>{s.name}</td>
                    <td><ActButton action={removeStudent.bind(null, s.id)} label="Remove" confirm={`Remove ${s.name} (${s.roll}) from ${c.title}?`} /></td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </section>
    </>
  );
}
