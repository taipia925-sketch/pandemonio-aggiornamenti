"""Versione "da combattimento" dei fondali dipinti: sfocata, desaturata, scura e a basso contrasto,
così terreno e personaggi si staccano dal dipinto (che resta riconoscibile, ma fa da scenografia).
Uso: python3 tools/sfondi_gioco.py  -> scrive assets/art/bg/<mondo>_gioco.jpg"""
import os
from PIL import Image, ImageFilter, ImageEnhance, ImageChops

D = os.path.join(os.path.dirname(__file__), "..", "assets", "art", "bg")
# [luminosità finale massima, saturazione, tinta del mondo (r,g,b), forza della tinta]
CONF = {
    "fonderia":   (0.40, 0.45, (60, 22, 18), 0.30),
    "ghiacciaio": (0.42, 0.50, (16, 28, 60), 0.30),
    "giungla":    (0.40, 0.50, (10, 34, 40), 0.30),
    "stazione":   (0.46, 0.55, (10, 14, 34), 0.25),
    "citta":      (0.42, 0.50, (8, 36, 46), 0.30),
}

for name, (lum, sat, tint, tk) in CONF.items():
    im = Image.open(os.path.join(D, name + ".jpg")).convert("RGB")
    im = im.filter(ImageFilter.GaussianBlur(4.5))
    im = ImageEnhance.Color(im).enhance(sat)
    # contrasto compresso: le luci forti (lava, stelle) non devono competere coi colpi
    im = ImageEnhance.Contrast(im).enhance(0.7)
    im = im.point(lambda v: int(10 + v * lum))
    im = Image.blend(im, Image.new("RGB", im.size, tint), tk)
    # vignettatura leggera: il centro dell'arena è il punto più chiaro
    w, h = im.size
    mask = Image.radial_gradient("L").resize((w, h))
    dark = Image.new("RGB", (w, h), (0, 0, 0))
    im = Image.composite(dark, im, mask.point(lambda v: int(v * 0.45)))
    im.save(os.path.join(D, name + "_gioco.jpg"), quality=90)
    print("scritto", name + "_gioco.jpg")
