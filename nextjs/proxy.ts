import { getSessionCookie } from "better-auth/cookies";
import { NextResponse, type NextRequest } from "next/server";

// A quick check that sends visitors without a session cookie to the login page.
// It does not prove who they are: every page and action checks that again (lib/dal.ts).
export function proxy(request: NextRequest) {
  if (!getSessionCookie(request)) return NextResponse.redirect(new URL("/login", request.url));
  return NextResponse.next();
}

export const config = {
  matcher: ["/((?!login|download|api/|_next/|favicon.ico).*)"],
};