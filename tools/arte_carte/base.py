"""Strumenti di disegno per le illustrazioni delle carte (Pandemonio 7).

Tutto è disegnato a mano con cairo (forme vettoriali) e numpy/PIL (bagliori, sfocature).
Stile: forme nette con contorno scuro, ombre a due toni, luce di taglio, bagliori del
colore della famiglia, sfondo scuro. Si lavora a 1024 px e si salva a 512 px.
"""
import math
import random

import cairo
import numpy as np
from PIL import Image, ImageFilter

S = 1024
INK = (0.06, 0.05, 0.08)

# colori delle famiglie (uguali a Cards.KIND_COLORS)
FAM = [(0.95, 0.62, 0.18), (0.95, 0.32, 0.22), (0.36, 0.72, 0.95),
       (1.0, 0.8, 0.2), (0.66, 0.42, 0.95), (0.36, 0.78, 0.32)]


def mix(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def light(c, t=0.5):
    return mix(c, (1, 1, 1), t)


def dark(c, t=0.5):
    return mix(c, (0, 0, 0), t)


class Art:
    """Un'illustrazione: un'immagine RGB in float (0..1) su cui si compongono strati."""

    def __init__(self, fam, seed=1):
        self.fam = fam
        self.col = FAM[fam]
        self.img = np.zeros((S, S, 3), np.float32)
        self.rng = random.Random(seed)

    # ------------------------------------------------------------ strati
    def layer(self):
        surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, S, S)
        ctx = cairo.Context(surf)
        ctx.set_line_join(cairo.LINE_JOIN_ROUND)
        ctx.set_line_cap(cairo.LINE_CAP_ROUND)
        return surf, ctx

    @staticmethod
    def _arr(surf):
        surf.flush()
        a = np.ndarray((S, S, 4), np.uint8, surf.get_data()).astype(np.float32) / 255.0
        # cairo: BGRA premoltiplicato
        rgb = a[:, :, [2, 1, 0]]
        al = a[:, :, 3:4]
        return rgb, al

    def put(self, surf, mode="over", blur=0.0, alpha=1.0):
        rgb, al = self._arr(surf)
        if blur > 0:
            rgba = np.concatenate([rgb, al], 2)
            im = Image.fromarray((np.clip(rgba, 0, 1) * 255).astype(np.uint8), "RGBA")
            # sfocatura su canali premoltiplicati (separati per non perdere precisione)
            chans = [Image.fromarray(np.array(im)[:, :, k]).filter(ImageFilter.GaussianBlur(blur)) for k in range(4)]
            arr = np.stack([np.array(c) for c in chans], 2).astype(np.float32) / 255.0
            rgb, al = arr[:, :, :3], arr[:, :, 3:4]
        rgb = rgb * alpha
        al = al * alpha
        if mode == "over":
            self.img = rgb + self.img * (1 - al)
        elif mode == "add":
            self.img = self.img + rgb
        elif mode == "mul":
            # rgb premoltiplicato: colore = rgb/al
            c = np.where(al > 1e-4, rgb / np.maximum(al, 1e-4), 1.0)
            self.img = self.img * (1 - al + al * c)
        return self

    def draw(self, fn, mode="over", blur=0.0, alpha=1.0):
        surf, ctx = self.layer()
        fn(ctx)
        self.put(surf, mode, blur, alpha)

    def glow(self, fn, r=40, strength=1.0):
        """Disegna fn come bagliore: sfocato largo + sfocato stretto, in somma."""
        surf, ctx = self.layer()
        fn(ctx)
        self.put(surf, "add", r, 0.9 * strength)
        surf, ctx = self.layer()
        fn(ctx)
        self.put(surf, "add", r * 0.3, 0.6 * strength)

    # ------------------------------------------------------------ sfondo
    def background(self, cx=0.5, cy=0.45, tint=None, rays=False, lines=False, spot=1.0):
        col = tint or self.col
        y, x = np.mgrid[0:S, 0:S].astype(np.float32) / S
        d = np.sqrt((x - cx) ** 2 + (y - cy) ** 2)
        base = np.array(dark(col, 0.86), np.float32)
        mid = np.array(dark(col, 0.45), np.float32)
        k = np.clip(1.0 - d / 0.75, 0, 1) ** 1.6 * spot
        self.img = base[None, None, :] * (1 - k[..., None]) + mid[None, None, :] * k[..., None]
        # vignettatura
        v = np.clip(1.15 - d * 0.9, 0.35, 1.0)
        self.img *= v[..., None]
        # nuvole di luce a bassa frequenza (sfondo meno piatto)
        rg = np.random.default_rng(self.rng.randint(0, 99999))
        cl = np.zeros((S, S), np.float32)
        for k, (cells, amp) in enumerate([(4, 0.6), (8, 0.3), (16, 0.15)]):
            small = rg.random((cells + 1, cells + 1)).astype(np.float32)
            im = Image.fromarray((small * 255).astype(np.uint8)).resize((S, S), Image.BICUBIC)
            cl += (np.asarray(im, np.float32) / 255.0 - 0.5) * amp
        self.img *= (1.0 + cl[..., None] * 0.35)
        # grana leggera
        n = np.random.default_rng(self.rng.randint(0, 99999)).normal(0, 0.012, (S, S, 1)).astype(np.float32)
        self.img += n
        self._backdrop(col)
        self._pattern(col)
        if rays:
            def f(ctx):
                ox, oy = cx * S, cy * S
                for i in range(18):
                    a0 = i * math.tau / 18 + 0.05
                    ctx.move_to(ox, oy)
                    ctx.arc(ox, oy, S * 1.2, a0, a0 + 0.11)
                    ctx.close_path()
                ctx.set_source_rgba(*light(col, 0.3), 0.06)
                ctx.fill()
            self.draw(f, "add", blur=6)
        if lines:
            self.speed_bg(col)

    def _backdrop(self, col):
        """Sagome lontane di blocchi e piattaforme (come le arene del gioco) e pulviscolo luminoso."""
        rng = random.Random(self.rng.randint(0, 9999))
        far = dark(col, 0.72)

        def f(ctx):
            # piattaforme sospese e colonne, sfocate, poco più chiare del fondo
            for i in range(5):
                x = rng.uniform(-100, S)
                y = rng.uniform(80, 650)
                w = rng.uniform(140, 360)
                h = rng.uniform(28, 60)
                rrect(ctx, x, y, w, h, 8)
            for i in range(3):
                x = rng.uniform(-50, S)
                w = rng.uniform(60, 120)
                ctx.rectangle(x, rng.uniform(300, 700), w, S)
            ctx.set_source_rgba(*far, 0.55)
            ctx.fill()
        self.draw(f, blur=7)

        def dust(ctx):
            for i in range(28):
                x = rng.uniform(0, S); y = rng.uniform(0, S); r = rng.uniform(2, 7)
                ctx.arc(x, y, r, 0, math.tau)
                ctx.set_source_rgba(*light(col, 0.4), rng.uniform(0.15, 0.5))
                ctx.fill()
        self.draw(dust, "add", blur=1.5)

    def _pattern(self, col):
        """Motivo leggero della famiglia, per riconoscerla a colpo d'occhio."""
        f = self.fam
        lc = light(col, 0.3)

        def pat(ctx):
            ctx.set_source_rgba(*lc, 1)
            if f == 0:      # numeri: griglia da progetto
                for i in range(0, S + 1, 64):
                    ctx.move_to(i, 0); ctx.line_to(i, S)
                    ctx.move_to(0, i); ctx.line_to(S, i)
                ctx.set_line_width(2); ctx.stroke()
            elif f == 1:    # proiettili: righe di sparo oblique
                for i in range(-S, S * 2, 90):
                    ctx.move_to(i, 0); ctx.line_to(i + S * 0.4, S)
                ctx.set_line_width(3); ctx.stroke()
            elif f == 2:    # colpo a segno: mirini
                for (x, y, r) in [(140, 160, 90), (880, 220, 120), (820, 820, 70), (170, 760, 60)]:
                    ctx.arc(x, y, r, 0, math.tau); ctx.new_sub_path()
                    ctx.move_to(x - r * 1.3, y); ctx.line_to(x + r * 1.3, y)
                    ctx.move_to(x, y - r * 1.3); ctx.line_to(x, y + r * 1.3)
                ctx.set_line_width(4); ctx.stroke()
            elif f == 3:    # quando pari: esagoni dello scudo
                r = 58
                for j in range(-1, 12):
                    for i in range(-1, 11):
                        cx = i * r * 1.732 + (j % 2) * r * 0.866
                        cy = j * r * 1.5
                        for k in range(7):
                            an = math.pi / 6 + k * math.pi / 3
                            px, py = cx + math.cos(an) * r * 0.92, cy + math.sin(an) * r * 0.92
                            (ctx.move_to if k == 0 else ctx.line_to)(px, py)
                ctx.set_line_width(3); ctx.stroke()
            elif f == 4:    # colpo subito: crepe
                rng = random.Random(7)
                for (x, y) in [(120, 120), (900, 160), (880, 860), (140, 880)]:
                    for k in range(5):
                        an = rng.uniform(0, math.tau); px, py = x, y
                        ctx.move_to(px, py)
                        for step in range(4):
                            an += rng.uniform(-0.6, 0.6)
                            px += math.cos(an) * 60; py += math.sin(an) * 60
                            ctx.line_to(px, py)
                ctx.set_line_width(4); ctx.stroke()
            else:           # altri momenti: frecce di movimento
                for (x, y, an) in [(150, 150, -0.6), (860, 180, 0.5), (860, 820, 2.4), (160, 840, -2.4)]:
                    for k in range(3):
                        d = k * 40
                        px, py = x + math.cos(an) * d, y + math.sin(an) * d
                        ctx.move_to(px + math.cos(an + 2.4) * 40, py + math.sin(an + 2.4) * 40)
                        ctx.line_to(px, py)
                        ctx.line_to(px + math.cos(an - 2.4) * 40, py + math.sin(an - 2.4) * 40)
                ctx.set_line_width(8); ctx.stroke()
        self.draw(pat, "add", blur=1.0, alpha=0.06)

    def speed_bg(self, col, ang=0.0, n=26, alpha=0.08):
        def f(ctx):
            for i in range(n):
                y = self.rng.uniform(0, S)
                x = self.rng.uniform(-S * 0.3, S)
                ln = self.rng.uniform(150, 500)
                ctx.save()
                ctx.translate(S / 2, S / 2)
                ctx.rotate(ang)
                ctx.translate(-S / 2, -S / 2)
                ctx.move_to(x, y)
                ctx.line_to(x + ln, y)
                ctx.set_line_width(self.rng.uniform(2, 6))
                ctx.set_source_rgba(*light(col, 0.4), alpha)
                ctx.stroke()
                ctx.restore()
        self.draw(f, "add", blur=1.5)

    # ------------------------------------------------------------ uscita
    zoom = 1.0
    focus = (0.5, 0.5)

    def save(self, path, size=512):
        im = Image.fromarray((np.clip(self.img, 0, 1) * 255).astype(np.uint8), "RGB")
        if self.zoom > 1.0:
            w = S / self.zoom
            cx = min(max(self.focus[0] * S, w / 2), S - w / 2)
            cy = min(max(self.focus[1] * S, w / 2), S - w / 2)
            im = im.crop((int(cx - w / 2), int(cy - w / 2), int(cx + w / 2), int(cy + w / 2)))
        im = im.resize((size, size), Image.LANCZOS)
        im.save(path, quality=92)
        return im


