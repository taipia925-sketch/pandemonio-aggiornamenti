#!/usr/bin/env python3
"""Ritaglia le griglie 3x3 delle carte a tema cibo (art/raw2/cards_N.png) in assets/art/cards/<id>.jpg.
Le griglie sono regolari: si taglia a terzi esatti, togliendo un margine per le linee di separazione.
L'ordine delle carte è in tools/cards2_order.json. Uso: python3 tools/cut_cards2.py (dalla cartella del progetto)."""
import json
from PIL import Image
order = json.load(open("tools/cards2_order.json"))
for i, ids in enumerate(order):
    im = Image.open(f"art/raw2/cards_{i + 1}.png").convert("RGB")
    W, H = im.size
    m = int(W * 0.016)
    for j, cid in enumerate(ids):
        gx, gy = j % 3, j // 3
        box = (W * gx // 3 + m, H * gy // 3 + m, W * (gx + 1) // 3 - m, H * (gy + 1) // 3 - m)
        im.crop(box).resize((256, 256), Image.LANCZOS).save(f"assets/art/cards/{cid}.jpg", quality=92)
print("ok")
