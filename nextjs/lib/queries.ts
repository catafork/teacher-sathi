import "server-only";
import { asc, count, eq } from "drizzle-orm";
import { db } from "./db";
import { assignments, classes, exams, marks, students, user } from "./db/schema";
import { toExamFiles } from "./marks";
import { requireAdmin } from "./dal";

export const classTitle = (c: { name: string; section: string }) => [c.name, c.section].filter(Boolean).join(" ");

export async function getOverview() {
  await requireAdmin();
  const [cls, studentsPerClass, teachers, assigned] = await Promise.all([
    db.select({ id: classes.id }).from(classes),
    db.select({ classId: students.classId, n: count() }).from(students).groupBy(students.classId),
    db.select({ lastLoginAt: user.lastLoginAt }).from(user).where(eq(user.role, "teacher")),
    db.select({ n: count() }).from(assignments),
  ]);
  return {
    classes: cls.length,
    classesWithoutStudents: cls.length - studentsPerClass.filter((s) => s.n > 0).length,
    students: studentsPerClass.reduce((a, s) => a + s.n, 0),
    teachers: teachers.length,
    teachersLoggedIn: teachers.filter((t) => t.lastLoginAt).length,
    assignments: assigned[0]?.n ?? 0,
  };
}

export async function listClasses() {
  await requireAdmin();
  const [rows, counts, teaching] = await Promise.all([
    db.select().from(classes).orderBy(asc(classes.name), asc(classes.section)),
    db.select({ classId: students.classId, n: count() }).from(students).groupBy(students.classId),
    db
      .select({ classId: assignments.classId, subject: assignments.subject, teacher: user.name })
      .from(assignments)
      .innerJoin(user, eq(user.id, assignments.teacherId))
      .orderBy(asc(assignments.subject)),
  ]);
  return rows.map((c) => ({
    ...c,
    title: classTitle(c),
    students: counts.find((n) => n.classId === c.id)?.n ?? 0,
    teaching: teaching.filter((t) => t.classId === c.id),
  }));
}

export async function getClass(id: number) {
  await requireAdmin();
  const [c] = await db.select().from(classes).where(eq(classes.id, id));
  if (!c) return null;
  const [list, teaching] = await Promise.all([
    db.select().from(students).where(eq(students.classId, id)).orderBy(asc(students.rollNo)),
    db
      .select({ id: assignments.id, subject: assignments.subject, teacher: user.name, email: user.email })
      .from(assignments)
      .innerJoin(user, eq(user.id, assignments.teacherId))
      .where(eq(assignments.classId, id))
      .orderBy(asc(assignments.subject)),
  ]);
  return { ...c, title: classTitle(c), students: list, teaching };
}

export async function listTeachers() {
  await requireAdmin();
  const [people, teaching] = await Promise.all([
    db.select().from(user).orderBy(asc(user.name)),
    db
      .select({ id: assignments.id, teacherId: assignments.teacherId, subject: assignments.subject, name: classes.name, section: classes.section })
      .from(assignments)
      .innerJoin(classes, eq(classes.id, assignments.classId))
      .orderBy(asc(classes.name), asc(assignments.subject)),
  ]);
  // Teachers, and admins who teach a class too.
  const teachers = people.filter((p) => (p.role ?? "teacher") === "teacher" || teaching.some((t) => t.teacherId === p.id));
  return teachers.map((p) => ({
    id: p.id,
    name: (p.role ?? "teacher") === "teacher" ? p.name : `${p.name} (admin)`,
    email: p.email,
    invitedAt: p.invitedAt,
    lastLoginAt: p.lastLoginAt,
    teaching: teaching
      .filter((t) => t.teacherId === p.id)
      .map((t) => ({ id: t.id, label: `${classTitle(t)}: ${t.subject}` })),
  }));
}

/** For the "which class" menus. */
export async function classOptions() {
  await requireAdmin();
  const rows = await db.select().from(classes).orderBy(asc(classes.name), asc(classes.section));
  return rows.map((c) => ({ id: c.id, title: classTitle(c) }));
}

/** Every exam teachers have sent, with every student of its class. */
export async function getResults() {
  await requireAdmin();
  const [examRows, people, markRows] = await Promise.all([
    db
      .select({
        id: exams.id, classId: exams.classId, subject: exams.subject, title: exams.title,
        fullMarks: exams.fullMarks, updatedAt: exams.updatedAt,
        name: classes.name, section: classes.section, teacher: user.name,
      })
      .from(exams)
      .innerJoin(classes, eq(classes.id, exams.classId))
      .leftJoin(user, eq(user.id, exams.createdBy)),
    db.select({ id: students.id, classId: students.classId, roll: students.roll, rollNo: students.rollNo, name: students.name }).from(students),
    db.select({ examId: marks.examId, studentId: marks.studentId, marks: marks.marks, status: marks.status, updatedAt: marks.updatedAt }).from(marks),
  ]);
  return toExamFiles(
    examRows.map((e) => ({
      id: e.id, classId: e.classId, className: classTitle(e), subject: e.subject, title: e.title,
      fullMarks: e.fullMarks, teacher: e.teacher ?? "", updatedAt: e.updatedAt.getTime(),
    })),
    people,
    markRows.map((m) => ({ ...m, updatedAt: m.updatedAt.getTime() })),
  );
}