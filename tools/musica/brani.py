"""I 6 brani di Pandemonio (menu + 5 mondi), composti nota per nota e prodotti con studio.py.

Struttura di ogni brano (in battute):
  intro 8  ->  drop 16  ->  pausa 8  ->  salita 8  ->  drop 2 16  -> torna al primo drop (giro senza stacchi)
L'intro suona una volta sola; il gioco ripete dal primo drop (loop_offset).

Uso: python3 tools/musica/brani.py [cartella_uscita] [nomi...]"""
import json
import os
import subprocess
import sys
import wave

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from studio import *  # noqa

QUAL = {'maj': [0, 4, 7], 'min': [0, 3, 7], 'min7': [0, 3, 7, 10], 'dom7': [0, 4, 7, 10], 'maj7': [0, 4, 7, 11],
        'sus4': [0, 5, 7], 'min9': [0, 3, 7, 10, 14], 'maj9': [0, 4, 7, 11, 14]}


def voicing(root, q, lo=55, hi=74):
    r = note(root)
    out = []
    for iv in QUAL[q]:
        m = r + iv
        while m < lo:
            m += 12
        while m > hi:
            m -= 12
        out.append(m)
    return sorted(set(out))


class Track:
    def __init__(self, name, bpm, seed=1, intro=8, drop=16, brk=8, build=8, drop2=16):
        self.name, self.bpm = name, bpm
        self.s16 = 60.0 / bpm / 4 * SR
        self.rng = np.random.default_rng(seed)
        self.sec = {}
        b = 0
        for k, ln in (('intro', intro), ('drop', drop), ('brk', brk), ('build', build), ('drop2', drop2)):
            self.sec[k] = (b, b + ln)
            b += ln
        self.bars = b
        self.loop_bar = self.sec['drop'][0]
        self.tail = int(SR * 3.0)
        self.n = self.at(self.bars) + self.tail
        self.bus = {k: np.zeros((self.n, 2)) for k in ('drums', 'bass', 'pad', 'lead', 'arp', 'fx')}
        self.kicks = []
        self.ir = reverb_ir(2.4, self.rng)
        self.ir_short = reverb_ir(0.9, self.rng, bright=8000, predelay=0.005)

    def at(self, bar, step=0.0):
        return int(round((bar * 16 + step) * self.s16))

    def put(self, bus, pos, x, g=1.0, pan=0.5):
        if x.ndim == 1:
            x = st(x, pan)
        pos = int(pos)
        if pos < 0:
            x = x[-pos:]
            pos = 0
        e = min(self.n, pos + len(x))
        if e > pos:
            self.bus[bus][pos:e] += x[:e - pos] * g

    def hum(self, ms=2.0):
        return self.rng.normal(0, ms / 1000 * SR)

    def vel(self, v=1.0, j=0.08):
        return v * (1 + self.rng.uniform(-j, j))

    # ------------------------------------------------------------ strumenti
    def k_(self, bar, step, g=1.0):
        self.kicks.append(self.at(bar, step))
        self.put('drums', self.at(bar, step), self.kick_s, g)

    def i_lead_supersaw(self, m, n, bright=1.0):
        f = hz(m)
        x = supersaw(f, n, 7, 0.2, 0.9, self.rng) + supersaw(f * 2, n, 3, 0.1, 0.6, self.rng) * 0.25
        env = adsr(n, 0.004, 0.25, 0.75, 0.08)
        fc = (3200 + 7000 * bright * expdec(n, 0.2)) * (0.7 + 0.3 * env)
        return filt(x, 'lp', fc, 0.9) * env[:, None]

    def i_chip(self, m, n, slide_from=None):
        f = np.full(n, hz(m))
        if slide_from is not None:
            k = min(n, int(0.04 * SR))
            f[:k] = hz(np.linspace(slide_from, m, k))
        t = np.arange(n) / SR
        vib = 1 + 0.006 * np.sin(2 * np.pi * 6.0 * t) * np.minimum(1, t / 0.15)
        x = square(f * vib, n, pw=0.5) * 0.6 + square(f * vib * 1.003, n, 0.3, pw=0.25) * 0.4
        env = adsr(n, 0.003, 0.08, 0.8, 0.04)
        x = lp(x, 7000)
        return st(x * env, 0.5)

    def i_growl(self, m, n):
        f = hz(m)
        x = supersaw(f, n, 5, 0.3, 0.7, self.rng)
        x = np.tanh(x * 3.0) * 0.5
        env = adsr(n, 0.002, 0.1, 0.8, 0.04)
        fc = 900 + 4500 * expdec(n, 0.09)
        return filt(x, 'lp', fc, 2.2) * env[:, None]

    def i_marimba(self, m, n):
        f = hz(m)
        t = np.arange(n) / SR
        x = np.sin(2 * np.pi * f * t) * np.exp(-t * 7) + 0.35 * np.sin(2 * np.pi * f * 4 * t) * np.exp(-t * 22) \
            + 0.15 * np.sin(2 * np.pi * f * 10 * t) * np.exp(-t * 40)
        return st(x * 0.9, 0.5)

    def i_pluck(self, m, n, bright=1.0):
        f = hz(m)
        x = saw(f, n, self.rng.random()) * 0.6 + saw(f * 1.005, n, self.rng.random()) * 0.4
        fc = 600 + 7000 * bright * expdec(n, 0.07)
        x = filt(x, 'lp', fc, 1.1) * adsr(n, 0.002, 0.3, 0.0, 0.02, gate=n)
        return st(x, 0.5)

    def i_funk(self, m, n, slide_from=None):
        f = np.full(n, hz(m))
        if slide_from is not None:
            k = min(n, int(0.06 * SR))
            f[:k] = hz(np.linspace(slide_from, m, k))
        x = square(f, n, pw=0.35) * 0.5 + saw(f * 0.998, n) * 0.5
        env = adsr(n, 0.004, 0.12, 0.65, 0.05)
        fc = 1200 + 5000 * expdec(n, 0.12)
        return st(filt(x, "lp", fc, 2.5) * env, 0.55)

    def i_bell(self, m, n):
        f = hz(m)
        t = np.arange(n) / SR
        x = (np.sin(2 * np.pi * f * t + 1.3 * np.sin(2 * np.pi * f * 3.5 * t) * np.exp(-t * 4)) * np.exp(-t * 2.5))
        return st(x * 0.7, 0.5)

    # ------------------------------------------------------------ parti
    def melody(self, bar, s, inst, g=1.0, octv=0, bus='lead', legato=1.0, pan=0.5):
        notes, _ = mel(s)
        prev = None
        for (t0, ln, m) in notes:
            n = int(ln * self.s16 * legato) + int(0.06 * SR)
            mm = m + 12 * octv
            if inst == 'chip' or inst == 'funk':
                sl = prev if (prev is not None and abs(prev - mm) <= 5 and self.rng.random() < 0.35) else None
                x = getattr(self, 'i_' + inst)(mm, n, sl)
            else:
                x = getattr(self, 'i_' + inst)(mm, n)
            self.put(bus, self.at(bar, t0), x, g, pan)
            prev = mm

    def chords(self, b0, b1, prog, kind='pad', g=1.0, cutoff=None):
        for b in range(b0, b1):
            root, q = prog[b % len(prog)]
            vs = voicing(root, q)
            n = self.at(1) + int(0.3 * SR)
            if kind == 'pad':
                x = np.zeros((n, 2))
                for m in vs:
                    x += supersaw(hz(m), n, 5, 0.22, 1.0, self.rng)
                fc = cutoff(b) if cutoff else 3500
                x = lp(x, fc, 0.8) * adsr(n, 0.06, 0.4, 0.8, 0.3, gate=self.at(1))[:, None]
                self.put('pad', self.at(b), x, g * 0.35)
            elif kind == 'gate':      # trance: accordi tagliati a sedicesimi
                for s in range(16):
                    if s % 4 == 3:
                        continue
                    nn = int(self.s16 * 0.8)
                    x = np.zeros((nn, 2))
                    for m in vs:
                        x += supersaw(hz(m), nn, 5, 0.22, 1.0, self.rng)
                    x = lp(x, cutoff(b) if cutoff else 4000) * adsr(nn, 0.003, 0.05, 0.7, 0.02)[:, None]
                    self.put('pad', self.at(b, s), x, g * 0.3)
            elif kind == 'stab':      # disco: accordi corti in levare
                for s in (2, 6, 10, 14, 15) if b % 2 else (2, 6, 10, 14):
                    nn = int(self.s16 * 1.3)
                    x = np.zeros((nn, 2))
                    for m in vs:
                        x += supersaw(hz(m), nn, 3, 0.15, 0.8, self.rng)
                    x = lp(x, 3000, 1.2) * adsr(nn, 0.002, 0.08, 0.5, 0.03)[:, None]
                    self.put('pad', self.at(b, s + self.hum(1) / self.s16), x, self.vel(g * 0.4))
            elif kind == 'keys':      # accordi "pianoforte elettrico" morbidi per le pause
                for m in vs:
                    nn = self.at(1)
                    t = np.arange(nn) / SR
                    f = hz(m)
                    x = (np.sin(2 * np.pi * f * t + 0.8 * np.sin(2 * np.pi * f * t) * np.exp(-t * 3)) * np.exp(-t * 1.2))
                    self.put('pad', self.at(b), st(x, 0.35 + 0.3 * self.rng.random()), g * 0.22)

    def arp(self, b0, b1, prog, pattern=(0, 1, 2, 3, 2, 1), octv=12, g=1.0, bright=1.0, inst='pluck'):
        for b in range(b0, b1):
            root, q = prog[b % len(prog)]
            vs = voicing(root, q, 60, 79) + [voicing(root, q, 60, 79)[0] + 12]
            for s in range(16):
                m = vs[pattern[s % len(pattern)] % len(vs)] + octv - 12
                n = int(self.s16 * 1.6)
                x = getattr(self, 'i_' + inst)(m, n) if inst != 'pluck' else self.i_pluck(m, n, bright)
                self.put('arp', self.at(b, s), x, self.vel(g * 0.22, 0.1), 0.5)

    def bass(self, b0, b1, prog, style, g=1.0):
        for b in range(b0, b1):
            root, q = prog[b % len(prog)]
            r = note(root)
            while r >= 40:
                r -= 12
            while r < 28:
                r += 12
            if style == 'offbeat':
                for s in (2, 6, 10, 14):
                    n = int(self.s16 * 1.8)
                    x = saw(hz(r + 12), n) * 0.6 + square(hz(r + 12), n) * 0.4
                    x = filt(x, 'lp', 300 + 2200 * expdec(n, 0.06), 1.4) * adsr(n, 0.003, 0.1, 0.6, 0.03)
                    x += sine(hz(r), n) * adsr(n, 0.003, 0.1, 0.9, 0.03) * 0.9
                    self.put('bass', self.at(b, s), x, g * 0.6)
            elif style == 'octave':
                for s in range(0, 16, 2):
                    m = r + (12 if s % 4 == 2 else 0) + 12
                    n = int(self.s16 * 1.7)
                    x = saw(hz(m), n) * 0.5 + square(hz(m) * 1.003, n) * 0.5
                    x = filt(x, 'lp', 400 + 2500 * expdec(n, 0.05), 1.6) * adsr(n, 0.002, 0.08, 0.6, 0.02)
                    x += sine(hz(r + 12 if s % 4 == 2 else r), n) * adsr(n, 0.002, 0.1, 0.8, 0.02) * 0.8
                    self.put('bass', self.at(b, s), x, g * 0.6)
            elif style == 'wobble':
                rates = (2, 4, 1, 3)  # oscillazioni per mezzo tempo: varia ogni mezza battuta
                for h in range(2):
                    n = self.at(0, 8)
                    rr = rates[(b * 2 + h) % 4]
                    t = np.arange(n) / SR
                    lfo = 0.5 - 0.5 * np.cos(2 * np.pi * t * rr / (8 * self.s16 / SR))
                    m = r + 12 + (0 if h == 0 else (7 if b % 2 else 3))
                    x = supersaw(hz(m), n, 3, 0.25, 0.4, self.rng)[:, 0] + square(hz(m) / 2, n) * 0.6
                    x = np.tanh(x * 2.5)
                    x = filt(x, 'lp', 150 + 3500 * lfo ** 1.5, 3.0)
                    x = np.tanh(x * 2) * adsr(n, 0.004, 0.05, 1.0, 0.02)
                    x += sine(hz(r), n) * 0.9 * adsr(n, 0.004, 0.05, 1.0, 0.02)
                    self.put('bass', self.at(b, h * 8), x, g * 0.5)
            elif style == 'reese':
                n = self.at(1) + int(0.02 * SR)
                t = np.arange(n) / SR
                x = saw(hz(r + 12), n) + saw(hz(r + 12) * 1.012, n, 0.3) + saw(hz(r + 12) * 0.989, n, 0.6)
                fc = 500 + 350 * np.sin(2 * np.pi * t * 0.7 + b)
                x = np.tanh(filt(x / 3, 'lp', fc, 1.5) * 2.2)
                x += sine(hz(r), n) * 0.85
                self.put('bass', self.at(b), x * adsr(n, 0.01, 0.1, 1.0, 0.03), g * 0.55)
            elif style == 'funk':
                pat = [(0, 2, 0), (3, 1, 12), (4, 2, 0), (7, 1, 12), (10, 2, 7), (12, 1, 0), (14, 2, 10)]
                for s, ln, iv in pat:
                    n = int(self.s16 * ln * 0.9) + int(0.02 * SR)
                    m = r + 12 + iv
                    x = saw(hz(m), n) * 0.5 + square(hz(m), n, pw=0.3) * 0.5
                    x = filt(x, 'lp', 500 + 3000 * expdec(n, 0.05), 2.0) * adsr(n, 0.002, 0.07, 0.6, 0.02)
                    x += sine(hz(m - 12 if iv == 0 else m - 12), n) * 0.6 * adsr(n, 0.002, 0.1, 0.8, 0.02)
                    self.put('bass', self.at(b, s + self.hum(1.5) / self.s16), x, self.vel(g * 0.6))

    def drums(self, b0, b1, style, level=1.0, fill_every=8):
        r = self.rng
        for b in range(b0, b1):
            last = (b - b0) % fill_every == fill_every - 1
            for s in range(16):
                if last and s >= 12 and style != 'dnb':
                    break
                if style in ('house', 'trance', 'electro', 'disco', 'four'):
                    if s % 4 == 0:
                        self.k_(b, s, level)
                    if s in (4, 12):
                        self.put('drums', self.at(b, s), self.clap_s if style != 'electro' else self.snare_s, level * 0.8)
                        if style == 'electro':
                            self.put('drums', self.at(b, s), self.clap_s, level * 0.4)
                    if s % 4 == 2:
                        self.put('drums', self.at(b, s) + self.hum(), self.ohat_s if style in ('trance', 'disco') else self.hat_s,
                                 self.vel(level * (0.45 if style in ('trance', 'disco') else 0.6)), 0.6)
                    if style in ('electro', 'trance', 'house') and s % 2 == 1:
                        self.put('drums', self.at(b, s) + self.hum(), self.hat_s, self.vel(level * 0.3), 0.4)
                    if style in ('disco', 'house') and s % 2 == 1:
                        self.put('drums', self.at(b, s) + self.hum(3), self.shk_s, self.vel(level * 0.5), 0.35)
                elif style == 'half':  # dubstep a metà tempo
                    if s in (0, 10) or (s == 3 and b % 2):
                        self.k_(b, s, level)
                    if s == 8:
                        self.put('drums', self.at(b, s), self.snare_s, level * 0.95)
                        self.put('drums', self.at(b, s), self.clap_s, level * 0.5)
                    if s % 2 == 0:
                        self.put('drums', self.at(b, s) + self.hum(), self.hat_s, self.vel(level * 0.4), 0.6)
                    if s == 14 and b % 2:
                        self.put('drums', self.at(b, s), self.snare_s, level * 0.35)
                elif style == 'dnb':
                    if s in (0, 10) or (s == 7 and b % 2 == 1):
                        self.k_(b, s, level)
                    if s in (4, 12):
                        self.put('drums', self.at(b, s), self.snare_s, level * 0.9)
                    if s in (6, 9, 15) and r.random() < 0.6:
                        self.put('drums', self.at(b, s) + self.hum(), self.snare_s, self.vel(level * 0.22))
                    if s % 2 == 0:
                        self.put('drums', self.at(b, s) + self.hum(), self.hat_s, self.vel(level * (0.5 if s % 4 == 2 else 0.3)), 0.6)
                    if s in (3, 11, 14):
                        self.put('drums', self.at(b, s) + self.hum(3), self.bongo_s[s % 2], self.vel(level * 0.4), 0.3 + 0.4 * (s % 2))
                    if s % 2 == 1:
                        self.put('drums', self.at(b, s) + self.hum(3), self.shk_s, self.vel(level * 0.35), 0.7)
            if last and style != 'dnb':
                # fill: rullante e tom negli ultimi 4 sedicesimi
                for i, s in enumerate((12, 13, 14, 15)):
                    x = self.snare_s if i % 2 == 0 else self.tom_s[i // 2]
                    self.put('drums', self.at(b, s), x, level * (0.5 + 0.12 * i), 0.4 + 0.1 * i)
                if style != 'half':
                    self.k_(b, 12, level * 0.8)

    def crash_at(self, bar, g=0.6):
        self.put('drums', self.at(bar), self.crash_s, g)

    def riser(self, b0, b1, g=0.5):
        a, e = self.at(b0), self.at(b1)
        n = e - a
        t = np.linspace(0, 1, n)
        x = noise(n, self.rng)
        x = filt(x, 'bp', 400 * 2 ** (t * 5), 1.5, block=256)
        tone = saw(hz(48 + 24 * t), n) * 0.15
        x = (x + tone) * t ** 2
        self.put('fx', a, np.stack([x, np.roll(x, 300)], 1), g)

    def snare_roll(self, b0, b1, g=0.6):
        tot = (b1 - b0) * 16
        for b in range(b0, b1):
            k = (b - b0) / max(1, b1 - b0)
            div = 4 if k < 0.5 else (2 if k < 0.75 else 1)
            sub = 0.5 if k >= 0.875 else 1
            s = 0.0
            while s < 16:
                p = ((b - b0) * 16 + s) / tot
                self.put('drums', self.at(b, s), self.snare_s, g * (0.3 + 0.7 * p), 0.5)
                s += div * sub if div > 1 else sub

    def impact(self, bar, g=0.8):
        n = int(SR * 1.5)
        t = np.arange(n) / SR
        x = np.sin(2 * np.pi * np.cumsum(30 + 60 * np.exp(-t * 6)) / SR) * np.exp(-t * 2.5)
        x += lp(noise(n, self.rng), 1200) * np.exp(-t * 6) * 0.5
        self.put('fx', self.at(bar), x, g)

    def samples(self, kick_tail=0.32, snare_tone=185):
        r = self.rng
        self.kick_s = kick(r, tail=kick_tail)
        self.snare_s = snare(r, snare_tone)
        self.clap_s = clap(r)
        self.hat_s = hat(r)
        self.ohat_s = hat(r, True)
        self.crash_s = crash(r)
        self.tom_s = [tom(r, 150), tom(r, 110)]
        self.bongo_s = [perc(r, 420), perc(r, 300)]
        self.shk_s = shaker(r)

    # ------------------------------------------------------------ mix
    def mix(self, sc_depth=0.75, lead_rev=0.22, lead_delay=0.5):
        b = self.bus
        n = self.n
        sc = sidechain(n, self.kicks, sc_depth, rel=min(0.3, 3.6 * self.s16 / SR))[:, None]
        drums = np.tanh(b['drums'] * 1.1) / 1.1
        drums = drums + hp(drums, 6000) * 0.5
        drums = drums + reverb(hp(b['drums'], 400), self.ir_short, 0.12)
        bass = hp(b['bass'], 28) * sc
        pad = b['pad'] * sc
        pad = pad + reverb(pad, self.ir, 0.35)
        lead = b['lead']
        lead = lead + delay(lead, self.s16 * 3 / SR, 0.35, lead_delay * 0.3) + reverb(lead, self.ir, lead_rev)
        arp = b['arp'] * (0.5 + 0.5 * sc)
        arp = arp + delay(arp, self.s16 * 3 / SR, 0.4, 0.25) + reverb(arp, self.ir, 0.2)
        fx = b['fx'] + reverb(b['fx'], self.ir, 0.3)
        # i bassi del pad e degli arpeggi non sporcano il basso
        pad = hp(pad, 180)
        arp = hp(arp, 250)
        lead = hp(lead, 160)
        m = drums * 0.9 + bass * 0.85 + pad * 0.6 + lead * 0.75 + arp * 0.6 + fx * 0.6
        m = hp(m, 25)
        # un poco di "aria": esalta le frequenze sopra 5 kHz (+3 dB circa)
        m = m + hp(m, 5000) * 0.4
        # giro senza stacchi: la coda dopo la fine si somma all'inizio del giro
        end = self.at(self.bars)
        ls = self.at(self.loop_bar)
        tail = m[end:]
        m = m[:end].copy()
        m[ls:ls + len(tail)] += tail
        # volume: RMS di riferimento, poi saturazione morbida e limitatore
        rms = np.sqrt(np.mean(m[ls:] ** 2))
        m = m * (0.2 / max(rms, 1e-9))
        m = np.tanh(m * 1.05) / 1.05
        m = limiter(m, 0.89)
        return m

    def save(self, out):
        m = self.mix(**getattr(self, 'mix_args', {}))
        pcm = (np.clip(m, -1, 1) * 32767).astype(np.int16)
        wav = os.path.join(out, self.name + '.wav')
        with wave.open(wav, 'wb') as w:
            w.setnchannels(2)
            w.setsampwidth(2)
            w.setframerate(SR)
            w.writeframes(pcm.tobytes())
        subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', wav, '-c:a', 'libvorbis', '-q:a', '4',
                        os.path.join(out, self.name + '.ogg')], check=True)
        os.remove(wav)
        return {'loop_offset': self.at(self.loop_bar) / SR, 'length': len(m) / SR, 'bpm': self.bpm}


