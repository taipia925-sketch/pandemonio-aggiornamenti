# Le 40 mappe (5 mondi x 8), in caselle da 40 px: arena 28 x 15, sotto e ai lati c'è il vuoto.
# "s" x,y,l,a = blocco a sinistra + gemello a destra · "c" y,l,a = blocco al centro
# "p" [x,y,...] = sagoma a sinistra + gemella · "pc" [x,y,...] = sagoma centrale già simmetrica
# "b" x,y = cassa appoggiata sulla superficie y della casella x (+ gemella)
# "k" x,y,l,a = blocco che si rompe a colpi (+ gemello) · "kc" y,l,a = blocco che si rompe, al centro
# "pl" x,y,l = ripiano sottile che si attraversa da sotto (+ gemello) · "plc" y,l = ripiano sottile al centro
# Uso: python3 tools/mappe2.py anteprima.png   (disegna tutte le mappe)
#      python3 tools/mappe2.py --gd             (stampa il blocco GDScript per maps.gd)
import sys, math

def octa(cx, cy, r, mirror_half=False):
    pts = []
    for k in range(8):
        a = math.pi / 8 + k * math.pi / 4
        pts += [round(cx + math.cos(a) * r, 2), round(cy + math.sin(a) * r, 2)]
    return pts

MAPS = [
  # ---------------------------------------------------------------- IL FORNO
  [
    ["Margherita", "una grande pizza sospesa sopra la fossa del forno",
     [["s", 2, 12, 8, 5], ["c", 8, 14, 1], ["s", 0, 5, 4, 1], ["c", 4, 4, 1], ["k", 9, 7, 1, 1], ["b", 5, 12], ["pl", 0, 9, 2]]],
    ["Diavola", "due fette inclinate che scivolano verso la fossa al centro",
     [["p", [0, 9, 12, 13, 12, 17, 0, 17]], ["c", 5, 4, 1], ["s", 4, 5, 4, 1], ["s", 8, 9, 2, 1], ["plc", 12, 6], ["k", 6, 9.5, 1, 1.5], ["b", 3, 10.2], ["pl", 1, 6, 2]]],
    ["Pala", "un'unica lunga pala sul vuoto, con un riparo in mezzo",
     [["c", 10, 20, 1], ["c", 7, 2, 3], ["s", 1, 6, 4, 1], ["s", 7, 4, 3, 1], ["k", 7, 8, 1, 2], ["b", 10, 10], ["pl", 5, 13, 3], ["plc", 4, 4]]],
    ["Forno a Legna", "si combatte dentro la cupola del forno o sopra il tetto",
     [["c", 12, 26, 5], ["pc", [6, 9, 7.5, 6, 10, 4, 14, 3.2, 18, 4, 20.5, 6, 22, 9, 21, 9, 19.6, 6.6, 17.6, 5, 14, 4.3, 10.4, 5, 8.4, 6.6, 7, 9]], ["b", 10, 12], ["s", 0, 7, 3, 1], ["k", 12, 10, 1, 2], ["pl", 2, 9, 3], ["plc", 1.8, 4]]],
    ["Calzone", "una gobba enorme in mezzo: i colpi passano sopra la cresta",
     [["pc", [4, 17, 4, 13, 7, 10.6, 10, 9.3, 14, 8.8, 18, 9.3, 21, 10.6, 24, 13, 24, 17]], ["s", 0, 7, 3, 1], ["c", 4, 4, 1], ["b", 8, 10.3], ["pl", 0, 11, 3], ["plc", 6, 6], ["kc", 7.8, 2, 1]]],
    ["Brace", "carboni ardenti sparsi nel vuoto: niente pavimento, solo salti",
     [["s", 2, 11, 3, 2], ["s", 7, 13, 2, 2], ["s", 9, 8, 2, 2], ["s", 4, 6, 2, 2], ["c", 11, 2, 2], ["c", 4, 2, 2], ["k", 5, 9.5, 1.5, 1.5], ["pl", 1, 7, 2], ["plc", 8, 3]]],
    ["Focaccia", "un pavimento pieno di buchi in cui si può cadere",
     [["s", 0, 12, 5, 5], ["s", 7, 12, 4, 5], ["c", 12, 2, 5], ["s", 3, 8, 3, 1], ["c", 6, 6, 1], ["b", 2, 12], ["k", 8, 10, 2, 2], ["pl", 0, 8, 2]]],
    ["Lievito", "una piramide di pasta al centro: chi tiene la cima comanda",
     [["s", 0, 13, 6, 4], ["c", 13, 12, 4], ["c", 10, 8, 3], ["c", 7, 4, 3], ["s", 1, 8, 3, 1], ["k", 4, 11, 1, 2], ["b", 1, 13], ["pl", 5.5, 10, 2.5]]],
  ],
  # ---------------------------------------------------------------- IL FRIGORIFERO
  [
    ["Ripiano Alto", "tre ripiani sottili, con i buchi in punti diversi",
     [["s", 1, 13, 10, 1], ["s", 0, 9, 5, 1], ["c", 9, 10, 1], ["s", 3, 5, 6, 1], ["b", 3, 13], ["b", 10, 9], ["k", 6, 3, 1, 2], ["kc", 7, 1, 2]]],
    ["Cassetto Verdure", "un cassetto aperto ai due lati: si passa dentro o sopra",
     [["c", 9, 16, 1], ["c", 13, 16, 1], ["s", 0, 11, 4, 1], ["s", 3, 5, 3, 1], ["b", 9, 13], ["k", 8, 11, 1, 2], ["b", 1, 11], ["plc", 5, 4]]],
    ["Cubetti", "la vaschetta del ghiaccio: un pavimento a scomparti",
     [["c", 12, 22, 5], ["s", 6, 10, 1, 2], ["s", 10, 10, 1, 2], ["c", 10, 1, 2], ["s", 2, 6, 3, 1], ["c", 6, 4, 1], ["b", 4, 12], ["b", 8, 12], ["kc", 8, 2, 2], ["pl", 0, 9, 2]]],
    ["Barattoli", "barattoli di altezze diverse con il coperchio che sporge",
     [["s", 2, 10, 2, 7], ["s", 1.5, 9.5, 3, 0.5], ["s", 6, 7, 2, 10], ["s", 5.5, 6.5, 3, 0.5], ["s", 10, 11, 2, 6], ["s", 9.5, 10.5, 3, 0.5], ["c", 4, 4, 1], ["pl", 3.5, 9, 2], ["b", 6, 6.5], ["k", 12, 8, 1, 1]]],
    ["Sportello", "due muri appesi: si passa sotto o si salta sopra",
     [["c", 13, 24, 4], ["s", 9, 4, 1, 6], ["c", 8, 4, 1], ["s", 3, 9, 3, 1], ["b", 5, 13], ["b", 12, 13], ["kc", 11, 1, 2], ["pl", 6, 6, 2]]],
    ["Freezer", "un soffitto basso e una colonna in mezzo: i colpi rimbalzano",
     [["c", 13, 22, 4], ["c", 4, 16, 1], ["c", 9, 2, 4], ["s", 3, 9, 3, 1], ["k", 6, 11, 1, 2], ["b", 3, 13], ["pl", 5, 8, 3]]],
    ["Panetto di Burro", "un grosso panetto al centro e i bordi bassi ai lati",
     [["c", 8, 10, 6], ["s", 0, 12, 7, 5], ["s", 3, 7, 3, 1], ["c", 4, 2, 1], ["kc", 6, 2, 2], ["b", 2, 12], ["pl", 7, 10, 2]]],
    ["Portauova", "un pavimento a onde come il portauova",
     [["p", [0, 11, 2, 13, 4, 11, 6, 13, 8, 11, 10, 13, 12, 11, 12, 17, 0, 17]], ["c", 11, 4, 6], ["c", 6, 6, 1], ["s", 3, 6, 2, 1], ["sp", 3.5, 11, 7.5, 11], ["b", 1.5, 13], ["pl", 5, 8, 3], ["kc", 9, 2, 2]]],
  ],
  # ---------------------------------------------------------------- L'ORTO
  [
    ["Lattughe", "colline morbide da una parte all'altra",
     [["p", [0, 12, 3, 10.5, 6, 11, 9, 12.5, 12, 11.5, 14, 11, 14, 17, 0, 17]], ["s", 4, 6, 3, 1], ["c", 4, 3, 1], ["b", 6, 11.2], ["k", 11, 10, 1.5, 1.5], ["pl", 8, 8, 3]]],
    ["Carote", "punte di carota che spuntano dal terreno e ciuffi di foglie sospesi",
     [["c", 13, 26, 4], ["p", [4, 13, 5.5, 10.5, 7, 13]], ["p", [9, 13, 10, 11.5, 11, 13]], ["pc", [12.5, 13, 14, 9.5, 15.5, 13]], ["s", 3, 7, 3, 1], ["c", 5, 4, 1], ["k", 1, 11, 1, 2], ["b", 8, 13], ["pl", 7, 10, 3]]],
    ["Spaventapasseri", "una grande croce in mezzo divide il campo",
     [["c", 13, 26, 4], ["c", 4, 2, 9], ["c", 6, 10, 1], ["s", 1, 9, 3, 1], ["b", 4, 13], ["k", 9, 11, 1, 2], ["pl", 5, 5, 3]]],
    ["Zucca", "una zucca enorme al centro del campo",
     [["c", 13, 26, 4], ["pc", [10.5, 13, 9, 11.5, 9.5, 9.5, 11.5, 8.2, 16.5, 8.2, 18.5, 9.5, 19, 11.5, 17.5, 13]], ["s", 2, 7, 4, 1], ["c", 7, 1, 1], ["b", 5, 13], ["k", 1, 11, 1, 2], ["pl", 6, 10, 2]]],
    ["Recinto", "una staccionata bassa da scavalcare e due rami sopra",
     [["c", 13, 26, 4], ["c", 10.5, 16, 0.5], ["s", 6, 11, 1, 2], ["s", 10, 11, 1, 2], ["s", 1, 7, 3, 1], ["c", 6, 4, 1], ["b", 2, 13], ["b", 8, 13], ["pl", 4, 9, 2]]],
    ["Serra", "il tetto spiovente della serra: dentro al riparo o sopra a scivolare",
     [["c", 13, 22, 4], ["pc", [5, 8, 14, 3.5, 23, 8, 22, 8.6, 14, 4.4, 6, 8.6]], ["c", 10, 6, 1], ["s", 0, 9, 3, 1], ["b", 9, 13], ["k", 7, 11, 1, 2], ["pl", 1, 6, 3]]],
    ["Fagiolo Magico", "una pianta di fagioli che sale: tutto si gioca in verticale",
     [["s", 0, 13, 6, 4], ["c", 13, 4, 4], ["s", 9, 10, 2, 1], ["c", 8, 3, 1], ["s", 9, 6, 2, 1], ["c", 3, 3, 1], ["s", 2, 8, 3, 1], ["k", 2, 11, 1, 2], ["b", 4, 13], ["pl", 6, 11, 2]]],
    ["Zucchine", "zucchine giganti inclinate verso il centro",
     [["p", [0, 6, 1, 5.2, 10, 9.2, 9, 10]], ["s", 0, 13, 9, 4], ["c", 12, 4, 1], ["c", 5, 2, 1], ["b", 3, 13], ["k", 6, 11, 1, 2], ["plc", 9, 4]]],
  ],
  # ---------------------------------------------------------------- LA TAVOLA
  [
    ["Tovaglia", "il tavolo apparecchiato: sopra, sotto e sulle sedie",
     [["c", 8, 20, 1], ["s", 5, 9, 1, 8], ["s", 0, 11, 3, 1], ["s", 0, 8, 1, 3], ["k", 8, 6, 1, 2], ["b", 12, 8], ["pl", 7, 13, 5]]],
    ["Torta a Piani", "una torta a tre piani con le candeline in cima",
     [["c", 12, 14, 5], ["c", 9, 10, 3], ["c", 6, 6, 3], ["s", 12, 4, 1, 2], ["s", 0, 10, 3, 1], ["k", 9.5, 7, 1, 2], ["b", 1, 10], ["pl", 4, 7, 3]]],
    ["Candeline", "candele alte nel vuoto: si salta da una cima all'altra",
     [["s", 1, 10, 2, 7], ["s", 5, 8, 2, 9], ["s", 9, 11, 2, 6], ["c", 6, 2, 11], ["pl", 3, 9, 2], ["pl", 7, 10, 2], ["b", 1, 10]]],
    ["Brindisi", "due bicchieri e una bottiglia in mezzo",
     [["c", 13, 26, 4], ["s", 3, 10, 1, 3], ["s", 8, 10, 1, 3], ["c", 9, 2, 4], ["c", 5, 4, 1], ["s", 4, 6, 3, 1], ["b", 1, 13], ["k", 5.5, 11, 1, 2], ["pl", 10, 7, 2]]],
    ["Antipasto", "piattini disposti in cerchio attorno al centro",
     [["c", 3, 4, 1], ["s", 7, 5, 3, 1], ["s", 4, 9, 3, 1], ["s", 7, 13, 3, 1], ["c", 14, 4, 1], ["c", 9, 2, 1], ["k", 8, 4, 1, 1], ["b", 5, 9], ["plc", 11, 3]]],
    ["Festoni", "due festoni appesi a V e una fossa sotto",
     [["p", [0, 4, 14, 9, 14, 9.8, 0, 4.8]], ["s", 0, 13, 10, 4], ["c", 12, 2, 1], ["b", 3, 13], ["k", 7, 11, 1, 2], ["pl", 4, 8, 3]]],
    ["Tazzina", "una tazzina sul piattino in mezzo al vuoto",
     [["c", 12, 10, 1], ["s", 10, 8, 1, 4], ["s", 0, 10, 4, 1], ["s", 2, 6, 3, 1], ["c", 4, 4, 1], ["k", 12, 11, 1, 1], ["b", 1, 10], ["pl", 6, 9, 3]]],
    ["Vassoio", "un vassoio largo sorretto da un solo piede",
     [["c", 10, 16, 1], ["c", 11, 2, 6], ["s", 0, 13, 5, 4], ["s", 1, 7, 3, 1], ["c", 6, 6, 1], ["b", 8, 10], ["k", 11, 8, 1, 2], ["pl", 1, 10.5, 3]]],
  ],
  # ---------------------------------------------------------------- IL LAVELLO
  [
    ["Lavandino", "una vasca a scodella: si scivola verso il fondo",
     [["p", [1, 6, 2.2, 6, 4, 11.8, 14, 11.8, 14, 13, 3, 13]], ["c", 6, 4, 1], ["b", 8, 11.8], ["k", 12, 10.3, 1.5, 1.5], ["pl", 5, 8, 3], ["plc", 3.5, 4]]],
    ["Tappo", "la vasca con lo scarico aperto in mezzo",
     [["p", [1, 6, 2.2, 6, 4, 11.8, 12.8, 11.8, 12.8, 13, 3, 13]], ["s", 6, 8, 2, 1], ["c", 5, 3, 1], ["b", 9, 11.8], ["k", 5, 10.3, 1, 1.5], ["plc", 9, 3]]],
    ["Scolapiatti", "piatti in piedi sulla griglia: ripari sottili da scavalcare",
     [["c", 10, 16, 1], ["s", 7, 7.5, 0.5, 2.5], ["s", 10, 7.5, 0.5, 2.5], ["c", 7.5, 0.5, 2.5], ["s", 0, 13, 5, 4], ["s", 1, 6, 3, 1], ["b", 8, 10], ["k", 3, 11, 1, 2], ["plc", 4, 4]]],
    ["Rubinetto", "un grosso rubinetto appeso al centro",
     [["c", 13, 24, 4], ["c", 0, 2, 4], ["c", 4, 8, 1], ["s", 5, 9, 3, 1], ["s", 0, 6, 2, 1], ["b", 3, 13], ["k", 9, 11, 1, 2], ["pl", 9, 7, 2]]],
    ["Pentolone", "una pentola larga e bassa: dentro ci si ripara",
     [["c", 13, 24, 4], ["s", 8, 10, 1, 3], ["s", 2, 7, 3, 1], ["s", 7, 5, 2, 1], ["c", 4, 2, 1], ["k", 11, 11, 1, 2], ["b", 4, 13], ["plc", 7.5, 4]]],
    ["Piatti Sporchi", "piatti inclinati uno sull'altro",
     [["p", [1, 8, 9, 10, 9, 11, 1, 9]], ["p", [5, 12, 13, 14, 13, 15, 5, 13]], ["c", 5, 4, 1], ["k", 3, 7.5, 1, 1], ["pl", 0, 12, 3], ["plc", 9, 4]]],
    ["Spugna", "una spugna piena di fessure in cui si può cadere",
     [["s", 4, 9, 4, 5], ["s", 10, 9, 3, 5], ["s", 1, 5, 3, 1], ["c", 4, 4, 1], ["s", 0, 12, 2, 1], ["sp", 6, 9, 11.5, 9], ["b", 5, 9], ["k", 8, 9, 2, 1], ["pl", 4, 2.5, 3]]],
    ["Bolle", "bolle tonde di grandezze diverse sospese nel vuoto",
     [["p", octa(5, 11, 1.6)], ["p", octa(9.5, 7, 1.3)], ["pc", octa(14, 11.5, 2.2)], ["pc", octa(14, 3.5, 1.0)], ["p", octa(3, 5, 0.9)], ["sp", 5, 9.55, 9.5, 5.8], ["pl", 0, 9, 2], ["kc", 7, 1, 1], ["k", 7, 12, 1, 1]]],
  ],
]

