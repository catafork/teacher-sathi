import { ADMIN_ONLY, appAccess, fail, json } from "@/lib/app-api";
import { auth } from "@/lib/auth";

/** Step 2 of the app's login: the code from the email gives back a session token. */
export async function POST(request: Request) {
  const body = await request.json().catch(() => null);
  const email = typeof body?.email === "string" ? body.email.trim().toLowerCase() : "";
  const code = typeof body?.code === "string" ? body.code.trim() : "";
  if (!email || !/^\d{6}$/.test(code)) return fail(400, "Type the 6-digit code from the email.");
  try {
    const r = await auth.api.signInEmailOTP({ body: { email, otp: code }, headers: request.headers });
    if ((await appAccess(email)) !== "teacher") return fail(403, ADMIN_ONLY);
    return json({ token: r.token, teacher: { name: r.user.name, email: r.user.email } });
  } catch {
    return fail(401, "That code is wrong or has run out. Check the newest email, or ask for a new code.");
  }
}