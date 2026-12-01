import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  // Expose the Supabase settings to the browser bundle under non-NEXT_PUBLIC_ names.
  // Falls back to the NEXT_PUBLIC_ names so existing .env.local files keep working.
  env: {
    NEXT_SUPABASE_URL:
      process.env.NEXT_SUPABASE_URL ?? process.env.NEXT_PUBLIC_SUPABASE_URL ?? "",
    NEXT_SUPABASE_ANON_KEY:
      process.env.NEXT_SUPABASE_ANON_KEY ?? process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY ?? "",
  },
};

export default nextConfig;