def mirror_x(x): return 28 - x

def shapes(elems):
    """Restituisce [poligoni] in caselle (gemelli compresi) e [casse]."""
    out, boxes = [], []
    global brk, thin
    brk, thin = [], []
    for e in elems:
        k = e[0]
        if k == "s":
            x, y, l, a = e[1:]
            out.append([(x, y), (x + l, y), (x + l, y + a), (x, y + a)])
            out.append([(28 - x - l, y), (28 - x, y), (28 - x, y + a), (28 - x - l, y + a)])
        elif k == "c":
            y, l, a = e[1:]
            x = 14 - l / 2
            out.append([(x, y), (x + l, y), (x + l, y + a), (x, y + a)])
        elif k in ("p", "pc"):
            pts = [(e[1][i], e[1][i + 1]) for i in range(0, len(e[1]), 2)]
            out.append(pts)
            if k == "p":
                out.append([(mirror_x(px), py) for px, py in pts])
        elif k == "b":
            boxes.append((e[1] + 0.5, e[2])); boxes.append((mirror_x(e[1] + 0.5), e[2]))
        elif k == "k":
            x, y, l, a = e[1:]
            brk.append([(x, y), (x + l, y), (x + l, y + a), (x, y + a)])
            brk.append([(28 - x - l, y), (28 - x, y), (28 - x, y + a), (28 - x - l, y + a)])
        elif k == "kc":
            y, l, a = e[1:]
            x = 14 - l / 2
            brk.append([(x, y), (x + l, y), (x + l, y + a), (x, y + a)])
        elif k == "pl":
            x, y, l = e[1:]
            thin.append([(x, y), (x + l, y), (x + l, y + 0.4), (x, y + 0.4)])
            thin.append([(28 - x - l, y), (28 - x, y), (28 - x, y + 0.4), (28 - x - l, y + 0.4)])
        elif k == "plc":
            y, l = e[1:]
            x = 14 - l / 2
            thin.append([(x, y), (x + l, y), (x + l, y + 0.4), (x, y + 0.4)])
    return out, boxes

