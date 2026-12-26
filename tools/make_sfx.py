# Genera gli effetti sonori originali di Pandemonio (sintesi, nessun campione esterno).
import numpy as np, wave, sys, os
SR = 44100
rng = np.random.default_rng(7)
OUT = sys.argv[1] if len(sys.argv) > 1 else 'assets/sfx'
os.makedirs(OUT, exist_ok=True)

def t(d): return np.arange(int(SR * d)) / SR
def env(d, a=0.002, decay=8.0):
    x = t(d); e = np.exp(-x * decay)
    na = max(1, int(SR * a)); e[:na] *= np.linspace(0, 1, na)
    return e
def noise(d): return rng.uniform(-1, 1, int(SR * d))
def lp(x, a):  # filtro passa basso a un polo, a in (0,1): piu' basso = piu' scuro
    y = np.zeros_like(x); s = 0.0
    for i, v in enumerate(x): s += a * (v - s); y[i] = s
    return y
def hp(x, a): return x - lp(x, a)
def sweep(f0, f1, d, shape=2.0):
    x = t(d); f = f1 + (f0 - f1) * (1 - x / d) ** shape
    return np.sin(2 * np.pi * np.cumsum(f) / SR)
def mix(*parts):
    n = max(len(p) for p in parts); y = np.zeros(n)
    for p in parts: y[:len(p)] += p
    return y
def sat(x, k=2.0): return np.tanh(x * k) / np.tanh(k)
def save(name, x, gain=0.9):
    x = x / (np.max(np.abs(x)) + 1e-9) * gain
    fade = min(len(x), int(SR * 0.004)); x[-fade:] *= np.linspace(1, 0, fade)
    d = (x * 32767).astype(np.int16)
    with wave.open(os.path.join(OUT, name + '.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(d.tobytes())

# Sparo: colpo basso + schiocco di rumore + coda elettrica
d = .32
save('shot', sat(mix(sweep(180, 45, d, 3) * env(d, .001, 22) * 1.0,
                     hp(noise(.06), .5) * env(.06, .0005, 70) * .8,
                     sweep(2400, 600, .12, 2) * env(.12, .001, 35) * .25,
                     lp(noise(d), .08) * env(d, .001, 14) * .5), 1.6))
save('empty', mix(hp(noise(.03), .6) * env(.03, .0005, 160), sweep(1800, 1500, .03) * env(.03, .0005, 120) * .4), .5)
save('reload_out', mix(hp(noise(.05), .4) * env(.05, .0005, 90), sweep(900, 500, .06) * env(.06, .001, 60) * .5), .6)
save('reload_in', mix(hp(noise(.07), .3) * env(.07, .0005, 70), sweep(500, 1300, .08) * env(.08, .001, 40) * .5,
                      np.concatenate([np.zeros(int(SR * .05)), hp(noise(.04), .5) * env(.04, .0005, 120)])), .7)
save('jump', sweep(260, 620, .14, 1) * env(.14, .002, 18) * .7 + lp(noise(.14), .2) * env(.14, .002, 25) * .3, .55)
save('jump2', mix(sweep(380, 900, .16, 1) * env(.16, .002, 16) * .6, hp(noise(.16), .3) * env(.16, .01, 18) * .35), .55)
save('land', mix(lp(noise(.1), .05) * env(.1, .001, 40), sweep(120, 60, .1) * env(.1, .001, 35) * .6), .5)
save('walljump', mix(hp(noise(.05), .5) * env(.05, .0005, 80), sweep(300, 700, .12, 1) * env(.12, .002, 20) * .6), .6)
x = t(.28); wh = lp(noise(.28), .25) * np.sin(np.pi * x / .28) ** 2
save('dash', mix(wh, sweep(800, 200, .28, 1) * env(.28, .01, 10) * .25), .7)
# Colpo a segno: tonfo + scricchiolio + punta acuta
save('hit', sat(mix(sweep(140, 40, .25, 2) * env(.25, .001, 18), hp(noise(.12), .35) * env(.12, .0005, 40) * .9,
                    sweep(3000, 900, .05) * env(.05, .0005, 80) * .3), 2.2), .95)
save('wall_hit', mix(hp(noise(.08), .3) * env(.08, .0005, 55), sweep(500, 200, .08) * env(.08, .0005, 50) * .4), .5)
# Parata: ronzio di scudo
x = t(.3); save('parry', mix(np.sin(2*np.pi*520*x) * env(.3, .005, 10) * .4, np.sin(2*np.pi*780*x) * env(.3, .005, 12) * .3,
                             hp(noise(.3), .2) * env(.3, .005, 20) * .2), .55)
save('reflect', mix(sweep(1600, 900, .18) * env(.18, .0005, 25) * .6, hp(noise(.06), .5) * env(.06, .0005, 70)), .7)
# Parata perfetta: campana cristallina (parziali inarmoniche) + scintillio
x = t(1.4)
bell = sum(a * np.sin(2*np.pi*f*x) * np.exp(-x * dk) for f, a, dk in
           [(1318, .5, 2.5), (1976, .35, 3.5), (2637, .3, 4.5), (3520, .2, 6), (4699, .12, 8), (659, .25, 2)])
sh = hp(noise(1.4), .6) * np.exp(-t(1.4) * 6) * .08
save('perfect', mix(bell, sh, sweep(2000, 400, .2) * env(.2, .001, 20) * .3), .85)
# Morte: boom + vetri
x = t(1.2)
glass = sum(np.sin(2*np.pi*rng.uniform(2000, 6000)*x + rng.uniform(0, 6)) * np.exp(-x * rng.uniform(5, 14)) * rng.uniform(.05, .15) for _ in range(14))
save('death', sat(mix(sweep(120, 30, 1.2, 3) * env(1.2, .001, 4), lp(noise(1.2), .05) * env(1.2, .001, 5) * 1.2,
                      hp(noise(.2), .3) * env(.2, .0005, 25) * .7, glass), 2.0), .95)
save('shell', mix(sweep(5200, 4800, .09) * env(.09, .0005, 45) * .5, sweep(7100, 6900, .07) * env(.07, .0005, 60) * .3), .3)
save('ui_move', sweep(900, 1100, .05) * env(.05, .001, 60), .35)
save('ui_ok', mix(sweep(600, 1200, .12, 1) * env(.12, .002, 22), sweep(1200, 1800, .1, 1) * env(.1, .03, 25) * .6), .5)
save('ui_back', sweep(900, 400, .12, 1) * env(.12, .002, 22), .45)
save('join', mix(sweep(400, 800, .1, 1) * env(.1, .002, 20), np.concatenate([np.zeros(int(SR*.08)), sweep(800, 1600, .14, 1) * env(.14, .002, 18)])), .6)
save('spawn', mix(sweep(200, 1400, .35, .7) * env(.35, .01, 7) * .5, hp(noise(.35), .4) * np.sin(np.pi * t(.35) / .35) * .2), .6)
save('target', mix(sweep(1200, 1300, .15) * env(.15, .001, 25), sweep(1800, 1900, .15) * env(.15, .001, 30) * .5), .5)
print('ok', len(os.listdir(OUT)))
