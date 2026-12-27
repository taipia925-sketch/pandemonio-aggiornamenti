#!/usr/bin/env python3
"""Prova automatica dei telefoni come controller.

Avvia prima il gioco in modalità di prova:
    godot --path . -- --phonetest=<cartella> --phones --phone-code=4821
poi:
    python3 tools/phones_test.py <cartella> [porta]

Fa la parte di 5 telefoni (Android e iPhone si comportano allo stesso modo verso il gioco: stessi messaggi
WebSocket della pagina controller.html) e controlla lo stato reale del gioco, che il gioco scrive in state.json.
"""
import asyncio, json, os, sys, time, urllib.request
import websockets

DIR = sys.argv[1]
PORT = int(sys.argv[2]) if len(sys.argv) > 2 and sys.argv[2].isdigit() else 8080
CODE = "4821"
HOST = "127.0.0.1"
A, B, X, Y, SELECT, START = 0, 1, 2, 3, 4, 6
results = []
t_start = time.time()


def log(s):
    print(f"[{time.time() - t_start:6.1f}s] {s}", flush=True)


def check(name, ok, info=""):
    results.append((name, ok, info))
    log(("OK   " if ok else "FAIL ") + name + (f"  ({info})" if info else ""))


def state():
    for _ in range(20):
        try:
            with open(os.path.join(DIR, "state.json")) as f:
                return json.load(f)
        except Exception:
            time.sleep(0.05)
    return {}


async def wait_for(cond, timeout=8.0, step=0.05):
    t = time.time()
    while time.time() - t < timeout:
        s = state()
        try:
            if s and cond(s):
                return s
        except Exception:
            pass
        await asyncio.sleep(step)
    return None


cmd_lines = []


def cmd(c):
    cmd_lines.append(c)
    with open(os.path.join(DIR, "cmd.txt"), "w") as f:
        f.write("\n".join(cmd_lines) + "\n")


class Phone:
    def __init__(self, name, pid=None):
        self.name = name
        self.id = pid or ("test-" + name.lower() + "-" + str(int(time.time() * 1000) % 100000))
        self.ws = None
        self.msgs = []
        self.seq = 0
        self.task = None
        self.closed = False
        self.b = 0
        self.ax = [0.0] * 6
        self.mute = False

    async def connect(self, code=CODE, expect="welcome"):
        self.ws = await websockets.connect(f"ws://{HOST}:{PORT + 1}/", open_timeout=5)
        self.closed = False
        await self.ws.send(json.dumps({"t": "hello", "v": 1, "code": code, "name": self.name, "id": self.id}))
        self.task = asyncio.create_task(self._reader())
        self.hb = asyncio.create_task(self._heartbeat())
        m = await self.wait_msg(lambda m: m["t"] in ("welcome", "err"), 5)
        return m

    async def _reader(self):
        try:
            async for raw in self.ws:
                self.msgs.append(json.loads(raw))
        except Exception:
            pass
        self.closed = True

    async def _heartbeat(self):
        # come la pagina vera: battito ogni secondo anche da fermi
        while not self.closed:
            await asyncio.sleep(1.0)
            if not self.mute and not self.closed:
                try:
                    await self.send()
                except Exception:
                    pass

    async def wait_msg(self, cond, timeout=5.0):
        t = time.time()
        i = 0
        while time.time() - t < timeout:
            while i < len(self.msgs):
                if cond(self.msgs[i]):
                    return self.msgs[i]
                i += 1
            await asyncio.sleep(0.02)
        return None

    async def send(self, b=None, ax=None):
        if b is not None:
            self.b = b
        if ax is not None:
            self.ax = ax
        self.seq += 1
        await self.ws.send(json.dumps({"t": "in", "b": self.b, "a": self.ax, "s": self.seq}))

    async def tap(self, bit, hold=0.12):
        await self.send(b=self.b | (1 << bit))
        await asyncio.sleep(hold)
        await self.send(b=self.b & ~(1 << bit))
        await asyncio.sleep(0.12)

    async def hold_for(self, seconds, b=0, ax=None):
        """Come la pagina: battito ogni 100 ms finché si tiene premuto."""
        t = time.time()
        while time.time() - t < seconds:
            await self.send(b=b, ax=ax or self.ax)
            await asyncio.sleep(0.1)

    async def close(self):
        if self.ws:
            await self.ws.close()
        await asyncio.sleep(0.05)


