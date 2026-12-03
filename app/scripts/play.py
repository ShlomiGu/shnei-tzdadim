#!/usr/bin/env python3
"""Google Play helper for the Android release workflow.

  play.py upload AAB TRACK  -> uploads the app bundle and releases it on the track (internal / production)
  play.py products          -> makes sure the in-app products exist and are active (Hebrew text, price in ILS)
  play.py listing-images [DIR] -> replaces the store listing images (Hebrew listing) with the files in DIR
                               (default ../store/screenshots/android): phone/*.png, feature-graphic.png, icon-512.png.
                               Only the images change: no bundle, no release, no text.

Needs env: PLAY_SA_JSON (service account key JSON with access to the app in Play Console)
"""
import json, os, sys, time, urllib.request, urllib.error, urllib.parse
import jwt  # pip install pyjwt[crypto]

PKG = os.environ.get("PACKAGE", "com.shneitzdadim.app")
API = "https://androidpublisher.googleapis.com/androidpublisher/v3/applications/" + PKG
UPLOAD = "https://androidpublisher.googleapis.com/upload/androidpublisher/v3/applications/" + PKG
_tok = {"v": None}

# product id -> (Hebrew title, Hebrew description, price in ILS micros)
PRODUCTS = {
    "com.shneitzdadim.app.pass": ("החבילה המלאה לחתונה", "צילומים בלי הגבלה והאלבום נשמר לתמיד", 99_900_000),
    "com.shneitzdadim.app.pass129": ("החבילה המלאה לחתונה", "צילומים בלי הגבלה והאלבום נשמר לתמיד", 129_900_000),
    "com.shneitzdadim.app.keep": ("שמירת האלבום לתמיד", "התמונות המקוריות לא עוברות לארכיון", 59_900_000),
    "com.shneitzdadim.app.storage5": ("עוד 5GB לחתונה", "עוד מקום לתמונות ולסרטונים של החתונה", 29_900_000),
}


def token():
    if not _tok["v"]:
        sa = json.loads(os.environ["PLAY_SA_JSON"])
        now = int(time.time())
        assertion = jwt.encode({"iss": sa["client_email"], "scope": "https://www.googleapis.com/auth/androidpublisher",
                                "aud": "https://oauth2.googleapis.com/token", "iat": now, "exp": now + 3600},
                               sa["private_key"], algorithm="RS256")
        body = urllib.parse.urlencode({"grant_type": "urn:ietf:params:oauth:grant-type:jwt-bearer", "assertion": assertion}).encode()
        with urllib.request.urlopen(urllib.request.Request("https://oauth2.googleapis.com/token", data=body), timeout=60) as r:
            _tok["v"] = json.loads(r.read())["access_token"]
    return _tok["v"]


def call(method, url, body=None, raw=None, ctype="application/json"):
    data = raw if raw is not None else (json.dumps(body).encode() if body is not None else None)
    req = urllib.request.Request(url, method=method, data=data,
                                 headers={"Authorization": "Bearer " + token(), "Content-Type": ctype})
    try:
        with urllib.request.urlopen(req, timeout=600) as r:
            t = r.read()
            return r.status, (json.loads(t) if t else {})
    except urllib.error.HTTPError as e:
        t = e.read()
        try:
            return e.code, json.loads(t)
        except Exception:
            return e.code, {"error": {"message": t.decode(errors="replace")[:500]}}


def must(method, url, body=None, what="", **kw):
    st, d = call(method, url, body, **kw)
    if st >= 300:
        msg = (d.get("error") or {}).get("message", "")
        print(f"::error title={what}::HTTP {st} {msg}")
        sys.exit(1)
    return d