# ======================================================================== forme

def rrect(ctx, x, y, w, h, r):
    r = min(r, w / 2, h / 2)
    ctx.new_sub_path()
    ctx.arc(x + w - r, y + r, r, -math.pi / 2, 0)
    ctx.arc(x + w - r, y + h - r, r, 0, math.pi / 2)
    ctx.arc(x + r, y + h - r, r, math.pi / 2, math.pi)
    ctx.arc(x + r, y + r, r, math.pi, 1.5 * math.pi)
    ctx.close_path()


def poly(ctx, pts):
    ctx.move_to(*pts[0])
    for p in pts[1:]:
        ctx.line_to(*p)
    ctx.close_path()


def ink_fill(ctx, path_fn, fill, lw=10, shade=None, shade_off=(14, 14), hl=None, hl_off=(-10, -12)):
    """Forma piena con contorno scuro, ombra interna e luce (stile a due toni)."""
    ctx.save()
    path_fn(ctx)
    ctx.set_source_rgb(*fill)
    ctx.fill_preserve()
    ctx.clip()
    if shade is not None:
        ctx.save()
        ctx.translate(*shade_off)
        ctx.new_path()
        # ombra: tutto quello che NON è la forma spostata
        ctx.rectangle(-S, -S, 3 * S, 3 * S)
        path_fn(ctx)
        ctx.set_fill_rule(cairo.FILL_RULE_EVEN_ODD)
        ctx.set_source_rgb(*shade)
        ctx.fill()
        ctx.restore()
    if hl is not None:
        ctx.save()
        ctx.new_path()
        ctx.rectangle(-S, -S, 3 * S, 3 * S)
        ctx.translate(*hl_off)
        path_fn(ctx)
        ctx.translate(-hl_off[0], -hl_off[1])
        ctx.set_fill_rule(cairo.FILL_RULE_EVEN_ODD)
        ctx.set_source_rgba(*hl, 1)
        ctx.fill()
        ctx.restore()
    ctx.restore()
    if lw > 0:
        ctx.new_path()
        path_fn(ctx)
        ctx.set_source_rgb(*INK)
        ctx.set_line_width(lw)
        ctx.stroke()


