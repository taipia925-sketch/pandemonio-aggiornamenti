"""Piccolo studio di produzione a codice per la musica di Pandemonio.

Sintetizzatori anti-aliasing (polyBLEP), supersaw, filtri che si aprono e chiudono, batteria sintetizzata,
riverbero a convoluzione, eco ping-pong, sidechain ("pompa") dalla cassa, limitatore finale.
Tutto in stereo a 44,1 kHz. Nessun campione esterno: ogni suono nasce qui."""
import numpy as np
from scipy import signal
from scipy.ndimage import maximum_filter1d

SR = 44100
NOTE = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11}


def note(n):
    """'A4' -> 69, 'C#5', 'Bb3'."""
    if isinstance(n, (int, float)):
        return n
    k = NOTE[n[0]]
    i = 1
    while i < len(n) and n[i] in '#b':
        k += 1 if n[i] == '#' else -1
        i += 1
    return k + 12 * (int(n[i:]) + 1)


def hz(m):
    return 440.0 * 2 ** ((np.asarray(m, float) - 69) / 12)


def mel(s):
    """'A4/2 r/1 C5/3' -> [(passo, durata, midi)] in sedicesimi."""
    out, t = [], 0
    for tok in s.split():
        nm, ln = tok.split('/')
        ln = float(ln)
        if nm != 'r':
            out.append((t, ln, note(nm)))
        t += ln
    return out, t


# ------------------------------------------------------------------ oscillatori
def _phase(f, n, ph0=0.0):
    f = np.broadcast_to(np.asarray(f, float), (n,))
    dt = f / SR
    ph = (ph0 + np.concatenate(([0.0], np.cumsum(dt)[:-1]))) % 1.0
    return ph, dt


def _blep(ph, dt):
    y = np.zeros_like(ph)
    m = ph < dt
    t = ph[m] / dt[m]
    y[m] = t + t - t * t - 1
    m = ph > 1 - dt
    t = (ph[m] - 1) / dt[m]
    y[m] = t * t + t + t + 1
    return y


def saw(f, n, ph0=0.0):
    ph, dt = _phase(f, n, ph0)
    return 2 * ph - 1 - _blep(ph, dt)


def square(f, n, ph0=0.0, pw=0.5):
    ph, dt = _phase(f, n, ph0)
    ph2 = (ph + pw) % 1.0
    a = 2 * ph - 1 - _blep(ph, dt)
    b = 2 * ph2 - 1 - _blep(ph2, dt)
    return (a - b) * 0.5


def sine(f, n, ph0=0.0):
    ph, _ = _phase(f, n, ph0)
    return np.sin(2 * np.pi * ph)


def tri(f, n, ph0=0.0):
    ph, _ = _phase(f, n, ph0)
    return 4 * np.abs(ph - 0.5) - 1


def supersaw(f, n, voices=7, detune=0.18, spread=0.8, rng=None):
    """Più seghe leggermente stonate, aperte a destra e sinistra. f in Hz (scalare o array). Torna (n,2)."""
    rng = rng or np.random.default_rng(1)
    out = np.zeros((n, 2))
    for v in range(voices):
        k = (v / (voices - 1) - 0.5) * 2 if voices > 1 else 0.0
        d = 2 ** (k * detune / 12)
        x = saw(np.asarray(f) * d, n, rng.random())
        pan = 0.5 + k * spread * 0.5
        g = 1.0 if v == voices // 2 else 0.75
        out[:, 0] += x * g * np.sqrt(1 - pan)
        out[:, 1] += x * g * np.sqrt(pan)
    return out / (voices * 0.6)


# ------------------------------------------------------------------ inviluppi e filtri
def adsr(n, a=0.005, d=0.1, s=0.7, r=0.05, gate=None):
    """gate = campioni prima del rilascio (default: tutta la nota meno il rilascio)."""
    na = max(1, int(a * SR))
    nd = max(1, int(d * SR))
    nr = max(1, int(r * SR))
    g = n - nr if gate is None else min(n, gate)
    e = np.full(n, s, float)
    t = np.arange(n)
    e[:na] = t[:na] / na
    m = (t >= na) & (t < na + nd)
    e[m] = 1 - (1 - s) * (t[m] - na) / nd
    lvl = e[min(g, n - 1)] if g > 0 else 0
    if g < n:
        k = np.arange(n - g)
        e[g:] = lvl * np.maximum(0, 1 - k / nr)
    return e


