import "server-only";
import { and, asc, eq, inArray } from "drizzle-orm";
import { auth } from "./auth";
import { db } from "./db";
import { assignments, classes, exams, marks, sheetTemplates, students, user } from "./db/schema";
import { classTitle } from "./queries";
import { markKey, newer, validMarks, type Push, type Rejection } from "./sync";

/** The phone app's API: every answer is JSON, errors as { error } with a message fit to show. */
export const json = (body: unknown, status = 200) => Response.json(body, { status });
export const ADMIN_ONLY = "This is an admin account. To scan with the app too, give yourself a class on the Teachers page.";
export const fail = (status: number, error: string) => json({ error }, status);

export type Teacher = {
  id: string;
  name: string;
  email: string;
  /** "classId/subject" pairs the teacher may read and write. */
  teaches: Set<string>;
  classIds: number[];
};
const pair = (classId: number, subject: string) => `${classId}/${subject.toLowerCase()}`;

/** The teacher behind the request's bearer token, or a Response to send back. */
export async function teacherOf(request: Request): Promise<Teacher | Response> {
  const s = await auth.api.getSession({ headers: request.headers });
  if (!s) return fail(401, "Please log in again.");
  const rows = await db
    .select({ classId: assignments.classId, subject: assignments.subject })
    .from(assignments)
    .where(eq(assignments.teacherId, s.user.id));
  // An admin who also teaches (a small school's principal) may use the app.
  if ((s.user.role ?? "teacher") !== "teacher" && !rows.length) return fail(403, ADMIN_ONLY);
  return {
    id: s.user.id,
    name: s.user.name,
    email: s.user.email,
    teaches: new Set(rows.map((r) => pair(r.classId, r.subject))),
    classIds: [...new Set(rows.map((r) => r.classId))],
  };
}

/** Applies a phone's changes. Items the teacher may not change come back as rejections. */
export async function applyPush(t: Teacher, push: Push): Promise<Rejection[]> {
  const rejected: Rejection[] = [];
  const may = (classId: number, subject: string) => t.teaches.has(pair(classId, subject));

  await db.transaction(async (tx) => {
    // exams
    const known = push.exams.length
      ? await tx.select().from(exams).where(inArray(exams.id, push.exams.map((e) => e.id)))
      : [];
    for (const e of push.exams) {
      const old = known.find((k) => k.id === e.id);
      if (!may(e.classId, e.subject) || (old && (old.classId !== e.classId || old.subject.toLowerCase() !== e.subject.toLowerCase()))) {
        rejected.push({ kind: "exam", id: e.id, reason: "You do not teach this subject to this class." });
        continue;
      }
      if (old && !newer(e.updatedAt, old.updatedAt)) continue;
      const subject = old?.subject ?? e.subject;
      await tx
        .insert(exams)
        .values({ id: e.id, classId: e.classId, subject, title: e.title, fullMarks: e.fullMarks, createdBy: t.id, updatedAt: e.updatedAt })
        .onConflictDoUpdate({ target: exams.id, set: { title: e.title, fullMarks: e.fullMarks, updatedAt: e.updatedAt } });
    }

    // deleted exams
    if (push.deletedExams.length) {
      const gone = await tx.select().from(exams).where(inArray(exams.id, push.deletedExams));
      for (const e of gone) {
        if (may(e.classId, e.subject)) await tx.delete(exams).where(eq(exams.id, e.id));
        else rejected.push({ kind: "deletedExam", id: e.id, reason: "You do not teach this subject to this class." });
      }
    }

    // marks
    if (!push.marks.length) return;
    const examIds = [...new Set(push.marks.map((m) => m.examId))];
    const examRows = await tx.select().from(exams).where(inArray(exams.id, examIds));
    const studentIds = [...new Set(push.marks.map((m) => m.studentId))];
    const studentRows = await tx
      .select({ id: students.id, classId: students.classId })
      .from(students)
      .where(inArray(students.id, studentIds));
    const existing = await tx.select().from(marks).where(inArray(marks.examId, examIds));
    const have = new Map(existing.map((m) => [markKey(m), m]));
    for (const m of push.marks) {
      const id = markKey(m);
      const exam = examRows.find((e) => e.id === m.examId);
      const student = studentRows.find((s) => s.id === m.studentId);
      if (!exam) {
        rejected.push({ kind: "mark", id, reason: "That exam was deleted." });
        continue;
      }
      if (!may(exam.classId, exam.subject)) {
        rejected.push({ kind: "mark", id, reason: "You do not teach this subject to this class." });
        continue;
      }
      if (!student || student.classId !== exam.classId) {
        rejected.push({ kind: "mark", id, reason: "That student is no longer in this class." });
        continue;
      }
      if (!m.deleted && m.marks !== null && !validMarks(m.marks, exam.fullMarks)) {
        rejected.push({ kind: "mark", id, reason: `${m.marks} is not a mark out of ${exam.fullMarks}.` });
        continue;
      }
      const old = have.get(id);
      if (!newer(m.updatedAt, old?.updatedAt)) continue;
      if (m.deleted) {
        await tx.delete(marks).where(and(eq(marks.examId, m.examId), eq(marks.studentId, m.studentId)));
        continue;
      }
      const row = { marks: m.marks, status: m.status, updatedAt: m.updatedAt, updatedBy: t.id };
      await tx
        .insert(marks)
        .values({ examId: m.examId, studentId: m.studentId, ...row })
        .onConflictDoUpdate({ target: [marks.examId, marks.studentId], set: row });
    }
  });
  return rejected;
}