def solid(ctx, path_fn, fill, lw=10):
    ink_fill(ctx, path_fn, fill, lw, shade=dark(fill, 0.35), hl=light(fill, 0.35))


# ------------------------------------------------------------------ proiettile

def bullet_path(x, y, ang, L, R):
    def f(ctx):
        ctx.save()
        ctx.translate(x, y)
        ctx.rotate(ang)
        ctx.move_to(-L / 2, -R)
        ctx.line_to(L / 2 - R, -R)
        ctx.curve_to(L / 2 + R * 0.6, -R, L / 2 + R * 0.6, R, L / 2 - R, R)
        ctx.line_to(-L / 2, R)
        ctx.close_path()
        ctx.restore()
    return f


def bullet(art, x, y, ang, L=120, R=26, col=None, trail=380, glow=1.0, core=(1, 0.97, 0.85)):
    """Proiettile luminoso con scia: punta verso ang."""
    col = col or art.col
    dx, dy = math.cos(ang), math.sin(ang)
    if trail > 0:
        def tr(ctx):
            g = cairo.LinearGradient(x - dx * trail, y - dy * trail, x, y)
            g.add_color_stop_rgba(0, *col, 0)
            g.add_color_stop_rgba(1, *light(col, 0.3), 0.9)
            ctx.save()
            ctx.translate(x, y)
            ctx.rotate(ang)
            ctx.move_to(-trail, 0)
            ctx.line_to(-L * 0.3, -R * 0.9)
            ctx.line_to(-L * 0.3, R * 0.9)
            ctx.close_path()
            ctx.restore()
            ctx.set_source(g)
            ctx.fill()
        art.draw(tr, "add", blur=4)
    art.glow(lambda c: (bullet_path(x, y, ang, L * 1.1, R * 1.4)(c), c.set_source_rgb(*col), c.fill()), r=40, strength=glow)

    def body(ctx):
        ink_fill(ctx, bullet_path(x, y, ang, L, R), light(col, 0.55), lw=7,
                 shade=col, shade_off=(-dy * R * 0.5, dx * R * 0.5), hl=core, hl_off=(dy * R * 0.55, -dx * R * 0.55))
    art.draw(body)


