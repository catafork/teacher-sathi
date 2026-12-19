import "server-only";
import { Resend } from "resend";
import { inviteEmail, loginCodeEmail, type Email } from "./emails.ts";

const wait = (ms: number) => new Promise((r) => setTimeout(r, ms));

/** Network trouble, too many requests and Resend's own errors are worth another try. */
const worthRetrying = (status: number | null) => status === null || status === 429 || status >= 500;

/**
 * Sends through Resend when RESEND_API_KEY is set. Without it (on a laptop),
 * prints the email in the terminal that runs `npm run dev`, codes included.
 * Returns Resend's email id, or null when printed.
 */
async function send(to: string, { subject, text, html }: Email): Promise<string | null> {
  const key = process.env.RESEND_API_KEY;
  if (!key) {
    console.log(`\n──── email to ${to} ────\n${subject}\n\n${text}\n────────────\n`);
    return null;
  }
  const from = process.env.EMAIL_FROM;
  if (!from) throw new Error("EMAIL_FROM is not set, for example: Teacher Sathi <noreply@yourschool.edu.np>");
  const resend = new Resend(key);
  // The same key on every try: if a try reached Resend but its answer was lost,
  // the next one does not send a second copy.
  const idempotencyKey = crypto.randomUUID();
  for (let attempt = 1; ; attempt++) {
    let status: number | null = null;
    let message: string;
    try {
      const { data, error } = await resend.emails.send({ from, to, subject, text, html }, { idempotencyKey });
      if (data) {
        // Not the subject: a login email's subject holds the code.
        console.log(`Email sent: ${data.id}`);
        return data.id;
      }
      status = error?.statusCode ?? null;
      message = error?.message ?? "no answer from Resend";
    } catch (e) {
      message = e instanceof Error ? e.message : String(e);
    }
    if (attempt >= 3 || !worthRetrying(status)) {
      throw new Error(`The email to ${to} was not sent: ${message}`);
    }
    await wait(status === 429 ? 1500 * attempt : 500 * attempt);
  }
}

export const sendLoginCode = (to: string, code: string) => send(to, loginCodeEmail(code));

export const sendInvite = (to: string, name: string, classes: string[]) =>
  send(to, inviteEmail({ name, email: to, classes, appUrl: process.env.APP_DOWNLOAD_URL }));