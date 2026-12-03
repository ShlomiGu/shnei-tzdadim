#!/usr/bin/env python3
"""Downloads the demo-wedding photos used in the store screenshots into ./demo and writes demo/meta.json.

The photos are from Unsplash (free to use, commercial use included, no attribution required:
https://unsplash.com/license). They are only used as the demo wedding "נועה & דניאל" in the store images;
no real wedding and no real user data appear anywhere.
"""
import base64, io, json, os, urllib.request
from PIL import Image

IDS = """1460978812857-470ed1c77af0 1464366400600-7168b8af9bc3 1465495976277-4387d4b0b4c6 1469371670807-013ccf25f16a
1507504031003-b417219a0fde 1511285560929-80b456fea0bc 1515934751635-c81c6bc9a2d8 1519225421980-715cb0215aed
1519741497674-611481863552 1520854221256-17451cc331bf 1522673607200-164d1b6ce486 1525258946800-98cfd641d0de
1527529482837-4698179dc6ce 1529636798458-92182e662485 1530023367847-a683933f4172 1532712938310-34cb3982ef74
1537633552985-df8429e8048b 1544078751-58fee2d8a03b 1546032996-6dfacbacbf3f 1583939003579-730e3918a45a
1591604466107-ec97de577aff 1606800052052-a08af7148866""".split()

here = os.path.join(os.path.dirname(os.path.abspath(__file__)), "demo")
os.makedirs(here, exist_ok=True)
meta = {}
for i in IDS:
    f = os.path.join(here, f"u{i}.jpg")
    if not os.path.exists(f):
        urllib.request.urlretrieve(f"https://images.unsplash.com/photo-{i}?w=1200&q=80&fm=jpg", f)
    im = Image.open(f).convert("RGB")
    t = im.copy(); t.thumbnail((420, 420)); t.save(os.path.join(here, f"t{i}.jpg"), quality=82)
    b = im.copy(); b.thumbnail((24, 24)); buf = io.BytesIO(); b.save(buf, "JPEG", quality=60)
    meta[i] = {"w": im.width, "h": im.height, "blur": "data:image/jpeg;base64," + base64.b64encode(buf.getvalue()).decode()}
json.dump(meta, open(os.path.join(here, "meta.json"), "w"))
print(f"{len(meta)} demo photos in {here}")