def spark_burst(art, x, y, n=14, r0=20, r1=140, col=None, w=6, spread=math.tau, ang=0.0, seed=0):
    col = col or art.col
    rng = random.Random(seed)

    def f(ctx):
        for i in range(n):
            a = ang + (rng.uniform(-0.5, 0.5) * spread if spread < math.tau else rng.uniform(0, math.tau))
            a0 = rng.uniform(r0, r0 * 1.6)
            a1 = rng.uniform(r1 * 0.5, r1)
            ctx.move_to(x + math.cos(a) * a0, y + math.sin(a) * a0)
            ctx.line_to(x + math.cos(a) * a1, y + math.sin(a) * a1)
            ctx.set_line_width(rng.uniform(w * 0.5, w))
            ctx.set_source_rgb(*light(col, 0.6))
            ctx.stroke()
    art.glow(f, r=10, strength=0.8)
    art.draw(f)


def burst_poly(x, y, r_in, r_out, n=12, rot=0.0, jitter=0.0, seed=0):
    rng = random.Random(seed)
    pts = []
    for i in range(n * 2):
        a = rot + i * math.pi / n
        r = (r_out if i % 2 == 0 else r_in) * (1 + rng.uniform(-jitter, jitter))
        pts.append((x + math.cos(a) * r, y + math.sin(a) * r))
    return pts


