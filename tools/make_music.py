# Genera la musica originale di Pandemonio: un brano per il menu e uno per ogni mondo.
# Ogni brano ha tre strati della stessa lunghezza (base, ritmo, melodia) che il gioco mescola secondo l'intensità.
import numpy as np, wave, os, subprocess, sys
SR = 44100
OUT = sys.argv[1] if len(sys.argv) > 1 else 'assets/music'
os.makedirs(OUT, exist_ok=True)

def midi(n): return 440.0 * 2 ** ((n - 69) / 12)
def smooth(x, n):
    if n <= 1: return x
    k = np.ones(n) / n
    return np.convolve(x, k, mode='same')
def adsr(n, a=.005, d=.1, s=.6, r=.05):
    e = np.ones(n) * s
    na, nd, nr = int(a*SR), int(d*SR), int(r*SR)
    na = min(na, n); e[:na] = np.linspace(0, 1, na)
    nd = min(nd, n - na); e[na:na+nd] = np.linspace(1, s, nd)
    nr = min(nr, n); e[n-nr:] *= np.linspace(1, 0, nr)
    return e
def osc(kind, f, n, ph=0.0):
    x = np.arange(n) / SR
    p = (f * x + ph) % 1.0
    if kind == 'sin': return np.sin(2*np.pi*p)
    if kind == 'saw': return 2*p - 1
    if kind == 'sq': return np.where(p < .5, 1.0, -1.0)
    if kind == 'tri': return 4*np.abs(p - .5) - 1
    if kind == 'pulse': return np.where(p < .25, 1.0, -1.0)
def voice(kind, f, n, det=0.0):
    y = osc(kind, f, n)
    if det: y = (y + osc(kind, f * (1 + det), n, .3) + osc(kind, f * (1 - det), n, .6)) / 3
    return y
rng = np.random.default_rng(3)
def noise(n): return rng.uniform(-1, 1, n)

def kick(n):
    x = np.arange(n) / SR; f = 50 + 120 * np.exp(-x * 30)
    return np.sin(2*np.pi*np.cumsum(f)/SR) * np.exp(-x * 9)
def snare(n):
    x = np.arange(n) / SR
    return (noise(n) - smooth(noise(n), 6)) * np.exp(-x * 18) * .7 + np.sin(2*np.pi*190*x) * np.exp(-x * 25) * .4
def hat(n, open_=False):
    x = np.arange(n) / SR; h = noise(n); h = h - smooth(h, 3)
    return h * np.exp(-x * (12 if open_ else 60)) * .35
def clap(n):
    x = np.arange(n) / SR; e = np.zeros(n)
    for o in [0, .01, .02]:
        i = int(o * SR); e[i:] += np.exp(-(x[:n-i]) * 40)
    return (noise(n) - smooth(noise(n), 4)) * e * .4

def place(buf, s, seg, g=1.0):
    s = int(s)
    if s >= len(buf): return
    e = min(len(buf), s + len(seg)); buf[s:e] += seg[:e-s] * g

SONGS = {
    # nome: bpm, radice, scala, progressione (gradi), timbri, schema di batteria
    'menu':      dict(bpm=104, root=57, scale=[0, 2, 3, 5, 7, 8, 10], prog=[0, 5, 2, 6], pad='saw', lead='tri', bass='sq', beat='half', swing=0.0),
    'fonderia':  dict(bpm=128, root=52, scale=[0, 1, 3, 5, 7, 8, 10], prog=[0, 0, 5, 6], pad='saw', lead='sq', bass='saw', beat='four', swing=0.0, metal=True),
    'ghiacciaio':dict(bpm=112, root=62, scale=[0, 2, 4, 7, 9, 11, 14], prog=[0, 3, 5, 4], pad='tri', lead='sin', bass='tri', beat='break', swing=0.0, bell=True),
    'giungla':   dict(bpm=118, root=55, scale=[0, 3, 5, 7, 10, 12, 15], prog=[0, 3, 4, 1], pad='tri', lead='pulse', bass='sin', beat='tribal', swing=0.12),
    'stazione':  dict(bpm=124, root=50, scale=[0, 2, 3, 5, 7, 9, 10], prog=[0, 6, 5, 4], pad='saw', lead='saw', bass='sq', beat='four', swing=0.0, arp=True),
    'citta':     dict(bpm=96,  root=53, scale=[0, 2, 3, 5, 7, 8, 11], prog=[0, 5, 3, 4], pad='sin', lead='tri', bass='sin', beat='half', swing=0.08, drip=True),
}

def deg(sc, root, d, octv=0):
    n = len(sc); o, i = divmod(d, n)
    return root + sc[i] + 12 * (o + octv)

