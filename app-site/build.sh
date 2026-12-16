#!/usr/bin/env bash
# Builds the web app site for app.twosides.co.il (Cloudflare Pages: build command "bash app-site/build.sh", output "_app").
# The landing page and guides stay on twosides.co.il (GitHub Pages, from the same repo).
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=_app
rm -rf "$OUT" && mkdir -p "$OUT"
cp app.html "$OUT/index.html"
for f in album.html manifest.json sw.js icon-180.png icon-192.png icon-512.png logo-mark.svg og.png venues.json; do
  cp "$f" "$OUT/"
done
for d in vendor brand music songs; do
  cp -R "$d" "$OUT/"
done
cp app-site/_headers app-site/_redirects app-site/robots.txt "$OUT/"
echo "app site ready: $(find "$OUT" -type f | wc -l) files"
