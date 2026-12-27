// Prova della pagina controller in un browser vero (Chromium) con emulazione di telefoni Android e iPhone e
// tocchi multipli. Il gioco deve essere in modalità di prova:  godot -- --phonetest=<cartella> --phones --phone-code=4821
// Uso: node tools/browser_test.js <cartella> <porta>
const {chromium, devices} = require("playwright");
const fs = require("fs");
const path = require("path");
const DIR = process.argv[2];
const PORT = +process.argv[3];
const URL = `http://127.0.0.1:${PORT}/?c=4821`;
const res = [];
const t0 = Date.now();
const log = s => console.log(`[${((Date.now() - t0) / 1000).toFixed(1).padStart(5)}s] ${s}`);
const check = (n, ok, info = "") => { res.push([n, ok]); log((ok ? "OK   " : "FAIL ") + n + (info ? `  (${info})` : "")); };
const state = () => { for (let i = 0; i < 20; i++) { try { return JSON.parse(fs.readFileSync(path.join(DIR, "state.json"), "utf8")); } catch (e) {} } return {}; };
const sleep = ms => new Promise(r => setTimeout(r, ms));
async function waitFor(fn, ms = 6000) { const t = Date.now(); while (Date.now() - t < ms) { try { const s = state(); if (fn(s)) return s; } catch (e) {} await sleep(40); } return null; }
let cmds = [];
const cmd = c => { cmds.push(c); fs.writeFileSync(path.join(DIR, "cmd.txt"), cmds.join("\n") + "\n"); };

async function phone(browser, devName, name) {
  const ctx = await browser.newContext({...devices[devName]});
  const page = await ctx.newPage();
  const errors = [];
  page.on("pageerror", e => errors.push(String(e)));
  // gli errori di rete durante la prova "server fermo" sono voluti: contano solo gli errori del codice
  page.on("console", m => { if (m.type() === "error" && !/WebSocket connection/.test(m.text())) errors.push(m.text()); });
  await page.goto(URL);
  const cdp = await ctx.newCDPSession(page);
  return {ctx, page, cdp, errors, name, devName};
}
async function center(p, id) {
  const b = await p.page.locator(`.c[data-id="${id}"]`).boundingBox();
  return {x: b.x + b.width / 2, y: b.y + b.height / 2, w: b.width, h: b.height};
}
// tocchi multipli veri: ogni dito ha un id
async function touch(p, type, points) {
  await p.cdp.send("Input.dispatchTouchEvent", {type, touchPoints: points.map(([x, y, id]) => ({x, y, id, radiusX: 8, radiusY: 8, force: 1}))});
}
const devOf = name => { const s = state(); const sl = (s.slots || []).find(x => x && x.name === name); return sl ? sl.dev : null; };
const player = (s, dev) => (s.players || []).find(q => q.dev === dev);