def expdec(n, tau):
    return np.exp(-np.arange(n) / (tau * SR))


def _biquad(kind, fc, q):
    w = 2 * np.pi * np.clip(fc, 20, SR * 0.45) / SR
    c, s_ = np.cos(w), np.sin(w)
    al = s_ / (2 * q)
    if kind == 'lp':
        b = [(1 - c) / 2, 1 - c, (1 - c) / 2]
    elif kind == 'hp':
        b = [(1 + c) / 2, -(1 + c), (1 + c) / 2]
    else:  # bp
        b = [al, 0, -al]
    a = [1 + al, -2 * c, 1 - al]
    return np.array(b) / a[0], np.array(a) / a[0]


def filt(x, kind, fc, q=0.707, block=64):
    """Filtro biquad; fc può essere un array (filtro che si muove). x mono o (n,2)."""
    st = x.ndim == 2
    xs = x if st else x[:, None]
    n = len(xs)
    y = np.empty_like(xs)
    if np.isscalar(fc):
        b, a = _biquad(kind, fc, q)
        return signal.lfilter(b, a, x, axis=0)
    fc = np.broadcast_to(fc, (n,))
    zi = np.zeros((2, xs.shape[1]))
    for i in range(0, n, block):
        b, a = _biquad(kind, fc[i], q)
        y[i:i + block], zi = signal.lfilter(b, a, xs[i:i + block], axis=0, zi=zi)
    return y if st else y[:, 0]


def hp(x, fc, q=0.707):
    return filt(x, 'hp', fc, q)


def lp(x, fc, q=0.707):
    return filt(x, 'lp', fc, q)


def bp(x, fc, q=1.0):
    return filt(x, 'bp', fc, q)


def st(x, pan=0.5):
    """mono -> stereo con panoramica (0 sinistra, 1 destra)."""
    return np.stack([x * np.sqrt(1 - pan), x * np.sqrt(pan)], 1)


def noise(n, rng):
    return rng.uniform(-1, 1, n)


# ------------------------------------------------------------------ batteria
def kick(rng, punch=1.0, tail=0.32, low=46):
    n = int(SR * (tail + 0.1))
    t = np.arange(n) / SR
    f = low + 210 * np.exp(-t * 38) + 60 * np.exp(-t * 9)
    body = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / tail * 2.6)
    click = hp(noise(n, rng), 2500) * np.exp(-t * 260) * 0.5 * punch
    k = np.tanh((body * 1.15 + click) * 1.6) * 0.95
    return k


def snare(rng, tone=185, snap=1.0, dec=0.16):
    n = int(SR * 0.45)
    t = np.arange(n) / SR
    body = (np.sin(2 * np.pi * tone * t) + 0.5 * np.sin(2 * np.pi * tone * 1.6 * t)) * np.exp(-t * 28) * 0.6
    nz = bp(noise(n, rng), 3800, 0.6) * np.exp(-t / dec * 2.2) * 1.1 * snap
    return np.tanh((body + nz) * 1.3)


def clap(rng):
    n = int(SR * 0.4)
    t = np.arange(n) / SR
    e = np.zeros(n)
    for o in (0.0, 0.011, 0.022, 0.031):
        i = int(o * SR)
        e[i:] += np.exp(-t[:n - i] * (90 if o < 0.03 else 14))
    return bp(noise(n, rng), 1300, 0.9) * e * 0.9


def hat(rng, open_=False, tone=1.0):
    n = int(SR * (0.45 if open_ else 0.09))
    t = np.arange(n) / SR
    # metallico: quadre a frequenze non armoniche + rumore
    m = sum(square(f * tone, n) for f in (205.3, 304.4, 369.6, 522.7, 540.0, 800.0)) / 6
    x = hp(m * 0.6 + noise(n, rng) * 0.6, 7000, 0.8)
    return x * np.exp(-t * (7 if open_ else 55)) * 0.8


