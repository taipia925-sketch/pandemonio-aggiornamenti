# Le arene di Pandemonio 5: 60 arene (5 mondi x 12) per 4 giocatori, progettate a griglia in tools/mappe.py.
# Griglia in caselle da 40 px: arena 28 x 15. Sotto e ai lati c'è il vuoto. Tutto è simmetrico (a sinistra
# si descrive la metà sinistra, la destra si specchia da sola), così nessun lato e nessun giocatore è avvantaggiato.
#
# Terreno
#   "s" x,y,l,a        blocco a sinistra (+ gemello)      "c" y,l,a        blocco al centro
#   "p" [x,y,...]      sagoma a sinistra (+ gemella)      "pc" [x,y,...]   sagoma centrale simmetrica
#   "k" x,y,l,a        blocco che si rompe (+ gemello)    "kc" y,l,a       blocco che si rompe al centro
#   "b" x,y            cassa sulla superficie y (+ gemella)
# Elementi
#   "bomb" x,y         barile esplosivo sulla superficie y (+ gemello);  "bombc" y  al centro
#   "mov" x,y,l,dx,dy,periodo   piattaforma mobile (+ gemella, moto specchiato);  "movc" y,l,dx,dy,periodo
#   "crm" x,y,l        piattaforma che crolla (+ gemella)  "crmc" y,l
#   "pad" x,y,forza    trampolino sulla superficie y (+ gemello)
#   "crush" x          pressa dal soffitto fino al terreno sotto (+ gemella)
#   "vent" x,y         getto di fiamma sulla superficie y (+ gemello)
#   "ice" x            stalattite appesa al terreno sopra la colonna x (+ gemella);  "icec" al centro
#   "lift" x,y0,y1     colonna di bolle che spinge in su tra y0 e y1 (+ gemella);  "liftc" y0,y1
#   "port" ax,ay,adir,bx,by,bdir,sensounico   coppia di portali (+ coppia gemella); dir = "l","r","u","d" verso cui
#                      si esce da quel portale; sensounico 1 = si entra solo da a e si esce solo da b
#   "sp" x1,y1,x2,y2   i 4 punti di partenza: due a sinistra (superficie y) + i gemelli
# (con SP4 i primi due punti sono quelli dell'1 contro 1: vanno messi su lati opposti)
# Pezzi SINGOLI (maiuscole, senza gemello: per le arene asimmetriche)
#   "S" x,y,l,a  "K" x,y,l,a  "B" x,y  "BOMB" x,y  "MOV" x,y,l,dx,dy,periodo  "CRM" x,y,l  "PAD" x,y,forza
#   "VENT" x,y,fase  "CRUSH" x,fase  "ICE" x  "LIFT" x,y0,y1  "PORT" ax,ay,adir,bx,by,bdir,sensounico
#   "SP4" x1,y1,x2,y2,x3,y3,x4,y4   i 4 punti di partenza scritti uno per uno
# Uso: python3 tools/arene.py anteprima.png  |  python3 tools/arene.py --gd  |  python3 tools/arene.py --check
import sys, math

W, H = 28, 15

# Le arene si disegnano a griglia in tools/mappe.py (vedi tools/griglia.py): qui diventano elementi.
sys.path.insert(0, __import__("os").path.dirname(__import__("os").path.abspath(__file__)))
import griglia
from mappe import MONDI
ARENE = [[(nm, idea, griglia.to_elements(rows, extra, mir)) for (nm, idea, rows, extra, mir) in lst] for lst in MONDI]

def mx(x): return W - x

