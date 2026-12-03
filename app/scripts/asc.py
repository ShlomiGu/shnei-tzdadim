#!/usr/bin/env python3
"""App Store Connect helper for the release workflow.

  asc.py team               -> prints the Team ID (seedId) of the registered bundle id
  asc.py capability NAME    -> makes sure the App ID has a capability (e.g. PUSH_NOTIFICATIONS)
  asc.py iaps               -> makes sure the in-app purchases exist (consumables, Hebrew text, price in ILS,
                               every territory, review screenshot) and sends new ones to review with the next version
  asc.py submit BUILD_NUM   -> waits for the uploaded build to finish processing,
                               attaches it to the editable App Store version and
                               submits that version for App Review.
  asc.py screenshots [DIR]  -> replaces the iPhone screenshots of the App Store version being prepared with the
                               files in DIR (default ../store/screenshots/ios): 6.9/*.png and 6.5/*.png, in name order.
                               Only the listing images change: no build, no submission, no other text.

Needs env: ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_PATH, BUNDLE_ID, APP_VERSION
"""
import json, os, sys, time, urllib.request, urllib.error
import jwt  # pip install pyjwt[crypto]

API = "https://api.appstoreconnect.apple.com"
BUNDLE_ID = os.environ.get("BUNDLE_ID", "com.shneitzdadim.app")
APP_VERSION = os.environ.get("APP_VERSION", "1.0")
_tok = {"v": None, "t": 0}


def token():
    if not _tok["v"] or time.time() - _tok["t"] > 900:
        key = open(os.environ["ASC_KEY_PATH"]).read()
        now = int(time.time())
        _tok["v"] = jwt.encode({"iss": os.environ["ASC_ISSUER_ID"], "iat": now, "exp": now + 1200,
                                "aud": "appstoreconnect-v1"}, key, algorithm="ES256",
                               headers={"kid": os.environ["ASC_KEY_ID"], "typ": "JWT"})
        _tok["t"] = now
    return _tok["v"]