def upload(aab, track):
    edit = must("POST", f"{API}/edits", {}, what="open edit")["id"]
    b = must("POST", f"{UPLOAD}/edits/{edit}/bundles?uploadType=media", raw=open(aab, "rb").read(),
             ctype="application/octet-stream", what="upload bundle")
    vc = b["versionCode"]
    print(f"uploaded versionCode {vc}")
    must("PUT", f"{API}/edits/{edit}/tracks/{track}", {"track": track, "releases": [{
        "versionCodes": [str(vc)], "status": "completed",
        "releaseNotes": [{"language": "iw-IL", "text": os.environ.get("NOTES", "לוגו ועיצוב חדשים, והחבילה המלאה לחתונה")[:500]}]}]},
        what="set track")
    st, d = call("POST", f"{API}/edits/{edit}:commit")
    if st >= 300 and "changesNotSentForReview" in json.dumps(d):
        st, d = call("POST", f"{API}/edits/{edit}:commit?changesNotSentForReview=true")
    if st >= 300:
        print(f"::error title=commit::HTTP {st} {(d.get('error') or {}).get('message', '')}")
        sys.exit(1)
    print(f"::notice title=Google Play::versionCode {vc} released on the {track} track")


def products():
    for sku, (title, desc, micros) in PRODUCTS.items():
        body = {"packageName": PKG, "sku": sku, "status": "active", "purchaseType": "managedUser",
                "defaultPrice": {"priceMicros": str(micros), "currency": "ILS"},
                "defaultLanguage": "iw-IL",
                "listings": {"iw-IL": {"title": title, "description": desc}}}
        st, d = call("GET", f"{API}/inappproducts/{sku}")
        if st == 200:
            st, d = call("PUT", f"{API}/inappproducts/{sku}?autoConvertMissingPrices=true", body)
            what = "updated"
        else:
            st, d = call("POST", f"{API}/inappproducts?autoConvertMissingPrices=true", body)
            what = "created"
        if st >= 300:
            print(f"::warning title={sku}::HTTP {st} {(d.get('error') or {}).get('message', '')}")
        else:
            print(f"::notice title=In-app product::{sku} {what}")


LANG = os.environ.get("PLAY_LANG", "iw-IL")


def listing_images(folder=None):
    folder = folder or os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "store", "screenshots", "android")
    phone = os.path.join(folder, "phone")
    shots = sorted(os.path.join(phone, f) for f in os.listdir(phone) if f.lower().endswith(".png"))[:8] if os.path.isdir(phone) else []
    groups = [("phoneScreenshots", shots), ("featureGraphic", [os.path.join(folder, "feature-graphic.png")]),
              ("icon", [os.path.join(folder, "icon-512.png")])]
    groups = [(t, [f for f in fs if os.path.exists(f)]) for t, fs in groups]
    if not any(fs for _, fs in groups):
        print(f"::error::No images in {folder}"); sys.exit(1)
    edit = must("POST", f"{API}/edits", {}, what="open edit")["id"]
    for kind, files in groups:
        if not files:
            continue
        must("DELETE", f"{API}/edits/{edit}/listings/{LANG}/{kind}", what=f"clear {kind}")
        for f in files:
            must("POST", f"{UPLOAD}/edits/{edit}/listings/{LANG}/{kind}?uploadType=media", raw=open(f, "rb").read(),
                 ctype="image/png", what=f"upload {os.path.basename(f)}")
        print(f"::notice title=Google Play {LANG}::{kind}: {len(files)} uploaded")
    st, d = call("POST", f"{API}/edits/{edit}:commit")
    if st >= 300 and "changesNotSentForReview" in json.dumps(d):
        st, d = call("POST", f"{API}/edits/{edit}:commit?changesNotSentForReview=true")
    if st >= 300:
        print(f"::error title=commit::HTTP {st} {(d.get('error') or {}).get('message', '')}")
        sys.exit(1)
    print("::notice title=Google Play::listing images replaced (Play reviews listing changes before they show)")


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    if cmd == "upload":
        upload(sys.argv[2], sys.argv[3] if len(sys.argv) > 3 else "internal")
    elif cmd == "products":
        products()
    elif cmd == "listing-images":
        listing_images(sys.argv[2] if len(sys.argv) > 2 else None)
    else:
        print(__doc__)
        sys.exit(2)
