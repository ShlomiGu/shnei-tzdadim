// Frames the raw app screens for the stores: brand ground, the logo, a Hebrew headline, the real screen in a plain phone.
// node frame.js RAW_DIR OUT_ROOT
const { chromium } = require("playwright");
const fs = require("fs"), path = require("path");
const { execFileSync } = require("child_process");
const { render } = require("./render.js");
const [raw, outRoot] = [process.argv[2] || "raw", process.argv[3] || path.resolve(__dirname, "../screenshots")];
const SHOTS = [
  ["1-home", "01-two-sides", "שני צדדים, יום אחד", "חבורת החתן וחבורת הכלה, כל אחת מצלמת לעצמה", "groom"],
  ["2-teasers", "02-teasers", "טיזרים מטושטשים", "רמזים קטנים לצד השני, בלי לגלות הכל", "bride"],
  ["3-reveal", "03-reveal", "והכל נחשף בחופה", "ברגע אחד שני האלבומים נפתחים לכולם", "gold"],
  ["4-album", "04-shared-album", "אלבום משותף אחד", "כל התמונות משני הצדדים, במקום אחד", "groom"],
  ["5-schedule", "05-schedule", "הלו״ז של היום", "מה קורה ומתי, לכל צד ולכולם", "bride"],
  ["6-tasks", "06-photo-tasks", "משימות צילום", "כדי שאף רגע חשוב לא יתפספס", "gold"],
];
const SIZES = [
  ["ios/6.9", 1320, 2868],
  ["ios/6.5", 1284, 2778],
  ["android/phone", 1080, 1920],
];
const TINT = { groom: "rgba(34,104,108,.10)", bride: "rgba(178,72,106,.10)", gold: "rgba(154,116,38,.12)" };
function page(W, H, img, title, sub, tint, android) {
  const u = W / 1320;                       // layout unit: 1 at the 6.9" width
  const short = H / W < 1.9;                // Play's 16:9 frame has less room for the phone
  const top = (short ? 90 : 170) * u, logo = (short ? 92 : 120) * u, tSize = (short ? 96 : 116) * u, sSize = (short ? 42 : 50) * u;
  const textH = logo + tSize * 1.15 + sSize * 1.5 + 40 * u;
  const phoneTop = top + textH + (short ? 56 : 90) * u;
  const bez = 22 * u, sbar = 132, scr = 2532 + sbar;        // raw screens: 1170 x 2532, plus a status bar strip
  const avail = H - phoneTop + (short ? 0 : -110 * u);      // the phone may run off the bottom edge on Play's frame
  const pw = Math.min(W * (short ? .74 : .80), (avail - 2 * bez) * 1170 / scr + 2 * bez);
  const sw = pw - 2 * bez, k = sw / 1170, sh = scr * k;
  return `<!doctype html><html lang="he" dir="rtl"><head><meta charset="utf-8">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Bona+Nova:wght@400&family=Rubik:wght@400;500;600&display=swap">
<style>
html,body{margin:0;width:${W}px;height:${H}px;overflow:hidden}
body{position:relative;background:
  radial-gradient(60% 34% at 50% ${short ? 22 : 18}%, rgba(255,255,255,.95) 0%, rgba(255,255,255,0) 100%),
  radial-gradient(90% 60% at 50% 100%, ${TINT[tint]} 0%, rgba(0,0,0,0) 70%),
  linear-gradient(180deg,#F8F4F6 0%,#F6F2F4 45%,#EFE6EB 100%);color:#241821;text-align:center}
.head{position:absolute;top:${top}px;left:0;right:0;display:flex;flex-direction:column;align-items:center}
.head img{width:${logo}px;height:${logo}px;margin-bottom:${8 * u}px}
h1{font:400 ${tSize}px/1.08 "Bona Nova",serif;margin:0;letter-spacing:0}
.rule{width:${70 * u}px;height:${3 * u}px;background:#9A7426;opacity:.75;border-radius:9px;margin:${22 * u}px 0 ${20 * u}px}
p{font:400 ${sSize}px/1.35 "Rubik",sans-serif;color:#6A5D66;margin:0;max-width:${W * .84}px}
.phone{position:absolute;top:${phoneTop}px;left:${(W - pw) / 2}px;width:${pw}px;padding:${bez}px;border-radius:${110 * u}px;background:#241821;
  box-shadow:0 ${50 * u}px ${110 * u}px rgba(36,24,33,.22),0 ${12 * u}px ${30 * u}px rgba(36,24,33,.16),inset 0 0 0 ${3 * u}px #3A2D3D}
.screen{position:relative;width:${sw}px;height:${sh}px;border-radius:${90 * u}px;overflow:hidden;background:#F6F2F4}
.sb{height:${sbar * k}px;display:flex;align-items:center;justify-content:space-between;direction:ltr;padding:0 ${70 * k * 3}px 0 ${78 * k * 3}px;font:600 ${46 * k}px "Rubik",sans-serif;color:#241821}
.sb i{display:inline-block;vertical-align:middle;margin-left:${12 * k}px}
.bars{width:${50 * k}px;height:${32 * k}px;background:linear-gradient(90deg,#241821 0 18%,transparent 18% 27%,#241821 27% 45%,transparent 45% 54%,#241821 54% 72%,transparent 72% 81%,#241821 81%);clip-path:polygon(0 100%,100% 0,100% 100%)}
.bat{width:${68 * k}px;height:${32 * k}px;border:${4 * k}px solid #241821;border-radius:${9 * k}px;box-sizing:border-box;padding:${3 * k}px}
.bat b{display:block;height:100%;width:80%;background:#241821;border-radius:${3 * k}px}
.screen img{display:block;width:${sw}px;height:${2532 * k}px}
.island{position:absolute;top:${30 * k}px;left:50%;transform:translateX(-50%);width:${(android ? 84 : 370) * k}px;height:${(android ? 84 : 108) * k}px;border-radius:${60 * k}px;background:#120D14;${android ? `top:${24 * k}px` : ""}}
</style></head><body>
<div class="head"><img src="/logo-mark.svg" alt=""><h1>${title}</h1><div class="rule"></div><p>${sub}</p></div>
<div class="phone"><div class="screen"><div class="sb"><span>21:13</span><span><i class="bars"></i><i class="bat"><b></b></i></span></div><img src="/raw.png" alt=""><div class="island"></div></div></div>
</body></html>`;
}
(async () => {
  const b = await chromium.launch();
  for (const [dir, W, H] of SIZES) {
    const od = path.join(outRoot, dir); fs.mkdirSync(od, { recursive: true });
    for (const [src, name, title, sub, tint] of SHOTS) {
      const out = path.join(od, `${name}.png`);
      await render(b, page(W, H, null, title, sub, tint, dir.startsWith("android")), out, W, H, { "/raw.png": path.resolve(raw, `${src}.png`) });
      // App Store and Play want opaque images: flatten to RGB
      execFileSync("python3", ["-c", "import sys;from PIL import Image;Image.open(sys.argv[1]).convert('RGB').save(sys.argv[1],optimize=True)", out]);
    }
  }
  await b.close();
})();