def preview(path):
    from PIL import Image, ImageDraw, ImageFont
    TS = 12
    W, H = 28 * TS, 17 * TS
    names = ["Il Forno", "Il Frigorifero", "L'Orto", "La Tavola", "Il Lavello"]
    bgs = [(237, 120, 69), (143, 199, 237), (158, 204, 107), (242, 173, 184), (107, 199, 194)]
    fgs = [(92, 31, 20), (33, 56, 97), (43, 77, 33), (87, 36, 51), (18, 66, 77)]
    sheet = Image.new("RGB", (8 * (W + 8), 5 * (H + 24)), (30, 30, 30))
    d = ImageDraw.Draw(sheet)
    for w, lst in enumerate(MAPS):
        for i, (nm, idea, el) in enumerate(lst):
            ox, oy = i * (W + 8), w * (H + 24)
            d.rectangle([ox, oy + 20, ox + W, oy + 20 + H], fill=bgs[w])
            d.line([ox, oy + 20 + 15 * TS, ox + W, oy + 20 + 15 * TS], fill=(255, 255, 255))
            polys, boxes = shapes(el)
            for p in polys:
                d.polygon([(ox + x * TS, oy + 20 + y * TS) for x, y in p], fill=fgs[w])
            for p in brk:
                d.polygon([(ox + x * TS, oy + 20 + y * TS) for x, y in p], fill=(235, 200, 120), outline=fgs[w])
            for p in thin:
                d.polygon([(ox + x * TS, oy + 20 + y * TS) for x, y in p], fill=tuple(min(255, c + 60) for c in fgs[w]))
            for bx, by in boxes:
                d.rectangle([ox + (bx - 0.7) * TS, oy + 20 + (by - 1.4) * TS, ox + (bx + 0.7) * TS, oy + 20 + by * TS], fill=(200, 160, 90))
            d.text((ox + 2, oy + 4), "%d.%d %s" % (w, i, nm), fill=(255, 255, 255))
    sheet.save(path)

def gd():
    def fmt(v):
        if isinstance(v, list): return "[" + ", ".join(fmt(x) for x in v) + "]"
        if isinstance(v, str): return '"%s"' % v
        if isinstance(v, float) and v.is_integer(): return str(int(v))
        return str(v)
    lines = ["const MAPS := ["]
    for w, lst in enumerate(MAPS):
        lines.append("\t[")
        for nm, idea, el in lst:
            lines.append('\t\t["%s", "%s", %s],' % (nm, idea, fmt(el)))
        lines.append("\t],")
    lines.append("]")
    print("\n".join(lines))

if __name__ == "__main__":
    if sys.argv[1] == "--gd": gd()
    else: preview(sys.argv[1])
