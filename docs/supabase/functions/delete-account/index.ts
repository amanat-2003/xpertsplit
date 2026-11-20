// Supabase Edge Function: delete-account
// Paste into Dashboard -> Edge Functions -> Deploy a new function (name: delete-account).
// Turn OFF "Verify JWT with legacy secret" if shown; the function verifies the user itself.
//
// Flow: read the caller from their JWT -> re-check the password -> delete the auth
// user's data in order, then the auth user.
import { createClient } from "npm:@supabase/supabase-js@2";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...cors, "Content-Type": "application/json" },
  });

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "method_not_allowed" }, 405);

  const url = Deno.env.get("SUPABASE_URL")!;
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY")!;
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

  // 1. Who is calling? Taken from the JWT, never from the request body.
  const jwt = (req.headers.get("Authorization") ?? "").replace("Bearer ", "");
  if (!jwt) return json({ error: "unauthorized" }, 401);

  const admin = createClient(url, serviceKey);
  const { data: userData, error: userError } = await admin.auth.getUser(jwt);
  const user = userData?.user;
  if (userError || !user || !user.email) return json({ error: "unauthorized" }, 401);

  // 2. Re-check the password with a separate, throwaway client.
  let password = "";
  try {
    password = (await req.json()).password ?? "";
  } catch (_) { /* handled below */ }
  if (typeof password !== "string" || password.length === 0) {
    return json({ error: "password_required" }, 400);
  }

  const verifier = createClient(url, anonKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const { error: pwError } = await verifier.auth.signInWithPassword({
    email: user.email,
    password,
  });
  if (pwError) return json({ error: "wrong_password" }, 401);

  // 3. Hard delete. The user's rows are removed first, in dependency order:
  // the auth.users cascade alone fails because people is referenced with
  // ON DELETE RESTRICT (checked immediately, so order matters).
  for (const table of ["settlements", "transactions", "people"]) {
    // transactions -> splits go with it (ON DELETE CASCADE)
    const { error } = await admin.from(table).delete().eq("owner_id", user.id);
    if (error) {
      console.error(`delete from ${table} failed:`, error.message);
      return json({ error: "delete_failed" }, 500);
    }
  }
  const { error: deleteError } = await admin.auth.admin.deleteUser(user.id);
  if (deleteError) {
    console.error("deleteUser failed:", deleteError.message);
    return json({ error: "delete_failed" }, 500);
  }
  return json({ ok: true });
});
