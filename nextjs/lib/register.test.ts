import assert from "node:assert/strict";
import { test } from "node:test";
import { inviteEmail, loginCodeEmail } from "./emails.ts";
import { parseCsv, parseRegister, rollNumberOf } from "./register.ts";

test("the roll number is the digits at the end", () => {
  assert.equal(rollNumberOf("PUR080BEL016"), 16);
  assert.equal(rollNumberOf("16"), 16);
  assert.equal(rollNumberOf("  7 "), 7);
  assert.equal(rollNumberOf("PUR080BEL"), null);
  assert.equal(rollNumberOf("PUR080BEL000"), null);
});

test("finds the columns by their headings, below a title row", () => {
  const { students, problems } = parseRegister([
    ["BEL III/I student list"],
    ["S.N.", "Name of student", "Roll No"],
    [1, "Sita Sharma", "pur080bel016"],
    [2, " Ram  Thapa ", "PUR080BEL002"],
    [null, null, null],
  ]);
  assert.deepEqual(problems, []);
  assert.deepEqual(students, [
    { roll: "PUR080BEL002", rollNo: 2, name: "Ram Thapa" },
    { roll: "PUR080BEL016", rollNo: 16, name: "Sita Sharma" },
  ]);
});

test("without headings, takes roll then name", () => {
  const { students } = parseRegister([[12, "Sita Sharma"], [3, "Ram Thapa"]]);
  assert.deepEqual(students.map((s) => s.rollNo), [3, 12]);
});

test("lists every problem, including two rolls with the same last digits", () => {
  const { problems } = parseRegister([
    ["Roll", "Name"],
    ["PUR080BEL016", "Sita"],
    ["PUR079BEL016", "Gita"],
    ["", "Hari"],
    ["PUR080BEL020", ""],
    ["BEL", "Shyam"],
    ["PUR080BEL016", "Sita again"],
  ]);
  assert.equal(problems.length, 5);
  assert.match(problems[0], /both end in 16/);
  assert.match(problems[1], /Hari has no roll/);
  assert.match(problems[2], /has no name/);
  assert.match(problems[3], /does not end in a number/);
  assert.match(problems[4], /appears twice/);
});

test("an empty file says so", () => {
  assert.deepEqual(parseRegister([["Roll", "Name"]]).problems, ["There are no students in this file."]);
});

test("CSV with quotes, semicolons and Windows line ends", () => {
  assert.deepEqual(parseCsv('Roll,Name\r\n1,"Sharma, Sita"\r\n2,"Ram ""R"" Thapa"'), [
    ["Roll", "Name"], ["1", "Sharma, Sita"], ["2", 'Ram "R" Thapa'],
  ]);
  assert.deepEqual(parseCsv("\uFEFFRoll;Name\n1;Sita\n"), [["Roll", "Name"], ["1", "Sita"]]);
});

test("emails escape what people typed and carry the code", () => {
  const invite = inviteEmail({ name: "<Ram>", email: "ram@x.np", classes: ["BEL III/I: Maths"], appUrl: "https://x.np/app" });
  assert.match(invite.html, /&lt;Ram&gt;/);
  assert.match(invite.html, /<a href="https:\/\/x\.np\/app">/);
  assert.match(invite.text, /log in with this email address: ram@x\.np/);
  assert.match(loginCodeEmail("123456").subject, /^123456 /);
});