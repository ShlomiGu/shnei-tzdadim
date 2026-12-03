const { chromium } = require("playwright"); const fs = require("fs");
const { render } = require("./render.js");
(async () => { const b = await chromium.launch();
  await render(b, fs.readFileSync(__dirname + "/feature.html", "utf8"), process.argv[2], 1024, 500, { "/p1.jpg": __dirname + "/demo/u1591604466107-ec97de577aff.jpg", "/p2.jpg": __dirname + "/demo/u1546032996-6dfacbacbf3f.jpg" });
  await b.close(); })();
