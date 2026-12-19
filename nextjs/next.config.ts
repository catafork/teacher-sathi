import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  cacheComponents: true,
  partialPrefetching: true,
  // Loaded by Node at run time, not bundled: PGlite carries its own WebAssembly files.
  serverExternalPackages: ["@electric-sql/pglite", "pg"],
};

export default nextConfig;