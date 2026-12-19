// Applies the migrations in drizzle/ to DATABASE_URL. Vercel runs this before
// each build (see "vercel-build" in package.json), so servers never race to do it.
import path from "node:path";
import { drizzle } from "drizzle-orm/node-postgres";
import { migrate } from "drizzle-orm/node-postgres/migrator";
import pg from "pg";

// Neon's direct connection when there is one: migrations should not go through the pooler.
const url = process.env.DATABASE_URL_UNPOOLED || process.env.DATABASE_URL;
if (!url) {
  console.error("DATABASE_URL is not set: there is no database to migrate.");
  process.exit(1);
}
const pool = new pg.Pool({ connectionString: url });
try {
  await migrate(drizzle(pool), { migrationsFolder: path.join(import.meta.dirname, "..", "drizzle") });
  console.log("Database is up to date.");
} finally {
  await pool.end();
}