import { Suspense } from "react";
import { getResults } from "@/lib/queries";
import { MarksheetsView } from "../../marksheets-view";

export default function MarksheetsPage() {
  return (
    <main>
      <header className="no-print">
        <div>
          <h1>Marksheets</h1>
          <p className="muted">One marksheet per student for an exam. Print them, or save as PDF from the print dialog.</p>
        </div>
      </header>
      <Suspense fallback={<p className="muted">Loading…</p>}>
        <Sheets />
      </Suspense>
    </main>
  );
}

async function Sheets() {
  return <MarksheetsView files={await getResults()} />;
}