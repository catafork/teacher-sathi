import { test } from "node:test";
import assert from "node:assert/strict";
import { joinReadings, keepExisting, type RegisterRaw } from "./register-reading.ts";

const page = (students: RegisterRaw["students"], note = ""): RegisterRaw => ({ students, note });

test("rolls are tidied and empty rows dropped", () => {
  const { rows } = joinReadings([
    page([
      { roll: " pur080bel 016 ", name: "  Dipak  Kumar Pasman ", sure: true },
      { roll: "", name: " ", sure: true },
    ]),
  ]);
  assert.deepEqual(rows, [{ roll: "PUR080BEL016", name: "Dipak Kumar Pasman", sure: true }]);
});

test("a row seen on two overlapping photos is kept once, unsure if either was", () => {
  const { rows } = joinReadings([
    page([{ roll: "16", name: "Dipak Kumar Pasman", sure: true }]),
    page([{ roll: "16", name: "dipak kumar pasman", sure: false }, { roll: "17", name: "Gita Rai", sure: true }]),
  ]);
  assert.equal(rows.length, 2);
  assert.equal(rows[0].sure, false);
  assert.equal(rows[1].roll, "17");
});

test("one roll read with two names is kept twice, both unsure", () => {
  const { rows } = joinReadings([
    page([{ roll: "16", name: "Dipak Kumar Pasman", sure: true }]),
    page([{ roll: "16", name: "Dipesh Kumar Paswan", sure: true }]),
  ]);
  assert.deepEqual(rows.map((r) => [r.name, r.sure]), [["Dipak Kumar Pasman", false], ["Dipesh Kumar Paswan", false]]);
});

test("notes from every photo are collected", () => {
  const { notes } = joinReadings([page([], "Only serial numbers on this page."), page([], " "), page([], "Row 4 struck through: Ram Thapa."), page([], "Row 4 struck through: Ram Thapa.")]);
  assert.deepEqual(notes, ["Only serial numbers on this page.", "Row 4 struck through: Ram Thapa."]);
});

test("students already in the class but not in the photo can be kept", () => {
  const rows = keepExisting([{ roll: "16", name: "Dipak", sure: false }], [
    { roll: "16", name: "Dipak Old" },
    { roll: "20", name: "Sita Sharma" },
  ]);
  assert.deepEqual(rows, [{ roll: "16", name: "Dipak", sure: false }, { roll: "20", name: "Sita Sharma", sure: true }]);
});