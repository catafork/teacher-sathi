// TODO(ui-phase): sample data so the UI renders before the database is connected.
// Every function below keeps the real query's signature and return shape; replace the
// bodies with the drizzle queries from the original repo when the DB is wired up.

import { toExamFiles, type ExamRow, type MarkRow, type StudentRow } from "./marks";

export const classTitle = (c: { name: string; section: string }) => [c.name, c.section].filter(Boolean).join(" ");

const classes = [
  { id: 1, name: "BEL", section: "III" },
  { id: 2, name: "Class 8", section: "A" },
];

const students: StudentRow[] = [
  { id: 1, classId: 1, roll: "01", rollNo: 1, name: "Aarav Sharma" },
  { id: 2, classId: 1, roll: "02", rollNo: 2, name: "Sunita Gurung" },
  { id: 3, classId: 1, roll: "11", rollNo: 11, name: "Bikash Tamang" },
  { id: 4, classId: 2, roll: "01", rollNo: 1, name: "Pasang Limbu" },
];

type Person = { id: string; name: string; email: string; role: "admin" | "teacher"; invitedAt: Date | null; lastLoginAt: Date | null };

const people: Person[] = [
  { id: "demo-admin", name: "Demo Admin", email: "admin@school.example", role: "admin", invitedAt: null, lastLoginAt: null },
  { id: "t-sita", name: "Sita Devi", email: "sita@example.com", role: "teacher", invitedAt: new Date("2026-11-02T09:00:00Z"), lastLoginAt: new Date("2026-12-10T14:00:00Z") },
  { id: "t-rames", name: "Ramesh Karki", email: "ramesh@example.com", role: "teacher", invitedAt: new Date("2026-11-03T09:00:00Z"), lastLoginAt: null },
];

const assignments = [
  { id: 1, teacherId: "t-sita", classId: 1, subject: "Maths" },
  { id: 2, teacherId: "t-rames", classId: 1, subject: "Science" },
];

const examRows: ExamRow[] = [
  { id: "e1", classId: 1, className: "BEL III", subject: "Maths", title: "First Terminal", fullMarks: 50, teacher: "Sita Devi", updatedAt: new Date("2026-12-08T10:00:00Z").getTime() },
];

const markRows: MarkRow[] = [
  { examId: "e1", studentId: 1, marks: 42, status: "ok", updatedAt: new Date("2026-12-08T10:00:00Z").getTime() },
  { examId: "e1", studentId: 2, marks: 38, status: "ok", updatedAt: new Date("2026-12-08T10:00:00Z").getTime() },
  { examId: "e1", studentId: 3, marks: null, status: "absent", updatedAt: new Date("2026-12-08T10:00:00Z").getTime() },
];

export async function getOverview() {
  return {
    classes: classes.length,
    classesWithoutStudents: classes.filter((c) => !students.some((s) => s.classId === c.id)).length,
    students: students.length,
    teachers: people.filter((p) => p.role === "teacher").length,
    teachersLoggedIn: people.filter((p) => p.role === "teacher" && p.lastLoginAt).length,
    assignments: assignments.length,
  };
}

export async function listClasses() {
  return classes.map((c) => ({
    ...c,
    title: classTitle(c),
    students: students.filter((s) => s.classId === c.id).length,
    teaching: assignments
      .filter((a) => a.classId === c.id)
      .map((a) => ({ classId: c.id, subject: a.subject, teacher: people.find((p) => p.id === a.teacherId)?.name ?? "" })),
  }));
}

export async function getClass(id: number) {
  const c = classes.find((x) => x.id === id);
  if (!c) return null;
  return {
    ...c,
    title: classTitle(c),
    students: students.filter((s) => s.classId === id).sort((a, b) => a.rollNo - b.rollNo),
    teaching: assignments
      .filter((a) => a.classId === id)
      .map((a) => ({
        id: a.id,
        subject: a.subject,
        teacher: people.find((p) => p.id === a.teacherId)?.name ?? "",
        email: people.find((p) => p.id === a.teacherId)?.email ?? "",
      })),
  };
}

export async function listTeachers() {
  const teachers = people.filter((p) => p.role === "teacher" || assignments.some((a) => a.teacherId === p.id));
  return teachers.map((p) => ({
    id: p.id,
    name: p.role === "teacher" ? p.name : `${p.name} (admin)`,
    email: p.email,
    invitedAt: p.invitedAt,
    lastLoginAt: p.lastLoginAt,
    teaching: assignments
      .filter((a) => a.teacherId === p.id)
      .map((a) => ({ id: a.id, label: `${classTitle(classes.find((c) => c.id === a.classId) ?? { name: "", section: "" })}: ${a.subject}` })),
  }));
}

/** For the "which class" menus. */
export async function classOptions() {
  return classes.map((c) => ({ id: c.id, title: classTitle(c) }));
}

/** Every exam teachers have sent, with every student of its class. */
export async function getResults() {
  return toExamFiles(examRows, students, markRows);
}