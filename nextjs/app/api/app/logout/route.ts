import { json } from "@/lib/app-api";
import { auth } from "@/lib/auth";

export async function POST(request: Request) {
  await auth.api.signOut({ headers: request.headers }).catch(() => {});
  return json({ ok: true });
}