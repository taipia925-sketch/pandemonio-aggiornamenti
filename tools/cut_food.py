"""Ritaglia gli 8 personaggi (e la loro posa speciale) dall'immagine del roster.
Uso: python3 tools/cut_food.py <immagine_roster> -> assets/art/food/<id>.png e <id>_alt.png"""
import sys
from collections import deque
from PIL import Image, ImageFilter
SRC = sys.argv[1]
OUT = "assets/art/food/"
# id: (riquadro corpo, [rettangoli da cancellare: la pistola], riquadro posa speciale)
CH = {
    "oliva":    ((64, 198, 190, 362), [], (262, 212, 322, 278)),
    "broccolo": ((382, 198, 520, 358), [(486, 276, 520, 318)], (558, 204, 634, 292)),
    "uovo":     ((700, 200, 842, 358), [], (858, 256, 969, 296)),
    "pomodoro": ((1014, 203, 1146, 360), [], (1192, 234, 1289, 290)),
    "wurstel":  ((80, 438, 174, 622), [], (238, 472, 312, 548)),
    "patata":   ((380, 443, 520, 622), [], (568, 468, 642, 548)),
    "fusillo":  ((716, 443, 824, 622), [(805, 498, 824, 556)], None),
    "raviolo":  ((1014, 463, 1147, 612), [], (1200, 473, 1287, 537)),
}
im = Image.open(SRC).convert("RGB")

def is_bg(p):
    r, g, b = p
    return (b - r) > 6 and max(p) < 120

def cut(box, erase, name):
    c = im.crop(box)
    w, h = c.size
    px = c.load()
    keep = [[not is_bg(px[x, y]) for y in range(h)] for x in range(w)]
    for (x0, y0, x1, y1) in erase:
        for x in range(max(0, x0 - box[0]), min(w, x1 - box[0])):
            for y in range(max(0, y0 - box[1]), min(h, y1 - box[1])):
                keep[x][y] = False
    # componente connessa più grande
    seen = [[False] * h for _ in range(w)]
    best = []
    for sx in range(w):
        for sy in range(h):
            if keep[sx][sy] and not seen[sx][sy]:
                comp = []
                q = deque([(sx, sy)]); seen[sx][sy] = True
                while q:
                    x, y = q.popleft(); comp.append((x, y))
                    for dx, dy in ((1,0),(-1,0),(0,1),(0,-1)):
                        nx, ny = x + dx, y + dy
                        if 0 <= nx < w and 0 <= ny < h and keep[nx][ny] and not seen[nx][ny]:
                            seen[nx][ny] = True; q.append((nx, ny))
                if len(comp) > len(best):
                    best = comp
    a = Image.new("L", (w, h), 0)
    ap = a.load()
    for x, y in best:
        ap[x, y] = 255
    # buchi chiusi piccoli (riflessi scuri dentro il corpo) restano opachi
    inv = [[ap[x, y] == 0 for y in range(h)] for x in range(w)]
    out = [[False] * h for _ in range(w)]
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            if inv[x][y]: out[x][y] = True; q.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            if inv[x][y] and not out[x][y]: out[x][y] = True; q.append((x, y))
    while q:
        x, y = q.popleft()
        for dx, dy in ((1,0),(-1,0),(0,1),(0,-1)):
            nx, ny = x + dx, y + dy
            if 0 <= nx < w and 0 <= ny < h and inv[nx][ny] and not out[nx][ny]:
                out[nx][ny] = True; q.append((nx, ny))
    # i buchi grandi (spazi tra braccio e corpo) restano trasparenti
    hole = []
    for x in range(w):
        for y in range(h):
            if inv[x][y] and not out[x][y]:
                hole.append((x, y))
    for x, y in hole:
        r, g, b = px[x, y]
        if not ((b - r) > 14 and max(r, g, b) < 90):
            ap[x, y] = 255
    a = a.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.7))
    res = c.convert("RGBA")
    res.putalpha(a)
    bb = res.getbbox()
    res = res.crop((bb[0] - 2, bb[1] - 2, bb[2] + 2, bb[3] + 2))
    res = res.resize((res.width * 2, res.height * 2), Image.LANCZOS)
    res.save(OUT + name + ".png")
    print(name, res.size)

for k, (body, erase, alt) in CH.items():
    cut(body, erase, k)
    if alt:
        cut(alt, [], k + "_alt")
