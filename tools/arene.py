# Le arene di Pandemonio 3: 10 arene (5 mondi x 2), progettate a mano, ognuna attorno a un'idea di gioco.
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

ARENE = [
  # =============================================================== IL FORNO
  [
    ["Bocca del Forno",
     "asimmetrica: a sinistra il pavimento lungo e aperto, a destra il piano di cottura più alto con i getti di fuoco; "
     "in mezzo la brace, attraversata da una pala che crolla; la pala appesa in alto domina il centro",
     [["S", 0, 12, 11, 3],                   # pavimento sinistro, lungo: tiri da lontano
      ["S", 15, 10, 13, 5],                  # piano di cottura a destra, più alto: vantaggio d'altezza...
      ["VENT", 19.5, 10, 0], ["VENT", 24, 10, 3.5],   # ...ma i fornelli sputano fuoco a turno
      ["CRM", 11, 12, 4],                    # pala sulla brace: crolla se ci si ferma
      ["S", 10, 6.5, 6, 0.5],                # pala appesa alle catene: il centro alto
      ["S", 1, 7, 5, 0.5],                   # mensola dei barattoli (sinistra)
      ["S", 22, 5, 5, 0.5],                  # cappa (destra, la più alta)
      ["K", 17, 8, 1, 2],                    # riparo di mattoni che si rompe sul piano
      ["BOMB", 8, 12], ["B", 3, 12],
      ["SP4", 1, 12, 26, 10, 6, 12, 21, 10]]],
    ["Pressa della Pasta",
     "simmetrica e stretta: corridoio lungo dove le due presse battono proprio dove ci si scontra; "
     "passerelle sopra e un trampolino negli angoli per salire in alto",
     [["c", 12, 26, 3],                      # pavimento
      ["s", 0, 9, 1, 3],                     # sponde ai bordi: rifugi
      ["s", 3, 8, 5, 0.5],                   # passerelle
      ["c", 4.5, 5, 0.5],                    # mattarello appeso al centro
      ["s", 1, 4, 4, 0.5],                   # mensole in alto
      ["kc", 10.5, 1, 1.5],                  # riparo centrale che si rompe
      ["crush", 9.5],                        # presse sulle corsie dove ci si incrocia
      ["pad", 1, 12, 1150],
      ["b", 6, 12],
      ["sp", 3, 12, 5, 8]]],
  ],
  # =============================================================== IL FRIGORIFERO
  [
    ["Ripiani",
     "asimmetrica: a sinistra il cartone del latte (riparo alto) e il ripiano coi ghiaccioli, "
     "a destra lo sportello con le mensole a scala; il ponte di ghiaccio sul buco crolla",
     [["S", 1, 13, 11, 2], ["S", 15, 13, 12, 2],      # ripiano basso con un buco
      ["CRM", 12, 13, 3],                              # ponte di ghiaccio
      ["S", 4.5, 10, 2, 3],                            # cartone del latte: riparo basso, scoperto dall'alto
      ["S", 8, 9.5, 4.5, 0.5],                         # ripiano medio sinistro
      ["S", 0, 3.5, 10, 0.5],                          # ripiano alto sinistro
      ["ICE", 8.5],                                    # ghiacciolo sotto il ripiano alto
      ["S", 19, 10, 7, 0.5], ["S", 21, 6.5, 6, 0.5], ["S", 22, 3, 5, 0.5],   # mensole dello sportello
      ["PAD", 16, 13, 1200],                           # trampolino verso lo sportello
      ["BOMB", 24, 10], ["B", 9, 13],
      ["SP4", 2, 13, 21, 10, 9.5, 9.5, 18, 13]]],
    ["Freezer",
     "simmetrica, verticale: un grande cubetto di ghiaccio al centro da conquistare, ponti che crollano ai lati, "
     "stalattiti che cadono su chi sta sotto",
     [["s", 0, 12, 9, 3],                    # pavimenti
      ["c", 8, 6, 4],                        # cubetto di ghiaccio
      ["crm", 9, 12, 2],                     # ponti di ghiaccio tra pavimento e cubetto
      ["c", 2, 22, 1],                       # soffitto
      ["s", 2, 7.5, 4, 0.5],                 # mensole laterali
      ["ice", 9.5], ["icec"],                # stalattiti
      ["pad", 0, 12, 1150],                  # trampolini negli angoli
      ["k", 6, 10.5, 1, 1.5],
      ["sp", 2, 12, 3, 7.5]]],
  ],
  # =============================================================== L'ORTO
  [
    ["Orto Pensile",
     "asimmetrica: isola grande e bassa a sinistra, isolette alte a destra; una piattaforma va avanti e indietro, "
     "una sale e scende; il trampolino al centro porta alla zucca appesa",
     [["S", 0, 11, 7, 4],                    # isola grande
      ["S", 10, 13, 6, 2],                   # isola bassa al centro
      ["S", 20, 9, 6, 2],                    # isola alta a destra
      ["S", 3, 5, 4, 0.5],                   # ramo alto sinistro
      ["S", 12, 6, 4, 0.5],                  # zucca appesa al centro
      ["S", 24, 4, 4, 0.5],                  # ramo alto destro
      ["MOV", 7, 9, 3, 3, 0, 5.0],           # tavoletta che va e viene
      ["MOV", 16.5, 11, 3, 0, -4, 4.0],      # ascensore di foglie
      ["PAD", 11, 13, 1250],
      ["K", 22, 7.5, 1, 1.5], ["BOMB", 14, 13],
      ["SP4", 1, 11, 25, 9, 5, 11, 21, 9]]],
    ["Fagiolo Magico",
     "verticale e asimmetrica: un gambo sottile con le foglie alternate come in una pianta vera; "
     "si sale a zig-zag, la cima è esposta da ogni lato",
     [["S", 0, 13, 9, 2], ["S", 19, 13, 9, 2],     # terreno ai lati, vuoto al centro
      ["S", 13.5, 3, 1, 12],                       # gambo sottile
      ["S", 13, 2.5, 2, 0.5],                      # germoglio in cima
      ["S", 9.5, 10, 4, 0.5],                      # foglia bassa (sinistra)
      ["S", 14.5, 7, 4, 0.5],                      # foglia media (destra)
      ["S", 9.5, 5.5, 4, 0.5],                     # foglia alta (sinistra)
      ["S", 2, 8, 4, 0.5], ["S", 21, 9, 4, 0.5],   # rami esterni a quote diverse
      ["S", 23, 4.5, 4, 0.5],
      ["PAD", 6, 13, 1200], ["PAD", 20, 13, 1200],
      ["B", 2, 13], ["BOMB", 25, 13],
      ["SP4", 4, 13, 23, 13, 3, 8, 16, 7]]],
  ],
  # =============================================================== LA TAVOLA
  [
    ["Tavola Imbandita",
     "sopra e sotto il tavolo; il lampadario appeso domina il centro, i portali sotto il tavolo portano agli angoli in alto",
     [["c", 13, 26, 2],                      # pavimento
      ["c", 7, 20, 1],                       # tavolo
      ["s", 5, 8, 1, 5],                     # gambe del tavolo (ripari sotto)
      ["s", 0, 9, 3, 1],                     # sedie ai lati
      ["c", 2.5, 4, 0.5],                    # lampadario appeso
      ["s", 0, 4, 4, 1],                     # mensole in alto agli angoli
      ["bombc", 7],
      ["port", 9, 12, "l", 2, 3, "r", 0],    # sotto il tavolo <-> mensola in alto
      ["B", 9, 7], ["K", 17, 5.5, 1, 1.5],
      ["sp", 2, 13, 1, 9]]],
    ["Torta Nuziale",
     "verticale a piani: chi sale è più esposto; le candeline in cima sputano fiamme, i grissini ai lati crollano",
     [["c", 12, 20, 3],                      # piano basso
      ["c", 9, 14, 3],                       # piano medio
      ["c", 6, 8, 3],                        # piano alto
      ["s", 0, 9, 3, 1], ["s", 1, 5, 4, 1],  # mensole esterne
      ["crm", 3, 9, 4],                      # grissini tra mensola e torta
      ["vent", 11.5, 6],                     # candeline: fiamme a tempo sul piano alto
      ["kc", 4.5, 1, 1.5],                   # statuina degli sposi in cima: riparo che si rompe
      ["sp", 4, 12, 1, 9]]],
  ],
  # =============================================================== IL LAVELLO
  [
    ["Lavandino",
     "una vasca asimmetrica: a destra il rubinetto (colonna alta e beccuccio), a sinistra la pila di piatti; "
     "le bolle al centro sollevano, i piatti galleggiano",
     [["p", [1, 5, 2.2, 5, 4, 11.8, 14, 11.8, 14, 13, 3, 13]],   # vasca
      ["S", 8, 3.5, 3.5, 0.5],               # mensola della spugna (sinistra)
      ["S", 22, 0.5, 1, 5],                  # colonna del rubinetto
      ["S", 17, 4.5, 5, 0.5],                # beccuccio (più basso della mensola)
      ["LIFT", 14, 3, 11.8],                 # colonna di bolle
      ["MOV", 4, 7, 3, 3, 0, 6.0], ["MOV", 20, 8.5, 3, -3, 0, 6.0],
      ["K", 7, 10.3, 1, 1.5],
      ["B", 10, 11.8], ["BOMB", 24, 11.8],
      ["SP4", 6, 11.8, 21, 11.8, 1.1, 5, 25.9, 5]]],
    ["Scolapiatti",
     "asimmetrica: a sinistra lo scolapiatti coi piatti in piedi (ripari sottili), a destra la tazza gigante; "
     "lo scarico in basso è un portale a senso unico che riporta in alto",
     [["S", 5, 10, 9, 1],                    # griglia dello scolapiatti
      ["S", 6.3, 7.5, 0.4, 2.5], ["S", 8.8, 7.5, 0.4, 2.5], ["S", 11.3, 7.5, 0.4, 2.5],   # piatti in piedi
      ["S", 0, 13, 5, 2], ["S", 16, 13, 12, 2],    # piani bassi
      ["S", 18, 9, 4, 4],                    # tazza
      ["S", 23, 6, 4, 0.5], ["S", 1, 5, 4, 0.5], ["S", 12, 4, 4, 0.5],   # mensole alte
      ["PORT", 15, 14, "u", 2.5, 4.2, "r", 1],     # scarico -> mensola alta sinistra
      ["BOMB", 19.5, 9], ["PAD", 25, 13, 1200],
      ["SP4", 1, 13, 26.5, 13, 9.5, 10, 16, 13]]],
  ],
]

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
    return probs

# ------------------------------------------------------------------ anteprima
WORLD_COL = [((242, 120, 70), (90, 30, 20)), ((140, 195, 235), (33, 56, 97)), ((160, 205, 110), (43, 77, 33)),
             ((242, 170, 180), (87, 36, 51)), ((105, 200, 195), (18, 66, 77))]

def preview(path):
    from PIL import Image, ImageDraw
    TS = 22
    cols = 2
    rows = len(ARENE)
    img = Image.new("RGB", (cols * (W * TS + 12), rows * (H * TS + 30)), (25, 25, 25))
    d = ImageDraw.Draw(img)
    for w, lst in enumerate(ARENE):
        bg, fg = WORLD_COL[w]
        for i, (nm, idea, el) in enumerate(lst):
            ox, oy = i * (W * TS + 12), w * (H * TS + 30)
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
