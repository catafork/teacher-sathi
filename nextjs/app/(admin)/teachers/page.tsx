import Link from "next/link";
import { Suspense } from "react";
import { classOptions, listTeachers } from "@/lib/queries";
import { ActButton, ActionForm } from "../../ui";
import { assignTeacher, inviteTeacher, removeTeacher, resendInvite, unassign } from "../actions";

export default function TeachersPage() {
  return (
    <main>
      <header>
        <div>
          <h1>Teachers</h1>
          <p className="muted">
            Invite a teacher by email and give them their classes. They log in to the phone app with that email and see only those classes.
          </p>
        </div>
      </header>
      <Suspense fallback={<p className="muted">Loading…</p>}>
        <Content />
      </Suspense>
    </main>
  );
}

const date = (d: Date | null) =>
  d ? d.toLocaleDateString("en-GB", { day: "numeric", month: "short", year: "numeric" }) : "";

async function Content() {
  const [teachers, options] = await Promise.all([listTeachers(), classOptions()]);
  const classSelect = (required: boolean) => (
    <select name="classId" required={required} defaultValue="">
      <option value="">{required ? "Choose a class" : "Later"}</option>
      {options.map((o) => <option key={o.id} value={o.id}>{o.title}</option>)}
    </select>
  );
  return (
    <>
      <section className="card">
        <h2>Invite a teacher</h2>
        {options.length === 0 && (
          <p className="msg">You can invite now and give classes later, or first <Link href="/classes">create a class</Link>.</p>
        )}
        <ActionForm action={inviteTeacher} submit="Send invite" className="form inline">
          <label>Name<input name="name" required placeholder="Sita Sharma" /></label>
          <label>Email<input name="email" type="email" required placeholder="sita@gmail.com" /></label>
          <label>Class {classSelect(false)}</label>
          <label>Subject<input name="subject" placeholder="Maths" /></label>
        </ActionForm>
      </section>

      {teachers.length === 0 ? (
        <p className="muted">No teachers yet.</p>
      ) : (
        <section className="card">
          <table>
            <thead><tr><th>Teacher</th><th>Status</th><th>Classes and subjects</th><th /></tr></thead>
            <tbody>
              {teachers.map((t) => (
                <tr key={t.id}>
                  <td>{t.name}<br /><span className="muted small">{t.email}</span></td>
                  <td>
                    {t.lastLoginAt
                      ? <span className="ok">Logged in {date(t.lastLoginAt)}</span>
                      : <span className="warn">Invited {date(t.invitedAt)}, not logged in yet</span>}
                  </td>
                  <td className="wrap">
                    <ul className="plain">
                      {t.teaching.map((a) => (
                        <li key={a.id}>
                          {a.label}{" "}
                          <ActButton action={unassign.bind(null, a.id)} label="Remove" confirm={`Take ${a.label} away from ${t.name}?`} />
                        </li>
                      ))}
                    </ul>
                    {options.length > 0 && (
                      <details>
                        <summary>Give a class</summary>
                        <ActionForm action={assignTeacher} submit="Add" className="form inline">
                          <input type="hidden" name="teacherId" value={t.id} />
                          <label>Class {classSelect(true)}</label>
                          <label>Subject<input name="subject" required placeholder="Maths" /></label>
                        </ActionForm>
                      </details>
                    )}
                  </td>
                  <td className="actions">
                    <ActButton action={resendInvite.bind(null, t.id)} label="Send invite again" />
                    <ActButton action={removeTeacher.bind(null, t.id)} label="Remove teacher" confirm={`Remove ${t.name}? They can no longer log in.`} />
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </section>
      )}
    </>
  );
}
