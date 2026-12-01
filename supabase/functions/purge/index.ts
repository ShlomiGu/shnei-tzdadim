// Daily cleanup, from pg_cron:
// - removes the files of people who deleted their account (a day after they asked), but never a file
//   that another photo or the couple photo still uses (purge_plan decides that in the database)
// - drops the notification log after 3 days and the wrong-code counters after a day
// - archives weddings keep_days (7; 60 for older weddings) after their date (warns the morning after, 3 and 1 days before): originals are removed, the small copies stay;
//   weddings that were kept forever (or protected by the owner) are never touched
// - 90 days after the wedding, moves the originals of weddings kept forever to cold storage (Backblaze B2),
//   copy first, verify the size, then switch the path to 'c/…' and only then delete from Supabase
import { b2Delete, b2Put, b2Ready, b2Size } from "./b2.ts";
const SB = Deno.env.get("SUPABASE_URL")!;
const SR = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const HS = { apikey: SR, Authorization: `Bearer ${SR}` };
const json = (b: unknown, s = 200) => new Response(JSON.stringify(b), { status: s, headers: { "Content-Type": "application/json" } });

const rpc = (fn: string, args: unknown) => fetch(`${SB}/rest/v1/rpc/${fn}`, { method: "POST", headers: { ...HS, "Content-Type": "application/json" }, body: JSON.stringify(args) })
  .then(async (r) => { if (!r.ok) throw new Error(fn + " " + r.status + " " + (await r.text()).slice(0, 200)); return r.json(); });

// sends the archive warnings, then removes the originals of weddings that are due, a batch at a time
async function runArchive() {
  let photos = 0, files = 0;
  try {
    for (let round = 0; round < 10; round++) {
      const plan = await rpc("archive_tick", { p_limit: 300 });
      const ids: string[] = Array.isArray(plan?.ids) ? plan.ids : [];
      const paths: string[] = Array.isArray(plan?.paths) ? plan.paths : [];
      if (!ids.length) break;
      if (paths.length) {
        const del = await fetch(`${SB}/storage/v1/object/photos`, { method: "DELETE", headers: { ...HS, "Content-Type": "application/json" }, body: JSON.stringify({ prefixes: paths }) });
        if (!del.ok) throw new Error("storage " + del.status + " " + (await del.text()).slice(0, 200));
        files += paths.length;
      }
      const done = await rpc("archive_done", { p_ids: ids });
      photos += done?.archived_photos || 0;
    }
    return { photos, files };
  } catch (e) {
    console.error("archive", e);
    await fetch(`${SB}/rest/v1/app_events`, { method: "POST", headers: { ...HS, "Content-Type": "application/json", Prefer: "return=minimal" },
      body: JSON.stringify({ source: "archive", msg: String(e).slice(0, 300) }) }).catch(() => {});
    return { photos, files, error: String(e).slice(0, 200) };
  }
}

// up to ~400 MB per run, one file at a time (the function has little memory); anything bigger than 150 MB stays in Supabase
async function runCold() {
  if (!b2Ready()) return { skipped: "not configured" };
  let moved = 0, bytes = 0, skipped = 0;
  try {
    const due: { id: string; path: string }[] = await rpc("cold_tick", { p_limit: 40 });
    const done: string[] = [], remove: string[] = [];
    for (const f of due || []) {
      if (bytes > 400e6) break;
      const src = await fetch(`${SB}/storage/v1/object/photos/${f.path}`, { headers: HS });
      if (!src.ok) { skipped++; await src.body?.cancel(); continue; }
      const len = Number(src.headers.get("content-length") || 0);
      if (len > 150e6) { skipped++; await src.body?.cancel(); continue; }
      const buf = await src.arrayBuffer();
      await b2Put(f.path, buf, src.headers.get("content-type") || "application/octet-stream");
      if (await b2Size(f.path) !== buf.byteLength) throw new Error("cold copy size mismatch " + f.path);
      done.push(f.id); remove.push(f.path); bytes += buf.byteLength;
    }
    if (done.length) {
      moved = await rpc("cold_done", { p_ids: done });
      const del = await fetch(`${SB}/storage/v1/object/photos`, { method: "DELETE", headers: { ...HS, "Content-Type": "application/json" }, body: JSON.stringify({ prefixes: remove }) });
      if (!del.ok) throw new Error("storage " + del.status);
    }
    return { moved, mb: Math.round(bytes / 1e6), skipped };
  } catch (e) {
    console.error("cold", e);
    await fetch(`${SB}/rest/v1/app_events`, { method: "POST", headers: { ...HS, "Content-Type": "application/json", Prefer: "return=minimal" },
      body: JSON.stringify({ source: "cold", msg: String(e).slice(0, 300) }) }).catch(() => {});
    return { moved, error: String(e).slice(0, 200) };
  }
}

Deno.serve(async (req) => {
  let body: any = {}; try { body = await req.json(); } catch { /* */ }
  const sec = await fetch(`${SB}/rest/v1/app_secrets?name=eq.purge_key&select=value`, { headers: HS }).then((r) => r.json());
  if (!body.key || !sec?.[0] || body.key !== sec[0].value) return json({ error: "forbidden" }, 403);
  const now = new Date().toISOString();
  const ago = (d: number) => new Date(Date.now() - d * 864e5).toISOString();
  const log = await fetch(`${SB}/rest/v1/notify_log?at=lt.${ago(3)}`, { method: "DELETE", headers: { ...HS, Prefer: "return=minimal" } }).then((r) => r.ok).catch(() => false);
  const hits = await fetch(`${SB}/rest/v1/rate_hits?at=lt.${ago(1)}`, { method: "DELETE", headers: { ...HS, Prefer: "return=minimal" } }).then((r) => r.ok).catch(() => false);
  const archive = await runArchive();
  const cold = await runCold();
  const plan = await fetch(`${SB}/rest/v1/rpc/purge_plan`, { method: "POST", headers: { ...HS, "Content-Type": "application/json" }, body: "{}" }).then((r) => r.json());
  const ids: string[] = Array.isArray(plan?.ids) ? plan.ids : [];
  const paths: string[] = Array.isArray(plan?.paths) ? plan.paths : [];
  if (!ids.length) return json({ purged: 0, log, hits, archive, cold });
  // files in cold storage ('c/…') are deleted from B2, the rest from Supabase
  const coldPaths = paths.filter((p) => p.startsWith("c/")).map((p) => p.slice(2));
  const hotPaths = paths.filter((p) => !p.startsWith("c/"));
  if (coldPaths.length) {
    if (!b2Ready()) return json({ error: "cold storage not configured, cannot delete", files: coldPaths.length }, 500);
    for (const p of coldPaths) await b2Delete(p);
  }
  if (hotPaths.length) {
    const del = await fetch(`${SB}/storage/v1/object/photos`, { method: "DELETE", headers: { ...HS, "Content-Type": "application/json" }, body: JSON.stringify({ prefixes: hotPaths }) });
    if (!del.ok) return json({ error: "storage", status: del.status, detail: await del.text() }, 500);
  }
  const up = await fetch(`${SB}/rest/v1/photos?id=in.(${ids.join(",")})`, { method: "PATCH", headers: { ...HS, "Content-Type": "application/json", Prefer: "return=minimal" }, body: JSON.stringify({ purged_at: now }) });
  return json({ purged: ids.length, files: paths.length, marked: up.ok, log, hits, archive, cold });
});
