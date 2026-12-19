"use client";

import { useRouter } from "next/navigation";
import { useState, type FormEvent } from "react";
import { authClient } from "@/lib/auth-client";

const TOO_MANY = "Too many tries in a short time. Wait a minute, then try again.";

/** Email first, then the 6-digit code we email. No passwords. */
export function LoginForm({ dev }: { dev: boolean }) {
  const router = useRouter();
  const [email, setEmail] = useState("");
  const [code, setCode] = useState("");
  const [sent, setSent] = useState(false);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState("");

  async function sendCode(e?: FormEvent) {
    e?.preventDefault();
    setBusy(true);
    setError("");
    const { error } = await authClient.emailOtp.sendVerificationOtp({ email: email.trim(), type: "sign-in" });
    setBusy(false);
    if (error) {
      return setError(error.status === 429 ? TOO_MANY : (error.message ?? "The code could not be sent. Check the email address."));
    }
    setSent(true);
    setCode("");
  }

  async function logIn(e: FormEvent) {
    e.preventDefault();
    setBusy(true);
    setError("");
    const { error } = await authClient.signIn.emailOtp({ email: email.trim(), otp: code.trim() });
    if (error) {
      setBusy(false);
      return setError(error.status === 429 ? TOO_MANY : "That code is wrong or has run out. Check the newest email, or send a new code.");
    }
    router.replace("/");
    router.refresh();
  }

  if (!sent) {
    return (
      <form className="card form" onSubmit={sendCode}>
        <h2>Log in</h2>
        <label>
          Email address
          <input type="email" required autoFocus autoComplete="email" value={email} onChange={(e) => setEmail(e.target.value)} />
        </label>
        <button className="primary" disabled={busy}>{busy ? "Sending…" : "Email me a code"}</button>
        {error && <p className="msg bad" role="alert">{error}</p>}
      </form>
    );
  }

  return (
    <form className="card form" onSubmit={logIn}>
      <h2>Check your email address.</h2>
      <p>
        If <b>{email.trim()}</b> is registered, a 6-digit code is on its way. It works for 10 minutes.
      </p>
      {dev && (
        <p className="msg">Running on this computer without email set up: the code is printed in the terminal that runs <code>npm run dev</code>.</p>
      )}
      <label>
        Code
        <input
          inputMode="numeric" autoComplete="one-time-code" pattern="[0-9]{6}" maxLength={6} required autoFocus
          className="code" value={code} onChange={(e) => setCode(e.target.value.replace(/\D/g, ""))}
        />
      </label>
      <button className="primary" disabled={busy || code.length !== 6}>{busy ? "Checking…" : "Log in"}</button>
      {error && <p className="msg bad" role="alert">{error}</p>}
      <div className="row">
        <button type="button" className="link" disabled={busy} onClick={() => sendCode()}>Send a new code</button>
        <button type="button" className="link" onClick={() => setSent(false)}>Use another email</button>
      </div>
      <p className="muted small">No code? Only people the school has added can log in. Teachers: ask the admin to invite you.</p>
    </form>
  );
}