# ====================================================================== i brani
def arrangement(T, prog, hook, lead, drum, bass, pad='pad', arp_pat=(0, 1, 2, 3, 2, 1), lead_g=1.0, lead_oct=0,
                counter=None, counter_inst='pluck', drop_drum=None, intro_drum=True):
    S = T.sec
    i0, i1 = S['intro']
    d0, d1 = S['drop']
    k0, k1 = S['brk']
    u0, u1 = S['build']
    e0, e1 = S['drop2']
    dd = drop_drum or drum
    # INTRO: accordi che si aprono, arpeggio, ritmo leggero nella seconda metà, salita
    T.chords(i0, i1, prog, 'pad', 0.9, cutoff=lambda b: 500 + 400 * (b - i0))
    T.arp(i0 + 4, i1, prog, arp_pat, g=0.7, bright=0.5)
    if intro_drum:
        for b in range(i0 + 4, i1):
            for s in range(2, 16, 4):
                T.put('drums', T.at(b, s), T.hat_s, 0.4)
            T.k_(b, 0, 0.7)
    T.riser(i1 - 2, i1, 0.4)
    T.snare_roll(i1 - 2, i1, 0.45)
    # DROP 1
    T.crash_at(d0)
    T.impact(d0, 0.5)
    T.drums(d0, d1, dd)
    T.bass(d0, d1, prog, bass)
    T.chords(d0, d1, prog, pad, 0.8)
    for rep in range((d1 - d0) // 8):
        T.melody(d0 + rep * 8, hook, lead, lead_g, lead_oct)
        if rep == 1:   # seconda volta: raddoppio all'ottava sopra, più piano
            T.melody(d0 + rep * 8, hook, lead, lead_g * 0.35, lead_oct + 1)
    T.crash_at(d0 + 8, 0.45)
    # PAUSA: accordi morbidi, il tema suonato piano dal pluck, niente cassa
    T.chords(k0, k1, prog, 'keys', 1.0)
    T.chords(k0, k1, prog, 'pad', 0.5, cutoff=lambda b: 1400)
    T.melody(k0, hook, 'pluck' if lead != 'marimba' else 'marimba', 0.7, lead_oct, bus='arp')
    # SALITA: cassa in quarti, filtro che si apre, rullante che accelera, rumore che sale
    T.chords(u0, u1, prog, 'pad', 0.8, cutoff=lambda b: 600 + 500 * (b - u0))
    T.arp(u0, u1, prog, arp_pat, g=0.9, bright=0.3 + 0.1 * 1)
    for b in range(u0, u1 - 1):
        for s in (0, 4, 8, 12):
            T.k_(b, s, 0.8)
    T.bass(u0, u0 + 4, prog, 'offbeat' if bass not in ('wobble', 'reese') else bass, 0.5)
    T.snare_roll(u0 + 4, u1, 0.65)
    T.riser(u0 + 2, u1, 0.6)
    # DROP 2: tutto + contromelodia + arpeggio
    T.crash_at(e0)
    T.impact(e0, 0.6)
    T.drums(e0, e1, dd)
    T.bass(e0, e1, prog, bass)
    T.chords(e0, e1, prog, pad, 0.8)
    for rep in range((e1 - e0) // 8):
        T.melody(e0 + rep * 8, hook, lead, lead_g, lead_oct)
        T.melody(e0 + rep * 8, hook, lead, lead_g * 0.3, lead_oct + 1)
    T.arp(e0, e1, prog, arp_pat, g=0.75, bright=0.8)
    if counter:
        for rep in range((e1 - e0) // 8):
            T.melody(e0 + rep * 8, counter, counter_inst, 0.55, 0, bus='arp', pan=0.35)
    T.crash_at(e0 + 8, 0.45)


def menu():
    T = Track('menu', 124, seed=11)
    T.samples()
    prog = [('Db4', 'maj'), ('Ab3', 'maj'), ('Eb4', 'maj'), ('F3', 'min')]
    hook = ('F5/2 Ab5/2 r/1 Ab5/1 Bb5/2 Ab5/2 F5/2 Eb5/2 F5/2 '
            'Eb5/3 C5/3 Eb5/2 r/2 C5/1 Eb5/1 Ab5/2 G5/2 '
            'G5/2 Bb5/2 r/1 Bb5/1 C6/2 Bb5/2 G5/2 F5/2 Eb5/2 '
            'F5/3 Ab5/3 C6/4 Bb5/2 Ab5/2 G5/2 '
            'F5/2 Ab5/2 r/1 Ab5/1 Bb5/2 Ab5/2 F5/2 Eb5/2 F5/2 '
            'Eb5/3 C5/3 Eb5/2 r/2 C5/1 Eb5/1 Ab5/2 G5/2 '
            'G5/2 Bb5/2 r/1 Bb5/1 C6/2 Bb5/2 G5/2 F5/2 Eb5/2 '
            'F5/4 r/2 C5/1 Eb5/1 F5/8')
    counter = ('r/8 C6/2 Db6/2 C6/4 r/8 Bb5/2 C6/2 Bb5/4 r/8 G5/2 Ab5/2 Bb5/4 r/8 C6/2 Bb5/2 Ab5/4 ' * 2)
    arrangement(T, prog, hook, 'lead_supersaw', 'house', 'offbeat', counter=counter)
    return T


def stazione():
    T = Track('stazione', 150, seed=21)
    T.samples(kick_tail=0.26, snare_tone=200)
    prog = [('E4', 'min'), ('C4', 'maj'), ('G3', 'maj'), ('D4', 'maj')]
    hook = ('E5/1 E5/1 B5/2 E5/1 E5/1 A5/2 G5/2 F#5/2 G5/2 B4/2 '
            'E5/2 G5/2 E5/2 C5/2 D5/2 E5/2 G5/4 '
            'D5/1 D5/1 B5/2 D5/1 D5/1 A5/2 G5/2 F#5/2 D5/2 B4/2 '
            'F#5/2 A5/2 F#5/2 D5/2 E5/2 F#5/2 A5/2 B5/2 '
            'E5/1 E5/1 B5/2 E5/1 E5/1 A5/2 G5/2 F#5/2 G5/2 B4/2 '
            'E5/2 G5/2 E5/2 C5/2 D5/2 E5/2 G5/4 '
            'D5/1 D5/1 B5/2 D5/1 D5/1 A5/2 G5/2 F#5/2 D5/2 B4/2 '
            'F#5/2 A5/2 D6/4 B5/2 A5/2 F#5/4')
    counter = ('B5/4 G5/4 B5/4 E6/4 C6/4 G5/4 C6/4 E6/4 B5/4 G5/4 D6/4 B5/4 A5/4 F#5/4 A5/4 D6/4 ' * 2)
    arrangement(T, prog, hook, 'chip', 'electro', 'octave', arp_pat=(0, 2, 1, 3, 2, 0, 3, 1), lead_g=0.9,
                counter=counter, counter_inst='lead_supersaw')
    return T


def fonderia():
    T = Track('fonderia', 140, seed=31)
    T.samples(kick_tail=0.38, snare_tone=170)
    prog = [('D4', 'min'), ('Bb3', 'maj'), ('G3', 'min'), ('A3', 'maj')]
    hook = ('D5/1 r/1 D5/1 F5/1 r/1 D5/1 A5/2 G5/2 F5/2 E5/2 F5/2 '
            'D5/1 r/1 D5/1 F5/1 r/1 D5/1 Bb5/2 A5/2 F5/2 D5/2 F5/2 '
            'D5/1 r/1 D5/1 G5/1 r/1 D5/1 Bb5/2 A5/2 G5/2 F5/2 G5/2 '
            'E5/2 C#5/2 E5/2 A5/2 G5/2 F5/2 E5/2 C#5/2 '
            'D5/1 r/1 D5/1 F5/1 r/1 D5/1 A5/2 G5/2 F5/2 E5/2 F5/2 '
            'D5/1 r/1 D5/1 F5/1 r/1 D5/1 Bb5/2 A5/2 F5/2 D5/2 F5/2 '
            'D5/1 r/1 D5/1 G5/1 r/1 D5/1 Bb5/2 A5/2 G5/2 F5/2 G5/2 '
            'A5/4 C#6/4 E6/4 A5/4')
    arrangement(T, prog, hook, 'growl', 'four', 'wobble', drop_drum='half', lead_g=0.75, lead_oct=-1)
    # colpi di metallo della fonderia sul 3 dei drop
    n = int(SR * 0.8)
    t = np.arange(n) / SR
    anvil = sum(np.sin(2 * np.pi * f * t) * np.exp(-t * d) for f, d in ((523, 5), (1337, 7), (2210, 9), (3100, 12))) * 0.12
    for sec in ('drop', 'drop2'):
        a, b = T.sec[sec]
        for bar in range(a, b, 2):
            T.put('fx', T.at(bar, 8), anvil, 0.8, 0.65)
    T.mix_args = dict(sc_depth=0.6)
    return T


def ghiacciaio():
    T = Track('ghiacciaio', 138, seed=41)
    T.samples(kick_tail=0.3)
    prog = [('F3', 'maj'), ('G3', 'maj'), ('A3', 'min'), ('A3', 'min'), ('F3', 'maj'), ('G3', 'maj'), ('E3', 'min'), ('A3', 'min')]
    hook = ('A5/3 C6/3 A5/2 G5/3 F5/3 E5/2 '
            'D5/3 G5/3 B5/2 A5/3 G5/3 D5/2 '
            'E5/3 A5/3 C6/2 B5/3 A5/3 E6/2 '
            'E6/6 D6/2 C6/4 B5/4 '
            'A5/3 C6/3 A5/2 G5/3 F5/3 E5/2 '
            'D5/3 G5/3 B5/2 A5/3 G5/3 D5/2 '
            'B5/3 G5/3 E5/2 G5/3 B5/3 E6/2 '
            'C6/6 B5/2 A5/8')
    counter = ('C6/16 D6/16 E6/16 E6/16 C6/16 D6/16 B5/16 C6/16')
    arrangement(T, prog, hook, 'lead_supersaw', 'trance', 'offbeat', pad='gate', arp_pat=(0, 1, 2, 3, 4, 3, 2, 1),
                counter=counter, counter_inst='bell')
    return T


def giungla():
    T = Track('giungla', 174, seed=51, intro=8, drop=16, brk=8, build=8, drop2=32)
    T.samples(kick_tail=0.25, snare_tone=210)
    prog = [('G3', 'min'), ('Eb4', 'maj'), ('Bb3', 'maj'), ('F3', 'maj')]
    hook = ('G5/2 Bb5/2 D6/2 r/2 C6/1 Bb5/1 A5/2 G5/2 D5/2 '
            'Eb5/2 G5/2 Bb5/2 r/2 A5/1 G5/1 F5/2 G5/4 '
            'F5/2 Bb5/2 D6/2 r/2 C6/1 D6/1 F6/2 D6/4 '
            'C6/3 A5/3 F5/2 A5/2 C6/2 Bb5/2 A5/2 '
            'G5/2 Bb5/2 D6/2 r/2 C6/1 Bb5/1 A5/2 G5/2 D5/2 '
            'Eb5/2 G5/2 Bb5/2 r/2 A5/1 G5/1 F5/2 G5/4 '
            'F5/2 Bb5/2 D6/2 r/2 C6/1 D6/1 F6/2 D6/4 '
            'C6/4 D6/4 G5/8')
    counter = ('D5/8 Eb5/8 G5/8 F5/8 D5/8 Bb4/8 C5/8 A4/8 ' * 2)
    arrangement(T, prog, hook, 'marimba', 'four', 'reese', drop_drum='dnb', lead_g=1.1, counter=counter,
                counter_inst='lead_supersaw', arp_pat=(0, 2, 1, 3))
    return T


def citta():
    T = Track('citta', 124, seed=61)
    T.samples(kick_tail=0.34, snare_tone=190)
    prog = [('Eb4', 'min7'), ('Ab3', 'dom7'), ('Db4', 'maj7'), ('Bb3', 'min7')]
    hook = ('Bb5/1 r/1 Db6/2 Bb5/1 Ab5/1 Gb5/2 r/2 Eb5/1 Gb5/1 Ab5/2 Bb5/2 '
            'C6/2 r/1 Ab5/1 C6/2 Eb6/2 Db6/1 C6/1 Ab5/2 Gb5/4 '
            'F5/1 r/1 Ab5/2 F5/1 Eb5/1 Db5/2 r/2 F5/1 Ab5/1 C6/2 Db6/2 '
            'Db6/3 C6/1 Bb5/2 Ab5/2 F5/4 r/4 '
            'Bb5/1 r/1 Db6/2 Bb5/1 Ab5/1 Gb5/2 r/2 Eb5/1 Gb5/1 Ab5/2 Bb5/2 '
            'C6/2 r/1 Ab5/1 C6/2 Eb6/2 Db6/1 C6/1 Ab5/2 Gb5/4 '
            'F5/1 r/1 Ab5/2 F5/1 Eb5/1 Db5/2 r/2 F5/1 Ab5/1 C6/2 Db6/2 '
            'F6/3 Eb6/1 Db6/2 C6/2 Bb5/8')
    arrangement(T, prog, hook, 'funk', 'disco', 'funk', pad='stab', arp_pat=(0, 2, 3, 1), lead_g=0.95)
    return T


SONGS = {'menu': menu, 'stazione': stazione, 'fonderia': fonderia, 'ghiacciaio': ghiacciaio, 'giungla': giungla, 'citta': citta}

if __name__ == '__main__':
    out = sys.argv[1] if len(sys.argv) > 1 else 'assets/music'
    names = sys.argv[2:] or list(SONGS)
    os.makedirs(out, exist_ok=True)
    info_p = os.path.join(out, 'brani.json')
    info = json.load(open(info_p)) if os.path.exists(info_p) else {}
    for nm in names:
        T = SONGS[nm]()
        info[nm] = T.save(out)
        print(nm, info[nm])
    json.dump(info, open(info_p, 'w'), indent=1)
    print('per scripts/music.gd LOOP_AT:', {k: v['loop_offset'] for k, v in info.items()})
