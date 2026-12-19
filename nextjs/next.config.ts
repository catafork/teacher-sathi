import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  allowedDevOrigins: process.env.DASHBOARD_LAN_HOST
    ? ["127.0.0.1", process.env.DASHBOARD_LAN_HOST]
    : ["127.0.0.1"],
  cacheComponents: true,
  partialPrefetching: true,
  // Loaded by Node at run time, not bundled: PGlite carries its own WebAssembly files.
  serverExternalPackages: ["@electric-sql/pglite", "pg"],
};

export default nextConfig;