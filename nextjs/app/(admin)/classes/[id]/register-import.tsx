"use client";

import { useRef, useState, useTransition } from "react";
import readExcel from "read-excel-file/browser";
import { parseCsv } from "@/lib/register";
import { Outcome } from "../../../ui";
import { saveRegister, type ActionState } from "../../actions";

/** Reads the file in the browser; the server checks every row again before saving. */
export function RegisterImport({ classId, hasStudents }: { classId: number; hasStudents: boolean }) {
  const picker = useRef<HTMLInputElement>(null);
  const [state, setState] = useState<ActionState>({});
  const [pending, start] = useTransition();

  async function rowsOf(file: File): Promise<unknown[][]> {
    if (/\.csv$/i.test(file.name)) return parseCsv(await file.text());
    const sheets = await readExcel(file);
    return sheets[0]?.data ?? [];
  }

  function choose(file: File | undefined) {
    if (!file) return;
    if (hasStudents && !window.confirm("Replace this class's student list with the file? Students not in the file are removed, with their marks.")) return;
    start(async () => {
      try {
        setState(await saveRegister(classId, await rowsOf(file)));
      } catch {
        setState({ error: "That file could not be read. Save it as .xlsx or .csv and try again." });
      }
      if (picker.current) picker.current.value = "";
    });
  }

  return (
    <div className="import">
      <p className="muted">
        An Excel (.xlsx) or CSV file with a <b>Roll</b> column and a <b>Name</b> column. Roll numbers such as PUR080BEL016 are fine:
        the app reads the number at the end (16), so within a class those numbers must all differ.
      </p>
      <input ref={picker} type="file" accept=".xlsx,.csv" hidden onChange={(e) => choose(e.target.files?.[0])} />
      <button className={hasStudents ? "" : "primary"} disabled={pending} onClick={() => picker.current?.click()}>
        {pending ? "Reading…" : hasStudents ? "Replace from a file" : "Import students from a file"}
      </button>
      <Outcome state={state} />
    </div>
  );
}