def song(name, c):
    beat = 60.0 / c['bpm']; bars = 8; steps = bars * 16
    st = beat / 4; n = int(SR * st * steps)
    base = np.zeros(n); drums = np.zeros(n); lead = np.zeros(n)
    sc, root = c['scale'], c['root']
    def t16(i):  # tempo di inizio di uno step con swing
        sw = c['swing'] * st if i % 2 == 1 else 0.0
        return (i * st + sw) * SR
    # --- base: accordi lunghi + basso
    for b in range(bars):
        d0 = c['prog'][b % len(c['prog'])]
        chord = [deg(sc, root, d0), deg(sc, root, d0 + 2), deg(sc, root, d0 + 4), deg(sc, root, d0 + 6)]
        ln = int(SR * beat * 4)
        pad = np.zeros(ln)
        for k, m in enumerate(chord):
            pad += voice(c['pad'], midi(m), ln, .004) * (.5 if k == 3 else 1.0)
        pad = smooth(pad, 18 if c['pad'] == 'saw' else 4) * adsr(ln, .25, .5, .7, .3) * .12
        place(base, b * ln, pad)
        bm = deg(sc, root, d0, -1)
        pat = [0, 3, 6, 8, 10, 12, 14] if c['bpm'] > 110 else [0, 6, 8, 14]
        for s in pat:
            ln2 = int(SR * st * (2 if s != 14 else 2))
            note = voice(c['bass'], midi(bm + (12 if s in (6, 14) and c['bpm'] > 110 else 0)), ln2)
            note = smooth(note, 10) * adsr(ln2, .003, .08, .5, .03) * .32
            place(base, t16(b * 16 + s), note)
    # --- ritmo
    for i in range(steps):
        s = i % 16; bar = i // 16
        T = t16(i)
        bt = c['beat']
        if bt == 'four':
            if s % 4 == 0: place(drums, T, kick(int(SR*.4)), .9)
            if s in (4, 12): place(drums, T, clap(int(SR*.3)), .8)
            if s % 2 == 1: place(drums, T, hat(int(SR*.08)), .6)
            if s == 14 and bar % 2 == 1: place(drums, T, hat(int(SR*.3), True), .5)
        elif bt == 'half':
            if s in (0, 10): place(drums, T, kick(int(SR*.45)), .9)
            if s == 8: place(drums, T, snare(int(SR*.35)), .8)
            if s % 2 == 0: place(drums, T, hat(int(SR*.08)), .45)
        elif bt == 'break':
            if s in (0, 7, 10): place(drums, T, kick(int(SR*.4)), .85)
            if s in (4, 12): place(drums, T, snare(int(SR*.3)), .75)
            if s % 2 == 0 or s == 15: place(drums, T, hat(int(SR*.06)), .45)
        elif bt == 'tribal':
            if s in (0, 6, 10): place(drums, T, kick(int(SR*.35)), .8)
            if s in (3, 11, 14):
                x = np.arange(int(SR*.18)) / SR
                place(drums, T, np.sin(2*np.pi*(260 - 80*x/.18)*x) * np.exp(-x*20) * .6)
            if s in (4, 12): place(drums, T, clap(int(SR*.25)), .6)
            if s % 2 == 0: place(drums, T, hat(int(SR*.05)), .5)
        if c.get('metal') and s == 8 and bar % 2 == 0:
            x = np.arange(int(SR*.5)) / SR
            ring = sum(np.sin(2*np.pi*f*x) for f in [523, 1337, 2210]) * np.exp(-x*7) * .12
            place(drums, T, ring)
    # --- melodia
    mel_rng = np.random.default_rng(hash(name) % 1000)
    motif = [int(v) for v in mel_rng.choice([0, 1, 2, 3, 4, 5, 7], 8)]
    rhythm = [0, 3, 6, 8, 10, 12] if c['bpm'] >= 110 else [0, 4, 6, 10, 12]
    for b in range(bars):
        d0 = c['prog'][b % len(c['prog'])]
        if c.get('arp'):
            for s in range(0, 16, 1):
                m = deg(sc, root, d0 + [0, 2, 4, 7][s % 4], 1)
                ln = int(SR * st * .9)
                place(lead, t16(b * 16 + s), smooth(voice('saw', midi(m), ln), 6) * adsr(ln, .002, .05, .3, .02) * .1)
        for k, s in enumerate(rhythm):
            if b % 4 == 3 and k > 2:
                break
            m = deg(sc, root, d0 + motif[(k + b * 2) % len(motif)], 1 + (1 if c.get('bell') else 0))
            ln = int(SR * st * (3 if k < len(rhythm) - 1 else 4))
            v = voice(c['lead'], midi(m), ln, .002)
            if c['lead'] in ('sq', 'saw', 'pulse'):
                v = smooth(v, 5)
            vib = 1.0 + .004 * np.sin(2*np.pi*5.5*np.arange(ln)/SR)
            v = v * vib
            e = adsr(ln, .01, .15, .55, .08) if not c.get('bell') else np.exp(-np.arange(ln)/SR * 5)
            place(lead, t16(b * 16 + s), v * e * .2)
        if c.get('drip') and b % 2 == 1:
            for s in (5, 13):
                x = np.arange(int(SR*.15)) / SR
                place(lead, t16(b*16+s), np.sin(2*np.pi*(900 + 1400*x/.15)*x) * np.exp(-x*30) * .15)
    # eco sulla melodia
    dl = int(SR * st * 3)
    echo = np.zeros(n); echo[dl:] = lead[:-dl] * .35
    lead = lead + echo
    for layer, data in (('base', base), ('ritmo', drums), ('melodia', lead)):
        data = np.tanh(data * 1.2)
        st2 = np.stack([data, data], 1)
        pcm = (st2 / max(1e-6, np.max(np.abs(st2))) * 0.8 * 32767).astype(np.int16)
        wav = os.path.join(OUT, f'{name}_{layer}.wav')
        with wave.open(wav, 'wb') as w:
            w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes(pcm.tobytes())
        subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', wav, '-c:a', 'libvorbis', '-q:a', '3', wav[:-4] + '.ogg'], check=True)
        os.remove(wav)

for k, v in SONGS.items():
    song(k, v); print(k)