/** Everything the phone keeps for this teacher: their classes, students, sheet setups, exams and marks. */
export async function snapshot(t: Teacher) {
  const ids = t.classIds;
  if (!ids.length) {
    return { teacher: { name: t.name, email: t.email }, classes: [], exams: [], marks: [], serverTime: Date.now() };
  }
  const [cls, studentRows, subjectRows, templates, examRows] = await Promise.all([
    db.select().from(classes).where(inArray(classes.id, ids)).orderBy(asc(classes.name), asc(classes.section)),
    db
      .select({ id: students.id, classId: students.classId, roll: students.roll, rollNo: students.rollNo, name: students.name })
      .from(students)
      .where(inArray(students.classId, ids))
      .orderBy(asc(students.rollNo)),
    db
      .select({ classId: assignments.classId, subject: assignments.subject })
      .from(assignments)
      .where(and(eq(assignments.teacherId, t.id), inArray(assignments.classId, ids)))
      .orderBy(asc(assignments.subject)),
    db
      .select({
        classId: sheetTemplates.classId, marksBox: sheetTemplates.marksBox, rollBox: sheetTemplates.rollBox,
        nameBox: sheetTemplates.nameBox, updatedAt: sheetTemplates.updatedAt, by: user.name,
      })
      .from(sheetTemplates)
      .leftJoin(user, eq(user.id, sheetTemplates.updatedBy))
      .where(inArray(sheetTemplates.classId, ids)),
    db.select().from(exams).where(inArray(exams.classId, ids)).orderBy(asc(exams.createdAt)),
  ]);
  const mine = examRows.filter((e) => t.teaches.has(pair(e.classId, e.subject)));
  const markRows = mine.length
    ? await db
        .select({ examId: marks.examId, studentId: marks.studentId, marks: marks.marks, status: marks.status, updatedAt: marks.updatedAt })
        .from(marks)
        .where(inArray(marks.examId, mine.map((e) => e.id)))
    : [];
  return {
    teacher: { name: t.name, email: t.email },
    classes: cls.map((c) => {
      const tpl = templates.find((x) => x.classId === c.id);
      return {
        id: c.id,
        name: c.name,
        section: c.section,
        title: classTitle(c),
        subjects: subjectRows.filter((s) => s.classId === c.id).map((s) => s.subject),
        students: studentRows.filter((s) => s.classId === c.id).map((s) => ({ id: s.id, roll: s.roll, rollNo: s.rollNo, name: s.name })),
        template: tpl
          ? { marksBox: tpl.marksBox, rollBox: tpl.rollBox, nameBox: tpl.nameBox, updatedAt: tpl.updatedAt.getTime(), by: tpl.by ?? "" }
          : null,
      };
    }),
    exams: mine.map((e) => ({
      id: e.id, classId: e.classId, subject: e.subject, title: e.title, fullMarks: e.fullMarks, updatedAt: e.updatedAt.getTime(),
    })),
    marks: markRows.map((m) => ({ ...m, updatedAt: m.updatedAt.getTime() })),
    serverTime: Date.now(),
  };
}

/** "0.1,0.2,0.5,0.4": four 0-1 fractions, left < right, top < bottom. */
export function validBox(v: unknown): string | null {
  if (typeof v !== "string") return null;
  const n = v.split(",").map(Number);
  if (n.length !== 4 || n.some((x) => !Number.isFinite(x) || x < 0 || x > 1)) return null;
  return n[0] < n[2] && n[1] < n[3] ? n.join(",") : null;
}

export async function saveTemplate(t: Teacher, classId: number, photo: Buffer, boxes: { marksBox: string; rollBox: string; nameBox: string }) {
  const row = { photo, ...boxes, updatedAt: new Date(), updatedBy: t.id };
  await db.insert(sheetTemplates).values({ classId, ...row }).onConflictDoUpdate({ target: sheetTemplates.classId, set: row });
  return row.updatedAt;
}

export async function templatePhoto(classId: number) {
  const [r] = await db.select({ photo: sheetTemplates.photo }).from(sheetTemplates).where(eq(sheetTemplates.classId, classId));
  return r?.photo ?? null;
}

export const teachesClass = (t: Teacher, classId: number) => t.classIds.includes(classId);

/** For the login screen: may this email use the app? Teachers may; admins only if they teach a class too. */
export async function appAccess(email: string): Promise<"teacher" | "admin-only" | null> {
  const [u] = await db.select({ id: user.id, role: user.role }).from(user).where(eq(user.email, email));
  if (!u) return null;
  if ((u.role ?? "teacher") === "teacher") return "teacher";
  const [a] = await db.select({ id: assignments.id }).from(assignments).where(eq(assignments.teacherId, u.id)).limit(1);
  return a ? "teacher" : "admin-only";
}