import assert from "node:assert/strict";
import { test } from "node:test";
import { agree, decide, nameSimilarity, prompt, rollDigits, type ClassStudent, type Raw } from "./reading.ts";

const students: ClassStudent[] = [
  { id: 101, roll: "PUR080BEL015", rollNo: 15, name: "Dipak Kumar Pasman" },
  { id: 102, roll: "PUR080BEL016", rollNo: 16, name: "Dipesh Kumar Paswan" },
  { id: 103, roll: "PUR080BEL027", rollNo: 27, name: "Dipak Thapa" },
  { id: 104, roll: "PUR080BEL018", rollNo: 18, name: "Sita Sharma" },
];
const raw = (over: Partial<Raw>): Raw => ({
  name_written: "Dipak Kumar Pasman", roll_written: "PUR080BEL015", student_roll: 15, student_sure: "sure",
  obtained: 15, full: 20, marks_sure: "sure", note: "", ...over,
});

test("roll digits come off the end", () => {
  assert.equal(rollDigits("PUR080BEL015"), 15);
  assert.equal(rollDigits("015."), 15);
  assert.equal(rollDigits("16"), 16);
  assert.equal(rollDigits(""), null);
  assert.equal(rollDigits("PURBEL"), null);
});

test("a clear sheet is saved as read", () => {
  const v = decide(raw({}), students, 20);
  assert.deepEqual([v.studentId, v.obtained, v.flags], [101, 15, []]);
});

test("roll and chosen student disagree: the teacher checks", () => {
  assert.ok(decide(raw({ roll_written: "PUR080BEL016" }), students, 20).flags.includes("roll_name_conflict"));
});

test("a crossed-out roll leaves the name, which must be a clear match", () => {
  assert.deepEqual(decide(raw({ roll_written: "" }), students, 20).flags, []);
  // half the letters: Dipak Kumar Pasman or Dipesh Kumar Paswan?
  assert.ok(decide(raw({ roll_written: "", name_written: "Dip Kumar Pas" }), students, 20).flags.includes("unsure_student"));
});

test("marks above full marks, unclear or in odd steps are flagged and not saved", () => {
  const over = decide(raw({ obtained: 25 }), students, 20);
  assert.ok(over.flags.includes("obtained>full"));
  assert.equal(over.obtained, null);
  assert.ok(decide(raw({ marks_sure: "unsure" }), students, 20).flags.includes("low_confidence"));
  assert.ok(decide(raw({ obtained: 14.3 }), students, 20).flags.includes("low_confidence"));
  assert.ok(decide(raw({ obtained: null, marks_sure: "unreadable" }), students, 20).flags.includes("unreadable"));
});

test("a student not in the list is unknown", () => {
  const v = decide(raw({ student_roll: 40 }), students, 20);
  assert.equal(v.studentId, null);
  assert.ok(v.flags.includes("unknown_student"));
});

test("different full marks on paper are flagged", () => {
  assert.ok(decide(raw({ full: 25 }), students, 20).flags.includes("full_marks_mismatch"));
});

test("two readings that differ go to the teacher", () => {
  const a = decide(raw({}), students, 20);
  const b = decide(raw({ obtained: 16 }), students, 20);
  assert.ok(agree(a, b).flags.includes("low_confidence"));
  assert.deepEqual(agree(a, a).flags, []);
});

test("names: close OCR-style misspellings still fit", () => {
  assert.ok(nameSimilarity("Dipak Kumar Pasman", "Dipak Kumar Pasman") === 1);
  assert.ok(nameSimilarity("dipak kumar pasmon", "Dipak Kumar Pasman") > 0.9);
});

test("the prompt names the images and the roll pattern", () => {
  const p = prompt(students, 20, { page: Buffer.from("x"), marks: Buffer.from("x") });
  assert.match(p, /the whole cover, the marks area\./);
  assert.match(p, /PUR080BEL015/);
  assert.match(p, /full marks: 20/);
});