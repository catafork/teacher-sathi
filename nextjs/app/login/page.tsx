import type { Metadata } from "next";
import { LoginForm } from "./login-form";

export const metadata: Metadata = { title: "Log in | Teacher Sathi" };

export default function LoginPage() {
  return (
    <main className="narrow">
      <h1>Teacher Sathi</h1>
      <p className="muted">The school&apos;s dashboard: classes, teachers and results.</p>
      <LoginForm dev={process.env.NODE_ENV !== "production" && !process.env.RESEND_API_KEY} />
      <p className="muted">
        Teacher? <a href="/download">Get the phone app</a>. You log in there, not here.
      </p>
    </main>
  );
}
