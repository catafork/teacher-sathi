"use server";

// TODO(ui-phase): mock server actions so forms work before the database is connected.
// Signatures and ActionState shape match the real file; replace bodies with the
// drizzle-backed implementations when the DB is wired up.

import { parseRegister } from "@/lib/register";

export type ActionState = { error?: string; ok?: string; problems?: string[] };

const field = (f: FormData, k: string) => String(f.get(k) ?? "").trim().replace(/\s+/g, " ");
const isEmail = (e: string) => /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(e);

// ---------------------------------------------------------------- classes

export async function createClass(_: ActionState, f: FormData): Promise<ActionState> {
  const name = field(f, "name");
  if (!name) return { error: "Type the class name, for example BEL or Class 8." };
  return { ok: `Class "${name}" created. (Not saved yet: database not connected.)` };
}

export async function deleteClass(classId: number): Promise<void> {
  void classId;
}

// ---------------------------------------------------------------- students

export async function saveRegister(classId: number, rows: unknown[][]): Promise<ActionState> {
  void classId;
  if (!Array.isArray(rows) || rows.length > 5000) return { error: "That file is too big for one class." };
  const { students: list, problems } = parseRegister(rows);
  if (problems.length) return { problems };
  return { ok: `Parsed ${list.length} students. (Not saved yet: database not connected.)` };
}

export async function addStudent(classId: number, _: ActionState, f: FormData): Promise<ActionState> {
  void classId;
  const { students: [s], problems } = parseRegister([["Roll", "Name"], [field(f, "roll"), field(f, "name")]]);
  if (problems.length) return { error: problems[0].replace(/^Row \d+: /, "") };
  return { ok: `Parsed ${s.name}. (Not saved yet: database not connected.)` };
}

export async function removeStudent(studentId: number): Promise<void> {
  void studentId;
}

// ---------------------------------------------------------------- teachers

export async function inviteTeacher(_: ActionState, f: FormData): Promise<ActionState> {
  const name = field(f, "name");
  const email = field(f, "email").toLowerCase();
  if (!name) return { error: "Type the teacher's name." };
  if (!isEmail(email)) return { error: "Type the teacher's email address, for example sita@gmail.com." };
  return { ok: `Invite prepared for ${email}. (Not sent yet: database not connected.)` };
}

export async function resendInvite(teacherId: string): Promise<ActionState> {
  void teacherId;
  return { ok: "Invite prepared again. (Not sent yet: database not connected.)" };
}

export async function removeTeacher(teacherId: string): Promise<void> {
  void teacherId;
}

export async function assignTeacher(_: ActionState, f: FormData): Promise<ActionState> {
  const teacherId = String(f.get("teacherId") ?? "");
  const classId = Number(f.get("classId"));
  const subject = field(f, "subject");
  if (!teacherId || !classId) return { error: "Choose a teacher and a class." };
  if (!subject) return { error: "Type the subject, for example Maths." };
  return { ok: `Added ${subject}. (Not saved yet: database not connected.)` };
}

export async function unassign(assignmentId: number): Promise<void> {
  void assignmentId;
}