def expand(el):
    """Elenco piatto di oggetti (gemelli compresi), in caselle."""
    out = []
    for e in el:
        k = e[0]
        if k == "s":
            x, y, l, a = e[1:]
            out += [("solid", (x, y, l, a)), ("solid", (mx(x + l), y, l, a))]
        elif k == "c":
            y, l, a = e[1:]
            out.append(("solid", (W / 2 - l / 2, y, l, a)))
        elif k == "p":
            pts = e[1]
            out.append(("poly", pts))
            out.append(("poly", [mx(v) if i % 2 == 0 else v for i, v in enumerate(pts)]))
        elif k == "pc":
            out.append(("poly", e[1]))
        elif k == "k":
            x, y, l, a = e[1:]
            out += [("break", (x, y, l, a)), ("break", (mx(x + l), y, l, a))]
        elif k == "kc":
            y, l, a = e[1:]
            out.append(("break", (W / 2 - l / 2, y, l, a)))
        elif k == "b":
            out += [("box", (e[1] + 0.5, e[2])), ("box", (mx(e[1] + 0.5), e[2]))]
        elif k == "bomb":
            out += [("bomb", (e[1] + 0.5, e[2])), ("bomb", (mx(e[1] + 0.5), e[2]))]
        elif k == "bombc":
            out.append(("bomb", (W / 2, e[1])))
        elif k == "mov":
            x, y, l, dx, dy, per = e[1:]
            out += [("mover", (x, y, l, dx, dy, per)), ("mover", (mx(x + l), y, l, -dx, dy, per))]
        elif k == "movc":
            y, l, dx, dy, per = e[1:]
            out.append(("mover", (W / 2 - l / 2, y, l, dx, dy, per)))
        elif k == "crm":
            x, y, l = e[1:]
            out += [("crumble", (x, y, l)), ("crumble", (mx(x + l), y, l))]
        elif k == "crmc":
            y, l = e[1:]
            out.append(("crumble", (W / 2 - l / 2, y, l)))
        elif k == "pad":
            x, y, pw = e[1:]
            out += [("pad", (x + 0.5, y, pw)), ("pad", (mx(x + 0.5), y, pw))]
        elif k == "crush":
            out += [("crusher", (e[1],)), ("crusher", (mx(e[1]),))]
        elif k == "vent":
            out += [("vent", (e[1], e[2])), ("vent", (mx(e[1]), e[2]))]
        elif k == "ice":
            out += [("icicle", (e[1],)), ("icicle", (mx(e[1]),))]
        elif k == "icec":
            out.append(("icicle", (W / 2,)))
        elif k == "lift":
            x, y0, y1 = e[1:]
            out += [("lift", (x, y0, y1)), ("lift", (mx(x), y0, y1))]
        elif k == "liftc":
            out.append(("lift", (W / 2, e[1], e[2])))
        elif k == "port":
            ax, ay, ad, bx, by, bd, one = e[1:]
            flip = {"l": "r", "r": "l", "u": "u", "d": "d"}
            out.append(("portal", (ax, ay, ad, bx, by, bd, 0, one)))
            out.append(("portal", (mx(ax), ay, flip[ad], mx(bx), by, flip[bd], 1, one)))
        elif k == "S":
            out.append(("solid", tuple(e[1:5])))
        elif k == "K":
            out.append(("break", tuple(e[1:5])))
        elif k == "B":
            out.append(("box", (e[1] + 0.5, e[2])))
        elif k == "BOMB":
            out.append(("bomb", (e[1] + 0.5, e[2])))
        elif k == "MOV":
            out.append(("mover", tuple(e[1:7])))
        elif k == "CRM":
            out.append(("crumble", tuple(e[1:4])))
        elif k == "PAD":
            out.append(("pad", (e[1] + 0.5, e[2], e[3])))
        elif k == "VENT":
            out.append(("vent", (e[1], e[2])))
        elif k == "CRUSH":
            out.append(("crusher", (e[1],)))
        elif k == "ICE":
            out.append(("icicle", (e[1],)))
        elif k == "LIFT":
            out.append(("lift", tuple(e[1:4])))
        elif k == "PORT":
            ax, ay, ad, bx, by, bd, one = e[1:8]
            out.append(("portal", (ax, ay, ad, bx, by, bd, 0, one)))
        elif k == "SP4":
            v = e[1:9]
            out.append(("spawns", [(v[0] + 0.5, v[1]), (v[2] + 0.5, v[3]), (v[4] + 0.5, v[5]), (v[6] + 0.5, v[7])]))
        elif k == "sp":
            x1, y1, x2, y2 = e[1:]
            out.append(("spawns", [(x1 + 0.5, y1), (mx(x1 + 0.5), y1), (x2 + 0.5, y2), (mx(x2 + 0.5), y2)]))
    return out

