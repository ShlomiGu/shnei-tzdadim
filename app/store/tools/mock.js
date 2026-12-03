// Demo wedding for screenshots: every Supabase call is answered locally, nothing reaches the real backend.
const fs = require("fs"), path = require("path");
const DEMO = path.join(__dirname, "demo");   // filled by fetch-demo.py (free Unsplash photos, not in git)
const META = JSON.parse(fs.readFileSync(path.join(DEMO, "meta.json"), "utf8"));
const WID = "0d3e0000-0000-4000-8000-00000000demo".replace("demo", "de30");
const ids = Object.keys(META);
const P = k => ids.find(i => i.startsWith(k));
const uid = n => `00000000-0000-4000-8000-${String(n).padStart(12, "0")}`;

function isoAt(h, m, dayOff = 0) { const d = new Date(); d.setDate(d.getDate() + dayOff); d.setHours(h, m, 0, 0); return d.toISOString(); }
const today = () => { const d = new Date(); return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, "0")}-${String(d.getDate()).padStart(2, "0")}`; };

function state({ side = "bride", revealed = false, role = "couple" } = {}) {
  const members = [
    { id: uid(1), team: "groom", role: "couple", name: "דניאל" },
    { id: uid(2), team: "bride", role: "couple", name: "נועה" },
    { id: uid(3), team: "bride", role: "friend", name: "מיכל" },
    { id: uid(4), team: "bride", role: "friend", name: "שירה" },
    { id: uid(5), team: "groom", role: "friend", name: "איתי" },
    { id: uid(6), team: "groom", role: "friend", name: "יונתן" },
    { id: uid(7), team: "bride", role: "escort", name: "אמא של נועה" },
    { id: uid(8), team: "groom", role: "friend", name: "עומר" },
  ];
  const me = side === "groom" ? members[0] : members[1];
  // photo key, team, member, minutes before now, caption, hearts
  const raw = [
    ["1583939003579", "bride", 3, 8, "רגע לפני החופה", 9],
    ["1529636798458", "bride", 4, 20, "", 6],
    ["1525258946800", "bride", 3, 45, "הזר של נועה", 7],
    ["1591604466107", "groom", 5, 15, "", 8],
    ["1546032996", "groom", 6, 30, "", 4],
    ["1606800052052", "bride", 7, 60, "", 5],
    ["1519741497674", "groom", 5, 70, "", 3],
    ["1469371670807", "bride", 4, 90, "האולם מוכן", 4],
    ["1537633552985", "groom", 8, 100, "", 2],
    ["1532712938310", "bride", 3, 110, "", 3],
    ["1465495976277", "groom", 6, 120, "", 6],
    ["1522673607200", "bride", 4, 130, "", 2],
    ["1527529482837", "groom", 5, 140, "", 5],
    ["1515934751635", "bride", 7, 150, "", 1],
    ["1544078751", "groom", 8, 160, "", 2],
    ["1530023367847", "bride", 3, 170, "", 2],
    ["1460978812857", "groom", 6, 180, "", 3],
    ["1511285560929", "bride", 4, 190, "", 1],
  ];
  const now = Date.now();
  const photos = raw.map(([k, team, mi, ago, caption, hearts], i) => {
    const id = P(k), m = META[id], full = team === me.team || revealed;
    return { id: uid(100 + i), team, member_id: uid(mi), created_at: new Date(now - ago * 60e3).toISOString(), task_id: null,
      w: m.w, h: m.h, blur: m.blur, kind: "image", duration: null, mode: full ? "full" : "blur",
      path: full ? `${WID}/u${id}.jpg` : null, thumb_path: full ? `${WID}/t${id}.jpg` : null, caption,
      vis: team === me.team ? (i === 2 ? "teaser" : "team") : null, early: false, hearts, hearted: i % 3 === 0 };
  });
  const other = me.team === "groom" ? "bride" : "groom";
  const teaserIds = photos.filter(p => p.team === other).slice(0, 3).map(p => p.id);
  const myTeaser = photos.filter(p => p.team === me.team).slice(0, 2).map(p => p.id);
  const teasers = [
    { id: uid(300), team: other, member_id: other === "groom" ? uid(5) : uid(3), body: other === "groom" ? "החתן כבר בחליפה. רק תחכו 😍" : "השמלה... אין מילים ✨", photo_ids: teaserIds, created_at: new Date(now - 50 * 60e3).toISOString(), reacts: { "😍": 7, "🔥": 3 }, my_react: "😍" },
    { id: uid(301), team: me.team, member_id: me.team === "bride" ? uid(3) : uid(5), body: me.team === "bride" ? "הכלה מוכנה. אתם לא מוכנים 🤍" : "החבר'ה בדרך לחופה 🕺", photo_ids: myTeaser, created_at: new Date(now - 25 * 60e3).toISOString(), reacts: { "❤️": 5 }, my_react: null },
  ];
  const sched = [
    ["16:00", "צילומים בגן", "גן הוורדים", "bride", true],
    ["17:00", "קבלת פנים", "אולם הגפן", "all", true],
    ["18:30", "חינה קטנה למשפחה", "", "bride", false],
    ["19:30", "החופה", "הרחבה ליד הים", "all", false],
    ["20:30", "ריקוד ראשון", "", "all", false],
    ["23:30", "מסיבה עד הבוקר", "", "all", false],
  ].map(([t, title, place, s, done], i) => ({ id: uid(400 + i), t, title, place, note: "", side: s, done, reveal: title === "החופה" }));
  const tasks = [
    ["צלמו את הנעליים של הכלה", "bride", 10, true, uid(3)],
    ["סלפי עם כל השושבינות", "bride", 15, true, uid(4)],
    ["תפסו את אמא מתרגשת", "bride", 20, false, null],
    ["הדמעה הראשונה של היום", "all", 25, false, null],
    ["רגע שקט לפני החופה", "all", 15, false, null],
    ["החתן מתקן את העניבה", "groom", 10, true, uid(5)],
  ].filter(t => t[1] === me.team || t[1] === "all").map(([title, s, pts, done, by], i) => ({ id: uid(500 + i), title, side: s, pts, mission: i === 3, who: "", done, done_by: by, done_at: done ? new Date(now - 40 * 60e3).toISOString() : null, photo_id: null }));
  return {
    now: new Date().toISOString(), version: 1, revealed,
    me: { ...me, role },
    wedding: { id: WID, groom: "דניאל", bride: "נועה", date: today(), reveal_at: revealed ? isoAt(Math.max(0, new Date().getHours() - 1), 0) : new Date(now + (2 * 3600 + 47 * 60 + 12) * 1000).toISOString(),
      revealed_at: revealed ? new Date(now - 30 * 60e3).toISOString() : null, venue: "אולם הגפן", venue_city: "קיסריה", contacts: [],
      my_code: me.team === "groom" ? "GRM482" : "BRD739", guest_code: "GST215", other_code: null,
      cover: revealed ? `${WID}/u${P("1546032996")}.jpg` : null, cover_thumb: revealed ? `${WID}/t${P("1546032996")}.jpg` : null, cover_photo: null },
    members, photos, hidden: revealed ? 0 : photos.filter(p => p.team === other).length, teasers, sched, tasks,
    scores: { groom: 85, bride: 110 },
    letters: [{ id: uid(600), from_team: other, member_id: other === "groom" ? uid(1) : uid(2), open_at: isoAt(19, 30), created_at: new Date(now - 3 * 3600e3).toISOString(), body: null }],
  };
}
const plan = { bytes: 380e6, quota_bytes: 6 * 1073741824, units: 120, units_quota: null, guest_units: 15, keep_days: 7, keep_forever: true, archive_on: null, days_left: null, archived: false, purchases: [{ product: "com.shneitzdadim.app.pass", at: new Date().toISOString(), by: "נועה" }], my_units: 20, role: "couple" };

async function setup(page, opts = {}) {
  const st = state(opts);
  page.__st = st;
  await page.route("**/*.supabase.co/**", async route => {
    const url = route.request().url();
    const m = url.match(/\/storage\/v1\/object\/public\/photos\/[^/]+\/([^?]+)/);
    if (m) { const f = path.join(DEMO, m[1]); return fs.existsSync(f) ? route.fulfill({ path: f, contentType: "image/jpeg" }) : route.fulfill({ status: 404 }); }
    const r = url.match(/\/rpc\/([a-z_0-9]+)/);
    const fn = r && r[1];
    const body = fn === "get_state" ? { ...st, now: new Date().toISOString() } : fn === "get_version" ? { version: 1 } : fn === "wedding_plan" ? plan
      : fn === "public_album" ? { groom: "דניאל", bride: "נועה", date: st.wedding.date, venue: "אולם הגפן", cover: `${WID}/t${P("1546032996")}.jpg`, until: new Date(Date.now() + 30 * 86400e3).toISOString(), photos: ids.map(i => ({ path: `${WID}/u${i}.jpg`, thumb: `${WID}/t${i}.jpg`, kind: "image", caption: "" })) }
      : fn === "peek_code" ? { groom: "דניאל", bride: "נועה", team: "bride" } : fn === "storage_usage" ? { bytes: 380e6 } : null;
    return route.fulfill({ status: 200, contentType: "application/json", body: JSON.stringify(body) });
  });
  if (opts.token !== false) await page.addInitScript(() => {
    try { localStorage.setItem("sz.token", JSON.stringify("00000000-0000-4000-8000-0000000t0ken".replace("t0ken", "70ce0"))); } catch {}
  });
  // the reveal overlay shows once per wedding; mark it seen unless the shot is of the overlay itself
  if (opts.seenReveal) await page.addInitScript(k => { try { localStorage.setItem(k, "true"); } catch {} }, "sz.seenReveal." + (st.wedding.revealed_at || st.wedding.reveal_at));
}
module.exports = { setup, state };