def explosion(art, x, y, r=260, col=(1.0, 0.55, 0.15), seed=3):
    art.glow(lambda c: (c.arc(x, y, r * 0.9, 0, math.tau), c.set_source_rgb(*col), c.fill()), r=70, strength=1.0)

    def f(ctx):
        for k, (rr, cc) in enumerate([(1.0, dark(col, 0.1)), (0.78, light(col, 0.15)), (0.55, (1, 0.9, 0.45)), (0.3, (1, 1, 0.9))]):
            pts = burst_poly(x, y, r * rr * 0.62, r * rr, 13, rot=k * 0.2, jitter=0.12, seed=seed + k)
            poly(ctx, pts)
            ctx.set_source_rgb(*cc)
            ctx.fill_preserve()
            if k == 0:
                ctx.set_source_rgb(*INK)
                ctx.set_line_width(9)
                ctx.stroke()
            ctx.new_path()
    art.draw(f)
    spark_burst(art, x, y, n=16, r0=r * 0.8, r1=r * 1.45, col=col, w=9, seed=seed)


def ring(art, x, y, r, col=None, w=18, alpha=1.0, a0=0, a1=math.tau):
    col = col or art.col

    def f(ctx):
        ctx.arc(x, y, r, a0, a1)
        ctx.set_line_width(w)
        ctx.set_source_rgba(*light(col, 0.4), alpha)
        ctx.stroke()
    art.glow(f, r=22, strength=0.9)
    art.draw(f)


def smoke(art, x, y, r=60, n=6, col=(0.35, 0.33, 0.38), seed=1, alpha=0.9):
    rng = random.Random(seed)

    def f(ctx):
        for i in range(n):
            px = x + rng.uniform(-r, r)
            py = y + rng.uniform(-r * 0.6, r * 0.6)
            pr = rng.uniform(r * 0.4, r * 0.8)
            ctx.arc(px, py, pr, 0, math.tau)
            ctx.close_path()
        ctx.set_source_rgba(*col, alpha)
        ctx.fill()
    art.draw(f, blur=3)


# ------------------------------------------------------------------ combattente

