"use client";

import { useRef, useState, useTransition } from "react";
import { joinReadings, keepExisting, type ReadRow, type RegisterRaw } from "@/lib/register-reading";
import { Outcome } from "../../../ui";
import { saveRegister, type ActionState } from "../../actions";

/** Claude sees at most this many pixels on the long side, so larger photos only cost upload time. */
const LONG_SIDE = 2576;

/** Shrinks a phone photo to a JPEG the server takes, turned the right way up. */
async function shrink(file: File): Promise<Blob> {
  const bitmap = await createImageBitmap(file, { imageOrientation: "from-image" });
  const scale = Math.min(1, LONG_SIDE / Math.max(bitmap.width, bitmap.height));
  const canvas = document.createElement("canvas");
  canvas.width = Math.round(bitmap.width * scale);
  canvas.height = Math.round(bitmap.height * scale);
  canvas.getContext("2d")!.drawImage(bitmap, 0, 0, canvas.width, canvas.height);
  bitmap.close();
  for (const quality of [0.85, 0.7, 0.55]) {
    const blob = await new Promise<Blob | null>((ok) => canvas.toBlob(ok, "image/jpeg", quality));
    if (blob && blob.size < 3_500_000) return blob;
  }
  throw new Error("That photo is too big.");
}

async function read(file: File): Promise<RegisterRaw> {
  const r = await fetch("/api/admin/register-photo", { method: "POST", headers: { "Content-Type": "image/jpeg" }, body: await shrink(file) });
  const body = await r.json().catch(() => ({}));
  if (!r.ok) throw new Error(body.error ?? "The photo could not be read. Try again.");
  return body as RegisterRaw;
}

/**
 * Reads the student list off photos of the class register, then shows it for
 * the admin to check and correct. Saving goes through the same check as a file.
 */
export function RegisterPhoto({ classId, existing }: { classId: number; existing: { roll: string; name: string }[] }) {
  const picker = useRef<HTMLInputElement>(null);
  const [rows, setRows] = useState<ReadRow[] | null>(null);
  const [notes, setNotes] = useState<string[]>([]);
  const [keep, setKeep] = useState(true);
  const [state, setState] = useState<ActionState>({});
  const [reading, startReading] = useTransition();
  const [saving, startSaving] = useTransition();

  function choose(files: FileList | null) {
    const list = [...(files ?? [])];
    if (!list.length) return;
    setState({});
    startReading(async () => {
      try {
        const { rows, notes } = joinReadings(await Promise.all(list.map(read)));
        setRows(rows);
        setNotes(notes);
        if (!rows.length) setState({ error: "No students were found in the photo." });
      } catch (e) {
        setState({ error: e instanceof Error ? e.message : "The photo could not be read. Try again." });
      }
      if (picker.current) picker.current.value = "";
    });
  }

  const edit = (i: number, change: Partial<ReadRow>) => setRows((rs) => rs!.map((r, j) => (j === i ? { ...r, ...change, sure: true } : r)));
  const unsure = rows?.filter((r) => !r.sure).length ?? 0;
  const total = rows ? (keep ? keepExisting(rows, existing) : rows).filter((r) => r.roll || r.name).length : 0;

  function save() {
    const list = (keep ? keepExisting(rows!, existing) : rows!).filter((r) => r.roll || r.name);
    if (unsure && !window.confirm(`${unsure} rows are still marked “check”. Did you compare them with the register? Save anyway?`)) return;
    const dropped = existing.filter((s) => !list.some((r) => r.roll === s.roll)).length;
    if (dropped && !window.confirm(`${dropped} students already in this class are not in the list. Remove them, with their marks?`)) return;
    startSaving(async () => {
      const result = await saveRegister(classId, [["Roll", "Name"], ...list.map((r) => [r.roll, r.name])]);
      setState(result);
      if (result.ok) setRows(null);
    });
  }

  return (
    <div className="import">
      <input ref={picker} type="file" accept="image/*" multiple hidden onChange={(e) => choose(e.target.files)} />
      {!rows && (
        <p>
          <button disabled={reading} onClick={() => picker.current?.click()}>
            {reading ? "Reading the register… (up to a minute)" : "Read a photo of the register"}
          </button>{" "}
          <span className="muted small">One photo per page, taken straight on, with the roll and name columns sharp. Pick several pages at once.</span>
        </p>
      )}
      {rows && rows.length > 0 && (
        <div className="card review">
          <h3>Check the list before saving</h3>
          <p className="muted">
            Read from the photo: {rows.length} students.{" "}
            {unsure > 0 ? <b className="warn">{unsure === 1 ? "1 row marked “check” was" : `${unsure} rows marked “check” were`} hard to read: compare them with the register.</b> : "Compare a few with the register."}{" "}
            Every mark is matched to these roll numbers later, so fix any mistake now.
          </p>
          {notes.map((n) => <p key={n} className="muted small">Note from the reading: {n}</p>)}
          <div className="scroll">
            <table>
              <thead><tr><th>Roll</th><th>Name</th><th /></tr></thead>
              <tbody>
                {rows.map((r, i) => (
                  <tr key={i} className={r.sure ? "" : "unsure"}>
                    <td><input aria-label="Roll" value={r.roll} onChange={(e) => edit(i, { roll: e.target.value })} /></td>
                    <td><input aria-label="Name" value={r.name} onChange={(e) => edit(i, { name: e.target.value })} /></td>
                    <td>
                      {!r.sure && <span className="warn small">check </span>}
                      <button className="link" onClick={() => setRows(rows.filter((_, j) => j !== i))}>Remove</button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
          <p><button className="link" onClick={() => setRows([...rows, { roll: "", name: "", sure: true }])}>Add a row</button></p>
          {existing.length > 0 && (
            <label className="small">
              <input type="checkbox" checked={keep} onChange={(e) => setKeep(e.target.checked)} /> Keep the {existing.length} students already in
              this class who are not in the photo
            </label>
          )}
          <p className="row">
            <button className="primary" disabled={saving} onClick={save}>{saving ? "Saving…" : `Save ${total} students`}</button>
            <button disabled={saving} onClick={() => { setRows(null); setState({}); }}>Cancel</button>
          </p>
        </div>
      )}
      <Outcome state={state} />
    </div>
  );
}
