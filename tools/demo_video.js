// Video dimostrativo: due telefoni (Android e iPhone emulati in Chromium) entrano e giocano una partita vera.
// Uso: node tools/demo_video.js <cartella del gioco in prova> <porta> <cartella video>
const {chromium, devices} = require("playwright");
const fs = require("fs");
const path = require("path");
const [DIR, PORT, OUT] = [process.argv[2], +process.argv[3], process.argv[4]];
const sleep = ms => new Promise(r => setTimeout(r, ms));
const state = () => { for (let i = 0; i < 20; i++) { try { return JSON.parse(fs.readFileSync(path.join(DIR, "state.json"), "utf8")); } catch (e) {} } return {}; };
const t0 = Date.now();

async function phone(browser, dev, name) {
  const ctx = await browser.newContext({...devices[dev], recordVideo: {dir: path.join(OUT, name), size: devices[dev].viewport}});
  const page = await ctx.newPage();
  const cdp = await ctx.newCDPSession(page);
  await page.goto(`http://127.0.0.1:${PORT}/?c=4821`);
  return {ctx, page, cdp, name, fingers: {}};
}
async function c(p, id) { const b = await p.page.locator(`.c[data-id="${id}"]`).boundingBox(); return {x: b.x + b.width / 2, y: b.y + b.height / 2}; }
// dita sullo schermo: chi si aggiunge -> touchStart con tutte, chi si toglie -> touchMove con quelle rimaste
async function sync(p) {
  const pts = Object.entries(p.fingers).map(([id, [x, y]]) => ({x, y, id: +id, radiusX: 8, radiusY: 8, force: 1}));
  const ids = pts.map(q => q.id).sort().join(",");
  const prev = p.ids || "";
  if (!pts.length) { if (prev) await p.cdp.send("Input.dispatchTouchEvent", {type: "touchEnd", touchPoints: []}); }
  else {
    const added = pts.some(q => !prev.split(",").includes(String(q.id)));
    await p.cdp.send("Input.dispatchTouchEvent", {type: added ? "touchStart" : "touchMove", touchPoints: pts});
  }
  p.ids = ids;
}
async function press(p, id, ms = 120) {
  const q = await c(p, id);
  p.fingers[7] = [q.x, q.y]; await sync(p);
  await sleep(ms);
  delete p.fingers[7]; await sync(p);
}
async function stick(p, dx, dy) {
  const m = await c(p, "move");
  if (dx === 0 && dy === 0) delete p.fingers[1];
  else {
    if (!p.fingers[1]) { p.fingers[1] = [m.x, m.y]; await sync(p); }
    p.fingers[1] = [m.x + dx * 55, m.y + dy * 55];
  }
  await sync(p);
}

(async () => {
  const browser = await chromium.launch();
  const a = await phone(browser, "Galaxy S24 landscape", "Giulia");
  await sleep(1500);
  await a.page.fill("#name", "Giulia"); await sleep(300);
  await a.page.tap("#go"); await sleep(1200);
  for (let i = 0; i < 8 && state().state !== "lobby"; i++) { await press(a, "A"); await sleep(700); }
  const b = await phone(browser, "iPhone 15 Pro landscape", "Marco");
  await sleep(800);
  await b.page.fill("#name", "Marco"); await sleep(300);
  await b.page.tap("#go"); await sleep(1500);
  // in lobby: cambio personaggio e colore, prova dei comandi
  await press(a, "X"); await sleep(500); await press(b, "X"); await sleep(400); await press(b, "X"); await sleep(400); await press(b, "Y"); await sleep(600);
  await stick(a, 1, 0); await sleep(700); await press(a, "A"); await sleep(500); await stick(a, 0, 0);
  await stick(b, -1, 0); await sleep(600); await press(b, "A"); await sleep(400); await stick(b, 0, 0);
  await sleep(500);
  await b.page.tap("#ready"); await sleep(900);
  await a.page.tap("#ready"); await sleep(1800);
  // impostazioni -> START
  await sleep(1500);
  for (let i = 0; i < 6 && !["cards", "countdown", "play"].includes(state().state); i++) {
    const q = await a.page.locator("#sta").boundingBox();
    a.fingers[7] = [q.x + q.width / 2, q.y + q.height / 2]; await sync(a); await sleep(150); delete a.fingers[7]; await sync(a);
    await sleep(900);
  }
  // carte
  const tEnd = Date.now() + 70000;
  let k = 0;
  while (Date.now() < tEnd) {
    const st = state().state;
    if (st === "cards") { await press(a, "A", 90); await press(b, "A", 90); await sleep(500); continue; }
    if (st === "match_end") break;
    if (st === "play" || st === "countdown") {
      k++;
      const dirA = Math.sin(k * 0.7) > 0 ? 1 : -1, dirB = Math.cos(k * 0.5) > 0 ? -1 : 1;
      await stick(a, dirA, 0); await stick(b, dirB, 0);
      await press(a, k % 3 === 0 ? "A" : "R", 160);
      await press(b, k % 4 === 0 ? "A" : "R", 160);
      if (k % 5 === 0) await press(a, "L", 200);
      if (k % 6 === 0) await press(b, "B", 100);
      await sleep(250);
    } else await sleep(200);
  }
  await stick(a, 0, 0); await stick(b, 0, 0);
  await sleep(1500);
  fs.writeFileSync(path.join(OUT, "t0.txt"), String(t0));
  await a.ctx.close(); await b.ctx.close();
  await browser.close();
  console.log("demo finita", (Date.now() - t0) / 1000, "s");
})();