def fighter_path(x, y, s, face, pose):
    """Sagoma: testa a casco, busto a trapezio, gambe. (x, y) = piedi."""
    parts = []
    # gambe
    st = {"stand": (34, 34, 0, 0), "run": (70, -10, -30, 0), "jump": (40, 20, -60, -40), "crouch": (60, 60, 0, 0)}[pose]

    def legs(c):
        for k, (dx, lift) in enumerate([(-st[0], st[2]), (st[1], st[3])]):
            lx = x + dx * s * (face if pose != "stand" else 1)
            ly = y + lift * s
            c.move_to(x + (-22 if k == 0 else 22) * s, y - 120 * s)
            c.line_to(lx, ly - 10 * s)
    def body(c):
        hip = y - 110 * s
        sh = y - 250 * s
        c.move_to(x - 48 * s, hip)
        c.line_to(x + 48 * s, hip)
        c.line_to(x + 70 * s, sh + 20 * s)
        c.curve_to(x + 70 * s, sh - 4 * s, x + 50 * s, sh - 10 * s, x + 30 * s, sh - 10 * s)
        c.line_to(x - 30 * s, sh - 10 * s)
        c.curve_to(x - 50 * s, sh - 10 * s, x - 70 * s, sh - 4 * s, x - 70 * s, sh + 20 * s)
        c.close_path()
    def head(c):
        hx = x + face * 6 * s
        hy = y - 320 * s
        rrect(c, hx - 56 * s, hy - 56 * s, 112 * s, 110 * s, 40 * s)
    return legs, body, head


