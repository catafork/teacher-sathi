import { SignOut } from "../(admin)/nav";

export default function TeacherPage() {
  return (
    <main className="narrow">
      <h1>Use the Teacher Sathi app</h1>
      <p>This website is for the school admin. Teachers scan answer sheets and see their classes in the Teacher Sathi app on their phone.</p>
      <p><a className="button primary" href="/download">Get the app</a></p>
      <p>Open the app and log in with the same email address.</p>
      <p><SignOut /></p>
    </main>
  );
}
