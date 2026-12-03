# Before | after pairs, light and dark, for the PR: one image per screen under app/store/review/
import os, sys
from PIL import Image, ImageDraw, ImageFont
SP = os.path.dirname(os.path.abspath(__file__))   # run shoot.js (before, after) and cards.js (cards-before, cards-after) here first
OUT = sys.argv[1]
os.makedirs(OUT, exist_ok=True)
F = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
font = ImageFont.truetype(F, 22) if os.path.exists(F) else ImageFont.load_default()
SCREENS = ["home", "home-revealed", "reveal", "offline", "album", "teasers", "schedule", "tasks", "landing",
           "album-page", "privacy", "terms", "contact", "monitor"]
for n in SCREENS:
    tiles = []
    for mode in ("light", "dark"):
        for when in ("before", "after"):
            f = f"{SP}/{when}/{n}-{mode}.png"
            if os.path.exists(f):
                tiles.append((f"{when} · {mode}", Image.open(f).convert("RGB")))
    if not tiles: continue
    w, h = tiles[0][1].size
    sheet = Image.new("RGB", (len(tiles) * (w + 16) + 16, h + 60), "#2B2230")
    d = ImageDraw.Draw(sheet)
    for i, (label, im) in enumerate(tiles):
        x = 16 + i * (w + 16)
        d.text((x, 18), label, fill="#F1DCA8" if label.startswith("after") else "#B9A9B5", font=font)
        sheet.paste(im, (x, 52))
    sheet.save(f"{OUT}/{n}.png", optimize=True)
    print(n)
# canvas cards
pairs = [("table-card-logo", "table-logo.png"), ("table-card-photo", "table-cover.png"), ("share-card", "share-card.jpg")]
for name, f in pairs:
    a, b = Image.open(f"{SP}/cards-before/{f}").convert("RGB"), Image.open(f"{SP}/cards-after/{f}").convert("RGB")
    k = 600 / a.width
    a, b = a.resize((600, int(a.height * k))), b.resize((600, int(b.height * k)))
    s = Image.new("RGB", (1248, a.height + 60), "#2B2230"); d = ImageDraw.Draw(s)
    d.text((16, 18), "before", fill="#B9A9B5", font=font); d.text((632, 18), "after", fill="#F1DCA8", font=font)
    s.paste(a, (16, 52)); s.paste(b, (632, 52)); s.save(f"{OUT}/{name}.png", optimize=True)
    print(name)
