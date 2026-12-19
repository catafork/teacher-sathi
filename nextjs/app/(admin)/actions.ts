"use server";

import { and, eq, inArray, notInArray, sql } from "drizzle-orm";
import { refresh } from "next/cache";
import { redirect } from "next/navigation";
import { db } from "@/lib/db";
import { assignments, classes, students, user } from "@/lib/db/schema";
import { requireAdmin } from "@/lib/dal";
import { sendInvite } from "@/lib/email";
import { classTitle } from "@/lib/queries";
import { parseRegister } from "@/lib/register";

export type ActionState = { error?: string; ok?: string; problems?: string[] };

const field = (f: FormData, k: string) => String(f.get(k) ?? "").trim().replace(/\s+/g, " ");
const isEmail = (e: string) => /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(e);
const isUniqueViolation = (e: unknown) => (e as { code?: string; cause?: { code?: string } })?.code === "23505" ||
  (e as { cause?: { code?: string } })?.cause?.code === "23505";

// ---------------------------------------------------------------- classes

export async function createClass(_: ActionState, f: FormData): Promise<ActionState> {
  await requireAdmin();
  const name = field(f, "name");
  const section = field(f, "section");
  if (!name) return { error: "Type the class name, for example BEL or Class 8." };
  const [c] = await db.insert(classes).values({ name, section }).returning({ id: classes.id });
  redirect(`/classes/${c.id}`);
}

export async function deleteClass(classId: number) {
  await requireAdmin();
  await db.delete(classes).where(eq(classes.id, classId));
  redirect("/classes");
}

// ---------------------------------------------------------------- students

/**
 * Makes the class's register match the file. A student whose roll is already
 * there keeps their record (so their marks stay); students not in the file
 * are removed.
 */
export async function saveRegister(classId: number, rows: unknown[][]): Promise<ActionState> {
  await requireAdmin();
  if (!Array.isArray(rows) || rows.length > 5000) return { error: "That file is too big for one class." };
  const { students: list, problems } = parseRegister(rows);
  if (problems.length) return { problems };
  await db.transaction(async (tx) => {
    const rolls = list.map((s) => s.roll);
    await tx.delete(students).where(and(eq(students.classId, classId), notInArray(students.roll, rolls)));
    // Park the numbers of the students who stay, so swapping two numbers does not clash midway.
    await tx
      .update(students)
      .set({ rollNo: sql`-${students.id}` })
      .where(and(eq(students.classId, classId), inArray(students.roll, rolls)));
    for (const s of list) {
      await tx
        .insert(students)
        .values({ classId, ...s })
        .onConflictDoUpdate({ target: [students.classId, students.roll], set: { rollNo: s.rollNo, name: s.name } });
    }
  });
  refresh();
  return { ok: `Saved ${list.length} students.` };
}

export async function addStudent(classId: number, _: ActionState, f: FormData): Promise<ActionState> {
  await requireAdmin();
  const { students: [s], problems } = parseRegister([["Roll", "Name"], [field(f, "roll"), field(f, "name")]]);
  if (problems.length) return { error: problems[0].replace(/^Row \d+: /, "") };
  try {
    await db.insert(students).values({ classId, ...s });
  } catch (e) {
    if (isUniqueViolation(e)) return { error: `A student with roll ${s.roll}, or one ending in ${s.rollNo}, is already in this class.` };
    throw e;
  }
  refresh();
  return { ok: `Added ${s.name}.` };
}

export async function removeStudent(studentId: number) {
  await requireAdmin();
  await db.delete(students).where(eq(students.id, studentId));
  refresh();
}

// ---------------------------------------------------------------- teachers

async function teachingList(teacherId: string) {
  const rows = await db
    .select({ subject: assignments.subject, name: classes.name, section: classes.section })
    .from(assignments)
    .innerJoin(classes, eq(classes.id, assignments.classId))
    .where(eq(assignments.teacherId, teacherId));
  return rows.map((r) => `${classTitle(r)}: ${r.subject}`);
}

async function assignOrError(teacherId: string, classId: number, subject: string): Promise<string | null> {
  try {
    await db.insert(assignments).values({ teacherId, classId, subject });
    return null;
  } catch (e) {
    if (isUniqueViolation(e)) return "This teacher already teaches that subject to that class.";
    throw e;
  }
}

/** Adds the teacher if new, gives them the class and subject if chosen, and emails the invite. */
export async function inviteTeacher(_: ActionState, f: FormData): Promise<ActionState> {
  await requireAdmin();
  const name = field(f, "name");
  const email = field(f, "email").toLowerCase();
  const classId = Number(f.get("classId")) || null;
  const subject = field(f, "subject");
  if (!name) return { error: "Type the teacher's name." };
  if (!isEmail(email)) return { error: "Type the teacher's email address, for example sita@gmail.com." };
  if (classId && !subject) return { error: "Type the subject they teach to this class, or leave the class empty." };

  const [existing] = await db.select().from(user).where(eq(user.email, email));
  if (existing?.role === "admin") {
    // An admin who teaches too: give them the class; they already know how to log in.
    if (!classId) return { error: "That email belongs to an admin. Choose a class and subject to let them scan with the app too." };
    const problem = await assignOrError(existing.id, classId, subject);
    if (problem) return { error: problem };
    refresh();
    return { ok: `${existing.name} (admin) now teaches this class too and can log in to the app with ${email}.` };
  }
  const id = existing?.id ?? crypto.randomUUID();
  if (!existing) await db.insert(user).values({ id, name, email, role: "teacher" });
  if (classId) {
    const problem = await assignOrError(id, classId, subject);
    if (problem && !existing) return { error: problem };
  }
  try {
    await sendInvite(email, name, await teachingList(id));
  } catch (e) {
    refresh();
    return { error: `${name} was added, but ${(e as Error).message}. Try "Send invite again".` };
  }
  await db.update(user).set({ invitedAt: new Date() }).where(eq(user.id, id));
  refresh();
  return { ok: existing ? `${name} was already here. Invite sent again to ${email}.` : `Invite sent to ${email}.` };
}

export async function resendInvite(teacherId: string): Promise<ActionState> {
  await requireAdmin();
  const [t] = await db.select().from(user).where(and(eq(user.id, teacherId), eq(user.role, "teacher")));
  if (!t) return { error: "That teacher is no longer here." };
  try {
    await sendInvite(t.email, t.name, await teachingList(t.id));
  } catch (e) {
    return { error: (e as Error).message };
  }
  await db.update(user).set({ invitedAt: new Date() }).where(eq(user.id, t.id));
  refresh();
  return { ok: `Invite sent again to ${t.email}.` };
}

export async function removeTeacher(teacherId: string) {
  await requireAdmin();
  await db.delete(user).where(and(eq(user.id, teacherId), eq(user.role, "teacher")));
  refresh();
}

export async function assignTeacher(_: ActionState, f: FormData): Promise<ActionState> {
  await requireAdmin();
  const teacherId = String(f.get("teacherId") ?? "");
  const classId = Number(f.get("classId"));
  const subject = field(f, "subject");
  if (!teacherId || !classId) return { error: "Choose a teacher and a class." };
  if (!subject) return { error: "Type the subject, for example Maths." };
  const problem = await assignOrError(teacherId, classId, subject);
  if (problem) return { error: problem };
  refresh();
  return { ok: `Added ${subject}.` };
}

export async function unassign(assignmentId: number) {
  await requireAdmin();
  await db.delete(assignments).where(eq(assignments.id, assignmentId));
  refresh();
}