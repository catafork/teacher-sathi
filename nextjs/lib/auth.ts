import "server-only";
import { betterAuth } from "better-auth";
import { eq } from "drizzle-orm";
import { drizzleAdapter } from "better-auth/adapters/drizzle";
import { nextCookies } from "better-auth/next-js";
import { bearer, emailOTP } from "better-auth/plugins";
import { db } from "./db";
import { account, session, user, verification } from "./db/schema";
import { sendLoginCode } from "./email";

/**
 * Everyone logs in with a 6-digit code sent to their email; there are no
 * passwords. Only people already in the user table get a code: admins come
 * from ADMIN_EMAILS, teachers are added by an admin's invite.
 */
export const auth = betterAuth({
  secret: process.env.BETTER_AUTH_SECRET,
  baseURL: process.env.BETTER_AUTH_URL,
  // The site may be opened at more than one address (its vercel.app one and a
  // custom domain). A login from the address the request itself was sent to is
  // same-site, so it is trusted; another site's page still cannot log anyone in.
  // BETTER_AUTH_TRUSTED_ORIGINS can list more addresses, comma-separated.
  trustedOrigins: (request) => {
    const listed = (process.env.BETTER_AUTH_TRUSTED_ORIGINS ?? "")
      .split(",")
      .map((o) => o.trim())
      .filter(Boolean);
    const host = request?.headers.get("x-forwarded-host") ?? request?.headers.get("host");
    if (!request || !host) return listed;
    const proto = request.headers.get("x-forwarded-proto") ?? new URL(request.url).protocol.replace(":", "");
    return [...listed, `${proto}://${host}`];
  },
  database: drizzleAdapter(db, { provider: "pg", schema: { user, session, account, verification } }),
  user: {
    additionalFields: {
      role: { type: "string", required: false, defaultValue: "teacher", input: false },
    },
  },
  session: { expiresIn: 60 * 60 * 24 * 30, updateAge: 60 * 60 * 24 },
  databaseHooks: {
    session: {
      create: {
        async after(s) {
          await db.update(user).set({ lastLoginAt: new Date() }).where(eq(user.id, s.userId));
        },
      },
    },
  },
  plugins: [
    emailOTP({
      disableSignUp: true,
      otpLength: 6,
      expiresIn: 10 * 60,
      allowedAttempts: 5,
      storeOTP: "hashed",
      async sendVerificationOTP({ email, otp, type }) {
        if (type === "sign-in") await sendLoginCode(email, otp);
      },
    }),
    bearer(), // the phone app sends its session token as "Authorization: Bearer …"
    nextCookies(), // must stay last
  ],
});

export type Role = "admin" | "teacher";