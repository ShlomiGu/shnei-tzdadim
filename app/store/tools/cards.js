// Renders the canvas cards (table QR card, link-preview card) from a test copy of index.html that exposes them.
const { chromium } = require("playwright");
const fs = require("fs"), path = require("path");
const { setup } = require("./mock.js");
const ROOT = process.env.ROOT || path.resolve(__dirname, "../../.."), out = process.argv[2];
(async () => {
  fs.mkdirSync(out, { recursive: true });
  const b = await chromium.launch();
  for (const revealed of [false, true]) {
    const page = await b.newPage({ viewport: { width: 390, height: 844 } });
    page.on("pageerror", e => console.log("err", e.message));
    await page.route("https://app.local/**", route => {
      const u = new URL(route.request().url()); const f = path.join(ROOT, decodeURIComponent(u.pathname));
      if (!fs.existsSync(f)) return route.fulfill({ status: 404, body: "" });
      if (f.endsWith("index.html")) {
        let h = fs.readFileSync(f, "utf8"); const i = h.lastIndexOf("})();\n</script>");
        h = h.slice(0, i) + "window.__t = { tableCard, shareCardBlob };\n" + h.slice(i);
        return route.fulfill({ body: h, contentType: "text/html" });
      }
      return route.fulfill({ path: f });
    });
    await setup(page, { revealed, seenReveal: true });
    await page.goto("https://app.local/index.html#home", { waitUntil: "networkidle" });
    await page.waitForTimeout(1200);
    const res = await page.evaluate(async () => {
      const toUrl = blob => new Promise(r => { const fr = new FileReader(); fr.onload = () => r(fr.result); fr.readAsDataURL(blob); });
      const t = await window.__t.tableCard();
      const im = new Image(); im.crossOrigin = "anonymous"; im.src = document.querySelector(".mosaic img, img.tile, .tile img")?.src || "";
      let s = null; try { await im.decode(); const sz = Math.min(im.naturalWidth, im.naturalHeight); s = await toUrl(await window.__t.shareCardBlob(im, { x: 0, y: 0, s: sz })); } catch (e) { s = String(e); }
      return { t: await toUrl(t), s };
    });
    fs.writeFileSync(`${out}/table-${revealed ? "cover" : "logo"}.png`, Buffer.from(res.t.split(",")[1], "base64"));
    if (res.s && res.s.startsWith("data:")) fs.writeFileSync(`${out}/share-card.jpg`, Buffer.from(res.s.split(",")[1], "base64")); else console.log("share:", res.s);
    await page.close();
  }
  await b.close();
})();
