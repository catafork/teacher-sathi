import { applyPush, fail, json, snapshot, teacherOf } from "@/lib/app-api";
import { parsePush } from "@/lib/sync";

/** The teacher's classes, students, sheet setups, exams and marks. */
export async function GET(request: Request) {
  const t = await teacherOf(request);
  if (t instanceof Response) return t;
  return json(await snapshot(t));
}

/** The phone sends what changed since it last synced (exams, deleted exams, marks) and gets everything back. */
export async function POST(request: Request) {
  const t = await teacherOf(request);
  if (t instanceof Response) return t;
  const parsed = parsePush(await request.json().catch(() => undefined));
  if ("error" in parsed) return fail(400, parsed.error);
  const rejected = [...parsed.rejected, ...(await applyPush(t, parsed.push))];
  return json({ ...(await snapshot(t)), rejected });
}