import Link from "next/link";
import { Suspense } from "react";
import { listClasses } from "@/lib/queries";
import { ActionForm } from "../../ui";
import { createClass } from "../actions";

export default function ClassesPage() {
  return (
    <main>
      <header>
        <div>
          <h1>Classes</h1>
          <p className="muted">One class per group of students that sits the same exams, for example BEL III/I.</p>
        </div>
      </header>
      <section className="card">
        <h2>New class</h2>
        <ActionForm action={createClass} submit="Create class" className="form inline">
          <label>Class<input name="name" required placeholder="BEL" /></label>
          <label>Year / part or section <span className="muted">(optional)</span><input name="section" placeholder="III/I" /></label>
        </ActionForm>
      </section>
      <Suspense fallback={<p className="muted">Loading…</p>}>
        <List />
      </Suspense>
    </main>
  );
}

async function List() {
  const list = await listClasses();
  if (!list.length) return <p className="muted">No classes yet. Create the first one above.</p>;
  return (
    <section className="card">
      <table>
        <thead><tr><th>Class</th><th className="num">Students</th><th>Subjects and teachers</th></tr></thead>
        <tbody>
          {list.map((c) => (
            <tr key={c.id}>
              <td><Link href={`/classes/${c.id}`}>{c.title}</Link></td>
              <td className="num">{c.students || <span className="warn">None yet</span>}</td>
              <td className="wrap">
                {c.teaching.length
                  ? c.teaching.map((t) => `${t.subject} (${t.teacher})`).join(", ")
                  : <span className="warn">No teacher yet</span>}
              </td>
            </tr>
          ))}
        </tbody>
      </table>
    </section>
  );
}