def http_get(path):
    try:
        r = urllib.request.urlopen(f"http://{HOST}:{PORT}{path}", timeout=5)
        return r.status, r.read(), r.headers
    except urllib.error.HTTPError as e:
        return e.code, b"", e.headers


def slot_names(s):
    return [x["name"] if x else None for x in s["slots"]]


def player_of(s, dev):
    for p in s["players"]:
        if p["dev"] == dev:
            return p
    return None


async def to_play(phones, timeout=25):
    """Nelle schermate delle carte chi deve scegliere preme A, finché si gioca."""
    t = time.time()
    while time.time() - t < timeout:
        s = state()
        if s.get("state") == "play":
            return s
        if s.get("state") == "cards":
            for p in phones:
                if not p.closed:
                    await p.tap(A, 0.08)
            await asyncio.sleep(0.3)
        else:
            await asyncio.sleep(0.1)
    return None


async def main():
    global PORT
    s = await wait_for(lambda s: s["running"] and s["state"] == "title", 30)
    if s:
        PORT = s["port"]
    check("il server dei telefoni parte con il gioco", s is not None, s and s.get("url"))

    # ---------------------------------------------------------- pagina web
    st, body, h = http_get("/")
    check("la pagina del controller si apre (HTTP 200)", st == 200 and b"PANDEMONIO" in body, f"{len(body)} byte")
    check("la pagina ha la versione del protocollo giusta", b"const PROTO = 1;" in body)
    st2, b2, _ = http_get("/icon.png")
    check("icona servita", st2 == 200 and b2[:4] == b"\x89PNG")
    st3, b3, _ = http_get("/nosleep.mp4")
    check("video anti-standby servito", st3 == 200 and b"ftyp" in b3[:16])
    st4, _, _ = http_get("/manifest.webmanifest")
    check("manifest per 'Aggiungi a Home' servito", st4 == 200)
    st5, _, _ = http_get("/../../etc/passwd")
    check("percorsi non previsti: 404", st5 == 404)
    st6, b6, _ = http_get("/?c=4821")
    check("indirizzo del QR (con ?c=codice) servito", st6 == 200 and len(b6) == len(body))

    # ---------------------------------------------------------- codice sbagliato
    bad = Phone("Ladro")
    m = await bad.connect(code="0000")
    check("codice sbagliato rifiutato", m and m["t"] == "err" and m["why"] == "code")
    await bad.close()
    # protocollo vecchio
    ws = await websockets.connect(f"ws://{HOST}:{PORT + 1}/")
    await ws.send(json.dumps({"t": "hello", "v": 99, "code": CODE, "name": "x", "id": "vecchio123"}))
    r = json.loads(await asyncio.wait_for(ws.recv(), 3))
    check("versione diversa della pagina rifiutata con messaggio chiaro", r.get("why") == "version")
    await ws.close()
    # connessione che non si presenta: deve chiudersi da sola
    ws = await websockets.connect(f"ws://{HOST}:{PORT + 1}/")
    try:
        await asyncio.wait_for(ws.recv(), 10)
        closed = False
    except websockets.ConnectionClosed:
        closed = True
    except asyncio.TimeoutError:
        closed = False
    check("connessione muta chiusa dal gioco dopo l'attesa", closed)

    # ---------------------------------------------------------- primo telefono: titolo, menu, lobby
    anna = Phone("Anna")
    m = await anna.connect()
    check("telefono 1 (Anna) entra", m and m["t"] == "welcome", m and str(m.get("dev")))
    await asyncio.sleep(0.3)
    await anna.tap(A)
    s = await wait_for(lambda s: s["state"] == "menu", 4)
    check("dal telefono: titolo -> menu con A", s is not None)
    await asyncio.sleep(0.4)
    await anna.tap(A)
    s = await wait_for(lambda s: s["state"] == "lobby" and s["slots"][0] and s["slots"][0]["name"] == "Anna", 4)
    check("dal telefono: menu -> Duello locale, Anna è P1 col suo nome", s is not None, s and str(slot_names(s)))
    msg = await anna.wait_msg(lambda m: m["t"] == "st" and m["g"] == "lobby" and m["p"] == 1, 3)
    check("il telefono riceve 'sei P1' e il colore", msg is not None, msg and msg.get("c"))

    # ---------------------------------------------------------- altri 3 telefoni entrano da soli
    phones = [anna]
    for nm in ["Bruno", "Carla", "Dario"]:
        p = Phone(nm)
        m = await p.connect()
        phones.append(p)
        check(f"telefono {nm} entra", m and m["t"] == "welcome")
    s = await wait_for(lambda s: slot_names(s) == ["Anna", "Bruno", "Carla", "Dario"], 4)
    check("i 4 telefoni hanno i 4 posti della lobby, in ordine, col nome", s is not None, str(slot_names(state())))
    devs = [x["dev"] for x in state()["slots"]]
    check("ogni telefono è un joystick diverso", len(set(devs)) == 4, str(devs))

    # ---------------------------------------------------------- quinto telefono: partita piena
    ezio = Phone("Ezio")
    m = await ezio.connect()
    check("quinto telefono: 'partita piena'", m and m["t"] == "err" and m["why"] == "full")
    await ezio.close()

    # ---------------------------------------------------------- connessione doppia dello stesso telefono
    bruno2 = Phone("Bruno", pid=phones[1].id)
    m = await bruno2.connect()
    old = await phones[1].wait_msg(lambda m: m["t"] == "err" and m["why"] == "replaced", 3)
    await asyncio.sleep(0.3)
    s = state()
    check("stesso telefono collegato due volte: la vecchia scheda viene chiusa", old is not None)
    check("...e non occupa un secondo posto", slot_names(s) == ["Anna", "Bruno", "Carla", "Dario"] and len([x for x in s["sessions"] if x["online"]]) == 4, str(slot_names(s)))
    phones[1] = bruno2

    # ---------------------------------------------------------- input contemporanei
    s0 = state()
    x0 = {p["dev"]: p["x"] for p in s0["players"]}
    await asyncio.gather(*[p.hold_for(0.8, ax=[(1.0 if i % 2 == 0 else -1.0), 0, 0, 0, 0, 0]) for i, p in enumerate(phones)])
    s1 = state()
    moved = []
    for i, d in enumerate(devs):
        p1 = player_of(s1, d)
        dx = p1["x"] - x0[d]
        moved.append(round(dx))
    ok = all((moved[i] > 40 if i % 2 == 0 else moved[i] < -40) for i in range(4)) if len(moved) == 4 else False
    check("4 telefoni insieme: ognuno muove il suo personaggio (destra/sinistra)", ok, str(moved))
    await asyncio.gather(*[p.send(b=0, ax=[0] * 6) for p in phones])
    await asyncio.sleep(0.5)
    # salto di uno solo
    s0 = state()
    await phones[2].send(b=1 << A)
    s1 = await wait_for(lambda s: player_of(s, devs[2])["vy"] < -200, 1.0, 0.01)
    others_still = s1 and all(not s1["virt"][str(devs[k])]["held_jump"] for k in (0, 1, 3)) and s1["virt"][str(devs[2])]["held_jump"]
    check("A sul telefono di Carla: salta solo Carla", s1 is not None and others_still)
    await phones[2].send(b=0)

    # latenza: dalla pressione al gioco
    lat = []
    for k in range(5):
        await asyncio.sleep(0.4)
        t = time.time()
        await phones[0].send(b=1 << A)
        r = await wait_for(lambda s: s["virt"][str(devs[0])]["held_jump"], 1.0, 0.002)
        if r:
            lat.append((time.time() - t) * 1000)
        await phones[0].send(b=0)
    check("tasto premuto sul telefono arriva al gioco (rete locale simulata)", len(lat) == 5, "ms: " + ", ".join(f"{v:.0f}" for v in lat))

    # ---------------------------------------------------------- tasto rimasto premuto
    await phones[3].send(b=0, ax=[1.0, 0, 0, 0, 0, 0])
    phones[3].mute = True
    await asyncio.sleep(0.2)
    on = state()["virt"][str(devs[3])]["move"][0] > 0.5
    await asyncio.sleep(1.0)   # il telefono tace (app in pausa, Wi-Fi bloccato) ma la connessione resta aperta
    off = state()["virt"][str(devs[3])]["move"][0] == 0
    check("telefono muto con la levetta spinta: dopo 0,6 s il gioco la rilascia da solo", on and off, str(state()["virt"][str(devs[3])]))
    phones[3].mute = False
    await phones[3].send(b=0, ax=[0] * 6)

    # ---------------------------------------------------------- scollegamento e ricollegamento in lobby
    dario_id = phones[3].id
    await phones[3].close()
    s = await wait_for(lambda s: slot_names(s)[3] is None, 4)
    check("Dario si scollega: il suo posto si libera, gli altri restano", s is not None and slot_names(s)[:3] == ["Anna", "Bruno", "Carla"])
    phones[3] = Phone("Dario", pid=dario_id)
    await phones[3].connect()
    s = await wait_for(lambda s: slot_names(s)[3] == "Dario", 4)
    check("Dario si ricollega: rientra da solo nella lobby", s is not None, str(slot_names(state())))
    devs = [x["dev"] for x in state()["slots"]]

    # ---------------------------------------------------------- pronti -> impostazioni -> partita
    for p in phones[:3]:
        await p.ws.send(json.dumps({"t": "ready", "v": True}))
    await asyncio.sleep(0.5)
    check("3 pronti su 4: si aspetta", state()["state"] == "lobby")
    cmd("shot ph_lobby")
    await asyncio.sleep(0.6)
    await phones[3].ws.send(json.dumps({"t": "ready", "v": True}))
    s = await wait_for(lambda s: s["state"] == "setup", 3)
    check("tutti pronti: si passa alle impostazioni della partita", s is not None)
    await asyncio.sleep(0.5)
    # Anna (P1) avvia: START
    await phones[0].tap(START)
    s = await wait_for(lambda s: s["state"] in ("countdown", "play", "cards"), 4)
    check("START dal telefono avvia la partita", s is not None, s and s["state"])
    s = await to_play(phones)
    check("ognuno sceglie la sua carta dal telefono e la partita parte", s is not None, state()["state"])
    await asyncio.sleep(0.4)
    cmd("shot ph_play")

    # ---------------------------------------------------------- vibrazione dal gioco al telefono
    # (la pressione di un tasto in lobby fa vibrare chi entra: qui basta che il canale funzioni)

    # ---------------------------------------------------------- piccolo buco di rete: nessuna interruzione
    carla_id = phones[2].id
    await phones[2].close()
    await asyncio.sleep(0.5)
    phones[2] = Phone("Carla", pid=carla_id)
    await phones[2].connect()
    await asyncio.sleep(1.6)
    check("buco di rete di mezzo secondo: la partita non si ferma", state()["state"] == "play", state()["state"])

    # ---------------------------------------------------------- scollegamento lungo in partita
    bruno_id = phones[1].id
    await phones[1].close()
    s = await wait_for(lambda s: s["state"] == "lost", 4)
    check("Bruno sparisce per più di 1,5 s: il gioco si ferma e lo aspetta", s is not None)
    cmd("shot ph_lost")
    await asyncio.sleep(0.8)
    phones[1] = Phone("Bruno", pid=bruno_id)
    m = await phones[1].connect()
    s = await wait_for(lambda s: s["state"] in ("play", "countdown", "round_end", "cards"), 4)
    check("Bruno si ricollega: la partita riprende con lo stesso personaggio", s is not None and player_of(s, devs[1]) is not None)

    # ---------------------------------------------------------- input durante la partita
    await to_play(phones)
    await asyncio.sleep(1.0)
    s0 = state()
    pa = player_of(s0, devs[0])
    await phones[0].hold_for(0.6, ax=[1.0, 0, 0, 0, 0, 0])
    s1 = state()
    pb = player_of(s1, devs[0])
    check("in partita la levetta del telefono muove il personaggio", pb and pa and (pb["x"] - pa["x"] > 30 or not pa["alive"]), f"{pa and round(pa['x'])} -> {pb and round(pb['x'])}")
    await phones[0].send(b=0, ax=[0] * 6)

    # ---------------------------------------------------------- riavvio del server
    cmd("restart")
    t = time.time()
    await asyncio.sleep(1.0)
    dead = [p.closed for p in phones]
    check("riavvio del server: le connessioni si chiudono", all(dead), str(dead))
    for p in phones:
        await p.connect()
    s = await wait_for(lambda s: len([x for x in s["sessions"] if x["online"]]) == 4, 5)
    check("dopo il riavvio i 4 telefoni rientrano con lo stesso codice e lo stesso giocatore", s is not None and [x["dev"] for x in s["slots"]] == devs,
          f"{time.time() - t:.1f}s")
    s = await wait_for(lambda s: s["state"] in ("play", "countdown", "round_end", "cards"), 5)
    check("la partita continua dopo il riavvio del server", s is not None, s and s["state"])

    # ---------------------------------------------------------- uscita volontaria
    await phones[3].ws.send(json.dumps({"t": "bye"}))
    await asyncio.sleep(0.5)
    s = state()
    check("'Esci dalla partita' dal telefono chiude la sessione", all(x["name"] != "Dario" for x in s["sessions"]))

    for p in phones[:3]:
        await p.close()
    await asyncio.sleep(0.5)

    ok = sum(1 for r in results if r[1])
    log(f"RISULTATO: {ok}/{len(results)} prove superate")
    with open(os.path.join(DIR, "phones_report.txt"), "w") as f:
        for n, o, i in results:
            f.write(("OK   " if o else "FAIL ") + n + (f"  ({i})" if i else "") + "\n")
        f.write(f"RISULTATO: {ok}/{len(results)}\n")
    cmd("quit")
    return ok == len(results)


