import "server-only";
import { headers } from "next/headers";
import { redirect } from "next/navigation";
import { auth } from "./auth";

/** The logged-in user, checked against the database, or null. */
export async function currentUser() {
  const s = await auth.api.getSession({ headers: await headers() });
  return s ? { id: s.user.id, name: s.user.name, email: s.user.email, role: s.user.role ?? "teacher" } : null;
}

/** Every admin page and every admin action calls this first. */
export async function requireAdmin() {
  const u = await currentUser();
  if (!u) redirect("/login");
  if (u.role !== "admin") redirect("/teacher");
  return u;
}