import { ADMIN_ONLY, appAccess, fail, json } from "@/lib/app-api";
import { auth } from "@/lib/auth";

const lastSent = new Map<string, number>();

/** Step 1 of the app's login: email the teacher a 6-digit code. */
export async function POST(request: Request) {
  const body = await request.json().catch(() => null);
  const email = typeof body?.email === "string" ? body.email.trim().toLowerCase() : "";
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) return fail(400, "Type your email address, for example sita@gmail.com.");
  const access = await appAccess(email);
  if (!access) return fail(404, "This email has not been invited. Ask your school's admin to invite you, then try again.");
  if (access === "admin-only") return fail(403, ADMIN_ONLY);
  const wait = 30_000 - (Date.now() - (lastSent.get(email) ?? 0));
  if (wait > 0) return fail(429, `A code was just sent. Check your email, or ask for a new one in ${Math.ceil(wait / 1000)} seconds.`);
  lastSent.set(email, Date.now());
  await auth.api.sendVerificationOTP({ body: { email, type: "sign-in" } });
  return json({ sent: true });
}