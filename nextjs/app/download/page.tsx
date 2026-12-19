import type { Metadata } from "next";

export const metadata: Metadata = { title: "Get the app | Teacher Sathi" };

/** A sheet with a tick: the app's job in one picture. */
function Mark() {
  return (
    <svg className="app-mark" viewBox="0 0 48 48" aria-hidden="true">
      <rect width="48" height="48" rx="12" fill="var(--action)" />
      <path d="M15 11h13l7 7v19a2 2 0 0 1-2 2H15a2 2 0 0 1-2-2V13a2 2 0 0 1 2-2z" fill="#fff" />
      <path d="M28 11v7h7" fill="none" stroke="var(--action)" strokeWidth="2" strokeOpacity=".35" />
      <path d="M18 27l4 4 8-9" fill="none" stroke="var(--action)" strokeWidth="3" strokeLinecap="round" strokeLinejoin="round" />
    </svg>
  );
}

/** Public: teachers open this from their invite email, before they have an account. */
export default function DownloadPage() {
  return (
    <main className="narrow get-app">
      <header className="app-head">
        <Mark />
        <div>
          <h1>Teacher Sathi</h1>
          <p className="muted">For teachers: scan checked answer sheets, and the marks go to the school.</p>
        </div>
      </header>

      <div className="get-card">
        <a className="button primary big" href="/download/teacher-sathi.apk" download>
          Download for Android
        </a>
        <p className="muted small">64-bit Android 7 or newer · Free</p>
      </div>

      <h2>Install it</h2>
      <p>Updating the app? Sync your marks before installing. If you have a saved school address, check it under <b>School server</b> when you log in.</p>
      <ol className="install-steps">
        <li>
          Tap <b>Download for Android</b> on your phone and wait for the download to finish.
        </li>
        <li>
          Open the downloaded file. If Android says your browser may not install apps, tap <b>Settings</b>, turn on{" "}
          <b>Allow from this source</b>, and go back.
        </li>
        <li>Tap <b>Install</b> or <b>Update</b>.</li>
        <li>Open Teacher Sathi and log in with the email address your invitation was sent to.</li>
        <li>We email you a 6-digit code. Type it in, and your classes appear.</li>
      </ol>

      <p className="muted small">No invitation yet? Ask your school&apos;s admin to add you on the Teachers page.</p>
    </main>
  );
}
