// TODO(ui-phase): mock auth client so the UI renders before the database is connected.
// Replace this file with the real better-auth client when the DB is wired up:
//   import { emailOTPClient } from "better-auth/client/plugins";
//   import { createAuthClient } from "better-auth/react";
//   export const authClient = createAuthClient({ plugins: [emailOTPClient()] });

type OtpResult = { error: { status?: number; message?: string } | null };

export const authClient = {
  emailOtp: {
    sendVerificationOtp: async (_opts: { email: string; type?: string }): Promise<OtpResult> => ({ error: null }),
  },
  signIn: {
    emailOtp: async (_opts: { email: string; otp: string }): Promise<OtpResult> => ({ error: null }),
  },
  signOut: async (): Promise<void> => {},
};