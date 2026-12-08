// The short link: twosides.co.il/go (Instagram bio, stories, QR, WhatsApp).
// - iPhone with the app installed: iOS opens the app straight from the link (Universal Links, "/go" in
//   /.well-known/apple-app-site-association), so this never runs.
// - iPhone / iPad without the app, or inside an in-app browser that ignores Universal Links: the App Store page
//   (it shows "Open" when the app is installed).
// - Android and computers: the website (the app works fully in the browser; Android is not on Google Play yet).
// - Link previews (WhatsApp, Instagram, iMessage…): a small page with the og tags, never a redirect.
// A plain server redirect: no page in between, no ads, no tracking.
import type { Config } from "@netlify/edge-functions";

// until twosides.co.il answers, the old address (mv.js moves people over, signed in, once it does)
const SITE = "https://shlomigu.github.io/shnei-tzdadim/";
const APP_STORE = "https://apps.apple.com/app/id6830552852";
const BOT = /facebookexternalhit|facebot|whatsapp|twitterbot|telegrambot|slackbot|discordbot|linkedinbot|skypeuripreview|pinterest|googlebot|bingbot|applebot|embedly|vkshare|redditbot/i;

const preview = `<!doctype html><html lang="he" dir="rtl"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>שני צדדים · האפליקציה ליום החתונה</title>
<meta name="description" content="כל צד מצלם את הבוקר שלו, ובחופה הכל נחשף. חינם להורדה.">
<meta property="og:title" content="שני צדדים · האפליקציה ליום החתונה">
<meta property="og:description" content="כל צד מצלם את הבוקר שלו, ובחופה הכל נחשף. חינם להורדה.">
<meta property="og:image" content="${SITE}og.png">
<meta property="og:url" content="https://twosides.co.il/go">
<meta property="og:type" content="website">
<meta name="twitter:card" content="summary_large_image">
<meta name="apple-itunes-app" content="app-id=6830552852">
</head><body><a href="${APP_STORE}">להורדה לאייפון</a> · <a href="${SITE}">לאתר</a></body></html>`;

export default async (req: Request) => {
  const ua = req.headers.get("user-agent") || "";
  if (BOT.test(ua)) return new Response(preview, { headers: { "content-type": "text/html; charset=utf-8", "cache-control": "public, max-age=3600" } });
  const ios = /iPhone|iPad|iPod/i.test(ua);
  // keep campaign tags (utm_…) on the way to the website so visits stay attributed
  const q = new URL(req.url).search;
  const to = ios ? APP_STORE : SITE + q;
  return new Response(null, { status: 302, headers: { location: to, "cache-control": "private, no-store", vary: "user-agent" } });
};

export const config: Config = { path: ["/go", "/go/"] };
