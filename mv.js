// Moving house: shlomigu.github.io/shnei-tzdadim → twosides.co.il.
// A browser keeps the sign-in per address, so a plain redirect would log everyone out. The old address sends
// people on with their saved state (the "sz." keys) in the #fragment, which never reaches any server, and the new
// address stores it and drops it from the URL straight away. Nothing moves until twosides.co.il really answers
// (a CORS check a parking page cannot pass), so the old address keeps working until then.
(function () {
  var NEW = "https://twosides.co.il", OLD_HOST = "shlomigu.github.io", BASE = "/shnei-tzdadim";
  var de = document.documentElement;
  try {
    // ---- arriving at the new address
    if (location.hash.indexOf("#mv=") === 0) {
      var data = JSON.parse(decodeURIComponent(location.hash.slice(4)));
      var had = false; try { had = !!localStorage.getItem("sz.token"); } catch (e) {}
      // someone already signed in here keeps their own sign-in
      if (!had) for (var k in data.s) if (k.indexOf("sz.") === 0) try { localStorage.setItem(k, data.s[k]); } catch (e) {}
      history.replaceState(null, "", location.pathname + location.search + (data.h || ""));
      return;
    }
    // ---- leaving the old address
    if (location.hostname !== OLD_HOST || /[?&]stay(=|&|$)/.test(location.search)) return;
    var path = location.pathname.indexOf(BASE) === 0 ? location.pathname.slice(BASE.length) || "/" : location.pathname;
    de.style.visibility = "hidden";
    var shown = false, show = function () { if (!shown) { shown = true; de.style.visibility = ""; } };
    var t = setTimeout(show, 1800);
    fetch(NEW + "/move-ok.json", { cache: "no-store", mode: "cors" }).then(function (r) { return r.ok ? r.json() : null; }).then(function (j) {
      if (!j || j.ok !== true) return show();
      var s = {}, n = 0;
      try { for (var i = 0; i < localStorage.length; i++) { var key = localStorage.key(i), v = localStorage.getItem(key); if (key.indexOf("sz.") === 0 && v != null && v.length < 6000 && n < 60000) { s[key] = v; n += v.length; } } } catch (e) {}
      var frag = "#mv=" + encodeURIComponent(JSON.stringify({ s: s, h: location.hash }));
      clearTimeout(t); location.replace(NEW + path + location.search + frag);
    }).catch(show);
  } catch (e) { de.style.visibility = ""; }
})();
