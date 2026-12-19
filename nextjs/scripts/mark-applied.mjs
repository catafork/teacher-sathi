// One-off: record a migration as applied in a database whose tables already
// exist but were created outside the drizzle migrator (e.g. drizzle-kit push).
// The migrator skips migrations whose created_at is >= the journal's "when".
import crypto from "node:crypto";
import fs from "node:fs";
import pg from "pg";

const journal = JSON.parse(fs.readFileSync("drizzle/meta/_journal.json", "utf8"));
const entry = journal.entries[0];
const sql = fs.readFileSync(`drizzle/${entry.tag}.sql`, "utf8");
const hash = crypto.createHash("sha256").update(sql).digest("hex");
const when = entry.when;

const env = Object.fromEntries(
  fs
    .readFileSync(".env.local", "utf8")
    .split("\n")
    .map((l) => l.match(/^\s*([A-Z0-9_]+)\s*=\s*(.*)$/))
    .filter(Boolean)
    .map((m) => [m[1], m[2].replace(/^["']|["']$/g, "")]),
);
const url = env.DATABASE_URL_UNPOOLED || env.DATABASE_URL;
if (!url) throw new Error("DATABASE_URL(_UNPOOLED) is not set in .env.local");

const pool = new pg.Pool({ connectionString: url });
try {
  await pool.query("CREATE SCHEMA IF NOT EXISTS drizzle");
  await pool.query(
    "CREATE TABLE IF NOT EXISTS drizzle.__drizzle_migrations (id SERIAL PRIMARY KEY, hash text NOT NULL, created_at bigint)",
  );
  const { rows } = await pool.query(
    "SELECT created_at FROM drizzle.__drizzle_migrations ORDER BY created_at DESC LIMIT 1",
  );
  if (rows.length === 0 || Number(rows[0].created_at) < when) {
    await pool.query("INSERT INTO drizzle.__drizzle_migrations (hash, created_at) VALUES ($1, $2)", [hash, when]);
    console.log("Recorded migration as applied:", entry.tag, hash, when);
  } else {
    console.log("Migration already recorded at created_at", rows[0].created_at);
  }
} finally {
  await pool.end();
}