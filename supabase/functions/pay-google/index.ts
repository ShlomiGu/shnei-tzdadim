// pay-google: delivers a Google Play in-app purchase (consumable) to a wedding.
// The app sends the purchase token it got from Play Billing. We ask the Google Play Developer API whether the
// purchase is real and paid, check that it was bought by this member (obfuscatedExternalAccountId), record it with
// apply_purchase (idempotent per provider + order id) and consume it so it can be bought again.
// Needs the secret GOOGLE_PLAY_SA_JSON: a service account JSON key with access to the app in Play Console
// (Users and permissions → invite the service account e-mail → "View financial data" + "Manage orders").
const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const SB = Deno.env.get("SUPABASE_URL")!;
const SR = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const PKG = "com.shneitzdadim.app";
const PRODUCTS: Record<string, string> = {
  "com.shneitzdadim.app.pass": "pass",
  // the same package at ₪129.90, for the price test (half of the new weddings see it)
  "com.shneitzdadim.app.pass129": "pass",
  "com.shneitzdadim.app.keep": "keep",
  "com.shneitzdadim.app.storage5": "storage5",   // no longer offered; still honoured
  // album extension: 2 GB more
  "com.shneitzdadim.app.extra2": "extra2",
};
const json = (b: unknown, s = 200) =>
  new Response(JSON.stringify(b), { status: s, headers: { ...CORS, "Content-Type": "application/json" } });

const b64url = (b: ArrayBuffer | Uint8Array | string) => {
  const bytes = typeof b === "string" ? new TextEncoder().encode(b) : new Uint8Array(b as ArrayBuffer);
  let s = ""; for (const x of bytes) s += String.fromCharCode(x);
  return btoa(s).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
};

let cached: { token: string; exp: number } | null = null;
async function googleToken(): Promise<string> {
  if (cached && cached.exp > Date.now() + 60_000) return cached.token;
  const sa = JSON.parse(Deno.env.get("GOOGLE_PLAY_SA_JSON") || "null");
  if (!sa?.client_email || !sa?.private_key) throw new Error("not_configured");
  const now = Math.floor(Date.now() / 1000);
  const head = b64url(JSON.stringify({ alg: "RS256", typ: "JWT" }));
  const claim = b64url(JSON.stringify({
    iss: sa.client_email, scope: "https://www.googleapis.com/auth/androidpublisher",
    aud: "https://oauth2.googleapis.com/token", iat: now, exp: now + 3600,
  }));
  const pem = sa.private_key.replace(/-----[^-]+-----/g, "").replace(/\s+/g, "");
  const der = Uint8Array.from(atob(pem), (c) => c.charCodeAt(0));
  const key = await crypto.subtle.importKey("pkcs8", der, { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" }, false, ["sign"]);
  const sig = await crypto.subtle.sign("RSASSA-PKCS1-v1_5", key, new TextEncoder().encode(`${head}.${claim}`));
  const r = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({ grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer", assertion: `${head}.${claim}.${b64url(sig)}` }),
  });
  const d = await r.json();
  if (!r.ok || !d.access_token) throw new Error("google_auth " + r.status + " " + JSON.stringify(d).slice(0, 200));
  cached = { token: d.access_token, exp: Date.now() + (d.expires_in || 3600) * 1000 };
  return cached.token;
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: CORS });
  if (req.method !== "POST") return json({ error: "method" }, 405);
  let body: { token?: string; productId?: string; purchaseToken?: string };
  try { body = await req.json(); } catch { return json({ error: "bad_input" }, 400); }
  const { token, productId, purchaseToken } = body || {};
  if (typeof token !== "string" || !/^[0-9a-f-]{36}$/i.test(token) ||
      typeof productId !== "string" || !PRODUCTS[productId] ||
      typeof purchaseToken !== "string" || purchaseToken.length < 20 || purchaseToken.length > 4000) return json({ error: "bad_input" }, 400);

  let gtoken: string;
  try { gtoken = await googleToken(); } catch (e) {
    console.error("pay-google auth", String((e as Error)?.message || e));
    return json({ error: "not_configured" }, 503);
  }
  const base = `https://androidpublisher.googleapis.com/androidpublisher/v3/applications/${PKG}/purchases/products/${encodeURIComponent(productId)}/tokens/${encodeURIComponent(purchaseToken)}`;
  const g = await fetch(base, { headers: { Authorization: `Bearer ${gtoken}` } });
  // deno-lint-ignore no-explicit-any
  const p: Record<string, any> = await g.json().catch(() => ({}));
  if (!g.ok) {
    console.error("pay-google lookup", g.status, JSON.stringify(p).slice(0, 300));
    return json({ error: g.status === 404 || g.status === 400 ? "invalid_purchase" : "verify_failed" }, g.status === 404 || g.status === 400 ? 400 : 502);
  }
  // purchaseState: 0 purchased, 1 cancelled, 2 pending
  if (p.purchaseState === 2) return json({ error: "pending" }, 409);
  if (p.purchaseState !== 0) return json({ error: "invalid_purchase" }, 400);

  // the member id the app attached when buying; another member's purchase is not delivered to this one
  const acct = String(p.obfuscatedExternalAccountId || "");
  const me = await fetch(`${SB}/rest/v1/rpc/member_id_for_token`, {
    method: "POST", headers: { apikey: SR, Authorization: `Bearer ${SR}`, "Content-Type": "application/json" },
    body: JSON.stringify({ p_token: token }),
  }).then((r) => r.ok ? r.json() : null).catch(() => null);
  if (acct && me && acct.toLowerCase() !== String(me).toLowerCase()) return json({ error: "other_member" }, 403);

  const r = await fetch(`${SB}/rest/v1/rpc/apply_purchase`, {
    method: "POST",
    headers: { apikey: SR, Authorization: `Bearer ${SR}`, "Content-Type": "application/json" },
    body: JSON.stringify({
      p_token: token,
      p_provider: "google",
      p_txn: String(p.orderId || purchaseToken.slice(0, 180)),
      p_product: PRODUCTS[productId],
      p_raw: { productId, orderId: p.orderId, purchaseTimeMillis: p.purchaseTimeMillis, regionCode: p.regionCode, purchaseType: p.purchaseType ?? null },
    }),
  });
  const text = await r.text();
  if (!r.ok) {
    if (text.includes("bad_token")) return json({ error: "bad_token" }, 401);
    console.error("pay-google apply_purchase", r.status, text.slice(0, 500));
    return json({ error: "apply_failed" }, 500);
  }
  // recorded: consume it (also counts as acknowledging, so Google does not refund it after 3 days)
  if (p.consumptionState !== 1) {
    const c = await fetch(`${base}:consume`, { method: "POST", headers: { Authorization: `Bearer ${gtoken}` } });
    if (!c.ok) console.error("pay-google consume", c.status, (await c.text()).slice(0, 200));
  }
  let out: unknown = null;
  try { out = JSON.parse(text); } catch { /* empty body */ }
  return json(out ?? { ok: true });
});
