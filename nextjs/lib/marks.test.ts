import assert from "node:assert/strict";
import { test } from "node:test";
import { distribution, resultCsv, results, summarise, toExamFiles, type ExamRow, type MarkRow, type StudentRow } from "./marks.ts";

const exam = (id: string, more: Partial<ExamRow> = {}): ExamRow => ({
  id, classId: 1, className: "Class 8 A", subject: "Maths", title: "First Term",
  fullMarks: 50, teacher: "Sita Sharma", updatedAt: 1, ...more,
});
const people: StudentRow[] = [
  { id: 11, classId: 1, roll: "PUR080BEL002", rollNo: 2, name: "Ram" },
  { id: 10, classId: 1, roll: "PUR080BEL001", rollNo: 1, name: "Sita" },
  { id: 12, classId: 1, roll: "PUR080BEL003", rollNo: 3, name: "Hari" },
  { id: 13, classId: 1, roll: "PUR080BEL004", rollNo: 4, name: "Gita" },
  { id: 20, classId: 2, roll: "1", rollNo: 1, name: "Other class" },
];
const mark = (examId: string, studentId: number, marks: number | null, status = "ok", updatedAt = 1): MarkRow =>
  ({ examId, studentId, marks, status, updatedAt });

test("every student of the class is listed, with marks, absent or not yet marked", () => {
  const [f] = toExamFiles([exam("e")], people, [mark("e", 10, 33.5), mark("e", 11, null, "absent"), mark("e", 12, 7, "flagged", 9)]);
  assert.deepEqual(f.students.map((s) => [s.roll, s.label, s.marks, s.absent]), [
    [1, "PUR080BEL001", 33.5, false],
    [2, "PUR080BEL002", null, true],
    [3, "PUR080BEL003", 7, false],
    [4, "PUR080BEL004", null, false],
  ]);
  assert.equal(f.toCheck, 1);
  assert.equal(f.updatedAt, 9);
});

test("exam titles typed differently on two phones are one exam", () => {
  const files = toExamFiles(
    [exam("a", { title: "First  Term", updatedAt: 1 }), exam("b", { title: "first term ", subject: "Science", updatedAt: 2 })],
    people, [],
  );
  assert.deepEqual(files.map((f) => f.exam), ["First Term", "First Term"]);
});

test("averages count only marked papers", () => {
  const files = toExamFiles([exam("e")], people, [mark("e", 10, 50), mark("e", 11, 10), mark("e", 12, null, "absent")]);
  assert.deepEqual(summarise(files, 35), { papers: 2, average: 60, passRate: 50, absent: 1, missing: 1 });
  assert.equal(summarise([], 35).average, null);
});

test("full marks fall in the last bar", () => {
  const files = toExamFiles([exam("e")], people, [mark("e", 10, 50), mark("e", 11, 0), mark("e", 12, 5)]);
  assert.deepEqual(distribution(files), [1, 1, 0, 0, 0, 0, 0, 0, 0, 1]);
});

test("joins one student's subjects and lists those below the pass mark", () => {
  const files = toExamFiles([exam("m"), exam("s", { subject: "Science" })], people.slice(1, 2), [
    mark("m", 10, 10), mark("s", 10, 40),
  ]);
  const [r] = results(files, 35);
  assert.equal(r.label, "PUR080BEL001");
  assert.equal(r.average, 50);
  assert.deepEqual(r.below, ["Maths"]);
});

test("the result sheet downloads as CSV for Excel", () => {
  const files = toExamFiles([exam("e")], people.slice(0, 2), [mark("e", 10, 40), mark("e", 11, null, "absent")]);
  const csv = resultCsv(files, results(files, 35));
  assert.equal(csv, "\uFEFFRoll,Name,Maths (out of 50),Average %\r\nPUR080BEL001,Sita,40,80\r\nPUR080BEL002,Ram,AB,\r\n");
});