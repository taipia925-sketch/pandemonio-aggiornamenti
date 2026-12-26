#!/usr/bin/env python3
"""Ritaglia le immagini generate (art/raw) nei pezzi usati dal gioco (assets/art).

- fogli "adesivi" con sfondo trasparente: un pezzo per ogni macchia di pixel pieni, in ordine
  di lettura (righe dall'alto, poi da sinistra), salvati con i nomi di SHEETS;
- logo su magenta: scontornato col colore;
- griglie 3x3 delle carte: tagliate lungo i bordi neri, un quadrato 256x256 per carta;
- sfondi: portati a 1600x900.
Uso: python3 tools/cut_art.py   (dalla cartella del progetto)
"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage as nd

RAW = "art/raw"
OUT = "assets/art"

# nome del foglio -> nomi dei pezzi in ordine di lettura (None = scarta)
SHEETS = {
    "robot_parts3": ["head_tv_alt", "torso", "leg", "arm", "gun"],
    "heads": ["head_tv", "head_oblo", "head_monitor", "head_esagono"],
    "tiles_fonderia": ["plat_0", "block_0", "crate_0", "barrel_0"],
    "tiles_ghiacciaio": ["plat_1", "block_1", "crate_1", "barrel_1"],
    "tiles_giungla": ["plat_2", "block_2", "crate_2", "barrel_2"],
    "tiles_stazione": ["plat_3", "block_3", "crate_3", "barrel_3"],
    "tiles_citta": ["plat_4", "block_4", "crate_4", "barrel_4"],
    "props_a": ["press_head", "press_rod", "vent", "icicle", "conveyor", "ice_spikes", "ice_pad"],
    "props_b": ["mushroom", "portal_stone", "portal_metal", "vine", "laser", "spore_pod", "bubble_vent", "column"],
    "card_frames": ["frame_0", "frame_1", "frame_2", "frame_3"],
}
MAXDIM = {"plat_": 1400, "block_": 900, "conveyor": 700, "frame_": 360}

CARD_ORDER = [
    ["canna_lunga", "caricatore", "mani_svelte", "grilletto", "cuore", "molle", "triplo", "razzi", "scatto_lampo"],
    ["gomma", "cannone", "scudo_pronto", "scudo_largo", "spintone", "piuma", "piombo", "fuoco_lento", "corazza"],
    ["cerotto", "fantasma", "schegge", "rinculo", "ultimo", "mira_fissa", "fortuna", "adrenalina", "pallettoni"],
    ["cercatore", "esplosivo", "veleno", "gelo", "sanguisuga", "boomerang", "mine", "specchio", "contrattacco"],
    ["spettro", "salto_bomba", "scatto_lama", "elastico", "accelera", "onda", "frammenti", "fulmine", "ferro"],
    ["rimbalzo_furbo", "raffica", "jetpack", "buco_nero", "mitragliatrice", "cecchino", "torretta", "teletrasporto", "orbite"],
    ["seconda_vita", "pioggia", "laser", "ira", "caos", "granate", "magnete", "pandemonio", "supernova"],
    ["mille_lame", "colosso", "fenice", "flipper", "sciame", "zero", "poltergeist", "yoyo", "campo"],
    ["quantica", "vampiro", "tempesta", "oltre", "razzo", "fortezza", "x_corona", "x_trofeo", "x_rotto"],
    ["gas", "corona", "scia_fuoco", "cura_ricarica", "spine", "scarica", "bottino", "eco_parata", "eco_ricarica"],
    ["eco_scatto", "risonanza", "eco_danno", "eco_salto", "mietitore", "x_clessidra", "x_guanto", "sfera_tesla", "x_chiave"],
]
BGS = ["fonderia", "ghiacciaio", "giungla", "stazione", "citta", "arena"]


def components(a, min_px=900, join=7):
    m = a > 24
    m2 = nd.binary_closing(m, iterations=join)
    lab, n = nd.label(m2)
    objs = nd.find_objects(lab)
    out = []
    for i, sl in enumerate(objs):
        sz = (lab[sl] == i + 1).sum()
        if sz < min_px:
            continue
        out.append((sl, i + 1))
    # ordine di lettura: righe (centri a meno di 1/5 dell'altezza = stessa riga), poi x
    H = a.shape[0]
    out.sort(key=lambda o: ((o[0][0].start + o[0][0].stop) / 2, o[0][1].start))
    rows, cur = [], []
    for o in out:
        cy = (o[0][0].start + o[0][0].stop) / 2
        if cur and abs(cy - (cur[0][0][0].start + cur[0][0][0].stop) / 2) > H / 5:
            rows.append(cur); cur = []
        cur.append(o)
    if cur:
        rows.append(cur)
    res = []
    for r in rows:
        res += sorted(r, key=lambda o: o[0][1].start)
    return res, lab


def cut_sheet(name, names):
    im = Image.open(f"{RAW}/{name}.png").convert("RGBA")
    arr = np.asarray(im).copy()
    comps, lab = components(arr[:, :, 3], min_px=4000)
    print(name, "pezzi trovati:", len(comps))
    for (sl, li), nm in zip(comps, names):
        if nm is None:
            continue
        piece = arr[sl].copy()
        own = nd.binary_dilation(lab[sl] == li, iterations=2)
        piece[:, :, 3] = np.where(own, piece[:, :, 3], 0)
        img = Image.fromarray(piece)
        md = 512
        for k, v in MAXDIM.items():
            if nm.startswith(k):
                md = v
        if max(img.size) > md:
            s = md / max(img.size)
            img = img.resize((round(img.size[0] * s), round(img.size[1] * s)), Image.LANCZOS)
        img.save(f"{OUT}/{nm}.png")
        print("  ", nm, img.size, "da", (sl[1].start, sl[0].start, sl[1].stop, sl[0].stop))


def cut_logo():
    im = np.asarray(Image.open(f"{RAW}/logo.png").convert("RGB")).astype(np.float32)
    r, g, b = im[..., 0], im[..., 1], im[..., 2]
    # distanza dal magenta: alto r e b, basso g
    mag = np.clip((np.minimum(r, b) - g - 60) / 80.0, 0, 1)
    alpha = 1.0 - mag
    # togli la sbavatura magenta dai bordi
    spill = np.minimum(r, b) - g
    fix = im.copy()
    k = np.clip(spill / 255.0, 0, 1) * (alpha < 1)
    fix[..., 0] = r - (r - g) * k * 0.8
    fix[..., 2] = b - (b - g) * k * 0.8
    out = np.dstack([fix, alpha * 255]).clip(0, 255).astype(np.uint8)
    a = out[..., 3] > 30
    ys, xs = np.where(a)
    out = out[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    img = Image.fromarray(out)
    if img.size[0] > 1200:
        s = 1200 / img.size[0]
        img = img.resize((1200, round(img.size[1] * s)), Image.LANCZOS)
    img.save(f"{OUT}/logo.png")
    print("logo", img.size)


def cut_cards():
    os.makedirs(f"{OUT}/cards", exist_ok=True)
    for i, ids in enumerate(CARD_ORDER):
        im = Image.open(f"{RAW}/cards_{i + 1}.png").convert("RGB")
        a = np.asarray(im).astype(np.float32).max(2)
        W, H = im.size
        # i bordi neri: colonne/righe con luminosità media bassissima vicino a 1/3 e 2/3
        def cuts(prof, n):
            res = []
            for k in (1, 2):
                c = int(n * k / 3)
                win = prof[c - n // 12:c + n // 12]
                res.append(c - n // 12 + int(np.argmin(win)))
            return res
        cx = cuts(a.mean(0), W)
        cy = cuts(a.mean(1), H)
        xs = [0] + cx + [W]
        ys = [0] + cy + [H]
        for j, cid in enumerate(ids):
            gx, gy = j % 3, j // 3
            box = [xs[gx], ys[gy], xs[gx + 1], ys[gy + 1]]
            cell = np.asarray(im.crop(box)).astype(np.float32).max(2)
            # stringi finché le righe/colonne di bordo sono quasi nere
            x0, y0, x1, y1 = 0, 0, cell.shape[1], cell.shape[0]
            while x0 < x1 // 3 and cell[:, x0].mean() < 28: x0 += 1
            while x1 > cell.shape[1] * 2 // 3 and cell[:, x1 - 1].mean() < 28: x1 -= 1
            while y0 < y1 // 3 and cell[y0, :].mean() < 28: y0 += 1
            while y1 > cell.shape[0] * 2 // 3 and cell[y1 - 1, :].mean() < 28: y1 -= 1
            m = 4
            c = im.crop((box[0] + x0 + m, box[1] + y0 + m, box[0] + x1 - m, box[1] + y1 - m))
            c = c.resize((256, 256), Image.LANCZOS)
            c.save(f"{OUT}/cards/{cid}.jpg", quality=90)
    print("carte:", len(os.listdir(f"{OUT}/cards")))


def cut_bgs():
    os.makedirs(f"{OUT}/bg", exist_ok=True)
    for b in BGS:
        im = Image.open(f"{RAW}/bg_{b}.png").convert("RGB").resize((1600, 900), Image.LANCZOS)
        im.save(f"{OUT}/bg/{b}.jpg", quality=90)
    print("sfondi:", len(BGS))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for k, v in SHEETS.items():
        cut_sheet(k, v)
    cut_logo()
    cut_cards()
    cut_bgs()


def measure():
    """Misure usate dal gioco: superficie delle piattaforme/blocchi, schermo delle teste, impugnatura."""
    import json
    meta = {}
    for w in range(5):
        for kind in ("plat", "block"):
            a = np.asarray(Image.open(f"{OUT}/{kind}_{w}.png"))[:, :, 3] > 128
            H, W = a.shape
            cov = a[:, int(W * 0.15):int(W * 0.85)].mean(1)
            # prima riga piena (sopra c'è solo erba, neve o piante sparse)
            surf = int(np.argmax(cov > 0.9))
            # ultima riga piena (sotto pendono radici, ghiaccioli...)
            bottom = int(H - 1 - np.argmax(cov[::-1] > 0.9))
            colc = a[int(H * 0.3):int(H * 0.8), :].mean(0)
            left = int(np.argmax(colc > 0.9)); right = int(W - 1 - np.argmax(colc[::-1] > 0.9))
            meta[f"{kind}_{w}"] = {"w": W, "h": H, "surf": surf, "bottom": bottom, "left": left, "right": right}
    # riempimento ripetibile e striscia del bordo alto, per le colline (a specchio: si ripetono senza cuciture)
    for w in range(5):
        im = np.asarray(Image.open(f"{OUT}/block_{w}.png"))
        mt = meta[f"block_{w}"]
        band = 45
        y0 = mt["surf"] + band + 10
        fill = im[y0:mt["bottom"] - 25, 50:mt["w"] - 50]
        fill = fill[:min(fill.shape[0], 220), :min(fill.shape[1], 360)]
        top = np.concatenate([fill, fill[:, ::-1]], 1)
        tile = np.concatenate([top, top[::-1]], 0)
        tile[:, :, 3] = 255
        Image.fromarray(tile).save(f"{OUT}/fill_{w}.png")
        cap = im[0:mt["surf"] + band, 60:mt["w"] - 60]
        cap = np.concatenate([cap, cap[:, ::-1]], 1)
        Image.fromarray(cap).save(f"{OUT}/cap_{w}.png")
        meta[f"cap_{w}"] = {"w": cap.shape[1], "h": cap.shape[0], "surf": mt["surf"]}
    for hd in ("head_tv", "head_oblo", "head_monitor", "head_esagono"):
        im = np.asarray(Image.open(f"{OUT}/{hd}.png")).astype(np.float32)
        lum = im[:, :, :3].max(2)
        dark = (lum < 45) & (im[:, :, 3] > 200)
        lab, n = nd.label(nd.binary_opening(dark, iterations=2))
        sizes = nd.sum(dark, lab, range(1, n + 1))
        k = int(np.argmax(sizes)) + 1
        ys, xs = np.where(lab == k)
        al = im[:, :, 3] > 128
        rows = np.where(al.any(1))[0]
        # parte bassa (collo): ultima riga opaca
        meta[hd] = {"w": im.shape[1], "h": im.shape[0], "screen": [int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())],
                    "bottom": int(rows.max())}
    for nm in ("torso", "leg", "arm", "gun"):
        im = Image.open(f"{OUT}/{nm}.png")
        meta[nm] = {"w": im.size[0], "h": im.size[1]}
    json.dump(meta, open(f"{OUT}/meta.json", "w"), indent=1)
    for k, v in meta.items():
        print(k, v)


if __name__ == "__main__":
    measure()
