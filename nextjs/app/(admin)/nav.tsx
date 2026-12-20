"use client";

import Link from "next/link";
import { usePathname, useRouter } from "next/navigation";
import { authClient } from "@/lib/auth-client";

const links = [
  { href: "/", label: "Start" },
  { href: "/classes", label: "Classes" },
  { href: "/teachers", label: "Teachers" },
  { href: "/results", label: "Results" },
  { href: "/marksheets", label: "Marksheets" },
];

export function Nav() {
  return <NavLinks path={usePathname()} />;
}

/** [path] is null in the first, prerendered paint: nothing is marked yet. */
export function NavLinks({ path }: { path: string | null }) {
  return (
    <nav>
      {links.map((l) => {
        const on = path !== null && (l.href === "/" ? path === "/" : path.startsWith(l.href));
        return (
          <Link key={l.href} href={l.href} aria-current={on ? "page" : undefined}>
            {l.label}
          </Link>
        );
      })}
    </nav>
  );
}

export function SignOut() {
  const router = useRouter();
  return (
    <button
      className="link"
      onClick={async () => {
        await authClient.signOut();
        router.replace("/login");
        router.refresh();
      }}
    >
      Log out
    </button>
  );
}
