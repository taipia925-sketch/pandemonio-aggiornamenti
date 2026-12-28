# Traduce le arene disegnate a griglia (tools/mappe.py) nel formato di tools/arene.py e le controlla
# con la fisica vera del gioco: salti, doppio salto, cadute, portali.
#
# Griglia 28 x 15 caselle da 40 px (riga 0 in alto). Ogni carattere è una casella:
#   .  vuoto            #  blocco pieno            =  passerella sottile (mezza casella, in cima alla casella)
#   k  blocco che si rompe                          c  passerella che crolla
#   1 2 3 4  punto di partenza: il personaggio sta in questa casella, appoggiato su quella sotto
#            (1 e 2 sono i due dell'uno contro uno: vanno su lati opposti)
#   B  cassa      X  barile esplosivo      P  trampolino      (tutti appoggiati sulla casella sotto)
#   V  getto di fiamma (fase 0)   v  getto di fiamma (fase 3,5)   (sulla casella sotto)
#   C  pressa dal soffitto (fase 0)   D  pressa (fase 4)          (colonna della pressa)
#   I  stalattite appesa al soffitto sopra questa colonna
# Le arene simmetriche si scrivono a metà (14 caratteri per riga): la metà destra si specchia da sola
# (1<->2, 3<->4). Gli elementi con parametri (portali, piattaforme mobili, colonne di bolle) vanno
# nella lista "extra" nel formato di tools/arene.py.
import math

W, H = 28, 15
MIR = {"1": "2", "2": "1", "3": "4", "4": "3"}