def fighter(art, x, y, s=1.0, col=None, face=1, gun=True, aim=0.0, pose="stand", eye=None, rim=None, foe=False, body_col=None, alpha=1.0):
    """Combattente in sagoma scura con luce di taglio colorata e occhi luminosi.
    (x, y) = piedi; s = 1 -> alto circa 380 px. Ritorna il centro del busto."""
    if foe:
        rim = rim or (1.0, 0.32, 0.3)
        eye = eye or (1.0, 0.35, 0.3)
    rim = rim or ((0.88, 0.92, 1.0) if art.fam == 1 else light(art.col, 0.35))
    eye = eye or (1.0, 0.97, 0.85)
    bc = body_col or (0.13, 0.12, 0.16)
    legs, body, head = fighter_path(x, y, s, face, pose)

    def stroke_legs(c, w, colr):
        legs(c)
        c.set_line_width(w)
        c.set_source_rgb(*colr)
        c.stroke()

    def sil(c):
        # contorno di luce (rim): sagoma un po' più grande spostata verso la luce
        c.save()
        c.translate(-face * 5 * s, -5 * s)
        stroke_legs(c, 46 * s, rim)
        body(c); c.set_source_rgb(*rim); c.fill()
        head(c); c.set_source_rgb(*rim); c.fill()
        c.restore()
        stroke_legs(c, 40 * s, bc)
        # busto e casco con un poco di luce dall'alto, dal lato della luce di taglio
        g = cairo.LinearGradient(x - face * 80 * s, y - 380 * s, x + face * 60 * s, y - 100 * s)
        g.add_color_stop_rgb(0, *mix(bc, rim, 0.16))
        g.add_color_stop_rgb(0.55, *bc)
        g.add_color_stop_rgb(1, *dark(bc, 0.3))
        body(c); c.set_source(g); c.fill()
        head(c); c.set_source(g); c.fill()
        # sciarpa / fascia
        hx = x + face * 6 * s
        c.move_to(hx - face * 50 * s, y - 280 * s)
        c.curve_to(hx - face * 110 * s, y - 290 * s, hx - face * 140 * s, y - 250 * s, hx - face * 170 * s, y - 270 * s)
        c.line_to(hx - face * 150 * s, y - 236 * s)
        c.curve_to(hx - face * 120 * s, y - 230 * s, hx - face * 90 * s, y - 262 * s, hx - face * 50 * s, y - 258 * s)
        c.close_path()
        c.set_source_rgb(*dark(rim, 0.15))
        c.fill()
        # piastra sul petto
        c.move_to(x - 36 * s, y - 220 * s)
        c.line_to(x + 36 * s, y - 220 * s)
        c.line_to(x + 26 * s, y - 160 * s)
        c.line_to(x - 26 * s, y - 160 * s)
        c.close_path()
        c.set_source_rgb(*mix(bc, rim, 0.22))
        c.fill()
        # cintura
        rrect(c, x - 50 * s, y - 128 * s, 100 * s, 22 * s, 6 * s)
        c.set_source_rgb(*mix(bc, rim, 0.3)); c.fill()
        # stivali
        for dx, lift in ((-st_[0], st_[2]), (st_[1], st_[3])):
            lx = x + dx * s * (face if pose != "stand" else 1)
            rrect(c, lx - 26 * s + face * 4 * s, y + lift * s - 34 * s, 52 * s, 30 * s, 10 * s)
            c.set_source_rgb(*mix(bc, rim, 0.28)); c.fill()
        hx_ = x + face * 6 * s
        # visiera
        rrect(c, hx_ - 40 * s + face * 12 * s, y - 345 * s, 80 * s, 44 * s, 16 * s)
        c.set_source_rgb(*mix(bc, (0, 0, 0), 0.5)); c.fill()

    st_ = {"stand": (34, 34, 0, 0), "run": (70, -10, -30, 0), "jump": (40, 20, -60, -40), "crouch": (60, 60, 0, 0)}[pose]
    if pose != "jump":
        # ombra di contatto sotto i piedi
        art.draw(lambda c: (c.save(), c.translate(x, y + 4 * s), c.scale(1, 0.16), c.arc(0, 0, 95 * s, 0, math.tau), c.restore(),
                            c.set_source_rgba(0, 0, 0, 0.55), c.fill()), blur=8 * s, alpha=alpha)
    art.draw(sil, alpha=alpha)
    # occhi: due fessure inclinate
    hx = x + face * 18 * s
    hy = y - 322 * s

    def eyes(c):
        for k in (-1, 1):
            ex = hx + k * 22 * s
            c.move_to(ex - 13 * s, hy - (4 if k * face < 0 else -4) * s * 0 - 3 * s + (k * face) * -3 * s)
            c.line_to(ex + 13 * s, hy + 3 * s + (k * face) * 3 * s)
            c.set_line_width(12 * s)
            c.set_source_rgb(*eye)
            c.stroke()
    art.glow(eyes, r=12 * s + 4, strength=alpha)
    art.draw(eyes, alpha=alpha)
    # braccio davanti: verso la pistola, oppure lungo il fianco
    sx, sy = x + face * 40 * s, y - 232 * s
    if gun:
        hx2, hy2 = x + face * 66 * s, y - 192 * s
        ex, ey = x + face * 30 * s, y - 175 * s
    else:
        hx2, hy2 = x + face * 58 * s, y - 120 * s
        ex, ey = x + face * 62 * s, y - 175 * s

    def arm(c):
        c.save(); c.translate(-face * 4 * s, -4 * s)
        c.move_to(sx, sy); c.line_to(ex, ey); c.line_to(hx2, hy2)
        c.set_line_width(36 * s); c.set_source_rgb(*rim); c.stroke()
        c.restore()
        c.move_to(sx, sy); c.line_to(ex, ey); c.line_to(hx2, hy2)
        c.set_line_width(30 * s); c.set_source_rgb(*mix(bc, (0, 0, 0), 0.0)); c.stroke()
        c.save(); c.translate(sx, sy); c.scale(1.15, 0.9); c.arc(0, 0, 30 * s, 0, math.tau); c.restore()
        c.set_source_rgb(*mix(bc, rim, 0.3)); c.fill()
        c.save(); c.translate(sx, sy); c.scale(1.15, 0.9); c.arc(0, 0, 30 * s, math.pi * 1.1, math.pi * 1.9); c.restore()
        c.set_line_width(5 * s); c.set_source_rgb(*rim); c.stroke()
    art.draw(arm, alpha=alpha)
    if gun:
        gx = x + face * 62 * s
        gy = y - 200 * s
        art.draw(lambda c: _gun(c, gx, gy, s * 1.05, face, aim, bc, rim), alpha=alpha)
    return (x, y - 200 * s)


def gun_tip(x, y, s, face, aim):
    gx = x + face * 62 * s
    gy = y - 200 * s - 2 * s
    L = 118 * s * 1.05
    return (gx + face * math.cos(aim) * L, gy + math.sin(aim) * L)


