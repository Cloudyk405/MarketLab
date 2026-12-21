// Public signup endpoint for MarketLab EDUCATIONAL profiles only.
// Deploy as "marketlab-register". It must accept signed-out registration requests.
// No admin key belongs in the browser or repository.
import { createClient } from "npm:@supabase/supabase-js@2";

const siteOrigin = "https://cloudyk405.github.io";
const cors = {
  "Access-Control-Allow-Origin": siteOrigin,
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info, x-supabase-api-version",
  "Vary": "Origin",
  "Cache-Control": "no-store",
};
const respond = (status: number, body: Record<string, unknown>) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...cors, "Content-Type": "application/json; charset=utf-8" },
  });

function serverKey() {
  const legacy = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (legacy) return legacy;
  try { return JSON.parse(Deno.env.get("SUPABASE_SECRET_KEYS") || "{}").default || ""; }
  catch { return ""; }
}
const url = Deno.env.get("SUPABASE_URL") || "";
const key = serverKey();
const admin = url && key ? createClient(url, key, { auth: { persistSession: false, autoRefreshToken: false } }) : null;

Deno.serve(async (req) => {
  if (req.headers.get("Origin") !== siteOrigin) return respond(403, { error: "origin_not_allowed" });
  if (req.method === "OPTIONS") return new Response(null, { status: 204, headers: cors });
  if (req.method !== "POST") return respond(405, { error: "method_not_allowed" });
  if (!admin) return respond(503, { error: "service_unavailable" });
  try {
    if (Number(req.headers.get("Content-Length") || 0) > 2048) return respond(413, { error: "request_too_large" });
    const raw = await req.text();
    if (raw.length > 2048) return respond(413, { error: "request_too_large" });
    const body = JSON.parse(raw);
    const username = typeof body.username === "string" ? body.username.trim().toLowerCase() : "";
    const password = typeof body.password === "string" ? body.password : "";
    if (!/^[a-z0-9_]{3,24}$/.test(username) || password.length < 12 || password.length > 128) {
      return respond(400, { error: "invalid_username_or_password" });
    }

    // Enforced on the server, not just in the UI. No raw IP addresses collected.
    const limit = await admin.rpc("marketlab_allow_signup");
    if (limit.error) return respond(503, { error: "registration_not_configured" });
    if (!limit.data) return respond(429, { error: "registration_rate_limited" });

    // Internal non-deliverable alias. This is not a real email identity or a
    // verification claim. The account intentionally has no email recovery.
    const alias = username + "@marketlab.example";
    const { error } = await admin.auth.admin.createUser({
      email: alias,
      password,
      email_confirm: true,
      user_metadata: { username, marketlab_account: true },
    });
    if (error) {
      if (["email_exists", "user_already_exists"].includes(error.code || "")) {
        return respond(409, { error: "username_unavailable" });
      }
      return respond(400, { error: "registration_failed" });
    }
    return respond(201, { ok: true });
  } catch {
    return respond(400, { error: "invalid_request" });
  }
});