# ------------------------------------------------------------------ controlli di progetto
def solids_rects(objs, with_breakables=True):
    rs = []
    for k, d in objs:
        if k == "solid" or (k == "break" and with_breakables):
            rs.append(d)
        elif k == "crumble":
            rs.append((d[0], d[1], d[2], 0.35))
        elif k == "mover":
            rs.append((d[0], d[1], d[2], 0.35))
        elif k == "poly":
            xs, ys = d[0::2], d[1::2]
            rs.append(("poly", d))
    return rs

def point_in_poly(px, py, pts):
    xs, ys = pts[0::2], pts[1::2]
    n = len(xs); inside = False
    j = n - 1
    for i in range(n):
        if ((ys[i] > py) != (ys[j] > py)) and (px < (xs[j] - xs[i]) * (py - ys[i]) / (ys[j] - ys[i] + 1e-9) + xs[i]):
            inside = not inside
        j = i
    return inside

def solid_at(objs, x, y):
    for r in solids_rects(objs):
        if r[0] == "poly":
            if point_in_poly(x, y, r[1]): return True
        else:
            rx, ry, rl, ra = r
            if rx <= x <= rx + rl and ry <= y <= ry + ra: return True
    return False

def first_solid_below(objs, x, y, ymax=16):
    yy = y
    while yy < ymax:
        if solid_at(objs, x, yy): return yy
        yy += 0.05
    return None

def check(name, objs):
    probs = []
    sp = [d for k, d in objs if k == "spawns"]
    if not sp:
        probs.append("mancano i punti di partenza")
    else:
        pts = sp[0]
        for (x, y) in pts:
            if not solid_at(objs, x, y + 0.1):
                probs.append("partenza %s non poggia su niente" % str((x, y)))
            for dy in (0.3, 1.0, 1.6, 2.2):
                if solid_at(objs, x, y - dy) or solid_at(objs, x - 0.35, y - dy) or solid_at(objs, x + 0.35, y - dy):
                    probs.append("partenza %s senza spazio sopra" % str((x, y)))
                    break
        for i in range(len(pts)):
            for j in range(i + 1, len(pts)):
                d = math.dist(pts[i], pts[j])
                if d < 4.0:
                    probs.append("partenze troppo vicine %s %s (%.1f caselle)" % (pts[i], pts[j], d))
    # trappole di soffitto: un ripiano con un soffitto pieno a meno di 2,6 caselle sopra (non ci si sta in piedi)
    for k, d in objs:
        if k in ("solid", "break"):
            x, y, l, a = d
            for sx in [x + 0.3 + i * 0.5 for i in range(int(l * 2))]:
                if sx > x + l - 0.3: break
                if solid_at(objs, sx, y - 0.05): continue
                for dy in (0.6, 1.2, 1.8, 2.4):
                    if solid_at(objs, sx, y - dy):
                        probs.append("spazio basso sopra %s a x %.1f (%.1f caselle)" % (str(d), sx, dy))
                        break
                else:
                    continue
                break
    # portali: chi esce non deve rientrare subito in un altro portale (né cadere dritto in uno)
    ports = [d for k, d in objs if k == "portal"]
    mouths = []
    for d in ports:
        mouths += [(d[0], d[1]), (d[3], d[4])]
    vec = {"l": (-1, 0), "r": (1, 0), "u": (0, -1), "d": (0, 1)}
    for d in ports:
        ends = [(d[3], d[4], d[5])] if d[7] else [(d[3], d[4], d[5]), (d[0], d[1], d[2])]
        for (px, py, pd) in ends:
            ex, ey = px + vec[pd][0] * 1.4, py + vec[pd][1] * 1.4
            if solid_at(objs, ex, ey):
                probs.append("uscita del portale %s dentro il terreno" % str((px, py)))
            # traiettoria: esce a 420 px/s nella direzione, poi cade
            vx, vy = vec[pd][0] * 420 / 40.0, vec[pd][1] * 420 / 40.0
            x, y = ex, ey
            for st in range(120):
                vy += 2000 / 40.0 / 60.0
                x += vx / 60.0; y += vy / 60.0
                if solid_at(objs, x, y + 0.5): break
                hitm = [m for m in mouths if math.dist(m, (x, y)) < 1.1 and m != (px, py)]
                if hitm:
                    probs.append("uscita del portale %s finisce dentro il portale %s" % (str((px, py)), str(hitm[0])))
                    break
                if y > 15.5:
                    probs.append("uscita del portale %s cade nel vuoto" % str((px, py)))
                    break
    sp = [d for k, d in objs if k == "spawns"]
    if sp:
        pr, _f, _n = griglia.check_reach(objs, sp[0])
        probs += pr
    probs += griglia.check_portals(objs)
    return probs