def _gun(ctx, gx, gy, s, face, aim, bc=(0.13, 0.12, 0.16), rim=(1, 1, 1)):
    ctx.save()
    ctx.translate(gx, gy)
    if face < 0:
        ctx.scale(-1, 1)
    ctx.rotate(aim)

    def g(c):
        rrect(c, -14 * s, -22 * s, 104 * s, 30 * s, 7 * s)      # carrello
        rrect(c, 80 * s, -18 * s, 40 * s, 22 * s, 5 * s)       # canna
        c.move_to(-6 * s, 4 * s); c.line_to(30 * s, 4 * s); c.line_to(38 * s, 62 * s); c.line_to(2 * s, 64 * s); c.close_path()
    ctx.save(); ctx.translate(-3 * s, -5 * s); g(ctx); ctx.set_source_rgb(*rim); ctx.fill(); ctx.restore()
    g(ctx)
    ctx.set_source_rgb(*mix(bc, (0.3, 0.3, 0.35), 0.4))
    ctx.fill()
    rrect(ctx, 6 * s, -16 * s, 70 * s, 8 * s, 3 * s)
    ctx.set_source_rgba(*mix(bc, rim, 0.35), 1)
    ctx.fill()
    ctx.arc(14 * s, 14 * s, 22 * s, 0, math.tau)
    ctx.set_source_rgb(*bc)
    ctx.fill()
    ctx.restore()


def muzzle_flash(art, x, y, ang, r=90, col=(1, 0.8, 0.3)):
    def f(ctx):
        pts = []
        for i in range(10):
            a = ang + (i - 4.5) * 0.28
            rr = r * (1.0 if i % 2 == 0 else 0.45) * (1.25 if i in (4, 5) else 1)
            pts.append((x + math.cos(a) * rr, y + math.sin(a) * rr))
        poly(ctx, [(x, y)] + pts)
        ctx.set_source_rgb(*col)
        ctx.fill()
    art.glow(f, r=30)
    art.draw(f)


def ground(art, y, col=None, x0=-50, x1=S + 50, top=None):
    col = col or (0.16, 0.15, 0.2)

    def f(ctx):
        g = cairo.LinearGradient(0, y, 0, S)
        g.add_color_stop_rgb(0, *col)
        g.add_color_stop_rgb(1, *dark(col, 0.6))
        ctx.rectangle(x0, y, x1 - x0, S)
        ctx.set_source(g)
        ctx.fill()
        # piastrelle
        for i in range(0, int(x1 - x0), 160):
            ctx.move_to(x0 + i + (y % 80), y + 20)
            ctx.line_to(x0 + i + (y % 80) - 40, S)
        ctx.set_source_rgba(0, 0, 0, 0.35)
        ctx.set_line_width(5)
        ctx.stroke()
        ctx.move_to(x0, y)
        ctx.line_to(x1, y)
        ctx.set_line_width(10)
        ctx.set_source_rgb(*INK)
        ctx.stroke()

    art.draw(f)
    edge = top or light(art.col, 0.25)
    art.glow(lambda c: (c.move_to(x0, y + 8), c.line_to(x1, y + 8), c.set_line_width(6), c.set_source_rgb(*edge), c.stroke()), r=14, strength=0.5)
    art.draw(lambda c: (c.move_to(x0, y + 8), c.line_to(x1, y + 8), c.set_line_width(5), c.set_source_rgba(*edge, 0.8), c.stroke()))


def motion_lines(art, x, y, ang, n=6, length=260, spread=140, col=None, w=10, alpha=0.9, seed=2):
    col = col or (1, 1, 1)
    rng = random.Random(seed)

    def f(ctx):
        dx, dy = math.cos(ang), math.sin(ang)
        px, py = -dy, dx
        for i in range(n):
            o = (i / max(1, n - 1) - 0.5) * spread + rng.uniform(-10, 10)
            l = length * rng.uniform(0.55, 1.0)
            sx = x + px * o
            sy = y + py * o
            ctx.move_to(sx, sy)
            ctx.line_to(sx - dx * l, sy - dy * l)
            ctx.set_line_width(w * rng.uniform(0.6, 1.0))
            ctx.set_source_rgba(*col, alpha)
            ctx.stroke()
    art.draw(f)
