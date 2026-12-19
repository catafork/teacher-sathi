import { Suspense, type ReactNode } from "react";
import { currentUser } from "@/lib/dal";
import { Nav, NavLinks, SignOut } from "./nav";

export default function AdminLayout({ children }: { children: ReactNode }) {
  return (
    <>
      <div className="topbar">
        <b className="brand">Teacher Sathi</b>
        <Suspense fallback={<NavLinks path={null} />}>
          <Nav />
        </Suspense>
        <Suspense fallback={null}>
          <Account />
        </Suspense>
      </div>
      {children}
    </>
  );
}

async function Account() {
  const u = await currentUser();
  if (!u) return null;
  return (
    <span className="account">
      <span className="muted">{u.email}</span>
      <SignOut />
    </span>
  );
}
