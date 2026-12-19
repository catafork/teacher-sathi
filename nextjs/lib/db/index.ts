import "server-only";
import { mkdirSync } from "node:fs";
import path from "node:path";
import { PGlite } from "@electric-sql/pglite";
import { sql } from "drizzle-orm";
import { drizzle as drizzlePg, type NodePgDatabase } from "drizzle-orm/node-postgres";
import { migrate as migratePg } from "drizzle-orm/node-postgres/migrator";
import { drizzle as drizzleLite } from "drizzle-orm/pglite";
import { migrate as migrateLite } from "drizzle-orm/pglite/migrator";
import { Pool } from "pg";
import * as schema from "./schema";

/**
 * With DATABASE_URL set (Neon or any Postgres), uses that. Without it, uses a
 * Postgres that runs inside this process and keeps its files in .data/pglite,
 * so the dashboard works on a laptop with nothing else installed.
 */
function connect() {
  const url = process.env.DATABASE_URL;
  if (url) return drizzlePg(new Pool({ connectionString: url }), { schema });
  if (process.env.VERCEL) {
    throw new Error("DATABASE_URL is not set. On Vercel the dashboard needs a Postgres database, e.g. from Neon.");
  }
  const dir = path.join(process.cwd(), ".data", "pglite");
  mkdirSync(dir, { recursive: true });
  const lite = drizzleLite(new PGlite(dir), { schema });
  // Both speak Postgres; the queries this app writes work the same on either.
  return lite as unknown as NodePgDatabase<typeof schema>;
}

const shared = globalThis as { tsDb?: NodePgDatabase<typeof schema>; tsDbReady?: Promise<void> };
/**
 * Opens the database on first use, not on import: `next build` imports this
 * module in several worker processes, and they must not all open PGlite.
 */
export const db = new Proxy({} as NodePgDatabase<typeof schema>, {
  get(_, key) {
    const real = (shared.tsDb ??= connect());
    const value = Reflect.get(real, key, real);
    return typeof value === "function" ? value.bind(real) : value;
  },
});

/** Applies pending migrations (not on Vercel) and makes sure the admins in ADMIN_EMAILS can log in. */
export function prepareDatabase() {
  return (shared.tsDbReady ??= (async () => {
    const migrationsFolder = path.join(process.cwd(), "drizzle");
    // On Vercel, `npm run db:migrate` has already run before the build.
    if (!process.env.VERCEL) {
      try {
        if (process.env.DATABASE_URL) await migratePg(db, { migrationsFolder });
        else await migrateLite(db as never, { migrationsFolder });
      } catch (e) {
        // If tables already exist (e.g. from a previous run or external setup), skip migration
        console.warn("Migration skipped (tables may already exist):", (e as Error).message);
      }
    }
    await ensureAdmins();
  })());
}

async function ensureAdmins() {
  const emails = (process.env.ADMIN_EMAILS ?? "")
    .split(",")
    .map((e) => e.trim().toLowerCase())
    .filter(Boolean);
  for (const email of emails) {
    await db
      .insert(schema.user)
      .values({ id: crypto.randomUUID(), email, name: email.split("@")[0], emailVerified: true, role: "admin" })
      .onConflictDoUpdate({ target: schema.user.email, set: { role: "admin", updatedAt: sql`now()` } });
  }
  if (emails.length === 0) {
    console.warn("ADMIN_EMAILS is empty: nobody can log in to the dashboard. See dashboard/README.md.");
  }
}