async def mixed():
    """Joystick fisico (simulato con gli stessi eventi di Godot) e telefoni nella stessa partita."""
    global PORT
    s = await wait_for(lambda s: s["running"] and s["state"] == "title", 30)
    PORT = s["port"]
    anna = Phone("Anna")
    await anna.connect()
    await asyncio.sleep(0.3)
    await anna.tap(A); await asyncio.sleep(0.4); await anna.tap(A)
    s = await wait_for(lambda s: s["state"] == "lobby", 4)
    check("misto: il telefono porta il gioco in lobby", s is not None)
    await asyncio.sleep(0.4)
    cmd("padbtn 0 0 1"); await asyncio.sleep(0.25); cmd("padbtn 0 0 0")
    s = await wait_for(lambda s: any(x and x["dev"] == 0 for x in s["slots"]), 4)
    check("misto: il joystick fisico entra premendo A", s is not None, str([x and (x["name"] or x["dev"]) for x in state()["slots"]]))
    bruno = Phone("Bruno")
    await bruno.connect()
    s = await wait_for(lambda s: slot_names(s).count("Bruno") == 1, 4)
    check("misto: un altro telefono prende il posto libero successivo", s is not None, str([x and (x["name"] or x["dev"]) for x in state()["slots"]]))
    devs = {x["name"] or "pad": x["dev"] for x in state()["slots"] if x}
    s0 = state()
    x0 = {d: player_of(s0, d)["x"] for d in devs.values()}
    cmd("padaxis 0 0 -1.0")
    await asyncio.gather(anna.hold_for(0.9, ax=[1.0, 0, 0, 0, 0, 0]), bruno.hold_for(0.9, ax=[1.0, 0, 0, 0, 0, 0]))
    cmd("padaxis 0 0 0.0")
    await anna.send(b=0, ax=[0] * 6); await bruno.send(b=0, ax=[0] * 6)
    s1 = state()
    dx = {k: round(player_of(s1, d)["x"] - x0[d]) for k, d in devs.items()}
    check("misto: joystick e telefoni muovono ognuno il suo personaggio nello stesso momento",
          dx["pad"] < -40 and dx["Anna"] > 40 and dx["Bruno"] > 40, str(dx))
    # il joystick fisico preme START: si va avanti anche se i telefoni non hanno premuto PRONTO
    await asyncio.sleep(0.3)
    cmd("padbtn 0 6 1"); await asyncio.sleep(0.25); cmd("padbtn 0 6 0")
    s = await wait_for(lambda s: s["state"] == "setup", 4)
    check("misto: START sul joystick fisico funziona come prima", s is not None)
    cmd("shot ph_mixed")
    await asyncio.sleep(0.6)
    ok = sum(1 for r in results if r[1])
    log(f"RISULTATO MISTO: {ok}/{len(results)} prove superate")
    with open(os.path.join(DIR, "mixed_report.txt"), "w") as f:
        for n, o, i in results:
            f.write(("OK   " if o else "FAIL ") + n + (f"  ({i})" if i else "") + "\n")
    cmd("quit")
    return ok == len(results)


if __name__ == "__main__":
    good = asyncio.run(mixed() if "--misto" in sys.argv else main())
    sys.exit(0 if good else 1)