def call(method, path, body=None, ok=(200, 201, 204)):
    req = urllib.request.Request(API + path, method=method,
                                 data=json.dumps(body).encode() if body is not None else None,
                                 headers={"Authorization": "Bearer " + token(), "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(req, timeout=60) as r:
            raw = r.read()
            return r.status, (json.loads(raw) if raw else {})
    except urllib.error.HTTPError as e:
        raw = e.read()
        data = json.loads(raw) if raw else {}
        if e.code in ok:
            return e.code, data
        return e.code, data


def report(st, data, what):
    # every reason Apple gives becomes its own annotation, readable on the run page without signing in
    print(f"\n::error::{what} failed (HTTP {st})")
    for err in data.get("errors", []):
        line = f"{err.get('code', '')}: {err.get('title', '')} | {err.get('detail', '')}".replace("\n", " ")
        print(f"::error title={what}::{line[:900]}")
        for sub in (err.get("meta") or {}).get("associatedErrors", {}).values():
            for x in sub:
                l2 = f"{x.get('code', '')}: {x.get('title', '')} | {x.get('detail', '')}".replace("\n", " ")
                print(f"::error title=missing::{l2[:900]}")


def must(method, path, body=None, what=""):
    st, data = call(method, path, body)
    if st >= 300:
        report(st, data, what or path)
        sys.exit(1)
    return data


def app_id():
    d = must("GET", f"/v1/apps?filter[bundleId]={BUNDLE_ID}", what="find app")
    apps = [a for a in d["data"] if a["attributes"]["bundleId"] == BUNDLE_ID]
    if not apps:
        print(f"::error::No app with bundle id {BUNDLE_ID} in App Store Connect. Create it first (My Apps -> + -> New App).")
        sys.exit(1)
    return apps[0]["id"]


def team():
    d = must("GET", f"/v1/bundleIds?filter[identifier]={BUNDLE_ID}", what="find bundle id")
    for b in d["data"]:
        if b["attributes"]["identifier"] == BUNDLE_ID:
            print(b["attributes"]["seedId"])
            return
    print(f"::error::Bundle id {BUNDLE_ID} is not registered (developer.apple.com -> Identifiers).", file=sys.stderr)
    sys.exit(1)


def capability(kind):
    d = must("GET", f"/v1/bundleIds?filter[identifier]={BUNDLE_ID}&include=bundleIdCapabilities&limit=5", what="find bundle id")
    b = next((x for x in d["data"] if x["attributes"]["identifier"] == BUNDLE_ID), None)
    if not b:
        print(f"::error::Bundle id {BUNDLE_ID} is not registered."); sys.exit(1)
    have = [x["attributes"]["capabilityType"] for x in d.get("included", []) if x["type"] == "bundleIdCapabilities"]
    if kind in have:
        print(f"{kind}: already on"); return
    st, data = call("POST", "/v1/bundleIdCapabilities", {"data": {"type": "bundleIdCapabilities",
                    "attributes": {"capabilityType": kind},
                    "relationships": {"bundleId": {"data": {"type": "bundleIds", "id": b["id"]}}}}})
    if st >= 300:
        report(st, data, f"enable {kind}")
        print(f"::warning::Could not turn on {kind} for the App ID; Xcode will try during signing.")
        return
    print(f"{kind}: turned on")


def status():
    aid = app_id()
    d = must("GET", f"/v1/apps/{aid}/appStoreVersions?filter[platform]=IOS&limit=5&include=build", what="versions")
    builds = {b["id"]: b["attributes"].get("version") for b in d.get("included", []) if b["type"] == "builds"}
    for v in d["data"]:
        a = v["attributes"]
        bid = ((v.get("relationships") or {}).get("build") or {}).get("data") or {}
        print(f"::notice title=Version {a['versionString']}::{a.get('appStoreState')} | {a.get('appVersionState')} | build {builds.get(bid.get('id'), '-')}")
    s = must("GET", f"/v1/reviewSubmissions?filter[app]={aid}&filter[platform]=IOS&limit=10", what="submissions")
    for x in s["data"]:
        a = x["attributes"]
        print(f"::notice title=Submission {x['id'][:8]}::{a.get('state')} | submitted {a.get('submittedDate')}")


def cancel_waiting(aid):
    """Pull this version back from the review queue (e.g. to add the in-app purchases), and wait until it can be edited."""
    d = must("GET", f"/v1/reviewSubmissions?filter[app]={aid}&filter[platform]=IOS&filter[state]=WAITING_FOR_REVIEW,IN_REVIEW&limit=5", what="waiting submissions")
    for x in d["data"]:
        st, r = call("PATCH", f"/v1/reviewSubmissions/{x['id']}", {"data": {"type": "reviewSubmissions", "id": x["id"], "attributes": {"canceled": True}}})
        print(f"::notice title=Pulled back::submission {x['id'][:8]} (HTTP {st})")
        if st >= 300:
            report(st, r, "cancel submission")
    for _ in range(30):
        v = must("GET", f"/v1/apps/{aid}/appStoreVersions?filter[platform]=IOS&filter[versionString]={APP_VERSION}&limit=1", what="version state")
        state = v["data"][0]["attributes"]["appStoreState"] if v["data"] else None
        print(f"  version {APP_VERSION}: {state}", flush=True)
        if state in ("PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED", "INVALID_BINARY"):
            return
        time.sleep(20)


def attach_iaps(aid, sid):
    """Put every in-app purchase that waits for review into the review submission, next to the version
    (Apple accepts the first consumable only this way). Returns the ids that could not be attached."""
    d = must("GET", f"/v1/apps/{aid}/inAppPurchasesV2?limit=200", what="list in-app purchases")
    have = must("GET", f"/v1/reviewSubmissions/{sid}/items?limit=200", what="submission items")
    failed = []
    for x in d["data"]:
        pid, state, iid = x["attributes"]["productId"], x["attributes"].get("state"), x["id"]
        if state not in ("READY_TO_SUBMIT", "DEVELOPER_ACTION_NEEDED", "REJECTED"):
            continue
        vs = must("GET", f"/v2/inAppPurchases/{iid}/versions?limit=50", what=f"versions of {pid}")
        live = [v for v in vs.get("data", []) if (v.get("attributes") or {}).get("state") not in ("APPROVED", "ACCEPTED", "REPLACED_WITH_NEW_VERSION")]
        if live:
            vid = live[0]["id"]
        else:
            st, r = call("POST", "/v1/inAppPurchaseVersions", {"data": {"type": "inAppPurchaseVersions",
                         "relationships": {"inAppPurchase": {"data": {"type": "inAppPurchases", "id": iid}}}}})
            if st >= 300:
                import re
                m = re.search(r"inflight version with id '([^']+)'", json.dumps(r))
                if not m:
                    report(st, r, f"version of {pid}"); failed.append(pid); continue
                vid = m.group(1)
            else:
                vid = r["data"]["id"]
        if vid in json.dumps(have):
            print(f"  {pid}: already in the submission"); continue
        st, r = call("POST", "/v1/reviewSubmissionItems", {"data": {"type": "reviewSubmissionItems", "relationships": {
                     "reviewSubmission": {"data": {"type": "reviewSubmissions", "id": sid}},
                     "inAppPurchaseVersion": {"data": {"type": "inAppPurchaseVersions", "id": vid}}}}})
        if st >= 300:
            report(st, r, f"add {pid} to the submission"); failed.append(pid)
        else:
            print(f"::notice title=In-app purchase::{pid} goes to App Review with version {APP_VERSION}")
    return failed


def submit(build_num):
    aid = app_id()
    if build_num == "resubmit":
        cancel_waiting(aid)
        build_num = "latest"
    if build_num == "latest":
        d = must("GET", f"/v1/builds?filter[app]={aid}&filter[preReleaseVersion.version]={APP_VERSION}&sort=-uploadedDate&limit=1", what="latest build")
        if not d["data"]:
            print("::error::No uploaded build for this version yet."); sys.exit(1)
        build_num = d["data"][0]["attributes"]["version"]
    print(f"app {aid}, waiting for build {APP_VERSION} ({build_num}) to finish processing…", flush=True)
    build = None
    for i in range(90):  # up to ~60 minutes
        d = must("GET", f"/v1/builds?filter[app]={aid}&filter[version]={build_num}"
                         f"&filter[preReleaseVersion.version]={APP_VERSION}&limit=5", what="list builds")
        if d["data"]:
            build = d["data"][0]
            state = build["attributes"]["processingState"]
            print(f"  build state: {state}", flush=True)
            if state == "VALID":
                break
            if state in ("FAILED", "INVALID"):
                print("::error::Apple rejected the build while processing. Check the email Apple sent.")
                sys.exit(1)
        else:
            print("  not visible yet", flush=True)
        time.sleep(40)
    else:
        print("::error::Build did not finish processing within an hour. Re-run with 'submit only'.")
        sys.exit(1)
    bid = build["id"]
    # a new build for a version that is already waiting at Apple: pull it back first, then it goes in again with this build
    v = must("GET", f"/v1/apps/{aid}/appStoreVersions?filter[platform]=IOS&filter[versionString]={APP_VERSION}&limit=1", what="version state")
    if v["data"] and v["data"][0]["attributes"]["appStoreState"] in ("WAITING_FOR_REVIEW", "IN_REVIEW"):
        cancel_waiting(aid)

    if build["attributes"].get("usesNonExemptEncryption") is None:
        must("PATCH", f"/v1/builds/{bid}", {"data": {"type": "builds", "id": bid,
             "attributes": {"usesNonExemptEncryption": False}}}, what="export compliance")

    ensure_version(aid)
    d = must("GET", f"/v1/apps/{aid}/appStoreVersions?filter[platform]=IOS&limit=20", what="list versions")
    editable = ("PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED", "INVALID_BINARY")
    vers = [v for v in d["data"] if v["attributes"]["appStoreState"] in editable]
    if not vers:
        states = ", ".join(f'{v["attributes"]["versionString"]}={v["attributes"]["appStoreState"]}' for v in d["data"])
        print(f"::error::No editable App Store version. Current: {states or 'none'}")
        sys.exit(1)
    v = next((x for x in vers if x["attributes"]["versionString"] == APP_VERSION), vers[0])
    vid = v["id"]
    print(f"version {v['attributes']['versionString']} ({v['attributes']['appStoreState']})")

    must("PATCH", f"/v1/appStoreVersions/{vid}/relationships/build",
         {"data": {"type": "builds", "id": bid}}, what="attach build to version")
    print(f"::notice title=Build attached::{APP_VERSION} ({build_num}) is now the build of version {v['attributes']['versionString']}")

    # every submission of the app, so the run page shows where things stand
    d = must("GET", f"/v1/reviewSubmissions?filter[app]={aid}&filter[platform]=IOS&limit=20", what="list submissions")
    subs = d["data"]
    for x in subs:
        print(f"::notice title=submission {x['id'][:8]}::{x['attributes'].get('state')} submitted={x['attributes'].get('submittedDate')}")
    # one that already holds this version and can still be sent (e.g. after Apple asked for more information)
    for x in subs:
        st_ = x["attributes"].get("state")
        it = must("GET", f"/v1/reviewSubmissions/{x['id']}/items?include=appStoreVersion", what="submission items")
        has = any(((i.get("relationships") or {}).get("appStoreVersion") or {}).get("data", {}) and
                  i["relationships"]["appStoreVersion"]["data"]["id"] == vid for i in it.get("data", []))
        if not has:
            continue
        if st_ in ("WAITING_FOR_REVIEW", "IN_REVIEW"):
            print(f"::notice title=Already with Apple::Version {APP_VERSION} is {st_} (submission {x['id'][:8]}), now with build {build_num}.")
            print(f"\nAlready submitted ({st_}). Version {APP_VERSION} build {build_num}.")
            return
        if st_ in ("READY_FOR_REVIEW", "UNRESOLVED_ISSUES"):
            # a draft submission left empty by an earlier attempt would only confuse the page in App Store Connect
            for y in subs:
                if y["id"] != x["id"] and y["attributes"].get("state") == "READY_FOR_REVIEW":
                    yi = must("GET", f"/v1/reviewSubmissions/{y['id']}/items", what="draft items")
                    if not yi.get("data"):
                        call("PATCH", f"/v1/reviewSubmissions/{y['id']}", {"data": {"type": "reviewSubmissions", "id": y["id"], "attributes": {"canceled": True}}})
                        print(f"::notice title=Draft removed::empty submission {y['id'][:8]}")
            # after "Information Needed" every item of the submission has to be marked resolved before it can go back
            for i in it.get("data", []):
                ist = (i.get("attributes") or {}).get("state")
                print(f"::notice title=item {i['id'][:8]}::{ist}")
                if st_ == "UNRESOLVED_ISSUES" and ist not in ("ACCEPTED", "APPROVED", "READY_FOR_REVIEW"):
                    rs, rd = call("PATCH", f"/v1/reviewSubmissionItems/{i['id']}", {"data": {"type": "reviewSubmissionItems", "id": i["id"], "attributes": {"resolved": True}}})
                    if rs >= 300:
                        report(rs, rd, "mark item resolved")
                    else:
                        print(f"::notice title=Resolved::item {i['id'][:8]} ({ist} -> {(rd.get('data') or {}).get('attributes', {}).get('state')})")
            # right after a new build is attached Apple can answer "not ready yet" for a while: keep trying for 5 minutes
            for attempt in range(6):
                st, data = call("PATCH", f"/v1/reviewSubmissions/{x['id']}", {"data": {"type": "reviewSubmissions", "id": x["id"], "attributes": {"submitted": True}}})
                if st < 300:
                    break
                text = json.dumps(data)
                if "not ready to be submitted" in text and attempt < 5:
                    print(f"  not ready yet, trying again in a minute ({attempt + 1})", flush=True)
                    time.sleep(60)
                    continue
                report(st, data, f"resubmit {st_.lower()} submission")
                sys.exit(1)
            print(f"::notice title=Submitted::Version {APP_VERSION} build {build_num} sent to App Review (submission {x['id'][:8]} was {st_}).")
            print(f"\nSubmitted for App Review. Version {APP_VERSION} build {build_num}.")
            return
    # otherwise: an empty open submission we can use, or a new one
    open_ = [x for x in subs if x["attributes"].get("state") == "READY_FOR_REVIEW"]
    if open_:
        sid = open_[0]["id"]
    else:
        sid = must("POST", "/v1/reviewSubmissions", {"data": {"type": "reviewSubmissions",
                   "attributes": {"platform": "IOS"},
                   "relationships": {"app": {"data": {"type": "apps", "id": aid}}}}},
                   what="create review submission")["data"]["id"]

    items = must("GET", f"/v1/reviewSubmissions/{sid}/items", what="list submission items")
    if not items.get("data"):
        st, data = call("POST", "/v1/reviewSubmissionItems", {"data": {"type": "reviewSubmissionItems",
                        "relationships": {"reviewSubmission": {"data": {"type": "reviewSubmissions", "id": sid}},
                                          "appStoreVersion": {"data": {"type": "appStoreVersions", "id": vid}}}}})
        if st >= 300:
            report(st, data, "add version to submission")
            sys.exit(1)

    failed = attach_iaps(aid, sid)
    if failed:
        print(f"::error title=Not submitted::Apple did not accept {', '.join(failed)} through the API. Version {APP_VERSION} waits as a draft: "
              "in App Store Connect open the version, tick them under 'In-App Purchases and Subscriptions', and press 'Add for Review'.")
        sys.exit(1)
    must("PATCH", f"/v1/reviewSubmissions/{sid}", {"data": {"type": "reviewSubmissions", "id": sid,
         "attributes": {"submitted": True}}}, what="submit for review")
    print(f"::notice title=Submitted::Version {APP_VERSION} build {build_num} sent to App Review.")
    print(f"\nSubmitted for App Review. Version {APP_VERSION} build {build_num}.")


# ---------- in-app purchases ----------
# product id -> (reference name, Hebrew name (<=30), Hebrew description (<=45), price in ILS)
IAPS = {
    "com.shneitzdadim.app.pass": ("Full wedding package", "החבילה המלאה לחתונה", "צילומים בלי הגבלה והאלבום נשמר לתמיד", "99.90"),
    "com.shneitzdadim.app.pass129": ("Full wedding package B", "החבילה המלאה לחתונה", "צילומים בלי הגבלה והאלבום נשמר לתמיד", "129.90"),
    "com.shneitzdadim.app.keep": ("Keep the album forever", "שמירת האלבום לתמיד", "התמונות המקוריות לא עוברות לארכיון", "59.90"),
    "com.shneitzdadim.app.storage5": ("5 GB more", "עוד מקום לחתונה", "עוד 5GB לתמונות ולסרטונים של החתונה", "29.90"),
}
IAP_NOTE = ("Consumable, bought for one wedding (the whole wedding gets it, whoever pays). "
            "To test: join the demo wedding from the review notes, open Settings > Keeping the photos and space. "
            "The server (Supabase edge function pay-apple) verifies the signed transaction and updates the wedding.")
SHOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "store", "iap-review.png")


def _upload_screenshot(iid):
    import hashlib
    if not os.path.exists(SHOT):
        print(f"::warning::{SHOT} is missing; add a review screenshot to the in-app purchase in App Store Connect.")
        return
    data = open(SHOT, "rb").read()
    st, d = call("POST", "/v1/inAppPurchaseAppStoreReviewScreenshots", {"data": {"type": "inAppPurchaseAppStoreReviewScreenshots",
                 "attributes": {"fileName": "iap-review.png", "fileSize": len(data)},
                 "relationships": {"inAppPurchaseV2": {"data": {"type": "inAppPurchases", "id": iid}}}}})
    if st >= 300:
        report(st, d, "review screenshot"); return
    sid = d["data"]["id"]
    for op in d["data"]["attributes"].get("uploadOperations") or []:
        chunk = data[op["offset"]:op["offset"] + op["length"]]
        req = urllib.request.Request(op["url"], method=op["method"], data=chunk,
                                     headers={h["name"]: h["value"] for h in op.get("requestHeaders") or []})
        urllib.request.urlopen(req, timeout=120).read()
    st, d = call("PATCH", f"/v1/inAppPurchaseAppStoreReviewScreenshots/{sid}", {"data": {"type": "inAppPurchaseAppStoreReviewScreenshots", "id": sid,
                 "attributes": {"uploaded": True, "sourceFileChecksum": hashlib.md5(data).hexdigest()}}})
    print(f"  review screenshot uploaded: HTTP {st}")
    if st >= 300:
        report(st, d, "commit review screenshot")


def _price(iid, ils):
    # the Israeli price point closest to the wanted price, then a schedule with Israel as the base territory
    url = f"/v2/inAppPurchases/{iid}/pricePoints?filter[territory]=ISR&limit=200"
    best = None
    while url:
        d = must("GET", url, what="price points")
        for pp in d["data"]:
            v = float(pp["attributes"]["customerPrice"])
            if best is None or abs(v - float(ils)) < abs(best[1] - float(ils)):
                best = (pp["id"], v)
        nxt = (d.get("links") or {}).get("next")
        url = nxt.replace(API, "") if nxt else None
    if not best:
        print(f"::warning::No Israeli price point for {iid}"); return
    st, d = call("POST", "/v1/inAppPurchasePriceSchedules", {
        "data": {"type": "inAppPurchasePriceSchedules", "relationships": {
            "inAppPurchase": {"data": {"type": "inAppPurchases", "id": iid}},
            "baseTerritory": {"data": {"type": "territories", "id": "ISR"}},
            "manualPrices": {"data": [{"type": "inAppPurchasePrices", "id": "${p1}"}]}}},
        "included": [{"type": "inAppPurchasePrices", "id": "${p1}", "attributes": {"startDate": None},
                      "relationships": {"inAppPurchasePricePoint": {"data": {"type": "inAppPurchasePricePoints", "id": best[0]}}}}]})
    if st >= 300:
        report(st, d, "price")
    else:
        print(f"  price ₪{best[1]}")


def _availability(iid):
    terr, url = [], "/v1/territories?limit=200"
    while url:
        d = must("GET", url, what="territories")
        terr += [{"type": "territories", "id": t["id"]} for t in d["data"]]
        nxt = (d.get("links") or {}).get("next")
        url = nxt.replace(API, "") if nxt else None
    st, d = call("POST", "/v1/inAppPurchaseAvailabilities", {"data": {"type": "inAppPurchaseAvailabilities",
                 "attributes": {"availableInNewTerritories": True},
                 "relationships": {"inAppPurchase": {"data": {"type": "inAppPurchases", "id": iid}},
                                   "availableTerritories": {"data": terr}}}})
    print(f"  set availability ({len(terr)} territories): HTTP {st}")
    if st >= 300 and st != 409:
        report(st, d, "availability")


def iaps(send=False):
    aid = app_id()
    have, url = {}, f"/v1/apps/{aid}/inAppPurchasesV2?limit=200"
    while url:
        d = must("GET", url, what="list in-app purchases")
        for x in d["data"]:
            have[x["attributes"]["productId"]] = x
        nxt = (d.get("links") or {}).get("next")
        url = nxt.replace(API, "") if nxt else None
    for pid, (ref, name, desc, ils) in IAPS.items():
        x = have.get(pid)
        if not x:
            st, d = call("POST", "/v2/inAppPurchases", {"data": {"type": "inAppPurchases",
                         "attributes": {"name": ref, "productId": pid, "inAppPurchaseType": "CONSUMABLE", "reviewNote": IAP_NOTE},
                         "relationships": {"app": {"data": {"type": "apps", "id": aid}}}}})
            if st >= 300:
                report(st, d, f"create {pid}"); continue
            x = d["data"]
            print(f"::notice title=In-app purchase::created {pid}")
        iid, state = x["id"], x["attributes"].get("state")
        print(f"{pid}: {state}", flush=True)
        if state in (None, "MISSING_METADATA"):
            loc = must("GET", f"/v2/inAppPurchases/{iid}/inAppPurchaseLocalizations", what="localizations")
            print("  texts:", [(l["attributes"].get("locale"), l["attributes"].get("state")) for l in loc["data"]])
            if not any(l["attributes"].get("locale") == "he" for l in loc["data"]):
                st, d = call("POST", "/v1/inAppPurchaseLocalizations", {"data": {"type": "inAppPurchaseLocalizations",
                             "attributes": {"locale": "he", "name": name, "description": desc},
                             "relationships": {"inAppPurchaseV2": {"data": {"type": "inAppPurchases", "id": iid}}}}})
                print(f"  add Hebrew text: HTTP {st}")
                if st >= 300:
                    report(st, d, f"Hebrew text {pid}")
            st, d = call("GET", f"/v2/inAppPurchases/{iid}/iapPriceSchedule?include=manualPrices")
            has_price = st < 300 and any(x.get("type") == "inAppPurchasePrices" for x in d.get("included") or [])
            print(f"  price schedule: HTTP {st}, has price: {has_price}")
            if not has_price:
                _price(iid, ils)
            st, d = call("GET", f"/v2/inAppPurchases/{iid}/inAppPurchaseAvailability")
            print(f"  availability: HTTP {st}, {bool((d.get('data') or {}).get('id'))}")
            if st >= 300 or not (d.get("data") or {}).get("id"):
                _availability(iid)
            st, d = call("GET", f"/v2/inAppPurchases/{iid}/appStoreReviewScreenshot")
            shot = (d.get("data") or {})
            print(f"  review screenshot: HTTP {st}, {((shot.get('attributes') or {}).get('assetDeliveryState') or {}).get('state') if shot else None}")
            if st >= 300 or not shot.get("id"):
                _upload_screenshot(iid)
            time.sleep(5)
            st, d = call("GET", f"/v2/inAppPurchases/{iid}")
            state = (d.get("data") or {}).get("attributes", {}).get("state", state)
            print(f"  now {state}")
        if state == "READY_TO_SUBMIT" and send:
            st, d = call("POST", "/v1/inAppPurchaseSubmissions", {"data": {"type": "inAppPurchaseSubmissions",
                         "relationships": {"inAppPurchaseV2": {"data": {"type": "inAppPurchases", "id": iid}}}}})
            if st >= 300:
                report(st, d, f"send {pid} to review")
            else:
                print(f"::notice title=In-app purchase::{pid} goes to App Review with the next version")


WHATS_NEW = ("מעבר בין חתונות בלחיצה: אפשר להיות מלווה בחתונה אחת וחתן בחתונה אחרת, בלי לצאת ולהיכנס מחדש. "
             "ספירת המשתתפים מדויקת יותר.")


# folder -> App Store display type (APP_IPHONE_67 is the 6.7"/6.9" slot, 1320x2868 or 1290x2796)
SHOT_TYPES = {"6.9": "APP_IPHONE_67", "6.5": "APP_IPHONE_65"}
# states in which a version's screenshots can still be changed
EDITABLE = ("PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED", "INVALID_BINARY")


def _put_file(path, kind, rel, rel_type, rel_id):
    """Reserve, upload and commit one asset (appScreenshots / inAppPurchaseAppStoreReviewScreenshots style)."""
    import hashlib
    data = open(path, "rb").read()
    st, d = call("POST", f"/v1/{kind}", {"data": {"type": kind,
                 "attributes": {"fileName": os.path.basename(path), "fileSize": len(data)},
                 "relationships": {rel: {"data": {"type": rel_type, "id": rel_id}}}}})
    if st >= 300:
        report(st, d, f"reserve {os.path.basename(path)}"); return None
    aid = d["data"]["id"]
    for op in d["data"]["attributes"].get("uploadOperations") or []:
        chunk = data[op["offset"]:op["offset"] + op["length"]]
        req = urllib.request.Request(op["url"], method=op["method"], data=chunk,
                                     headers={h["name"]: h["value"] for h in op.get("requestHeaders") or []})
        urllib.request.urlopen(req, timeout=120).read()
    st, d = call("PATCH", f"/v1/{kind}/{aid}", {"data": {"type": kind, "id": aid,
                 "attributes": {"uploaded": True, "sourceFileChecksum": hashlib.md5(data).hexdigest()}}})
    if st >= 300:
        report(st, d, f"commit {os.path.basename(path)}"); return None
    return aid


def screenshots(folder=None):
    folder = folder or os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "store", "screenshots", "ios")
    sets = {}
    for sub, kind in SHOT_TYPES.items():
        d = os.path.join(folder, sub)
        files = sorted(f for f in os.listdir(d) if f.lower().endswith(".png")) if os.path.isdir(d) else []
        if files:
            sets[kind] = [os.path.join(d, f) for f in files][:10]
    if not sets:
        print(f"::error::No screenshots in {folder}/6.9 or {folder}/6.5"); sys.exit(1)
    aid = app_id()
    d = must("GET", f"/v1/apps/{aid}/appStoreVersions?filter[platform]=IOS&limit=10", what="versions")
    editable = [v for v in d["data"] if v["attributes"]["appStoreState"] in EDITABLE]
    v = next((x for x in editable if x["attributes"]["versionString"] == APP_VERSION), editable[0] if editable else None)
    if not v:
        states = ", ".join(f"{x['attributes']['versionString']} {x['attributes']['appStoreState']}" for x in d["data"][:4])
        print(f"::error title=No version to change::Screenshots can only be replaced on a version that is being prepared "
              f"(Prepare for Submission or Rejected). Now: {states}. Create the next version in App Store Connect "
              f"(or with the next release), then run 'screenshots' again.")
        sys.exit(1)
    vid, vs = v["id"], v["attributes"]["versionString"]
    print(f"version {vs} ({v['attributes']['appStoreState']})")
    locs = must("GET", f"/v1/appStoreVersions/{vid}/appStoreVersionLocalizations", what="version languages")["data"]
    for loc in locs:
        lid, lang = loc["id"], loc["attributes"]["locale"]
        have = must("GET", f"/v1/appStoreVersionLocalizations/{lid}/appScreenshotSets?limit=50", what="screenshot sets")["data"]
        for kind, files in sets.items():
            ss = next((x for x in have if x["attributes"]["screenshotDisplayType"] == kind), None)
            if not ss:
                ss = must("POST", "/v1/appScreenshotSets", {"data": {"type": "appScreenshotSets",
                          "attributes": {"screenshotDisplayType": kind},
                          "relationships": {"appStoreVersionLocalization": {"data": {"type": "appStoreVersionLocalizations", "id": lid}}}}},
                          what=f"create {kind} set")["data"]
            sid = ss["id"]
            old = must("GET", f"/v1/appScreenshotSets/{sid}/appScreenshots?limit=50", what="old screenshots")["data"]
            for o in old:
                st, dd = call("DELETE", f"/v1/appScreenshots/{o['id']}")
                if st >= 300:
                    report(st, dd, "remove old screenshot")
            new = [x for x in (_put_file(f, "appScreenshots", "appScreenshotSet", "appScreenshotSets", sid) for f in files) if x]
            if new:
                call("PATCH", f"/v1/appScreenshotSets/{sid}/relationships/appScreenshots",
                     {"data": [{"type": "appScreenshots", "id": x} for x in new]})
            print(f"::notice title={lang} {kind}::{len(old)} old removed, {len(new)} of {len(files)} new uploaded")
            if len(new) < len(files):
                print(f"::error::{len(files) - len(new)} screenshots for {lang} {kind} did not upload")
    # Apple processes the images for a moment; report any it could not read
    time.sleep(20)
    for loc in locs:
        for ss in must("GET", f"/v1/appStoreVersionLocalizations/{loc['id']}/appScreenshotSets?limit=50", what="check")["data"]:
            for x in must("GET", f"/v1/appScreenshotSets/{ss['id']}/appScreenshots?limit=50", what="check")["data"]:
                st = (x["attributes"].get("assetDeliveryState") or {}).get("state")
                if st not in ("COMPLETE", "UPLOAD_COMPLETE"):
                    errs = (x["attributes"].get("assetDeliveryState") or {}).get("errors") or []
                    print(f"::warning title={x['attributes'].get('fileName')}::{st} {errs}")
    print(f"### Screenshots replaced on version {vs}")


