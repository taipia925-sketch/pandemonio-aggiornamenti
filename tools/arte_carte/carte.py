"""Le illustrazioni delle 50 carte. Uso: python3 tools/arte_carte/carte.py [id ...]"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from base import *  # noqa

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "art", "cards")
CARDS = {}


def card(id, fam):
    def deco(fn):
        CARDS[id] = (fam, fn)
        return fn
    return deco


ME = (0.92, 0.9, 0.86)      # chi ha la carta
FOE = (0.82, 0.3, 0.32)     # il nemico

# ============================================================== NUMERI (0)


@card("supersonico", 0)
def supersonico(a):
    a.background(cx=0.62, cy=0.5)
    a.speed_bg(a.col, n=40, alpha=0.12)
    # cono dell'onda d'urto (dietro la punta) e anelli d'aria
    x, y = 640, 512

    def cone(c):
        c.move_to(x + 120, y)
        c.line_to(x - 420, y - 360)
        c.line_to(x - 470, y - 330)
        c.line_to(x + 60, y)
        c.line_to(x - 470, y + 330)
        c.line_to(x - 420, y + 360)
        c.close_path()
        c.set_source_rgba(*light(a.col, 0.4), 0.5)
        c.fill()
    a.glow(cone, r=18, strength=0.4)
    a.draw(cone, alpha=0.3)
    for k, r in enumerate([200, 290, 380]):
        ring(a, x - 80 - k * 90, y, r, w=12 - k * 3, alpha=0.8 - k * 0.22, a0=math.pi * 0.68, a1=math.pi * 1.32)
    motion_lines(a, 560, y, 0.0, n=9, length=500, spread=380, w=7, alpha=0.5)
    bullet(a, x, y, 0.0, L=280, R=58, trail=760, glow=1.3)
    spark_burst(a, x + 150, y, n=10, r0=20, r1=90, spread=1.2, ang=0.0, w=6, seed=3)


@card("armadio", 0)
def armadio(a):
    a.background(cy=0.55)
    ground(a, 860)
    # un combattente enorme, piccolo nemico accanto
    fighter(a, 470, 860, s=1.75, face=1, aim=0.15)
    fighter(a, 860, 860, s=0.7, foe=True, face=-1, aim=0.0)
    # corazza: piastre sul busto
    def plates(c):
        for i in range(3):
            rrect(c, 382, 470 + i * 62, 176, 50, 12)
    a.draw(lambda c: ink_fill(c, plates, (0.42, 0.4, 0.46), lw=7, shade=(0.28, 0.27, 0.32), shade_off=(0, 10), hl=(0.65, 0.64, 0.7), hl_off=(0, -8)))


@card("faro", 3)
def faro(a):
    a.background(cy=0.55, spot=1.2)
    ground(a, 860)
    floor_glow(a, 512, 860, 500)
    cx, cy = 512, 610
    A0 = -0.42
    # nemico tagliato dal raggio di destra
    fx = 870
    fighter(a, fx, 580, s=0.72, foe=True, face=-1, gun=False, pose="jump")
    # due raggi opposti che girano: dietro ognuno una scia a ventaglio che sfuma
    for base in (A0, A0 + math.pi):
        for k, al in ((4, 0.12), (3, 0.2), (2, 0.3), (1, 0.42)):
            ang = base + k * 0.14

            def ghost(c, ang=ang):
                c.move_to(cx, cy)
                c.line_to(cx + math.cos(ang - 0.05) * 1000, cy + math.sin(ang - 0.05) * 1000)
                c.line_to(cx + math.cos(ang + 0.05) * 1000, cy + math.sin(ang + 0.05) * 1000)
                c.close_path()
                c.set_source_rgb(*light(a.col, 0.2))
                c.fill()
            a.draw(ghost, mode="add", blur=6, alpha=al)

        def beam(c, ang=base):
            c.move_to(cx, cy)
            c.line_to(cx + math.cos(ang - 0.04) * 1000, cy + math.sin(ang - 0.04) * 1000)
            c.line_to(cx + math.cos(ang + 0.04) * 1000, cy + math.sin(ang + 0.04) * 1000)
            c.close_path()
            c.set_source_rgb(*light(a.col, 0.2))
            c.fill()
        a.glow(beam, r=40)
        a.draw(beam)
        a.draw(lambda c, ang=base: (c.move_to(cx, cy), c.line_to(cx + math.cos(ang) * 1000, cy + math.sin(ang) * 1000),
                                    c.set_line_width(10), c.set_source_rgb(1, 1, 0.9), c.stroke()))
    # punto in cui il raggio taglia il nemico
    hy = cy + math.tan(A0) * (fx - cx)
    hit_star(a, fx, hy, 70)
    fighter(a, cx, 860, s=0.9, face=1, gun=False)
    # scudo della parata
    ring(a, cx, cy - 20, 170, w=12)
    a.glow(lambda c: (c.arc(cx, cy, 30, 0, math.tau), c.set_source_rgb(1, 1, 0.9), c.fill()), r=30)


@card("consegna", 2)
def consegna(a):
    a.background(cy=0.35)
    ground(a, 880)
    # ombra a terra
    a.draw(lambda c: (c.save(), c.translate(512, 885), c.scale(1, 0.18), c.arc(0, 0, 230, 0, math.tau), c.restore(),
                      c.set_source_rgba(0, 0, 0, 0.6), c.fill()), blur=6)
    fighter(a, 512, 880, s=0.75, foe=True, face=-1, aim=0.2)
    # il frigorifero che piomba
    fx, fy, fw, fh = 330, 90, 360, 470

    def fr(c):
        rrect(c, fx, fy, fw, fh, 30)
    a.draw(lambda c: ink_fill(c, fr, (0.9, 0.92, 0.95), lw=12, shade=(0.66, 0.7, 0.78), shade_off=(-30, 0), hl=(1, 1, 1), hl_off=(16, 0)))
    a.draw(lambda c: (c.move_to(fx, fy + fh * 0.36), c.line_to(fx + fw, fy + fh * 0.36), c.set_line_width(10), c.set_source_rgb(*INK), c.stroke(),
                      rrect(c, fx + fw - 60, fy + 50, 22, 90, 10), rrect(c, fx + fw - 60, fy + fh * 0.45, 22, 140, 10),
                      c.set_source_rgb(0.45, 0.48, 0.55), c.fill()))
    motion_lines(a, 512, 80, math.pi / 2, n=6, length=200, spread=380, w=12, alpha=0.7)
    # mirino
    ring(a, 512, 820, 120, w=10, col=a.col)





@card("tutto_niente", 0)
def tutto_niente(a):
    a.background(cy=0.5, rays=True)
    # bilancia: a sinistra un proiettile enorme che pesa (giù), a destra un cuore spezzato a metà (su)
    cx, cy = 512, 250
    tilt = 0.32
    lx, ly = cx - math.cos(tilt) * 300, cy + math.sin(tilt) * 300
    rx, ry = cx + math.cos(tilt) * 300, cy - math.sin(tilt) * 300

    def beam(c):
        c.move_to(cx, 880); c.line_to(cx, cy)
        c.set_line_width(26); c.set_source_rgb(*INK); c.stroke()
        c.move_to(cx, 880); c.line_to(cx, cy)
        c.set_line_width(14); c.set_source_rgb(0.55, 0.5, 0.45); c.stroke()
        poly(c, [(cx - 140, 900), (cx + 140, 900), (cx + 90, 850), (cx - 90, 850)])
        c.set_source_rgb(0.4, 0.37, 0.34); c.fill_preserve(); c.set_source_rgb(*INK); c.set_line_width(9); c.stroke()
        c.move_to(lx, ly); c.line_to(rx, ry)
        c.set_line_width(30); c.set_source_rgb(*INK); c.stroke()
        c.move_to(lx, ly); c.line_to(rx, ry)
        c.set_line_width(16); c.set_source_rgb(0.75, 0.68, 0.55); c.stroke()
        c.arc(cx, cy, 30, 0, math.tau); c.set_source_rgb(0.75, 0.68, 0.55); c.fill_preserve(); c.set_source_rgb(*INK); c.set_line_width(9); c.stroke()
        for (px, py) in ((lx, ly), (rx, ry)):
            for dx in (-110, 110):
                c.move_to(px, py); c.line_to(px + dx, py + 200)
            c.set_line_width(5); c.set_source_rgb(0.75, 0.68, 0.55); c.stroke()
            c.move_to(px - 140, py + 200)
            c.curve_to(px - 120, py + 270, px + 120, py + 270, px + 140, py + 200)
            c.close_path()
            c.set_source_rgb(0.55, 0.5, 0.42); c.fill_preserve(); c.set_source_rgb(*INK); c.set_line_width(9); c.stroke()
    a.draw(beam)
    # proiettile enorme in piedi sul piatto sinistro
    bullet(a, lx, ly + 90, -math.pi / 2, L=230, R=62, trail=0, glow=1.2)
    # cuore spezzato sul piatto destro: metà piena, metà vuota tratteggiata
    hx, hy = rx, ry + 120
    hp = heart_path(hx, hy, 85)

    def heart(c):
        c.save(); c.rectangle(0, 0, hx, S); c.clip()
        ink_fill(c, hp, (0.9, 0.2, 0.28), lw=9, shade=(0.6, 0.1, 0.16), shade_off=(-10, 10), hl=(1, 0.5, 0.55), hl_off=(8, -8))
        c.restore()
        c.save(); c.rectangle(hx, 0, S, S); c.clip()
        c.set_dash([14, 12]); hp(c); c.set_source_rgba(0.9, 0.3, 0.35, 0.7); c.set_line_width(7); c.stroke()
        c.restore()
        # crepa
        c.set_dash([])
        poly(c, [(hx - 4, hy - 42), (hx + 14, hy - 10), (hx - 10, hy + 20), (hx + 8, hy + 50), (hx - 4, hy + 80), (hx - 16, hy + 50), (hx - 2, hy + 20), (hx - 22, hy - 10)])
        c.set_source_rgb(*dark(a.col, 0.8)); c.fill()
    a.draw(heart)


@card("mani_svelte", 0)
def mani_svelte(a):
    a.background(cx=0.45, cy=0.45)
    a.speed_bg(a.col, ang=math.pi / 2, n=22, alpha=0.08)
    # cronometro dietro: un giro brevissimo
    cx, cy, r = 720, 690, 170

    def watch(c):
        ink_fill(c, lambda k: k.arc(cx, cy, r, 0, math.tau), (0.9, 0.88, 0.84), lw=12, shade=(0.7, 0.68, 0.64), shade_off=(-14, 14))
        rrect(c, cx - 30, cy - r - 50, 60, 44, 10)
        c.set_source_rgb(0.5, 0.48, 0.46); c.fill_preserve(); c.set_source_rgb(*INK); c.set_line_width(9); c.stroke()
        c.move_to(cx, cy); c.arc(cx, cy, r * 0.82, -math.pi / 2, -math.pi / 2 + 0.9); c.close_path()
        c.set_source_rgb(*a.col); c.fill()
        for i in range(12):
            an = i * math.tau / 12
            c.move_to(cx + math.cos(an) * r * 0.82, cy + math.sin(an) * r * 0.82)
            c.line_to(cx + math.cos(an) * r * 0.95, cy + math.sin(an) * r * 0.95)
        c.set_line_width(7); c.set_source_rgb(*INK); c.stroke()
        c.move_to(cx, cy); c.line_to(cx + math.cos(-math.pi / 2 + 0.9) * r * 0.85, cy + math.sin(-math.pi / 2 + 0.9) * r * 0.85)
        c.set_line_width(12); c.stroke()
        c.arc(cx, cy, 16, 0, math.tau); c.fill()
    a.draw(watch)
    gx = 301
    mc = (0.5, 0.46, 0.42)
    for k, (dy, al) in enumerate([(210, 0.2), (140, 0.35), (70, 0.55)]):
        a.draw(lambda c, dy=dy: magazine(c, gx + (75 + dy) * 0.06, 685 + dy, 96, 250, ang=-0.06, rounds=1, col=mc), alpha=al)
    a.draw(lambda c: magazine(c, gx + 75 * 0.06, 685, 96, 250, ang=-0.06, rounds=1, col=mc))
    a.draw(lambda c: big_gun(c, 270, 320, sc=1.5, col=(0.24, 0.23, 0.28)))
    motion_lines(a, gx + 10, 840, -math.pi / 2, n=5, length=250, spread=180, col=light(a.col, 0.5), w=9, alpha=0.8)
    hit_star(a, gx + 110, 620, 70, col=light(a.col, 0.6))


@card("grilletto", 0)
def grilletto(a):
    a.background(cx=0.7, cy=0.45)
    gx, gy, sc = 150, 470, 1.2
    a.draw(lambda c: big_gun(c, gx, gy, sc=sc))
    tipx, tipy = gun_muzzle(gx, gy, sc)
    # tre lampi uno sopra l'altro: spari a raffica
    for k in range(3):
        muzzle_flash(a, tipx + 10 + k * 8, tipy, (k - 1) * 0.08, r=120 - k * 20)
    for i, bx in enumerate([650, 800, 950]):
        bullet(a, bx, tipy + (i - 1) * 8, 0.0, L=110, R=24, trail=130)
    # bossoli che volano via dall'alto della pistola
    rng = random.Random(3)
    for i in range(6):
        bx = gx + 120 + rng.uniform(-40, 160); by = gy - 160 - rng.uniform(0, 260); an = rng.uniform(-1.5, 1.5)
        def shell(c, bx=bx, by=by, an=an):
            c.save(); c.translate(bx, by); c.rotate(an)
            ink_fill(c, lambda k: rrect(k, -28, -13, 56, 26, 6), (0.95, 0.72, 0.3), lw=6, shade=(0.7, 0.45, 0.15), shade_off=(0, 6), hl=(1, 0.92, 0.7), hl_off=(0, -5))
            c.restore()
        a.draw(shell)
    motion_lines(a, gx + 200, gy - 200, -math.pi / 2 - 0.3, n=4, length=120, spread=220, col=(1, 0.85, 0.5), w=6, alpha=0.5)


@card("idrante", 0)
def idrante(a):
    a.background(cx=0.55, cy=0.5)
    ground(a, 880)
    floor_glow(a, 500, 880, 450)
    fighter(a, 230, 880, s=1.0, face=1, aim=-0.15)
    tx, ty = gun_tip(230, 880, 1.0, 1, -0.15)
    muzzle_flash(a, tx, ty, -0.15, r=70)
    rng = random.Random(4)
    # getto continuo: file di proiettili fitti che si allargano un poco, come l'acqua di una pompa
    def jet(c):
        c.move_to(tx, ty - 10)
        c.line_to(1100, ty - 140)
        c.line_to(1100, ty + 160)
        c.line_to(tx, ty + 10)
        c.close_path()
        c.set_source_rgba(*a.col, 0.35)
        c.fill()
    a.glow(jet, r=40, strength=0.6)
    for row in range(5):
        off = (row - 2) / 2.0
        for i in range(9):
            t = (i + rng.uniform(0, 0.5)) / 9
            d = 80 + t * 760
            x = tx + d
            y = ty + off * (10 + t * 120) + t * t * 40 - 10 * t + rng.uniform(-6, 6)
            bullet(a, x, y, 0.02 + off * 0.12 * t, L=50, R=12, trail=50, glow=0.35)


@card("ventaglio", 0)
def ventaglio(a):
    a.background(cx=0.3, cy=0.55, rays=True)
    ground(a, 880)
    floor_glow(a, 450, 880, 400)
    fighter(a, 200, 880, s=0.95, face=1, aim=0.0)
    tx, ty = gun_tip(200, 880, 0.95, 1, 0.0)
    muzzle_flash(a, tx, ty, 0.0, r=90)
    for k in range(5):
        an = (k - 2) * 0.22
        d = 420 + abs(k - 2) * -20
        bullet(a, tx + math.cos(an) * d, ty + math.sin(an) * d, an, L=80, R=18, trail=d - 80)


@card("doppietta", 0)
def doppietta(a):
    a.background(cx=0.6, cy=0.45)
    gx, gy, sc = 140, 450, 1.2
    a.draw(lambda c: big_gun(c, gx, gy, sc=sc, barrels=2))
    for k in range(2):
        mx, my = gun_muzzle(gx, gy, sc, k)
        muzzle_flash(a, mx + 8, my, 0.0, r=100)
        # i due colpi si aprono un poco: due proiettili per sparo
        an = (-0.15, 0.15)[k]
        d = 370
        bullet(a, mx + math.cos(an) * d, my + math.sin(an) * d, an, L=140, R=30, trail=d - 160)


@card("colpo_secco", 0)
def colpo_secco(a):
    a.background(cx=0.55, cy=0.5)
    # piastra d'acciaio spessa sfondata dal proiettile
    px = 560

    def plate(c):
        ink_fill(c, lambda k: poly(k, [(px - 50, 80), (px + 50, 120), (px + 50, 950), (px - 50, 910)]), (0.45, 0.47, 0.52), lw=10,
                 shade=(0.3, 0.31, 0.36), shade_off=(18, 0), hl=(0.7, 0.72, 0.78), hl_off=(-12, 0))
        # rivetti
        for yy in (170, 330, 690, 850):
            c.arc(px, yy, 12, 0, math.tau); c.set_source_rgb(0.3, 0.31, 0.36); c.fill()
    a.draw(plate)
    # buco con bordi strappati
    hole = burst_poly(px, 510, 60, 120, 9, jitter=0.25, seed=5)
    a.draw(lambda c: (poly(c, hole), c.set_source_rgb(*dark(a.col, 0.85)), c.fill_preserve(), c.set_source_rgb(*INK), c.set_line_width(10), c.stroke()))
    # schegge
    rng = random.Random(2)
    for i in range(12):
        def chip(c, i=i):
            x = px + 80 + rng.uniform(0, 330); y = 510 + rng.uniform(-200, 200); r = rng.uniform(14, 34)
            c.save(); c.translate(x, y); c.rotate(rng.uniform(0, 6))
            poly(c, [(-r, -r * 0.4), (r, -r * 0.7), (r * 0.6, r * 0.6), (-r * 0.5, r * 0.5)])
            c.restore()
            c.set_source_rgb(0.6, 0.62, 0.68); c.fill_preserve(); c.set_source_rgb(*INK); c.set_line_width(5); c.stroke()
        a.draw(chip)
    spark_burst(a, px + 60, 510, n=20, r0=60, r1=360, spread=1.6, ang=0.0, w=8, seed=7)
    bullet(a, 800, 510, 0.0, L=200, R=46, trail=600, glow=1.3)


@card("palla_cannone", 0)
def palla_cannone(a):
    a.background(cx=0.5, cy=0.5)
    ground(a, 880)
    fighter(a, 140, 880, s=0.7, face=1, aim=-0.1)
    # palla enorme e lenta
    x, y, r = 600, 520, 230
    a.glow(lambda c: (c.arc(x, y, r * 1.05, 0, math.tau), c.set_source_rgb(*a.col), c.fill()), r=70, strength=0.9)
    motion_lines(a, x - r * 0.9, y, 0.0, n=5, length=220, spread=r * 1.4, col=light(a.col, 0.4), w=12, alpha=0.5)
    a.draw(lambda c: ink_fill(c, lambda k: k.arc(x, y, r, 0, math.tau), (0.2, 0.19, 0.23), lw=14, shade=(0.1, 0.1, 0.12),
                              shade_off=(-50, 40), hl=light(a.col, 0.2), hl_off=(36, -36)))
    a.draw(lambda c: (c.arc(x + 70, y - 80, 50, 0, math.tau), c.set_source_rgba(1, 1, 1, 0.25), c.fill()))


@card("argento_vivo", 0)
def argento_vivo(a):
    a.background(cx=0.6, cy=0.4)
    a.speed_bg(a.col, n=30, alpha=0.1)
    ground(a, 900)
    for k, (x, y, al) in enumerate([(230, 900, 0.18), (430, 720, 0.35)]):
        fighter(a, x, y, s=0.95, face=1, pose="run" if k == 0 else "jump", gun=False, alpha=al)
    a.draw(lambda c: (c.save(), c.translate(420, 690), c.scale(1, 0.3), c.arc(0, 0, 120, 0, math.tau), c.restore(),
                      c.set_line_width(12), c.set_source_rgb(*light(a.col, 0.5)), c.stroke()))
    a.draw(lambda c: (c.save(), c.translate(600, 560), c.scale(1, 0.3), c.arc(0, 0, 120, 0, math.tau), c.restore(),
                      c.set_line_width(12), c.set_source_rgb(*light(a.col, 0.5)), c.stroke()))
    fighter(a, 640, 520, s=0.95, face=1, pose="jump", gun=True, aim=-0.2)
    motion_lines(a, 560, 380, -0.6, n=5, length=330, spread=220, col=light(a.col, 0.5), w=10, alpha=0.7)


@card("sesto_senso", 0)
def sesto_senso(a):
    a.background(cx=0.42, cy=0.45)
    ground(a, 880)
    # onde del senso intorno alla testa, proiettili in arrivo già "visti"
    hx, hy = 380, 560
    for k in range(3):
        ring(a, hx, hy - 160, 90 + k * 110, w=7, alpha=0.7 - k * 0.2, a0=-math.pi * 0.95, a1=-math.pi * 0.05)
    fighter(a, 380, 880, s=1.0, face=1, gun=False)
    shield(a, 380, 690, 200)
    # i proiettili in arrivo: il loro percorso si vede già (tratteggio) fino alla parata pronta
    for (bx, by, an) in [(850, 420, math.pi + 0.35), (900, 700, math.pi), (760, 230, math.pi + 0.8)]:
        ex = 380 + math.cos(math.atan2(by - 690, bx - 380)) * 200
        ey = 690 + math.sin(math.atan2(by - 690, bx - 380)) * 200
        dotted(a, [(bx, by), (ex, ey)], col=light(a.col, 0.5), w=5, dash=(10, 10), alpha=0.7, glow=False)
        bullet(a, bx, by, math.atan2(ey - by, ex - bx), L=70, R=16, col=(1, 0.35, 0.3), trail=140, glow=0.7)
        hit_star(a, bx + 10, by - 60, 26, col=light(a.col, 0.5), n=4)


@card("muro_gomma", 0)
def muro_gomma(a):
    a.background(cx=0.45, cy=0.5)
    ground(a, 880)
    fighter(a, 330, 880, s=0.9, face=1, gun=False)
    # parata enorme e spessa: i proiettili rimbalzano
    shield(a, 330, 650, 300, w=30, alpha=0.5)
    for (bx, by, an_in, an_out) in [(690, 520, math.pi + 0.1, -0.6), (690, 760, math.pi - 0.15, 0.55)]:
        hit_star(a, 630, by, 55, n=6)
        bullet(a, bx + 140, by - 60 if an_out < 0 else by + 60, an_out, L=80, R=18, col=(1, 0.35, 0.3), trail=140, glow=0.8)
        dotted(a, [(950, by + (40 if an_out < 0 else -40)), (640, by)], col=(1, 0.4, 0.35), w=6)


@card("flipper", 0)
def flipper(a):
    a.background(cx=0.5, cy=0.5)
    wall(a, -20, 60, 150, 900)
    wall(a, 894, 60, 150, 900)
    pts = [(160, 930), (880, 760), (150, 580), (880, 410), (150, 240), (520, 110)]
    def path(c):
        c.move_to(*pts[0])
        for p in pts[1:]:
            c.line_to(*p)
        c.set_line_width(14)
        c.set_source_rgb(*light(a.col, 0.3))
        c.stroke()
    a.glow(path, r=20)
    a.draw(path, alpha=0.8)
    for p in pts[1:-1]:
        hit_star(a, p[0], p[1], 60, seed=int(p[1]))
    ang = math.atan2(pts[-1][1] - pts[-2][1], pts[-1][0] - pts[-2][0])
    bullet(a, pts[-1][0], pts[-1][1], ang, L=100, R=24, trail=0)


@card("toccata", 0)
def toccata(a):
    a.background(cx=0.4, cy=0.5)
    a.speed_bg(a.col, n=30, alpha=0.12)
    ground(a, 880)
    # corre via mentre ricarica: il caricatore vuoto vola dietro, cronometro piccolo
    fighter(a, 600, 880, s=1.0, face=1, pose="run", gun=True, aim=-0.4)
    a.draw(lambda c: magazine(c, 380, 700, 64, 130, ang=-0.6, rounds=0, col=(0.45, 0.42, 0.4)))
    a.draw(lambda c: magazine(c, 250, 820, 64, 130, ang=-1.3, rounds=0, col=(0.45, 0.42, 0.4)), alpha=0.5)
    motion_lines(a, 470, 640, 0.0, n=6, length=330, spread=320, col=light(a.col, 0.5), w=10, alpha=0.7)
    smoke(a, 480, 860, r=80, n=7, col=light(a.col, 0.1), alpha=0.35)


# ============================================================== PROIETTILI (1)


@card("boomerang", 1)
def boomerang(a):
    a.background(cx=0.5, cy=0.5)
    ground(a, 880)
    fighter(a, 170, 880, s=0.85, face=1, aim=0.0)
    fighter(a, 640, 880, s=0.85, foe=True, face=-1, gun=False)
    tx, ty = gun_tip(170, 880, 0.85, 1, 0.0)
    # andata: trapassa il nemico; ritorno: curva indietro fino al caricatore
    dotted(a, [(tx + 30, ty), (640, ty)], col=light(a.col, 0.4), w=8)
    hit_star(a, 650, ty, 70, col=light(a.col, 0.5))
    path = [(700, ty), (1000, ty - 40), (880, 150), (420, 210)]
    dotted(a, path, col=light(a.col, 0.4), w=9)
    bullet(a, 420, 210, math.pi + 0.15, L=110, R=26, trail=0)
    # caricatore che riceve
    a.draw(lambda c: magazine(c, 200, 230, 90, 150, ang=0.0, rounds=1))
    arrow_head(a, 300, 222, math.pi, sz=34, col=light(a.col, 0.5))


@card("dritto", 1)
def dritto(a):
    a.background(cx=0.5, cy=0.55)
    ground(a, 880)
    floor_glow(a, 520, 880, 600)
    fighter(a, 170, 880, s=0.85, face=1, aim=0.0)
    fighter(a, 850, 880, s=0.85, foe=True, face=-1, gun=False)
    tx, ty = gun_tip(170, 880, 0.85, 1, 0.0)

    def beam(c, w):
        c.move_to(tx, ty); c.line_to(860, ty)
        c.set_line_width(w); c.set_source_rgb(*light(a.col, 0.3)); c.stroke()
    a.glow(lambda c: beam(c, 60), r=40, strength=1.2)
    a.draw(lambda c: beam(c, 34))
    a.draw(lambda c: (c.move_to(tx, ty), c.line_to(860, ty), c.set_line_width(12), c.set_source_rgb(1, 1, 0.95), c.stroke()))
    muzzle_flash(a, tx, ty, 0.0, r=80, col=light(a.col, 0.6))
    hit_star(a, 850, ty, 110, col=(1, 0.95, 0.85))


@card("gemelli", 1)
def gemelli(a):
    a.background(cx=0.5, cy=0.5)
    wall(a, 840, -20, 220, 1080)
    # proiettile che arriva, rimbalza e si sdoppia
    hx, hy = 830, 520
    dotted(a, [(80, 760), (hx, hy)], col=light(a.col, 0.3), w=8)
    hit_star(a, hx, hy, 90, col=(1, 0.9, 0.7))
    for an, d in ((math.pi + 0.55, 460), (math.pi - 0.15, 470)):
        bullet(a, hx + math.cos(an) * d, hy + math.sin(an) * d, an, L=110, R=26, trail=d - 70)
    bullet(a, 330, 680, math.atan2(hy - 760, hx - 80), L=110, R=26, trail=200)


@card("agguato", 1)
def agguato(a):
    a.background(cx=0.5, cy=0.4)
    ground(a, 880)
    fighter(a, 800, 880, s=0.85, foe=True, face=-1, gun=False)
    tgt = (800, 880 - 210)
    # proiettili fermi a mezz'aria (anelli di pausa) che si girano verso il nemico
    for (x, y) in [(180, 260), (360, 160), (300, 470), (520, 300)]:
        an = math.atan2(tgt[1] - y, tgt[0] - x)
        ring(a, x, y, 70, w=6, alpha=0.6)
        bullet(a, x, y, an, L=90, R=22, trail=0, glow=0.8)
        dotted(a, [(x + math.cos(an) * 80, y + math.sin(an) * 80), (tgt[0] - math.cos(an) * 120, tgt[1] - math.sin(an) * 120)],
               col=(1, 0.4, 0.35), w=5, dash=(10, 14), alpha=0.6, glow=False)
    # mirino sul nemico
    ring(a, tgt[0], tgt[1] - 40, 120, w=8, col=(1, 0.4, 0.35))


@card("campo_minato", 1)
def campo_minato(a):
    a.background(cx=0.5, cy=0.5)
    wall(a, -30, -20, 260, 1080)
    ground(a, 880)
    floor_glow(a, 430, 880, 700, col=(1, 0.5, 0.2))
    # proiettili piantati nel muro con luce rossa
    for (y, lit) in [(200, False), (420, False), (640, True)]:
        bullet(a, 300, y, math.pi, L=120, R=26, trail=0, glow=0.5)
        a.glow(lambda c, y=y: (c.arc(330, y, 18, 0, math.tau), c.set_source_rgb(1, 0.15, 0.1), c.fill()), r=20, strength=1.2)
        a.draw(lambda c, y=y: (c.arc(330, y, 12, 0, math.tau), c.set_source_rgb(1, 0.6, 0.5), c.fill()))
        if not lit:
            ring(a, 300, y, 90, w=5, alpha=0.4, col=(1, 0.35, 0.3))
    # nemico che si avvicina e la mina che esplode
    explosion(a, 430, 680, r=190, col=(1, 0.45, 0.2))
    fighter(a, 700, 880, s=0.85, foe=True, face=-1, gun=False, pose="run")


@card("cometa", 1)
def cometa(a):
    a.background(cx=0.7, cy=0.35)
    ground(a, 880)
    # scia di fuoco che resta a terra/aria lungo il percorso
    pts = [(80, 820), (250, 700), (430, 590), (600, 480), (780, 370)]
    for i, (x, y) in enumerate(pts[:-1]):
        flame(a, x, y + 40, 150 + i * 30, 90 + i * 12, seed=i)
    bullet(a, 840, 330, -0.55, L=140, R=34, trail=500, col=(1.0, 0.5, 0.15))
    spark_burst(a, 840, 330, n=12, r0=30, r1=140, col=(1, 0.6, 0.2), spread=1.4, ang=math.pi - 0.55, seed=4)


@card("gran_finale", 1)
def gran_finale(a):
    a.background(cx=0.62, cy=0.5, rays=True)
    # tre colpi normali e l'ultimo gigante
    for i, x in enumerate([90, 200, 310]):
        bullet(a, x, 520, 0.0, L=80, R=19, trail=0, glow=0.5)
    bullet(a, 680, 520, 0.0, L=460, R=130, trail=0, glow=1.5)
    spark_burst(a, 680, 520, n=18, r0=280, r1=420, w=10, seed=9)


@card("giro_mondo", 1)
def giro_mondo(a):
    a.background(cx=0.5, cy=0.5)
    # proiettile che esce a destra (metà) e rientra a sinistra (metà)
    y = 520

    def clip_l(c):
        c.rectangle(0, 0, 60, S)
    bullet(a, 900, y, 0.0, L=170, R=40, trail=500)
    bullet(a, 120, y, 0.0, L=170, R=40, trail=0)
    a.draw(lambda c: (c.rectangle(0, 0, 60, S), c.rectangle(964, 0, 60, S), c.set_source_rgb(*dark(a.col, 0.9)), c.fill()))
    for x in (60, 964):
        def edge(c, x=x):
            c.move_to(x, 120); c.line_to(x, 900)
            c.set_line_width(16); c.set_source_rgb(*light(a.col, 0.3)); c.stroke()
        a.glow(edge, r=30)
        a.draw(edge)
    # frecce che girano intorno
    dotted(a, [(860, 300), (700, 80), (320, 80), (160, 300)], col=light(a.col, 0.4), w=7)
    arrow_head(a, 160, 300, math.pi / 2 + 0.6, sz=34, col=light(a.col, 0.4))


@card("deja_vu", 1)
def deja_vu(a):
    a.background(cx=0.4, cy=0.5)
    ground(a, 880)
    # il fantasma dov'eri (azzurro, trasparente) spara di nuovo; tu intanto sei già saltato via
    gc = (0.6, 0.85, 1.0)
    fighter(a, 230, 880, s=0.95, face=1, aim=-0.05, alpha=0.4, rim=gc, eye=gc)
    tx, ty = gun_tip(230, 880, 0.95, 1, -0.05)
    muzzle_flash(a, tx, ty, -0.05, r=70, col=gc)
    bullet(a, tx + 300, ty - 15, -0.05, L=100, R=24, trail=260, col=gc, glow=0.8)
    fighter(a, 640, 560, s=0.85, face=1, aim=0.3, pose="jump")
    tx2, ty2 = gun_tip(640, 560, 0.85, 1, 0.3)
    bullet(a, tx2 + 120, ty2 + 38, 0.3, L=90, R=22, trail=100)
    dotted(a, [(300, 430), (420, 260), (520, 250), (590, 330)], col=gc, w=7, alpha=0.7)
    arrow_head(a, 595, 335, 0.6, sz=30, col=gc)


# ============================================================== COLPO A SEGNO (2)


@card("calamita", 2)
def calamita(a):
    a.background(cx=0.6, cy=0.5)
    ground(a, 880)
    fighter(a, 140, 880, s=0.8, face=1, aim=-0.2)
    fighter(a, 800, 880, s=0.85, foe=True, face=-1, gun=False)
    tgt = (800, 680)
    # linee di campo intorno al nemico marchiato
    for k in range(3):
        ring(a, tgt[0], tgt[1], 90 + k * 70, w=6, alpha=0.6 - k * 0.15)
    # proiettili sparati storti che curvano verso di lui
    tx, ty = gun_tip(140, 880, 0.8, 1, -0.2)
    for (c1, c2, end) in [((380, 330), (600, 330), (690, 560)), ((380, 900), (580, 900), (680, 790)), ((420, 560), (560, 760), (660, 690))]:
        dotted(a, [(tx, ty), c1, c2, end], col=light(a.col, 0.4), w=6, alpha=0.7)
        an = math.atan2(tgt[1] - end[1], tgt[0] - end[0])
        bullet(a, end[0], end[1], an, L=80, R=19, trail=0)
    # marchio a calamita sopra il nemico
    def mag(c):
        c.save(); c.translate(800, 380)
        c.arc(0, 0, 70, math.pi, 0)
        c.line_to(70, 70); c.line_to(32, 70); c.line_to(32, 0)
        c.arc_negative(0, 0, 32, 0, math.pi)
        c.line_to(-32, 70); c.line_to(-70, 70); c.close_path()
        c.restore()
    a.glow(lambda c: (mag(c), c.set_source_rgb(*a.col), c.fill()), r=24)
    a.draw(lambda c: (ink_fill(c, mag, (0.85, 0.25, 0.25), lw=9),
                      c.rectangle(730, 425, 38, 25), c.rectangle(832, 425, 38, 25), c.set_source_rgb(0.85, 0.88, 0.95), c.fill()))


@card("arpione", 2)
def arpione(a):
    a.background(cx=0.5, cy=0.5)
    ground(a, 880)
    fighter(a, 160, 880, s=0.85, face=1, aim=0.0)
    tx, ty = gun_tip(160, 880, 0.85, 1, 0.0)
    # catena tesa fino al nemico trascinato
    ex = 700

    def chain(c):
        n = 14
        for i in range(n):
            x = tx + (ex - tx) * (i + 0.5) / n
            c.save(); c.translate(x, ty)
            if i % 2:
                c.scale(1, 0.45)
            c.arc(0, 0, 20, 0, math.tau)
            c.restore()
            c.set_line_width(9); c.set_source_rgb(*INK); c.stroke_preserve() if False else None
            c.save(); c.translate(x, ty)
            if i % 2:
                c.scale(1, 0.45)
            c.arc(0, 0, 20, 0, math.tau)
            c.restore()
            c.set_line_width(7); c.set_source_rgb(0.72, 0.74, 0.8); c.stroke()
    a.draw(chain)
    fighter(a, 760, 900, s=0.85, foe=True, face=-1, gun=False, pose="jump")
    # punta d'arpione piantata
    a.draw(lambda c: ink_fill(c, lambda k: poly(k, [(ex - 10, ty - 34), (ex + 60, ty), (ex - 10, ty + 34), (ex + 8, ty)]), (0.8, 0.82, 0.88), lw=8))
    motion_lines(a, 880, ty + 20, math.pi, n=5, length=200, spread=220, col=light(a.col, 0.5), w=10, alpha=0.8)
    arrow_head(a, 470, ty - 80, math.pi, sz=40, col=light(a.col, 0.5))
    dotted(a, [(640, ty - 80), (490, ty - 80)], col=light(a.col, 0.5), w=8)


@card("manolesta", 2)
def manolesta(a):
    a.background(cx=0.5, cy=0.45)
    ground(a, 880)
    fighter(a, 160, 880, s=0.85, face=1, gun=True, aim=-0.1)
    fighter(a, 840, 880, s=0.85, foe=True, face=-1, gun=False)
    # caricatore del nemico che perde una munizione: la munizione vola verso di te
    a.draw(lambda c: magazine(c, 760, 760, 70, 140, ang=-0.2, rounds=1, col=(0.4, 0.2, 0.22)))
    hit_star(a, 830, 640, 60)
    dotted(a, [(740, 640), (640, 280), (420, 260), (300, 420)], col=light(a.col, 0.4), w=8)
    def rnd(c):
        c.save(); c.translate(520, 260); c.rotate(-0.4)
        ink_fill(c, lambda k: rrect(k, -26, -60, 52, 120, 22), (0.95, 0.75, 0.35), lw=8, shade=(0.75, 0.5, 0.2), shade_off=(-10, 0), hl=(1, 0.95, 0.75), hl_off=(8, 0))
        c.rectangle(-26, 10, 52, 50); c.set_source_rgb(0.7, 0.5, 0.25); c.fill_preserve(); c.set_source_rgb(*INK); c.set_line_width(7); c.stroke()
        c.restore()
    a.glow(lambda c: (c.arc(520, 260, 90, 0, math.tau), c.set_source_rgb(*a.col), c.fill()), r=40)
    a.draw(rnd)
    a.draw(lambda c: magazine(c, 250, 520, 70, 130, ang=0.3, rounds=1))
    arrow_head(a, 290, 440, math.pi / 2 + 0.3, sz=30, col=light(a.col, 0.4))


@card("zavorra", 2)
def zavorra(a):
    a.background(cx=0.5, cy=0.4)
    ground(a, 900)
    # nemico appesantito: palla di ferro con catena alla caviglia, frecce verso il basso
    fighter(a, 470, 760, s=1.0, foe=True, face=1, gun=False, pose="jump")
    weight_ball(a, 600, 820, 90, chain_to=(500, 740))
    for x in (300, 650, 760):
        arrow_head(a, x, 640 + (x % 3) * 20, math.pi / 2, sz=40, col=light(a.col, 0.4))
        dotted(a, [(x, 380 + (x % 3) * 20), (x, 600 + (x % 3) * 20)], col=light(a.col, 0.4), w=8, glow=False)
    # il colpo che lo ha preso
    bullet(a, 150, 300, 0.45, L=90, R=22, trail=200)
    hit_star(a, 480, 450, 70)
    # divieto di salto: anello barrato sopra la testa
    ring(a, 470, 250, 70, w=12, col=(1, 0.35, 0.3))
    a.draw(lambda c: (c.move_to(420, 300), c.line_to(520, 200), c.set_line_width(14), c.set_source_rgb(1, 0.45, 0.4), c.stroke()))
    arrow_head(a, 470, 240, -math.pi / 2, sz=30, col=(1, 0.45, 0.4))


@card("filotto", 2)
def filotto(a):
    a.background(cx=0.5, cy=0.5)
    ground(a, 880)
    fighter(a, 150, 880, s=0.85, face=1, aim=0.0)
    fighter(a, 870, 880, s=0.85, foe=True, face=-1, gun=False)
    tx, ty = gun_tip(150, 880, 0.85, 1, 0.0)
    # colpi in fila, ognuno più grosso: il primo è già a segno
    hit_star(a, 850, ty, 60, col=light(a.col, 0.6))
    bullet(a, 640, ty, 0.0, L=110, R=27, trail=150, glow=0.9)
    bullet(a, 420, ty, 0.0, L=160, R=40, trail=120, glow=1.2)
    muzzle_flash(a, tx, ty, 0.0, r=110)
    # segni di serie sopra il nemico: uno, due, tre, sempre più grandi
    for k in range(3):
        x = 790
        h = 64 + k * 20
        yy = 440 - k * 75

        def chev(c, x=x, h=h, yy=yy, k=k):
            c.move_to(x - h * 0.7, yy + h * 0.35)
            c.line_to(x, yy - h * 0.25)
            c.line_to(x + h * 0.7, yy + h * 0.35)
            c.set_line_width(16 + k * 5)
            c.set_source_rgb(*light(a.col, 0.4))
            c.stroke()
        a.glow(chev, r=14, strength=0.7)
        a.draw(chev)


# ============================================================== QUANDO PARI (3)


@card("ariete", 3)
def ariete(a):
    a.background(cx=0.5, cy=0.5)
    a.speed_bg(a.col, n=34, alpha=0.12)
    ground(a, 880)
    floor_glow(a, 650, 880, 380)
    fighter(a, 500, 880, s=0.95, face=1, gun=False, pose="run")
    shield(a, 600, 680, 150, w=16)
    motion_lines(a, 380, 680, 0.0, n=7, length=360, spread=300, col=light(a.col, 0.5), w=12, alpha=0.8)
    hit_star(a, 760, 640, 110)
    fighter(a, 880, 820, s=0.85, foe=True, face=-1, gun=False, pose="jump")


@card("rovente", 3)
def rovente(a):
    a.background(cx=0.45, cy=0.55, tint=(1.0, 0.5, 0.15))
    ground(a, 880)
    floor_glow(a, 420, 880, 420, col=(1, 0.5, 0.15))
    # aura di fuoco intorno a te, il nemico vicino brucia
    for k, (x, h) in enumerate([(250, 260), (330, 340), (420, 300), (500, 380), (580, 280)]):
        flame(a, x, 885, h, 120, seed=k)
    fighter(a, 420, 880, s=0.95, face=1, gun=False)
    shield(a, 420, 680, 210, col=(1, 0.6, 0.25), alpha=0.25)
    fighter(a, 830, 880, s=0.8, foe=True, face=-1, gun=False, pose="jump")
    flame(a, 820, 830, 170, 90, seed=9)
    flame(a, 860, 720, 120, 70, seed=7)
    smoke(a, 820, 450, r=60, n=6, alpha=0.5)


@card("guardia", 3)
def guardia(a):
    a.background(cx=0.5, cy=0.5)
    ground(a, 880)
    fighter(a, 260, 880, s=0.9, face=1, gun=False)
    shield(a, 260, 690, 170, w=10, alpha=0.2)
    mx, my = turret(a, 500, 880, s=1.3, face=1)
    muzzle_flash(a, mx, my, 0.0, r=80)
    for i, x in enumerate([780, 900]):
        bullet(a, x, my, 0.0, L=80, R=19, trail=100, glow=0.8)
    # le munizioni della torretta: 3 in tutto (una già sparata)
    for i in range(3):
        rx = 430 + i * 70
        def rnd(c, rx=rx, i=i):
            ink_fill(c, lambda k: rrect(k, rx - 18, 520, 36, 80, 14), (0.95, 0.75, 0.35) if i > 0 else (0.35, 0.33, 0.36), lw=7,
                     shade=(0.7, 0.5, 0.2) if i > 0 else (0.25, 0.24, 0.27), shade_off=(-6, 0))
        a.draw(rnd)


@card("scambio", 3)
def scambio(a):
    a.background(cx=0.5, cy=0.5)
    ground(a, 880)
    fighter(a, 230, 880, s=0.85, face=1, gun=False, alpha=0.4)
    fighter(a, 790, 880, s=0.85, foe=True, face=-1, gun=False, alpha=0.4)
    # frecce che si incrociano
    dotted(a, [(260, 420), (400, 160), (640, 160), (780, 420)], col=light(a.col, 0.4), w=12, dash=(1, 0))
    arrow_head(a, 780, 430, math.pi / 2 - 0.3, sz=50, col=light(a.col, 0.4))
    dotted(a, [(760, 920), (620, 1000), (420, 1000), (260, 920)], col=(1, 0.4, 0.35), w=12, dash=(1, 0))
    arrow_head(a, 255, 915, -math.pi + 0.6, sz=50, col=(1, 0.4, 0.35))
    # lampo del teletrasporto sui due posti
    for x in (230, 790):
        a.glow(lambda c, x=x: (c.save(), c.translate(x, 680), c.scale(0.5, 1), c.arc(0, 0, 220, 0, math.tau), c.restore(),
                               c.set_source_rgb(*light(a.col, 0.3)), c.fill()), r=40, strength=0.5)
    fighter(a, 790, 880, s=0.85, face=-1, gun=False)
    fighter(a, 230, 880, s=0.85, foe=True, face=1, gun=False)


@card("ammutinamento", 3)
def ammutinamento(a):
    a.background(cx=0.35, cy=0.55)
    ground(a, 880)
    fighter(a, 250, 880, s=0.9, face=1, gun=False)
    shield(a, 250, 690, 190)
    fighter(a, 860, 880, s=0.85, foe=True, face=-1, gun=False)
    tgt = (860, 690)
    ring(a, tgt[0], tgt[1], 130, w=8, col=(1, 0.4, 0.35), alpha=0.8)
    # ogni proiettile nemico (rosso, sbiadito) si gira e diventa tuo (giallo), puntando il nemico
    for (x, y, a_in) in [(470, 300, 2.3), (560, 560, 3.0), (470, 840, -2.5)]:
        bx, by = x - math.cos(a_in) * 120, y - math.sin(a_in) * 120
        bullet(a, bx, by, a_in, L=70, R=17, trail=0, col=(1, 0.35, 0.3), glow=0.3)
        an = math.atan2(tgt[1] - y, tgt[0] - x)
        mx, my = (bx + x) / 2 + math.cos(an) * 40, (by + y) / 2 + math.sin(an) * 40
        dotted(a, [(bx, by), (mx, my - 30), (mx + 20, my), (x, y)], col=light(a.col, 0.4), w=5, dash=(8, 8), glow=False)
        bullet(a, x + math.cos(an) * 60, y + math.sin(an) * 60, an, L=95, R=23, trail=110, col=light(a.col, 0.1))


@card("fermi_tutti", 3)
def fermi_tutti(a):
    a.background(cx=0.5, cy=0.5, tint=(0.4, 0.75, 1.0))
    ground(a, 880)
    # quadrante d'orologio grande dietro, lancette ferme
    cx, cy, r = 512, 420, 300

    def clock(c):
        c.arc(cx, cy, r, 0, math.tau)
        c.set_line_width(14); c.set_source_rgba(*light(a.col, 0.3), 0.7); c.stroke()
        for i in range(12):
            an = i * math.tau / 12
            c.move_to(cx + math.cos(an) * r * 0.85, cy + math.sin(an) * r * 0.85)
            c.line_to(cx + math.cos(an) * r * 0.95, cy + math.sin(an) * r * 0.95)
        c.set_line_width(10); c.stroke()
        c.move_to(cx, cy); c.line_to(cx, cy - r * 0.7)
        c.move_to(cx, cy); c.line_to(cx + r * 0.45, cy + r * 0.1)
        c.set_line_width(16); c.stroke()
    a.glow(clock, r=20, strength=0.5)
    a.draw(clock, alpha=0.8)
    fighter(a, 200, 880, s=0.85, face=1, gun=False)
    shield(a, 200, 700, 160, w=10)
    # nemico e proiettili congelati (tinta azzurra, cristalli)
    fighter(a, 780, 880, s=0.85, foe=True, face=-1, gun=True, pose="run", rim=(0.6, 0.85, 1.0))
    for (x, y) in [(560, 640), (440, 520), (650, 380)]:
        bullet(a, x, y, math.pi + 0.2, L=80, R=19, trail=60, col=(0.6, 0.85, 1.0), glow=0.6)
        ring(a, x, y, 55, w=5, col=(0.7, 0.9, 1.0), alpha=0.6)
    a.draw(lambda c: (c.rectangle(0, 0, S, S), c.set_source_rgba(0.5, 0.8, 1.0, 0.06), c.fill()))


@card("ce_lhai", 3)
def ce_lhai(a):
    a.background(cx=0.6, cy=0.45)
    ground(a, 880)
    fighter(a, 200, 880, s=0.8, face=1, gun=False)
    shield(a, 200, 710, 150, w=10, alpha=0.2)
    # il nemico con la bomba corre verso di te per passartela toccandoti
    motion_lines(a, 830, 700, 0.0, n=5, length=200, spread=260, col=light(a.col, 0.4), w=9, alpha=0.7)
    fighter(a, 680, 880, s=1.0, foe=True, face=-1, gun=False, pose="run")
    # bomba attaccata al nemico con la miccia accesa e il conto alla rovescia (3 tacche)
    bomb(a, 690, 380, 95)
    for i in range(3):
        a.draw(lambda c, i=i: (c.arc(690, 380, 140, -math.pi / 2 + i * 2.1, -math.pi / 2 + i * 2.1 + 1.7), c.set_line_width(14),
                               c.set_source_rgb(*((1, 0.4, 0.3) if i == 0 else light(a.col, 0.3))), c.stroke()))
    dotted(a, [(300, 600), (450, 380), (560, 360)], col=light(a.col, 0.4), w=8)
    arrow_head(a, 570, 362, 0.0, sz=34, col=light(a.col, 0.4))


@card("interessi", 3)
def interessi(a):
    a.background(cx=0.35, cy=0.55)
    ground(a, 880)
    floor_glow(a, 450, 880, 380)
    fighter(a, 260, 880, s=0.9, face=1, gun=False)
    shield(a, 260, 690, 190)
    # nemico su una sporgenza in alto a destra
    def ledge(c):
        ink_fill(c, lambda k: rrect(k, 720, 470, 320, 44, 8), (0.2, 0.19, 0.24), lw=8,
                 shade=(0.12, 0.11, 0.15), shade_off=(0, 10), hl=light(a.col, 0.1), hl_off=(0, -6))
    a.draw(ledge)
    fighter(a, 880, 470, s=0.72, foe=True, face=-1, aim=0.5)
    ex, ey = gun_tip(880, 470, 0.72, -1, 0.5)
    hx, hy = 440, 650
    an_in = math.atan2(hy - ey, hx - ex)
    dotted(a, [(ex, ey), (hx, hy)], col=(1, 0.35, 0.3), w=6, glow=False, alpha=0.8)
    L_in = math.hypot(hx - ex, hy - ey)
    bullet(a, hx - math.cos(an_in) * 150, hy - math.sin(an_in) * 150 + 40, an_in, L=80, R=19, col=(1, 0.35, 0.3), trail=100, glow=0.7)
    hit_star(a, hx, hy, 70)
    # tornano indietro in tre, più grossi, a ventaglio sotto il percorso d'arrivo
    base = math.atan2(ey - hy, ex - hx)
    for k in (-1, 0, 1):
        an = base + k * 0.2
        d = 380
        bullet(a, hx + math.cos(an) * d, hy + math.sin(an) * d, an, L=90, R=22, trail=d - 230)


# ============================================================== COLPO SUBITO (4)


@card("riccio", 4)
def riccio(a):
    a.background(cx=0.5, cy=0.55, rays=True)
    ground(a, 900)
    floor_glow(a, 512, 900, 420)
    cx, cy = 512, 680
    for k in range(8):
        an = k * math.tau / 8 + 0.2
        d = 330
        bullet(a, cx + math.cos(an) * d, cy + math.sin(an) * d, an, L=90, R=22, trail=d - 120)
    fighter(a, 512, 900, s=0.9, face=1, gun=False)
    # il colpo subito
    hit_star(a, 470, 620, 80, col=(1, 0.5, 0.45))
    bullet(a, 120, 560, 0.15, L=70, R=17, col=(1, 0.35, 0.3), trail=120, glow=0.6)


@card("occhio", 4)
def occhio(a):
    a.background(cx=0.5, cy=0.35)
    ground(a, 900)
    # grande occhio rabbioso sopra, il colpo successivo che si carica doppio
    ex, ey = 512, 260

    def eye(c):
        c.move_to(ex - 260, ey)
        c.curve_to(ex - 120, ey - 170, ex + 120, ey - 170, ex + 260, ey)
        c.curve_to(ex + 120, ey + 130, ex - 120, ey + 130, ex - 260, ey)
        c.close_path()
    a.glow(lambda c: (eye(c), c.set_source_rgb(*a.col), c.fill()), r=50, strength=0.8)
    a.draw(lambda c: (ink_fill(c, eye, (0.95, 0.92, 0.9), lw=12),
                      c.arc(ex, ey - 10, 95, 0, math.tau), c.set_source_rgb(*a.col), c.fill(),
                      c.arc(ex, ey - 10, 45, 0, math.tau), c.set_source_rgb(*INK), c.fill(),
                      c.arc(ex + 25, ey - 40, 18, 0, math.tau), c.set_source_rgb(1, 1, 1), c.fill()))
    # vene rosse
    a.draw(lambda c: [(c.move_to(ex - 250 + i * 10, ey + (i % 2) * 20 - 10), c.line_to(ex - 160 + i * 6, ey - 20 + i * 8)) for i in range(3)]
           + [c.set_line_width(4), c.set_source_rgb(0.85, 0.2, 0.25), c.stroke()])
    fighter(a, 250, 900, s=0.85, face=1, aim=-0.05)
    hit_star(a, 220, 720, 60, col=(1, 0.5, 0.45))
    tx, ty = gun_tip(250, 900, 0.85, 1, -0.05)
    bullet(a, tx + 330, ty - 16, -0.05, L=220, R=52, trail=250, glow=1.4, col=(1.0, 0.4, 0.55))


@card("riflesso", 4)
def riflesso(a):
    a.background(cx=0.45, cy=0.5)
    ground(a, 880)
    # la parata scatta da sola: lampo di riflesso, il proiettile rimbalza
    fighter(a, 360, 880, s=0.95, face=1, gun=True, aim=0.3)
    shield(a, 360, 680, 200, w=16)
    # saetta del riflesso sopra la testa
    def bolt(c):
        poly(c, [(330, 260), (400, 260), (370, 330), (420, 330), (320, 460), (350, 370), (300, 370)])
    a.glow(lambda c: (bolt(c), c.set_source_rgb(*a.col), c.fill()), r=24)
    a.draw(lambda c: ink_fill(c, bolt, light(a.col, 0.6), lw=7))
    hit_star(a, 560, 610, 70)
    dotted(a, [(980, 640), (580, 610)], col=(1, 0.35, 0.3), w=6, glow=False)
    bullet(a, 830, 420, -0.6, L=90, R=22, trail=260, col=light(a.col, 0.3))


@card("ultima_spiaggia", 4)
def ultima_spiaggia(a):
    a.background(cx=0.5, cy=0.5, tint=(0.9, 0.25, 0.35))
    ground(a, 880)
    floor_glow(a, 500, 880, 500)
    # in ginocchio, vita quasi a zero, raffica infinita
    fighter(a, 260, 900, s=0.95, face=1, aim=-0.05, pose="crouch")
    hit_star(a, 200, 720, 45, col=(1, 0.4, 0.4))
    # barra della vita quasi vuota sopra
    a.draw(lambda c: (rrect(c, 120, 300, 300, 46, 20), c.set_source_rgb(0.1, 0.08, 0.1), c.fill_preserve(),
                      c.set_source_rgb(*INK), c.set_line_width(8), c.stroke(),
                      rrect(c, 128, 308, 70, 30, 14), c.set_source_rgb(1, 0.25, 0.3), c.fill()))
    tx, ty = gun_tip(260, 900, 0.95, 1, -0.05)
    muzzle_flash(a, tx, ty, -0.05, r=100)
    for i in range(7):
        bullet(a, tx + 120 + i * 110, ty - 6 - i * 5 + (i % 2) * 14, -0.05, L=70, R=17, trail=70, glow=0.6)
    # simbolo dell'infinito
    def inf(c):
        c.save(); c.translate(700, 330); c.scale(1.6, 1)
        c.move_to(0, 0)
        c.curve_to(40, -60, 100, -60, 100, 0); c.curve_to(100, 60, 40, 60, 0, 0)
        c.curve_to(-40, -60, -100, -60, -100, 0); c.curve_to(-100, 60, -40, 60, 0, 0)
        c.restore()
        c.set_line_width(24); c.set_source_rgb(*light(a.col, 0.4)); c.stroke()
    a.glow(inf, r=24)
    a.draw(inf)


# ============================================================== ALTRI MOMENTI (5)


@card("pestone", 5)
def pestone(a):
    a.background(cx=0.5, cy=0.6)
    ground(a, 860)
    floor_glow(a, 512, 860, 500)
    fighter(a, 512, 860, s=1.0, face=1, gun=False, pose="crouch")
    motion_lines(a, 512, 440, math.pi / 2, n=5, length=300, spread=240, col=light(a.col, 0.5), w=10, alpha=0.7)
    hit_star(a, 512, 860, 120, col=light(a.col, 0.6))
    # onde a terra ai due lati
    for d in (-1, 1):
        for k in range(3):
            x = 512 + d * (200 + k * 110)
            h = 130 - k * 30

            def wave(c, x=x, h=h):
                c.move_to(x - 60, 862); c.curve_to(x - 20, 862 - h, x + 20, 862 - h, x + 60, 862)
                c.close_path()
                c.set_source_rgb(*light(a.col, 0.3)); c.fill()
            a.glow(wave, r=20, strength=0.7)
            a.draw(wave, alpha=1 - k * 0.25)
    smoke(a, 400, 830, r=70, n=6, alpha=0.4, col=light(a.col, 0.1))
    smoke(a, 630, 830, r=70, n=6, alpha=0.4, col=light(a.col, 0.1), seed=4)
    fighter(a, 860, 800, s=0.6, foe=True, face=-1, gun=False, pose="jump")
    hit_star(a, 840, 800, 50)


@card("attenti_sotto", 5)
def attenti_sotto(a):
    a.background(cx=0.5, cy=0.3)
    ground(a, 900)
    # salto in aria con anello e bomba sganciata sotto, nemico a terra
    a.draw(lambda c: (c.save(), c.translate(480, 450), c.scale(1, 0.3), c.arc(0, 0, 130, 0, math.tau), c.restore(),
                      c.set_line_width(12), c.set_source_rgb(*light(a.col, 0.5)), c.stroke()))
    fighter(a, 480, 420, s=0.85, face=1, gun=False, pose="jump")
    bomb(a, 470, 650, 70)
    motion_lines(a, 470, 590, math.pi / 2, n=3, length=120, spread=90, col=light(a.col, 0.5), w=8, alpha=0.6)
    fighter(a, 640, 900, s=0.7, foe=True, face=-1, gun=False)
    for d in (-1, 1):
        dotted(a, [(470 + d * 30, 730), (470 + d * 120, 860)], col=(1, 0.5, 0.3), w=6, glow=False, alpha=0.6)


@card("usa_getta", 5)
def usa_getta(a):
    a.background(cx=0.6, cy=0.4)
    ground(a, 880)
    floor_glow(a, 790, 880, 380, col=(1, 0.5, 0.15))
    fighter(a, 200, 880, s=0.85, face=1, gun=False)
    # pistola che vola girando e poi esplode
    dotted(a, [(250, 600), (420, 220), (640, 250), (760, 560)], col=light(a.col, 0.4), w=7)
    a.draw(lambda c: (c.save(), c.translate(430, 300), c.rotate(-0.8), big_gun(c, -80, 0, sc=0.5), c.restore()))
    a.draw(lambda c: (c.arc(430, 300, 130, -2.6, -1.2), c.set_line_width(8), c.set_source_rgba(*light(a.col, 0.5), 0.8), c.stroke()))
    a.draw(lambda c: (c.arc(430, 300, 130, 0.5, 1.9), c.set_line_width(8), c.set_source_rgba(*light(a.col, 0.5), 0.8), c.stroke()))
    explosion(a, 790, 690, r=200, col=(1, 0.5, 0.15))
    # caricatore vuoto per terra
    a.draw(lambda c: magazine(c, 300, 860, 60, 110, ang=1.45, rounds=0))


@card("calcio_mulo", 5)
def calcio_mulo(a):
    a.background(cx=0.4, cy=0.5)
    ground(a, 880)
    floor_glow(a, 600, 880, 400)
    # spari a destra e il contraccolpo ti lancia indietro a sinistra
    fighter(a, 440, 780, s=0.9, face=1, aim=0.0, pose="jump")
    tx, ty = gun_tip(440, 780, 0.9, 1, 0.0)
    muzzle_flash(a, tx, ty, 0.0, r=150)
    bullet(a, 880, ty, 0.0, L=160, R=40, trail=300, glow=1.2)
    motion_lines(a, 300, 580, math.pi, n=6, length=280, spread=300, col=light(a.col, 0.5), w=12, alpha=0.8)
    arrow_head(a, 110, 440, math.pi, sz=60, col=light(a.col, 0.4))
    dotted(a, [(300, 440), (150, 440)], col=light(a.col, 0.4), w=12, dash=(1, 0))
    smoke(a, 560, 830, r=60, n=5, alpha=0.35, col=light(a.col, 0.1))


@card("girotondo", 5)
def girotondo(a):
    a.background(cx=0.5, cy=0.55)
    ground(a, 900)
    floor_glow(a, 512, 900, 380)
    cx, cy = 512, 680
    ring(a, cx, cy, 270, w=6, alpha=0.5)
    for k in range(5):
        an = k * math.tau / 5 - 0.3
        bullet(a, cx + math.cos(an) * 270, cy + math.sin(an) * 270 * 0.9, an + math.pi / 2, L=90, R=22, trail=0)
        a.draw(lambda c, an=an: (c.arc(cx, cy, 270, an - 0.45, an - 0.1), c.set_line_width(14),
                                 c.set_source_rgba(*light(a.col, 0.5), 0.8), c.stroke()))
    fighter(a, 512, 900, s=0.9, face=1, gun=False)
    fighter(a, 900, 900, s=0.65, foe=True, face=-1, gun=False, pose="jump")
    hit_star(a, 800, 650, 55)


@card("ultimo_regalo", 5)
def ultimo_regalo(a):
    a.background(cx=0.42, cy=0.6)
    ground(a, 880)
    floor_glow(a, 400, 880, 600, col=(1, 0.5, 0.15))
    explosion(a, 400, 650, r=330, col=(1, 0.5, 0.15), seed=11)
    # sagoma che si dissolve nell'esplosione
    fighter(a, 400, 860, s=0.85, face=1, gun=False, alpha=0.35)
    fighter(a, 860, 830, s=0.8, foe=True, face=-1, gun=False, pose="jump")
    hit_star(a, 820, 640, 60)
    motion_lines(a, 930, 640, 0.0, n=4, length=160, spread=200, col=(1, 0.8, 0.5), w=8, alpha=0.7)


@card("tascabile", 5)
def tascabile(a):
    a.background(cx=0.5, cy=0.5)
    ground(a, 880)
    # la sagoma a grandezza normale tratteggiata e il combattente piccolo e veloce davanti
    fighter(a, 420, 880, s=1.25, face=1, gun=False, alpha=0.22)
    legs, body, head = fighter_path(420, 880, 1.25, 1, "stand")
    a.draw(lambda c: (c.set_dash([18, 14]), body(c), head(c), c.set_line_width(9), c.set_source_rgba(*light(a.col, 0.4), 0.9), c.stroke()))
    fighter(a, 700, 880, s=0.62, face=1, gun=True, pose="run", aim=-0.1)
    motion_lines(a, 600, 760, 0.0, n=4, length=200, spread=130, col=light(a.col, 0.5), w=8, alpha=0.7)
    # quote: altezza intera e metà
    for (x, y0, y1) in [(230, 400, 880), (900, 640, 880)]:
        a.draw(lambda c, x=x, y0=y0, y1=y1: (c.move_to(x, y0), c.line_to(x, y1), c.move_to(x - 25, y0), c.line_to(x + 25, y0),
                                             c.move_to(x - 25, y1 - 4), c.line_to(x + 25, y1 - 4),
                                             c.set_line_width(8), c.set_source_rgb(*light(a.col, 0.5)), c.stroke()))


# ============================================================== oggetti


def floor_glow(a, x, y, w, col=None, strength=0.8):
    col = col or a.col
    a.draw(lambda c: (c.save(), c.translate(x, y + 12), c.scale(1, 0.12), c.arc(0, 0, w, 0, math.tau), c.restore(),
                      c.set_source_rgb(*col), c.fill()), "add", blur=30, alpha=strength)


def shield(a, x, y, r, col=None, alpha=0.35, w=14):
    """La parata: bolla trasparente con bordo luminoso."""
    col = col or light(a.col, 0.2)
    a.draw(lambda c: (c.arc(x, y, r, 0, math.tau), c.set_source_rgba(*col, alpha * 0.25), c.fill()))
    ring(a, x, y, r, col=col, w=w)
    # riflesso
    a.draw(lambda c: (c.arc(x, y, r * 0.8, math.pi * 1.15, math.pi * 1.45), c.set_line_width(w * 0.8),
                      c.set_source_rgba(1, 1, 1, 0.7), c.stroke()))


def heart_path(x, y, r):
    def f(c):
        c.move_to(x, y + r * 0.95)
        c.curve_to(x - r * 1.5, y - r * 0.1, x - r * 0.9, y - r * 1.25, x, y - r * 0.45)
        c.curve_to(x + r * 0.9, y - r * 1.25, x + r * 1.5, y - r * 0.1, x, y + r * 0.95)
        c.close_path()
    return f


def bomb(a, x, y, r, fuse=True, spark=True, col=(0.16, 0.15, 0.19)):
    def f(c):
        ink_fill(c, lambda k: k.arc(x, y, r, 0, math.tau), col, lw=9, shade=dark(col, 0.4), shade_off=(-r * 0.2, r * 0.2),
                 hl=light(col, 0.3), hl_off=(r * 0.15, -r * 0.15))
        rrect(c, x + r * 0.35, y - r * 1.05, r * 0.5, r * 0.35, 6)
        c.set_source_rgb(0.35, 0.33, 0.38); c.fill_preserve(); c.set_source_rgb(*INK); c.set_line_width(6); c.stroke()
        c.arc(x - r * 0.35, y - r * 0.35, r * 0.18, 0, math.tau)
        c.set_source_rgba(1, 1, 1, 0.55); c.fill()
        if fuse:
            c.move_to(x + r * 0.6, y - r * 1.05)
            c.curve_to(x + r * 0.7, y - r * 1.5, x + r * 1.1, y - r * 1.4, x + r * 1.15, y - r * 1.7)
            c.set_line_width(8); c.set_source_rgb(0.75, 0.62, 0.4); c.stroke()
    a.draw(f)
    if spark:
        sx, sy = x + r * 1.15, y - r * 1.7
        a.glow(lambda c: (c.arc(sx, sy, 22, 0, math.tau), c.set_source_rgb(1, 0.7, 0.2), c.fill()), r=24)
        spark_burst(a, sx, sy, n=9, r0=6, r1=50, col=(1, 0.75, 0.3), w=5, seed=int(x))


def magazine(c, x, y, w, h, ang=0.0, col=(0.3, 0.29, 0.34), rounds=3, round_col=(0.95, 0.75, 0.35)):
    c.save()
    c.translate(x, y)
    c.rotate(ang)
    ink_fill(c, lambda k: rrect(k, -w / 2, -h / 2, w, h, 10), col, lw=8, shade=dark(col, 0.35), shade_off=(-8, 0), hl=light(col, 0.3), hl_off=(6, 0))
    for i in range(rounds):
        rrect(c, -w * 0.32, -h / 2 - 22 + i * 0, w * 0.64, 30, 12) if i == 0 else None
    c.set_source_rgb(*round_col)
    c.fill_preserve()
    c.set_source_rgb(*INK)
    c.set_line_width(6)
    c.stroke()
    c.restore()


def big_gun(c, x, y, sc=1.0, face=1, col=(0.24, 0.23, 0.28), barrels=1, mag=True, glow_col=None):
    """Pistola grande vista di lato (per le carte sull'arma). (x, y) = impugnatura in alto."""
    c.save()
    c.translate(x, y)
    c.scale(sc * face, sc)
    # cane e mirini
    ink_fill(c, lambda k: rrect(k, -78, -48, 30, 40, 8), dark(col, 0.2), lw=8)
    ink_fill(c, lambda k: rrect(k, 260, -78, 22, 24, 4), dark(col, 0.2), lw=7)
    ink_fill(c, lambda k: rrect(k, -40, -80, 34, 26, 4), dark(col, 0.2), lw=7)
    # impugnatura inclinata
    def grip(k):
        k.move_to(-40, 10); k.line_to(56, 10); k.line_to(72, 190); k.line_to(-30, 196); k.close_path()
    ink_fill(c, grip, dark(col, 0.15), lw=9, shade=dark(col, 0.5), shade_off=(12, 0), hl=light(col, 0.2), hl_off=(-8, 0))
    c.save(); grip(c); c.clip()
    for i in range(10):
        c.move_to(-60, 40 + i * 18); c.line_to(90, 10 + i * 18)
    c.set_source_rgba(0, 0, 0, 0.3); c.set_line_width(4); c.stroke()
    c.restore()
    # guardia del grilletto e grilletto
    c.new_path()
    c.move_to(56, 20); c.curve_to(60, 90, 150, 90, 160, 26)
    c.set_source_rgb(*INK); c.set_line_width(13); c.stroke()
    c.move_to(90, 20); c.curve_to(96, 50, 104, 58, 112, 60)
    c.set_line_width(10); c.stroke()
    # telaio sotto il carrello
    ink_fill(c, lambda k: rrect(k, -50, -10, 330, 40, 10), dark(col, 0.1), lw=9)
    # canne
    ink_fill(c, lambda k: rrect(k, 200, -46, 120, 46, 10), light(col, 0.05), lw=9, shade=dark(col, 0.4), shade_off=(0, 12), hl=light(col, 0.3), hl_off=(0, -8))
    if barrels > 1:
        ink_fill(c, lambda k: rrect(k, 200, 6, 120, 44, 10), light(col, 0.05), lw=9, shade=dark(col, 0.4), shade_off=(0, 12), hl=light(col, 0.3), hl_off=(0, -8))
    # carrello
    ink_fill(c, lambda k: rrect(k, -64, -62, 300, 66, 14), col, lw=10, shade=dark(col, 0.45), shade_off=(0, 14), hl=light(col, 0.3), hl_off=(0, -10))
    for i in range(6):
        c.move_to(-44 + i * 16, -50); c.line_to(-44 + i * 16, -10)
    c.set_line_width(6); c.set_source_rgba(*dark(col, 0.6), 1); c.stroke()
    rrect(c, 70, -46, 120, 18, 6); c.set_source_rgba(*dark(col, 0.55), 1); c.fill()
    # bocca della canna
    for yy in ((-23,) if barrels == 1 else (-23, 28)):
        c.save(); c.translate(320, yy); c.scale(0.45, 1); c.arc(0, 0, 16, 0, math.tau); c.restore()
        c.set_source_rgb(*INK); c.fill()
    c.restore()


def gun_muzzle(x, y, sc, barrel=0):
    """Punto della bocca della canna di big_gun."""
    return (x + 322 * sc, y + (-23 if barrel == 0 else 28) * sc)


def weight_ball(a, x, y, r, chain_to=None):
    if chain_to:
        def ch(c):
            n = 7
            for i in range(n):
                t = (i + 0.5) / n
                px = x + (chain_to[0] - x) * t
                py = y - r + (chain_to[1] - (y - r)) * t
                c.save(); c.translate(px, py); c.rotate(math.atan2(chain_to[1] - y, chain_to[0] - x) + (i % 2) * math.pi / 2)
                c.scale(1, 0.6); c.arc(0, 0, 18, 0, math.tau); c.restore()
                c.set_line_width(8); c.set_source_rgb(0.55, 0.55, 0.6); c.stroke()
        a.draw(ch)

    def f(c):
        ink_fill(c, lambda k: k.arc(x, y, r, 0, math.tau), (0.2, 0.2, 0.24), lw=10, shade=(0.1, 0.1, 0.12),
                 shade_off=(-r * 0.25, r * 0.2), hl=(0.42, 0.42, 0.48), hl_off=(r * 0.15, -r * 0.15))
    a.draw(f)


def turret(a, x, y, s=1.0, face=1, col=None):
    """Torretta: treppiede, corpo corazzato, canna lunga, occhio-sensore."""
    col = col or light(a.col, 0.1)

    def f(c):
        for dx in (-70, 0, 70):
            c.move_to(x, y - 70 * s); c.line_to(x + dx * s, y)
        c.set_line_width(16 * s); c.set_source_rgb(*INK); c.stroke()
        for dx in (-70, 0, 70):
            c.move_to(x, y - 70 * s); c.line_to(x + dx * s, y)
        c.set_line_width(8 * s); c.set_source_rgb(0.42, 0.42, 0.48); c.stroke()
        # canna
        bx0 = x + face * 40 * s
        ink_fill(c, lambda k: rrect(k, min(bx0, bx0 + face * 150 * s), y - 136 * s, 150 * s, 30 * s, 8 * s), (0.28, 0.28, 0.33), lw=8 * s,
                 shade=(0.16, 0.16, 0.2), shade_off=(0, 8 * s), hl=(0.48, 0.48, 0.55), hl_off=(0, -6 * s))
        # corpo
        def body(k):
            k.move_to(x - 80 * s, y - 70 * s); k.line_to(x + 80 * s, y - 70 * s)
            k.line_to(x + 64 * s, y - 170 * s); k.line_to(x - 64 * s, y - 170 * s); k.close_path()
        ink_fill(c, body, (0.22, 0.22, 0.27), lw=9 * s, shade=(0.12, 0.12, 0.15), shade_off=(0, 14 * s), hl=(0.4, 0.4, 0.47), hl_off=(0, -10 * s))
        # piastra colorata
        rrect(c, x - 50 * s, y - 112 * s, 100 * s, 18 * s, 6 * s)
        c.set_source_rgb(*col); c.fill()
    a.draw(f)
    ex, ey = x - face * 20 * s, y - 145 * s
    a.glow(lambda c: (c.arc(ex, ey, 16 * s, 0, math.tau), c.set_source_rgb(*col), c.fill()), r=16)
    a.draw(lambda c: (c.arc(ex, ey, 13 * s, 0, math.tau), c.set_source_rgb(*light(col, 0.5)), c.fill()))
    return (x + face * 192 * s, y - 121 * s)


def flame(a, x, y, h, w, col1=(1.0, 0.45, 0.1), col2=(1.0, 0.85, 0.3), seed=0):
    rng = random.Random(seed)

    def f(c):
        for k, (cc, sc) in enumerate([(col1, 1.0), (col2, 0.6), ((1, 1, 0.85), 0.3)]):
            hw = w * sc
            hh = h * sc
            c.move_to(x - hw / 2, y)
            c.curve_to(x - hw * 0.6, y - hh * 0.5, x - hw * 0.1 + rng.uniform(-5, 5), y - hh * 0.6, x + rng.uniform(-hw * 0.2, hw * 0.2), y - hh)
            c.curve_to(x + hw * 0.2, y - hh * 0.55, x + hw * 0.65, y - hh * 0.45, x + hw / 2, y)
            c.close_path()
            c.set_source_rgb(*cc)
            c.fill()
    a.glow(f, r=26, strength=0.8)
    a.draw(f)


def dotted(a, pts, col=(1, 1, 1), w=8, dash=(18, 16), alpha=0.9, glow=True):
    def f(c):
        c.set_dash(dash)
        c.move_to(*pts[0])
        if len(pts) == 4:
            c.curve_to(*pts[1], *pts[2], *pts[3])
        else:
            for p in pts[1:]:
                c.line_to(*p)
        c.set_line_width(w)
        c.set_source_rgba(*col, alpha)
        c.stroke()
    if glow:
        a.glow(f, r=10, strength=0.6)
    a.draw(f)


def arrow_head(a, x, y, ang, sz=40, col=(1, 1, 1)):
    def f(c):
        c.move_to(x + math.cos(ang) * sz, y + math.sin(ang) * sz)
        c.line_to(x + math.cos(ang + 2.5) * sz, y + math.sin(ang + 2.5) * sz)
        c.line_to(x + math.cos(ang - 2.5) * sz, y + math.sin(ang - 2.5) * sz)
        c.close_path()
        c.set_source_rgb(*col)
        c.fill()
    a.glow(f, r=10, strength=0.6)
    a.draw(f)


def hit_star(a, x, y, r, col=(1, 0.95, 0.7), seed=0, n=8):
    def f(c):
        poly(c, burst_poly(x, y, r * 0.42, r, n, rot=0.3, jitter=0.15, seed=seed))
        c.set_source_rgb(*col)
        c.fill()
    a.glow(f, r=20)
    a.draw(f)


def wall(a, x, y, w, h, col=(0.22, 0.21, 0.26)):
    def f(c):
        ink_fill(c, lambda k: k.rectangle(x, y, w, h), col, lw=10, shade=dark(col, 0.35), shade_off=(12, 0), hl=light(col, 0.2), hl_off=(-10, 0))
        # mattoni
        c.save(); c.rectangle(x, y, w, h); c.clip()
        for i in range(int(h // 70) + 1):
            yy = y + i * 70
            c.move_to(x, yy); c.line_to(x + w, yy)
            off = 0 if i % 2 == 0 else w / 2
            c.move_to(x + off, yy); c.line_to(x + off, yy + 70)
        c.set_source_rgba(*INK, 0.5); c.set_line_width(5); c.stroke()
        c.restore()
    a.draw(f)


# inquadratura: (zoom, centro x, centro y) in frazioni dell'immagine
FRAME = {
    "armadio": (1.15, 0.5, 0.6), "idrante": (1.15, 0.5, 0.6), "ventaglio": (1.15, 0.42, 0.62),
    "argento_vivo": (1.1, 0.5, 0.55), "sesto_senso": (1.15, 0.52, 0.6), "muro_gomma": (1.15, 0.5, 0.62),
    "toccata": (1.2, 0.5, 0.62), "boomerang": (1.1, 0.5, 0.55), "dritto": (1.06, 0.5, 0.6),
    "agguato": (1.1, 0.5, 0.55), "campo_minato": (1.1, 0.5, 0.6), "deja_vu": (1.08, 0.5, 0.55),
    "calamita": (1.12, 0.5, 0.6), "arpione": (1.15, 0.5, 0.65), "manolesta": (1.1, 0.5, 0.55),
    "zavorra": (1.1, 0.5, 0.55), "filotto": (1.05, 0.5, 0.58), "ariete": (1.2, 0.6, 0.64), "rovente": (1.15, 0.55, 0.62),
    "guardia": (1.1, 0.48, 0.6), "scambio": (1.1, 0.5, 0.6), "ammutinamento": (1.1, 0.5, 0.6),
    "fermi_tutti": (1.1, 0.5, 0.55), "ce_lhai": (1.12, 0.48, 0.55), "interessi": (1.04, 0.52, 0.56),
    "riccio": (1.1, 0.5, 0.62), "riflesso": (1.15, 0.5, 0.6), "ultima_spiaggia": (1.1, 0.5, 0.55),
    "pestone": (1.15, 0.5, 0.65), "attenti_sotto": (1.1, 0.5, 0.55), "usa_getta": (1.06, 0.48, 0.55),
    "calcio_mulo": (1.06, 0.5, 0.55), "girotondo": (1.15, 0.55, 0.64), "ultimo_regalo": (1.1, 0.55, 0.6),
    "tascabile": (1.12, 0.5, 0.6), "faro": (1.04, 0.52, 0.55), "consegna": (1.05, 0.5, 0.5),
    "palla_cannone": (1.05, 0.5, 0.55),
}


def _one(id):
    fam, fn = CARDS[id]
    a = Art(fam, seed=sum(ord(ch) * (i + 1) for i, ch in enumerate(id)) % 9999)
    fn(a)
    if id in FRAME:
        a.zoom, fx, fy = FRAME[id]
        a.focus = (fx, fy)
    a.save(os.path.join(OUT, id + ".png"))
    return id


def build(ids=None):
    import multiprocessing
    os.makedirs(OUT, exist_ok=True)
    todo = [i for i in CARDS if not ids or i in ids]
    with multiprocessing.Pool(4) as pool:
        for id in pool.imap_unordered(_one, todo):
            print("ok", id)


if __name__ == "__main__":
    build(sys.argv[1:] or None)