def full_rows(rows, mirror):
    assert len(rows) == H, "servono %d righe, ce ne sono %d" % (H, len(rows))
    out = []
    for i, r in enumerate(rows):
        r = r.ljust(W // 2 if mirror else W, ".")
        if mirror:
            assert len(r) == W // 2, "riga %d: %d caratteri invece di 14: %r" % (i, len(r), r)
            r = r + "".join(MIR.get(ch, ch) for ch in reversed(r))
        assert len(r) == W, "riga %d: %d caratteri invece di 28: %r" % (i, len(r), r)
        out.append(r)
    return out


def _rects(g, ch):
    """Unisce le caselle di un carattere in rettangoli (prima in larghezza, poi in altezza)."""
    used = [[False] * W for _ in range(H)]
    out = []
    for y in range(H):
        for x in range(W):
            if g[y][x] != ch or used[y][x]:
                continue
            w = 1
            while x + w < W and g[y][x + w] == ch and not used[y][x + w]:
                w += 1
            h = 1
            while y + h < H and all(g[y + h][x + i] == ch and not used[y + h][x + i] for i in range(w)):
                h += 1
            for yy in range(y, y + h):
                for xx in range(x, x + w):
                    used[yy][xx] = True
            out.append((x, y, w, h))
    return out


def _runs(g, ch):
    out = []
    for y in range(H):
        x = 0
        while x < W:
            if g[y][x] == ch:
                x0 = x
                while x < W and g[y][x] == ch:
                    x += 1
                out.append((x0, y, x - x0))
            else:
                x += 1
    return out


def to_elements(rows, extra, mirror):
    g = full_rows(rows, mirror)
    el = []
    for (x, y, w, h) in _rects(g, "#"):
        el.append(["S", x, y, w, h])
    for (x, y, w, h) in _rects(g, "k"):
        el.append(["K", x, y, w, h])
    for (x, y, l) in _runs(g, "="):
        el.append(["S", x, y, l, 0.5])
    for (x, y, l) in _runs(g, "c"):
        el.append(["CRM", x, y, l])
    sp = {}
    for y in range(H):
        for x in range(W):
            ch = g[y][x]
            if ch in "1234":
                sp[ch] = (x, y + 1)
            elif ch == "B":
                el.append(["B", x, y + 1])
            elif ch == "X":
                el.append(["BOMB", x, y + 1])
            elif ch == "P":
                el.append(["PAD", x, y + 1, 1200])
            elif ch in "Vv":
                el.append(["VENT", x + 0.5, y + 1, 0 if ch == "V" else 3.5])
            elif ch in "CD":
                el.append(["CRUSH", x + 0.5, 0 if ch == "C" else 4])
            elif ch == "I":
                el.append(["ICE", x + 0.5])
    assert len(sp) == 4, "servono i punti 1 2 3 4, trovati %s" % sorted(sp)
    v = []
    for k in "1234":
        v += [sp[k][0], sp[k][1]]
    el += [list(e) for e in extra]
    el.append(["SP4"] + v)
    return el


# ------------------------------------------------------------------ fisica (in caselle e secondi)
T = 40.0
RUN = 300.0 / T
JUMP = 770.0 / T
DJUMP = 680.0 / T
GRAV = 2000.0 / T
PW, PH = 0.5, 0.72         # capsula del personaggio
FEET = 14.25 / T           # dal centro ai piedi
DT = 1.0 / 60.0
RES = 4                    # griglia fine: 4 celle per casella
PORTAL_R = 30.0 / T
PORTAL_OUT = 58.0 / T


class Fine:
    def __init__(self, rects):
        self.w, self.h = W * RES, (H + 3) * RES
        self.g = [[False] * self.w for _ in range(self.h)]
        for (x, y, l, a) in rects:
            for yy in range(int(round(y * RES)), int(math.ceil((y + a) * RES - 1e-6))):
                for xx in range(int(round(x * RES)), int(math.ceil((x + l) * RES - 1e-6))):
                    if 0 <= xx < self.w and 0 <= yy < self.h:
                        self.g[yy][xx] = True

    def solid(self, x, y):
        xx, yy = int(math.floor(x * RES)), int(math.floor(y * RES))
        if xx < 0 or xx >= self.w or yy < 0 or yy >= self.h:
            return False
        return self.g[yy][xx]

    def box(self, cx, cy):
        """La capsula con il centro in (cx, cy) tocca il terreno?"""
        x0, x1 = cx - PW / 2 + 0.02, cx + PW / 2 - 0.02
        y0, y1 = cy - PH / 2 + 0.02, cy + PH / 2 - 0.02
        xs = [x0, (x0 + x1) / 2, x1]
        ys = [y0, (y0 + y1) / 2, y1]
        return any(self.solid(a, b) for a in xs for b in ys)


def rects_of(objs):
    rs = []
    for k, d in objs:
        if k in ("solid", "break"):
            rs.append(d)
        elif k == "crumble":
            rs.append((d[0], d[1], d[2], 0.35))
        elif k == "mover":
            # la piattaforma mobile conta nei due estremi della corsa (ci si sale e ci si fa portare)
            rs.append((d[0], d[1], d[2], 0.35))
            rs.append((d[0] + d[3], d[1] + d[4], d[2], 0.35))
        elif k == "box":
            rs.append((d[0] - 0.45, d[1] - 0.9, 0.9, 0.9))
        elif k == "bomb":
            rs.append((d[0] - 0.55, d[1] - 1.4, 1.1, 1.4))
    return rs


def portals_of(objs):
    vec = {"l": (-1, 0), "r": (1, 0), "u": (0, -1), "d": (0, 1)}
    out = []
    for k, d in objs:
        if k == "portal":
            ax, ay, ad, bx, by, bd, c, one = d
            out.append(((ax, ay), vec[ad], (bx, by), vec[bd], bool(one)))
    return out


LIFTS = []   # rettangoli delle colonne di bolle dell'arena in prova (x0, y0, x1, y1)


def simulate(f, ports, x, y, vx_in, policy, steps=200):
    """Un salto/caduta. Ritorna ('land', x, ysup, porta) | ('void',) | ('stuck',).
    policy = (dir, salto, t_doppio, t_stop)."""
    dirx, jump, tdj, tstop = policy[:4]
    tstart = policy[4] if len(policy) > 4 else 0.0
    vx = dirx * RUN if tstart <= 0.0 else 0.0
    vy = -JUMP if jump else 0.0
    used_dj = tdj is None
    cy = y - FEET
    t = 0.0
    t_air = 0.0 if jump else None      # da quando si è in aria (le cadute contano da lì)
    tele = 0
    pcd = 0.0
    for _ in range(steps):
        t += DT
        ta = (t - t_air) if t_air is not None else -1.0
        if tstart > 0.0 and ta >= tstart and (tstop is None or ta < tstop):
            vx = dirx * RUN
        if tstop is not None and ta >= tstop:
            vx = 0.0
        if not used_dj and ta >= tdj:
            vy = -DJUMP
            used_dj = True
        vy += GRAV * DT
        for (lx0, ly0, lx1, ly1) in LIFTS:
            if lx0 <= x <= lx1 and ly0 <= cy <= ly1:
                vy = max(vy - 70.0 * DT, -570.0 / T)
                if t_air is None:
                    t_air = t
        nx = x + vx * DT
        if not f.box(nx, cy):
            x = nx
        ny = cy + vy * DT
        if f.box(x, ny):
            if vy > 0:
                if t_air is not None and ta > 0.05:
                    yy = ny
                    while f.box(x, yy) and yy > cy - 0.2:
                        yy -= 0.02
                    return ("land", x, yy + FEET, tele)
            vy = 0.0
        else:
            cy = ny
            if t_air is None:
                t_air = t
        pcd -= DT
        if pcd <= 0:
            for (a, da, b, db, one) in ports:
                for (m, dd, o, od, ok) in [(a, da, b, db, True), (b, db, a, da, not one)]:
                    if ok and math.dist((x, cy), m) < PORTAL_R:
                        x, cy = o[0] + od[0] * PORTAL_OUT, o[1] + od[1] * PORTAL_OUT
                        spd = min(max(math.hypot(vx, vy), 380 / T), 650 / T)
                        vx, vy = od[0] * spd, od[1] * spd
                        tele += 1
                        pcd = 0.5
                        if t_air is None:
                            t_air = t
                        break
        if cy > H + 0.6:
            return ("void",)
        if tele > 3:
            return ("loop",)
    return ("stuck",)


def stand_points(f):
    """Punti dove si sta in piedi: centro di ogni mezza casella con terreno sotto e spazio sopra."""
    pts = []
    for i in range(W * 2 + 1):
        x = i / 2.0
        if x < 0.3 or x > W - 0.3:
            continue
        for yi in range(1, H * RES + RES):
            ys = yi / RES
            if f.solid(x, ys + 0.01) and not f.solid(x, ys - 0.01) and not f.box(x, ys - FEET - 0.02):
                pts.append((x, ys))
    return pts


POLICIES = []
for d in (-1, 0, 1):
    for tdj in (None, 0.18, 0.32, 0.5):
        for ts in (None, 0.25, 0.45):
            if d == 0 and ts is not None:
                continue
            POLICIES.append((d, True, tdj, ts))
for d in (-1, 1):
    # salto dritto e poi si sterza (per girare attorno a una piattaforma sopra la testa)
    for tdj in (None, 0.3, 0.45):
        for tst in (0.25, 0.4):
            POLICIES.append((d, True, tdj, None, tst))
for d in (-1, 1):
    for tdj in (None, 0.15, 0.35):
        for ts in (None, 0.12, 0.3):
            POLICIES.append((d, False, tdj, ts))


def reach_graph(objs):
    # i blocchi che si rompono non chiudono i passaggi (si abbattono a colpi)
    f = Fine(rects_of([o for o in objs if o[0] != "break"]))
    LIFTS[:] = [(d[0] - 0.8, d[1], d[0] + 0.8, d[2]) for k, d in objs if k == "lift"]
    ports = portals_of(objs)
    pts = stand_points(f)
    key = lambda x, y: (round(x * 2) / 2.0, round(y * RES) / RES)
    nodes = {key(x, y) for (x, y) in pts}
    edges = {n: set() for n in nodes}
    for n in nodes:
        # camminando ci si sposta sulla stessa superficie
        for dx in (-0.5, 0.5):
            m = (n[0] + dx, n[1])
            if m in nodes and not f.box(m[0], m[1] - FEET - 0.02):
                edges[n].add(m)
        for pol in POLICIES:
            r = simulate(f, ports, n[0], n[1], 0.0, pol)
            if r[0] == "land":
                m = key(r[1], r[2])
                best = min(nodes, key=lambda q: abs(q[0] - m[0]) + abs(q[1] - m[1]) * 2) if m not in nodes else m
                if abs(best[0] - m[0]) <= 0.6 and abs(best[1] - m[1]) <= 0.3:
                    edges[n].add(best)
    return f, nodes, edges


def _bfs(edges, start):
    seen = {start}
    st = [start]
    while st:
        n = st.pop()
        for m in edges[n]:
            if m not in seen:
                seen.add(m)
                st.append(m)
    return seen


def check_reach(objs, spawns):
    """Tutte le superfici raggiungibili da tutte le partenze, e da ogni superficie si torna alle partenze."""
    f, nodes, edges = reach_graph(objs)
    probs = []
    key = lambda x, y: (round(x * 2) / 2.0, round(y * RES) / RES)
    sp_nodes = []
    for (x, y) in spawns:
        k = key(x, y)
        if k not in nodes:
            probs.append("partenza %s non è una superficie su cui stare" % str((x, y)))
            return probs, f, nodes
        sp_nodes.append(k)
    rev = {n: set() for n in nodes}
    for n in nodes:
        for m in edges[n]:
            rev[m].add(n)
    fw = _bfs(edges, sp_nodes[0])
    bw = _bfs(rev, sp_nodes[0])
    for s in sp_nodes[1:]:
        if s not in fw or s not in bw:
            probs.append("le partenze %s e %s non sono collegate" % (str(sp_nodes[0]), str(s)))
    lost = sorted(nodes - fw)
    trap = sorted((nodes & fw) - bw)
    # raggruppa per superficie
    def groups(lst):
        gs = []
        for n in lst:
            if gs and gs[-1][-1][1] == n[1] and abs(gs[-1][-1][0] - n[0]) <= 0.5:
                gs[-1].append(n)
            else:
                gs.append([n])
        return gs
    for gset in groups(sorted(lost, key=lambda n: (n[1], n[0]))):
        if len(gset) >= 2:
            probs.append("superficie irraggiungibile x %.1f-%.1f y %.2f" % (gset[0][0], gset[-1][0], gset[0][1]))
    for gset in groups(sorted(trap, key=lambda n: (n[1], n[0]))):
        if len(gset) >= 2:
            probs.append("superficie da cui non si torna x %.1f-%.1f y %.2f" % (gset[0][0], gset[-1][0], gset[0][1]))
    return probs, f, nodes


def check_portals(objs):
    """Portali: bocche libere, lontane tra loro, uscite libere che portano a terra, niente circuiti."""
    f = Fine(rects_of(objs))
    ports = portals_of(objs)
    probs = []
    mouths = []
    for (a, da, b, db, one) in ports:
        mouths += [a, b]
    for i in range(len(mouths)):
        for j in range(i + 1, len(mouths)):
            if math.dist(mouths[i], mouths[j]) < 3.0:
                probs.append("bocche dei portali troppo vicine %s %s" % (mouths[i], mouths[j]))
    for m in mouths:
        for k in range(16):
            for rr in (0.5, 0.8):
                px = m[0] + math.cos(k * math.tau / 16) * rr
                py = m[1] + math.sin(k * math.tau / 16) * rr
                if f.solid(px, py):
                    probs.append("bocca del portale %s tocca il terreno" % str(m))
                    break
            else:
                continue
            break
    for (a, da, b, db, one) in ports:
        exits = [(b, db)] + ([] if one else [(a, da)])
        for (o, od) in exits:
            if od == (0, 1):
                probs.append("uscita %s verso il basso: vietata" % str(o))
            ex, ey = o[0] + od[0] * PORTAL_OUT, o[1] + od[1] * PORTAL_OUT
            if f.box(ex, ey):
                probs.append("uscita del portale %s dentro il terreno" % str(o))
                continue
            for k in range(1, 6):
                if f.box(o[0] + od[0] * k * 0.5, o[1] + od[1] * k * 0.5):
                    probs.append("uscita del portale %s senza spazio libero davanti" % str(o))
                    break
            # traiettoria vera all'uscita, a velocità minima e massima, senza toccare i comandi
            for spd in (380 / T, 520 / T, 650 / T):
                x, cy = ex, ey
                vx, vy = od[0] * spd, od[1] * spd
                res = None
                for st in range(240):
                    vy += GRAV * DT
                    nx = x + vx * DT
                    if not f.box(nx, cy):
                        x = nx
                    else:
                        vx = 0
                    ny = cy + vy * DT
                    if f.box(x, ny):
                        if vy > 0:
                            res = "land"
                            break
                        vy = 0
                    else:
                        cy = ny
                    if st > 6:
                        for m in mouths:
                            if math.dist(m, (x, cy)) < PORTAL_R + 0.3:
                                res = "loop %s" % str(m)
                                break
                    if res or cy > H + 0.6:
                        res = res or "void"
                        break
                if res != "land":
                    probs.append("uscita del portale %s a %d px/s: %s" % (str(o), spd * T, res or "non atterra"))
                    break
    return probs
