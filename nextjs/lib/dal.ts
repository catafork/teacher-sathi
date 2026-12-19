// TODO(ui-phase): mock data layer access so pages render before the database is connected.
// Replace with the real better-auth session check when the DB is wired up.

export type CurrentUser = { id: string; name: string; email: string; role: "admin" | "teacher" };

const demoAdmin: CurrentUser = {
  id: "demo-admin",
  name: "Demo Admin",
  email: "admin@school.example",
  role: "admin",
};

/** The logged-in user, or null. */
export async function currentUser(): Promise<CurrentUser | null> {
  return demoAdmin;
}

/** Every admin page and every admin action calls this first. */
export async function requireAdmin(): Promise<CurrentUser> {
  return demoAdmin;
}