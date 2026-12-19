import { Suspense } from "react";
import { getResults } from "@/lib/queries";
import { ResultsView } from "../../results-view";

export default function ResultsPage() {
  return (
    <main>
      <header>
        <div>
          <h1>Results</h1>
          <p className="muted">Marks teachers have sent from the app. New scans appear when a phone syncs.</p>
        </div>
      </header>
      <Suspense fallback={<p className="muted">Loading results…</p>}>
        <Results />
      </Suspense>
    </main>
  );
}

async function Results() {
  return <ResultsView files={await getResults()} />;
}
