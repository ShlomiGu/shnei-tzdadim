// cold: serves an original that moved to cold storage. The app links to /functions/v1/cold/<wedding>/<file>;
// this answers with a redirect to a signed B2 link valid for an hour (img/video tags follow it, no headers needed).
// The path has the same shape as every photo path (an unguessable wedding id and file name), exactly as the
// public Supabase bucket worked before the move.
import { b2Ready, b2SignedGet } from "./b2.ts";

const PATH_RE = /^[0-9a-f-]{36}\/[A-Za-z0-9_-]+\.(jpg|webp|mp4|mov|webm)$/;

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response(null, { headers: { "Access-Control-Allow-Origin": "*" } });
  if (req.method !== "GET" && req.method !== "HEAD") return new Response("method", { status: 405 });
  const path = new URL(req.url).pathname.replace(/^.*?\/cold\//, "");
  if (!PATH_RE.test(path)) return new Response("not found", { status: 404 });
  if (!b2Ready()) return new Response("cold storage is not configured", { status: 503 });
  const to = await b2SignedGet(path, 3600);
  return new Response(null, { status: 302, headers: { Location: to, "Cache-Control": "private, max-age=3000", "Access-Control-Allow-Origin": "*" } });
});