(async () => {
  const browser = await chromium.launch();
  await waitFor(s => s.running, 20000);
  const shots = path.join(DIR, "browser");
  fs.mkdirSync(shots, {recursive: true});

  // ------------------------------------------------ telefono Android (Galaxy S24, orizzontale)
  const a = await phone(browser, "Galaxy S24 landscape", "Giulia");
  check("Android: la pagina si apre col codice già scritto dal QR", await a.page.inputValue("#code") === "4821");
  await a.page.screenshot({path: path.join(shots, "1_android_ingresso.png")});
  await a.page.fill("#name", "Giulia");
  await a.page.tap("#go");
  await a.page.waitForSelector("#pad:not(.hidden)", {timeout: 5000}).catch(() => {});
  const padVisible = await a.page.isVisible("#pad");
  check("Android: ENTRA -> appare il controller", padVisible);
  await sleep(500);
  // titolo -> menu -> duello col tasto A toccato
  const A1 = await center(a, "A");
  // A finché si arriva in lobby (titolo -> menu -> "Duello locale"); sotto xvfb il gioco a volte va lento
  for (let i = 0; i < 8 && state().state !== "lobby"; i++) {
    await touch(a, "touchStart", [[A1.x, A1.y, 1]]); await sleep(120); await touch(a, "touchEnd", []); await sleep(600);
  }
  let s = await waitFor(s => s.state === "lobby" && devOf("Giulia") !== null, 4000);
  check("Android: col tasto A toccato si va dal titolo alla lobby", !!s, state().state);
  await sleep(700);
  const pnum = await a.page.textContent("#pnum");
  check("Android: il telefono mostra 'P1'", pnum === "P1", pnum);
  await a.page.screenshot({path: path.join(shots, "2_android_controller_lobby.png")});

  // ------------------------------------------------ iPhone (15 Pro, orizzontale): entra da solo in lobby
  const b = await phone(browser, "iPhone 15 Pro landscape", "Marco");
  await b.page.fill("#name", "Marco");
  await b.page.tap("#go");
  s = await waitFor(s => devOf("Marco") !== null, 5000);
  check("iPhone: entra e prende da solo il posto P2", !!s, JSON.stringify((state().slots || []).map(x => x && x.name)));
  await sleep(600);
  await b.page.screenshot({path: path.join(shots, "3_iphone_controller.png")});

  // ------------------------------------------------ multi-touch: levetta + salto insieme (Android)
  const dG = devOf("Giulia"), dM = devOf("Marco");
  const mv = await center(a, "move");
  const s0 = state();
  const x0 = player(s0, dG).x;
  await touch(a, "touchStart", [[mv.x, mv.y, 1]]);
  for (let k = 1; k <= 6; k++) { await touch(a, "touchMove", [[mv.x + k * 12, mv.y, 1]]); await sleep(16); }
  await sleep(150);
  await touch(a, "touchStart", [[mv.x + 72, mv.y, 1], [A1.x, A1.y, 2]]);   // secondo dito su A
  const sj = await waitFor(s => s.virt[String(dG)].held_jump && s.virt[String(dG)].move[0] > 0.6, 1500);
  check("Android: due dita insieme (levetta a destra + A) arrivano entrambe al gioco", !!sj);
  await sleep(500);
  await touch(a, "touchEnd", []);
  const s1 = await waitFor(s => !s.virt[String(dG)].held_jump && s.virt[String(dG)].move[0] === 0, 1500);
  check("Android: dita sollevate -> tutto rilasciato subito", !!s1);
  const x1 = player(state(), dG).x;
  check("Android: il personaggio si è mosso a destra", x1 - x0 > 40, `${Math.round(x0)} -> ${Math.round(x1)}`);

  // ------------------------------------------------ iPhone: tasto R (sparo) e levetta di mira
  const R = await center(b, "R");
  await touch(b, "touchStart", [[R.x, R.y, 5]]);
  const sr = await waitFor(s => s.virt[String(dM)].ax.length >= 6 && s.virt[String(dM)].ax[5] > 0.9, 1500);
  check("iPhone: R tiene premuto il grilletto destro (sparo)", !!sr);
  await touch(b, "touchEnd", []);
  // scorrere col dito da A a B senza staccarlo
  const A2 = await center(b, "A"), B2 = await center(b, "B");
  await touch(b, "touchStart", [[A2.x, A2.y, 6]]);
  const sa = await waitFor(s => s.virt[String(dM)].b.includes(0), 1000);
  for (let k = 1; k <= 8; k++) { await touch(b, "touchMove", [[A2.x + (B2.x - A2.x) * k / 8, A2.y + (B2.y - A2.y) * k / 8, 6]]); await sleep(16); }
  const sb = await waitFor(s => s.virt[String(dM)].b.includes(1) && !s.virt[String(dM)].b.includes(0), 1000);
  await touch(b, "touchEnd", []);
  check("iPhone: si passa da A a B facendo scorrere il dito", !!sa && !!sb);

  // ------------------------------------------------ pulsante PRONTO
  await b.page.tap("#ready");
  const sre = await waitFor(s => (s.sessions || []).some(x => x.name === "Marco" && x.ready), 2000);
  check("iPhone: PRONTO arriva al gioco", !!sre);
  await sleep(400);
  await b.page.screenshot({path: path.join(shots, "4_iphone_pronto.png")});
  cmd("shot ph_browser_lobby");

  // ------------------------------------------------ impostazioni e personalizzazione
  await a.page.tap("#gear");
  await sleep(300);
  await a.page.screenshot({path: path.join(shots, "5_android_impostazioni.png")});
  await a.page.tap('#m_lay button[data-v="simple"]');
  await a.page.tap("#m_close");
  await sleep(300);
  const nSimple = await a.page.locator(".c.stick").count();
  check("disposizione 'Semplice': una sola levetta", nSimple === 1, String(nSimple));
  await a.page.screenshot({path: path.join(shots, "6_android_semplice.png")});
  await a.page.tap("#gear"); await sleep(200);
  await a.page.tap('#m_lay button[data-v="full"]');
  await a.page.tap("#m_edit"); await sleep(300);
  const before = await center(a, "A");
  await touch(a, "touchStart", [[before.x, before.y, 9]]);
  for (let k = 1; k <= 6; k++) { await touch(a, "touchMove", [[before.x - k * 15, before.y - k * 6, 9]]); await sleep(16); }
  await touch(a, "touchEnd", []);
  await a.page.tap("#e_plus");
  await a.page.screenshot({path: path.join(shots, "7_android_sposta_pulsanti.png")});
  await a.page.tap("#e_done"); await sleep(200);
  const after = await center(a, "A");
  check("pulsanti spostabili e ingranditi (salvati sul telefono)", after.x < before.x - 50 && after.w > before.w, `${Math.round(before.x)}->${Math.round(after.x)}, ${Math.round(before.w)}->${Math.round(after.w)}`);
  await a.page.reload(); await sleep(300);
  await a.page.tap("#go");
  await a.page.waitForSelector("#pad:not(.hidden)", {timeout: 5000}).catch(() => {});
  await sleep(400);
  const kept = await center(a, "A");
  check("dopo aver ricaricato la pagina la disposizione resta e si rientra nello stesso posto", Math.abs(kept.x - after.x) < 3 && devOf("Giulia") === dG);

  // ------------------------------------------------ verticale -> 'gira il telefono'
  const v = await phone(browser, "iPhone 15 Pro", "Verticale");
  await v.page.fill("#name", "Luca");
  await v.page.tap("#go");
  await sleep(1200);
  const rotShown = await v.page.isVisible("#ov_rot");
  check("telefono in verticale: chiede di girarlo", rotShown);
  await v.page.screenshot({path: path.join(shots, "8_iphone_verticale.png")});
  await v.page.evaluate(() => document.fullscreenElement && document.exitFullscreen()).catch(() => {});
  await sleep(200);
  await v.page.setViewportSize({width: 852, height: 393});
  await sleep(300);
  check("girato in orizzontale: il controller compare", !(await v.page.isVisible("#ov_rot")));

  // ------------------------------------------------ gioco che si interrompe -> la pagina si ricollega da sola
  cmd("stop");
  await sleep(1500);
  const reconnecting = await a.page.isVisible("#ov_conn");
  await a.page.screenshot({path: path.join(shots, "9_android_ricollegamento.png")});
  check("server fermo: il telefono mostra 'Ricollegamento…'", reconnecting);
  cmd("start");
  const back = await waitFor(s => (s.sessions || []).filter(x => x.online).length >= 3, 8000);
  await sleep(300);
  check("server ripartito: i telefoni si ricollegano da soli", !!back && !(await a.page.isVisible("#ov_conn")));

  // ------------------------------------------------ codice sbagliato
  const w = await phone(browser, "Pixel 7 landscape", "Sbagliato");
  await w.page.fill("#code", "1111"); await w.page.fill("#name", "X");
  await w.page.tap("#go"); await sleep(800);
  const err = await w.page.textContent("#jerr");
  check("codice sbagliato: messaggio chiaro sul telefono", /Codice sbagliato/.test(err), err);
  await w.page.screenshot({path: path.join(shots, "10_codice_sbagliato.png")});

  for (const p of [a, b, v, w]) check(`nessun errore JavaScript (${p.devName})`, p.errors.length === 0, p.errors.join(" | "));
  const ok = res.filter(r => r[1]).length;
  log(`RISULTATO BROWSER: ${ok}/${res.length}`);
  fs.writeFileSync(path.join(DIR, "browser_report.txt"), res.map(r => (r[1] ? "OK   " : "FAIL ") + r[0]).join("\n") + `\nRISULTATO: ${ok}/${res.length}\n`);
  await browser.close();
  cmd("quit");
  process.exit(ok === res.length ? 0 : 1);
})();