def crash(rng, length=2.2):
    n = int(SR * length)
    t = np.arange(n) / SR
    m = sum(square(f, n) for f in (340.1, 452.7, 587.9, 790.3, 1031.0)) / 5
    x = hp(noise(n, rng) * 0.8 + m * 0.4, 4500, 0.7)
    return x * np.exp(-t * 2.2) * 0.55


def tom(rng, f0=110):
    n = int(SR * 0.4)
    t = np.arange(n) / SR
    f = f0 + f0 * 0.6 * np.exp(-t * 20)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 9) * 0.8


def perc(rng, f0=420, dec=14):
    """Bongo/legno."""
    n = int(SR * 0.25)
    t = np.arange(n) / SR
    f = f0 * (1 + 0.5 * np.exp(-t * 60))
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * dec) * 0.7


def shaker(rng):
    n = int(SR * 0.08)
    t = np.arange(n) / SR
    e = np.minimum(1, t / 0.012) * np.exp(-t * 45)
    return hp(noise(n, rng), 6000) * e * 0.4


# ------------------------------------------------------------------ effetti
def reverb_ir(seconds=2.2, rng=None, bright=6000, predelay=0.015):
    rng = rng or np.random.default_rng(7)
    n = int(SR * seconds)
    t = np.arange(n) / SR
    ir = np.zeros((n, 2))
    for c in range(2):
        x = noise(n, rng) * np.exp(-t * 6.9 / seconds)
        # le code si scuriscono: filtro che si chiude nel tempo
        x = filt(x, 'lp', bright * np.exp(-t * 1.2) + 400, 0.7, block=512)
        ir[:, c] = x
    pd = int(predelay * SR)
    ir = np.concatenate([np.zeros((pd, 2)), ir])
    return ir / np.sqrt(np.sum(ir ** 2) / 2)


def reverb(x, ir, mix=0.25):
    y = np.stack([signal.oaconvolve(x[:, c], ir[:, c])[:len(x)] for c in range(2)], 1)
    return y * mix


def delay(x, secs, fb=0.4, mix=0.3, taps=6, lpf=3500):
    d = int(secs * SR)
    y = np.zeros_like(x)
    src = lp(x, lpf)
    for k in range(1, taps + 1):
        g = mix * fb ** (k - 1)
        ch = (k % 2)  # ping-pong
        sh = d * k
        if sh >= len(x):
            break
        y[sh:, ch] += src[:-sh, 0] * g * 0.7 + src[:-sh, 1] * g * 0.3
        y[sh:, 1 - ch] += src[:-sh, 1 - ch] * g * 0.25
    return y


def sidechain(n, hits, depth=0.75, rel=0.22):
    """Guadagno che scende di colpo a ogni cassa e risale (effetto pompa)."""
    g = np.ones(n)
    L = int(rel * SR)
    t = np.arange(L) / L
    shape = 1 - depth * (1 - t) ** 2.2
    a = int(0.004 * SR)
    shape[:a] = np.minimum(shape[:a], 1 - depth * np.arange(a) / a)
    for h in hits:
        h = int(h)
        if h >= n:
            continue
        e = min(n, h + L)
        g[h:e] = np.minimum(g[h:e], shape[:e - h])
    return g


def limiter(x, ceiling=0.93, look=0.004, rel=0.08):
    peak = np.max(np.abs(x), axis=1)
    w = int(look * SR) * 2 + 1
    pk = maximum_filter1d(peak, w)
    g = np.minimum(1.0, ceiling / np.maximum(pk, 1e-9))
    # rilascio morbido: il guadagno risale piano
    a = np.exp(-1 / (rel * SR))
    g = signal.lfilter([1 - a], [1, -a], g - 1) + 1
    g = np.minimum(g, ceiling / np.maximum(pk, 1e-9))
    return x * g[:, None]