# ------------------------------------------------------------------ anteprima
WORLD_COL = [((242, 120, 70), (90, 30, 20)), ((140, 195, 235), (33, 56, 97)), ((160, 205, 110), (43, 77, 33)),
             ((242, 170, 180), (87, 36, 51)), ((105, 200, 195), (18, 66, 77))]

def preview(path):
    from PIL import Image, ImageDraw
    TS = 16
    cols = 6
    flat = [(w, i, a) for w, lst in enumerate(ARENE) for i, a in enumerate(lst)]
    only = [int(v) for v in sys.argv[2].split(",")] if len(sys.argv) > 2 else None
    if only is not None:
        flat = [f for f in flat if f[0] in only]
    rows = (len(flat) + cols - 1) // cols
    img = Image.new("RGB", (cols * (W * TS + 12), rows * (H * TS + 30)), (25, 25, 25))
    d = ImageDraw.Draw(img)
    for q, (w, i, (nm, idea, el)) in enumerate(flat):
        bg, fg = WORLD_COL[w]
        if True:
            ox, oy = (q % cols) * (W * TS + 12), (q // cols) * (H * TS + 30)
            d.rectangle([ox, oy + 20, ox + W * TS, oy + 20 + H * TS], fill=bg)
            d.text((ox + 2, oy + 4), "%d.%d %s" % (w, i, nm), fill=(255, 255, 255))
            objs = expand(el)
            P = lambda x, y: (ox + x * TS, oy + 20 + y * TS)
            for k, dd in objs:
                if k == "solid":
                    x, y, l, a = dd; d.rectangle([P(x, y), P(x + l, y + a)], fill=fg)
                elif k == "poly":
                    d.polygon([P(dd[j], dd[j + 1]) for j in range(0, len(dd), 2)], fill=fg)
                elif k == "break":
                    x, y, l, a = dd; d.rectangle([P(x, y), P(x + l, y + a)], fill=(240, 205, 120), outline=fg)
                elif k == "box":
                    x, y = dd; d.rectangle([P(x - 0.45, y - 0.9), P(x + 0.45, y)], fill=(200, 140, 70), outline=(90, 60, 30))
                elif k == "bomb":
                    x, y = dd; d.rectangle([P(x - 0.5, y - 1.4), P(x + 0.5, y)], fill=(220, 40, 40)); d.text(P(x - 0.25, y - 1.1), "B", fill=(255, 255, 255))
                elif k == "mover":
                    x, y, l, dx, dy, per = dd
                    d.rectangle([P(x, y), P(x + l, y + 0.35)], fill=(255, 255, 255))
                    d.line([P(x + l / 2, y + 0.2), P(x + l / 2 + dx, y + 0.2 + dy)], fill=(255, 255, 255))
                elif k == "crumble":
                    x, y, l = dd
                    for j in range(int(l * 2)):
                        d.rectangle([P(x + j * 0.5 + 0.03, y), P(x + j * 0.5 + 0.47, y + 0.35)], fill=(230, 240, 255))
                elif k == "pad":
                    x, y, pw = dd; d.rectangle([P(x - 0.6, y - 0.3), P(x + 0.6, y)], fill=(255, 230, 60))
                elif k == "crusher":
                    x = dd[0]; d.rectangle([P(x - 1.35, 1), P(x + 1.35, 2.2)], fill=(80, 80, 80)); d.line([P(x, 0), P(x, 1)], fill=(80, 80, 80), width=3)
                elif k == "vent":
                    x, y = dd; d.rectangle([P(x - 0.7, y - 0.3), P(x + 0.7, y)], fill=(255, 140, 0)); d.line([P(x, y), P(x, y - 7)], fill=(255, 140, 0))
                elif k == "icicle":
                    x = dd[0]; y = 0
                    while y < 15 and not solid_at(objs, x, y): y += 0.1
                    while y < 15 and solid_at(objs, x, y): y += 0.1
                    d.polygon([P(x - 0.4, y), P(x + 0.4, y), P(x, y + 1.2)], fill=(230, 250, 255))
                elif k == "lift":
                    x, y0, y1 = dd; d.rectangle([P(x - 0.8, y0), P(x + 0.8, y1)], outline=(220, 255, 255))
                elif k == "portal":
                    ax, ay, ad, bx, by, bd, c, one = dd
                    pc = [(255, 90, 230), (80, 255, 215)][c]
                    for (x, y, dr) in [(ax, ay, ad), (bx, by, bd)]:
                        d.ellipse([P(x - 0.9, y - 0.9), P(x + 0.9, y + 0.9)], outline=pc, width=3)
                        v = {"l": (-1, 0), "r": (1, 0), "u": (0, -1), "d": (0, 1)}[dr]
                        d.line([P(x, y), P(x + v[0] * 1.3, y + v[1] * 1.3)], fill=pc, width=2)
                elif k == "spawns":
                    for j, (x, y) in enumerate(dd):
                        d.ellipse([P(x - 0.4, y - 1.2), P(x + 0.4, y)], fill=[(60, 120, 255), (255, 60, 60), (255, 220, 40), (60, 220, 90)][j])
    img.save(path)

def gd():
    def fmt(v):
        if isinstance(v, (list, tuple)): return "[" + ", ".join(fmt(x) for x in v) + "]"
        if isinstance(v, str): return '"%s"' % v
        if isinstance(v, float) and v.is_integer(): return str(int(v))
        return str(v)
    lines = ["const ARENE := ["]
    for lst in ARENE:
        lines.append("\t[")
        for nm, idea, el in lst:
            lines.append('\t\t["%s", "%s", %s],' % (nm, idea, fmt(el)))
        lines.append("\t],")
    lines.append("]")
    print("\n".join(lines))

if __name__ == "__main__":
    if sys.argv[1] == "--gd":
        gd()
    elif sys.argv[1] == "--check":
        tot = 0
        for w, lst in enumerate(ARENE):
            for i, (nm, idea, el) in enumerate(lst):
                pr = check(nm, expand(el))
                tot += len(pr)
                print("%d.%d %-18s %s" % (w, i, nm, "ok" if not pr else ""))
                for p in pr: print("      - " + p)
        print("problemi:", tot)
    else:
        preview(sys.argv[1])
