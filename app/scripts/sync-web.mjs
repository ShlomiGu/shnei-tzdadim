// Copies the live web app (../site, or the files already in www) into www/ for the native shells.
import { cpSync, existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
const src = process.env.SITE_DIR || "../shnei-tzdadim/site";
if (existsSync(src)) {
  mkdirSync("www", { recursive: true });
  // the web app is app.html in the repo (index.html there is the landing page)
  cpSync(existsSync(`${src}/app.html`) ? `${src}/app.html` : `${src}/index.html`, "www/index.html");
  for (const f of ["logo-mark.svg", "venues.json", "manifest.json", "privacy.html", "terms.html", "contact.html", "og.png", "icon-180.png", "icon-192.png", "icon-512.png"])
    if (existsSync(`${src}/${f}`)) cpSync(`${src}/${f}`, `www/${f}`);
  // third-party libraries are served from the app itself, not from a CDN
  if (existsSync(`${src}/vendor`)) cpSync(`${src}/vendor`, "www/vendor", { recursive: true });
  // the logo in layers, for the animated logo in the recap video (same origin, so the recording canvas stays clean)
  if (existsSync(`${src}/brand/recap`)) cpSync(`${src}/brand/recap`, "www/brand/recap", { recursive: true });
}
// Capacitor injects window.Capacitor; nothing else to change: the page detects it at runtime.
let html = readFileSync("www/index.html", "utf8");
if (!html.includes("capacitor-native")) {
  html = html.replace("<head>", '<head>\n<meta name="capacitor-native" content="1">');
  writeFileSync("www/index.html", html);
}
console.log("www/ ready");
