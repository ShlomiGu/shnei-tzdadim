// Raw app screens for the store images: 390x844 at 3x (1170x2532), light mode, demo wedding.
const { chromium } = require("playwright");
const fs = require("fs");
const { setup } = require("./mock.js");
const { serve, BASE } = require("./shoot.js");
const out = process.argv[2] || "raw";
const SHOTS = [
  { n: "1-home", url: "index.html#home" },
  { n: "2-teasers", url: "index.html#teasers" },
  { n: "3-reveal", url: "index.html#home", revealed: true, reveal: true },
  { n: "4-album", url: "index.html#album", revealed: true, click: ".seg button:last-child" },
  { n: "5-schedule", url: "index.html#schedule" },
  { n: "6-tasks", url: "index.html#tasks" },
];
(async () => {
  fs.mkdirSync(out, { recursive: true });
  const b = await chromium.launch();
  for (const s of SHOTS) {
    if (process.argv[3] && !s.n.includes(process.argv[3])) continue;
    const ctx = await b.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 3, colorScheme: s.dark ? "dark" : "light", locale: "he-IL", timezoneId: "Asia/Jerusalem", serviceWorkers: "block" });
    const page = await ctx.newPage();
    page.on("pageerror", e => console.log(s.n, e.message));
    await serve(page);
    await setup(page, { revealed: s.revealed, seenReveal: !s.reveal });
    await page.goto(BASE + s.url, { waitUntil: "networkidle" });
    await page.waitForTimeout(s.reveal ? 3200 : 1500);
    if (s.click) { const el = await page.$(s.click); if (el) { await el.click(); await page.waitForTimeout(1200); } else console.log("no click target", s.n); }
    // the confetti of the reveal moment is random; let it settle a little so it frames the title
    await page.screenshot({ path: `${out}/${s.n}.png` });
    await ctx.close();
  }
  await b.close();
})();
