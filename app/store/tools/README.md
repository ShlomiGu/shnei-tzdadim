# Store images · how they are made

Everything here runs the real app (`index.html` from this checkout) in Playwright's Chromium against a **demo wedding
that exists only in the browser**: `mock.js` answers every Supabase call locally, so nothing is read from or written to
the real backend, and no real user appears. Demo couple: נועה & דניאל, demo codes `BRD739` / `GRM482` / `GST215`.

```bash
cd app/store/tools
python3 fetch-demo.py            # demo photos (Unsplash, free licence) -> demo/
node raw.js raw                  # 6 app screens, 390x844 at 3x
node frame.js raw                # framed screenshots -> ../screenshots/ios/6.9, ios/6.5, android/phone
node feat.js ../screenshots/android/feature-graphic.png   # Play feature graphic 1024x500
node shoot.js after              # phone-size checks of every screen, light and dark (390x844)
node cards.js cards              # the canvas cards: table QR card and link-preview card
```

Headlines live in `frame.js` (`SHOTS`). The Play icon (`android/icon-512.png`) is `app/assets/icon-only.png` at 512.

Uploading: App Store with `app/scripts/asc.py screenshots` (mode `screenshots` in `app/release.txt`),
Google Play with `app/scripts/play.py listing-images`. See `app/README-העלאה-לחנויות.md`.
