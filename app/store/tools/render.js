// node render.js page.html out.png W H  -> renders a brand HTML file (served next to the repo files) at exact pixel size
const { chromium } = require("playwright");
const fs = require("fs"), path = require("path");
const ROOT = path.resolve(__dirname, "../../..");
module.exports.render = async function render(b, html, out, W, H, extra = {}) {
  const page = await b.newPage({ viewport: { width: W, height: H }, deviceScaleFactor: 1 });
  await page.route("https://brand.local/**", route => {
    const u = new URL(route.request().url());
    if (u.pathname === "/page.html") return route.fulfill({ body: html, contentType: "text/html" });
    let f = path.join(ROOT, decodeURIComponent(u.pathname));
    if (extra[u.pathname]) f = extra[u.pathname];
    if (!fs.existsSync(f)) return route.fulfill({ status: 404, body: "" });
    return route.fulfill({ path: f });
  });
  await page.goto("https://brand.local/page.html", { waitUntil: "networkidle" });
  await page.evaluate(() => document.fonts.ready);
  await page.waitForTimeout(300);
  await page.screenshot({ path: out });
  await page.close();
};
if (require.main === module) (async () => {
  const [, , src, out, W, H] = process.argv;
  const b = await chromium.launch();
  await module.exports.render(b, fs.readFileSync(src, "utf8"), out, +W, +H);
  await b.close();
})();
