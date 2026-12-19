/** The emails Teacher Sathi sends. Pure functions, so they can be tested. */

export type Email = { subject: string; text: string; html: string };

const escape = (s: string) =>
  s.replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[c]!);

const page = (body: string) =>
  `<div style="font:16px/1.5 system-ui,sans-serif;color:#191919;max-width:520px">${body}</div>`;

export function loginCodeEmail(code: string): Email {
  return {
    subject: `${code} is your Teacher Sathi login code`,
    text: `Your Teacher Sathi login code is ${code}\n\nType it in where you asked for it. It works for 10 minutes.\nIf you did not ask for a code, ignore this email.`,
    html: page(
      `<p>Your Teacher Sathi login code is</p>` +
        `<p style="font-size:32px;font-weight:700;letter-spacing:6px;margin:12px 0">${escape(code)}</p>` +
        `<p>Type it in where you asked for it. It works for 10 minutes.</p>` +
        `<p style="color:#666">If you did not ask for a code, ignore this email.</p>`,
    ),
  };
}

export function inviteEmail(o: { name: string; email: string; classes: string[]; appUrl?: string }): Email {
  const hello = o.name ? `Hello ${o.name},` : "Hello,";
  const what = o.classes.length
    ? `You have been added as a teacher for: ${o.classes.join("; ")}.`
    : "You have been added as a teacher.";
  const steps = [
    o.appUrl ? `Install the Teacher Sathi app on your Android phone: ${o.appUrl}` : "Install the Teacher Sathi app on your Android phone.",
    `Open it and log in with this email address: ${o.email}`,
    "We email you a 6-digit code. Type it in, and your classes appear.",
  ];
  return {
    subject: "You are invited to Teacher Sathi",
    text: [hello, "", what, "", ...steps.map((s, i) => `${i + 1}. ${s}`), "", "Teacher Sathi reads marks off checked answer sheets and saves them for you."].join("\n"),
    html: page(
      `<p>${escape(hello)}</p><p>${escape(what)}</p><ol>` +
        steps
          .map((s) => {
            const safe = escape(s);
            return `<li>${o.appUrl ? safe.replace(escape(o.appUrl), `<a href="${escape(o.appUrl)}">${escape(o.appUrl)}</a>`) : safe}</li>`;
          })
          .join("") +
        `</ol><p style="color:#666">Teacher Sathi reads marks off checked answer sheets and saves them for you.</p>`,
    ),
  };
}