def ensure_version(aid):
    """The App Store version for APP_VERSION: created when the previous one is already live or in review."""
    d = must("GET", f"/v1/apps/{aid}/appStoreVersions?filter[platform]=IOS&filter[versionString]={APP_VERSION}&limit=5", what="find version")
    if d["data"]:
        return
    st, d = call("POST", "/v1/appStoreVersions", {"data": {"type": "appStoreVersions",
                 "attributes": {"platform": "IOS", "versionString": APP_VERSION},
                 "relationships": {"app": {"data": {"type": "apps", "id": aid}}}}})
    if st >= 300:
        report(st, d, f"create version {APP_VERSION}"); return
    vid = d["data"]["id"]
    print(f"::notice title=New version::{APP_VERSION} created in App Store Connect")
    loc = must("GET", f"/v1/appStoreVersions/{vid}/appStoreVersionLocalizations", what="version texts")
    for l in loc["data"]:
        call("PATCH", f"/v1/appStoreVersionLocalizations/{l['id']}", {"data": {"type": "appStoreVersionLocalizations", "id": l["id"],
             "attributes": {"whatsNew": WHATS_NEW}}})


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    if cmd == "team":
        team()
    elif cmd == "status":
        status()
    elif cmd == "capability":
        capability(sys.argv[2])
    elif cmd == "iaps":
        iaps()
    elif cmd == "submit":
        submit(sys.argv[2])
    elif cmd == "screenshots":
        screenshots(sys.argv[2] if len(sys.argv) > 2 else None)
    else:
        print(__doc__)
        sys.exit(2)
