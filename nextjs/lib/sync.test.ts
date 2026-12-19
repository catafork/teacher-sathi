import assert from "node:assert/strict";
import { test } from "node:test";
import { newer, parsePush, validMarks } from "./sync.ts";

const now = new Date("2026-12-18T10:00:00Z");
const t = (iso: string) => new Date(iso).getTime();
const ok = (body: unknown) => {
  const r = parsePush(body, now);
  if ("error" in r) throw new Error(r.error);
  return r;
};

test("nothing to send is fine", () => {
  assert.deepEqual(ok(undefined), { push: { exams: [], deletedExams: [], marks: [] }, rejected: [] });
  assert.deepEqual(ok({}).push.marks, []);
});

test("refuses a body that is not sync data", () => {
  assert.ok("error" in parsePush([], now));
  assert.ok("error" in parsePush({ marks: "x" }, now));
  assert.ok("error" in parsePush({ marks: new Array(5001).fill({}) }, now));
});

test("reads an exam and rejects a broken one by id", () => {
  const r = ok({
    exams: [
      { id: "e1", classId: 3, subject: " Maths ", title: "First Terminal", fullMarks: 20, updatedAt: t("2026-12-18T09:00:00Z") },
      { id: "e2", classId: 3, subject: "Maths", title: "", fullMarks: 20, updatedAt: t("2026-12-18T09:00:00Z") },
      { id: "e3", classId: 3, subject: "Maths", title: "Unit", fullMarks: 20.3, updatedAt: t("2026-12-18T09:00:00Z") },
    ],
  });
  assert.equal(r.push.exams.length, 1);
  assert.equal(r.push.exams[0].subject, "Maths");
  assert.deepEqual(r.rejected.map((x) => x.id), ["e2", "e3"]);
});

test("marks: ok, half marks, absent, deleted; bad ones are rejected with a reason", () => {
  const at = t("2026-12-18T09:30:00Z");
  const r = ok({
    marks: [
      { examId: "e1", studentId: 1, marks: 15, status: "ok", updatedAt: at },
      { examId: "e1", studentId: 2, marks: 14.5, status: "edited", updatedAt: at },
      { examId: "e1", studentId: 3, marks: null, status: "absent", updatedAt: at },
      { examId: "e1", studentId: 4, deleted: true, updatedAt: at },
      { examId: "e1", studentId: 5, marks: 12, status: "great", updatedAt: at },
      { examId: "e1", studentId: 6, marks: 12, status: "absent", updatedAt: at },
      { examId: "e1", studentId: 7, status: "ok", updatedAt: at },
      { examId: "e1", studentId: 8, marks: 12, status: "ok" },
      { examId: "e1", studentId: 9, marks: null, status: "flagged", updatedAt: at },
    ],
  });
  assert.deepEqual(r.push.marks.map((m) => m.studentId), [1, 2, 3, 4, 9]);
  assert.equal(r.push.marks[3].deleted, true);
  assert.deepEqual(r.rejected.map((x) => x.id), ["e1/5", "e1/6", "e1/7", "e1/8"]);
});

test("the newest of two changes to the same mark is kept", () => {
  const r = ok({
    marks: [
      { examId: "e1", studentId: 1, marks: 15, status: "flagged", updatedAt: t("2026-12-18T09:00:00Z") },
      { examId: "e1", studentId: 1, marks: 16, status: "edited", updatedAt: t("2026-12-18T09:05:00Z") },
      { examId: "e1", studentId: 1, marks: 17, status: "ok", updatedAt: t("2026-12-18T08:00:00Z") },
    ],
  });
  assert.equal(r.push.marks.length, 1);
  assert.equal(r.push.marks[0].marks, 16);
});

test("a phone clock in the future counts as now", () => {
  const r = ok({ marks: [{ examId: "e1", studentId: 1, marks: 1, status: "ok", updatedAt: t("2027-01-01T00:00:00Z") }] });
  assert.equal(r.push.marks[0].updatedAt.getTime(), now.getTime());
});

test("valid marks and newer", () => {
  assert.ok(validMarks(14.5, 20) && validMarks(0, 20) && validMarks(20, 20));
  assert.ok(!validMarks(20.5, 20) && !validMarks(-1, 20) && !validMarks(14.3, 20));
  assert.ok(newer(new Date(2), new Date(1)) && newer(new Date(1), new Date(1)) && newer(new Date(1), null));
  assert.ok(!newer(new Date(1), new Date(2)));
});