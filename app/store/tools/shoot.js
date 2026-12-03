// node shoot.js OUTDIR [filter] -> phone screenshots (390x844, light + dark) of the app with the demo wedding.
// Pages are served from the working copy through Playwright routes; Supabase is answered by mock.js.
const { chromium } = require("playwright");
const fs = require("fs"), path = require("path");
const { setup } = require("./mock.js");
const out = process.argv[2], filter = process.argv[3] || "";
const ROOT = process.env.ROOT || path.resolve(__dirname, "../../..");
const BASE = "https://app.local/";
const TYPES = { html: "text/html", svg: "image/svg+xml", png: "image/png", json: "application/json", js: "text/javascript", css: "text/css", jpg: "image/jpeg" };
const SHOTS = [
  { n: "landing", url: "index.html", token: false },
  { n: "home", url: "index.html#home" },
  { n: "home-revealed", url: "index.html#home", revealed: true },
  { n: "album", url: "index.html#album" },
  { n: "teasers", url: "index.html#teasers" },
  { n: "schedule", url: "index.html#schedule" },
  { n: "tasks", url: "index.html#tasks" },
  { n: "reveal", url: "index.html#home", revealed: true, reveal: true },
  { n: "offline", url: "index.html", offline: true },
  { n: "album-page", url: "album.html?a=00000000-0000-4000-8000-0000000a1b00" },
  { n: "monitor", url: "monitor.html" },
  { n: "privacy", url: "privacy.html" },
  { n: "terms", url: "terms.html" },
  { n: "contact", url: "contact.html" },
];
async function serve(page) {
  await page.route(BASE + "**", route => {
    const u = new URL(route.request().url());
    const f = path.join(ROOT, decodeURIComponent(u.pathname));
    if (!f.startsWith(ROOT) || !fs.existsSync(f) || fs.statSync(f).isDirectory()) return route.fulfill({ status: 404, body: "" });
    return route.fulfill({ path: f, contentType: TYPES[f.split(".").pop()] || "application/octet-stream" });
  });
}
module.exports = { serve, BASE };
if (require.main === module) (async () => {
  fs.mkdirSync(out, { recursive: true });
  const b = await chromium.launch();
  for (const dark of [false, true]) for (const s of SHOTS) {
    if (filter && !s.n.includes(filter)) continue;
    const ctx = await b.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 1, colorScheme: dark ? "dark" : "light", locale: "he-IL", timezoneId: "Asia/Jerusalem", serviceWorkers: "block" });
    const page = await ctx.newPage();
    const errs = []; page.on("pageerror", e => errs.push(e.message));
    await serve(page);
    await setup(page, { revealed: s.revealed, token: s.token, seenReveal: !s.reveal });
    if (s.offline) await page.route("**/rpc/get_state", r => r.abort());
    await page.goto(BASE + s.url, { waitUntil: "networkidle" }).catch(() => {});
    await page.waitForTimeout(s.reveal ? 2600 : 1500);
    await page.screenshot({ path: `${out}/${s.n}-${dark ? "dark" : "light"}.png` });
    if (errs.length) console.log(s.n, "errors:", errs.slice(0, 3).join(" | "));
    await ctx.close();
  }
  await b.close();
})();
