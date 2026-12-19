import { defineConfig } from "drizzle-kit";

// `npm run db:generate` writes a new migration to drizzle/ after schema.ts changes.
// The server applies pending migrations itself when it starts (lib/db/index.ts).
export default defineConfig({
  dialect: "postgresql",
  schema: "./lib/db/schema.ts",
  out: "./drizzle",
});