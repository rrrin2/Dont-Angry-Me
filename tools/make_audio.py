#!/usr/bin/env python3
"""Generates the game's music loops and sound effects (no outside files needed)."""
import math, os, random, struct, wave

SR = 22050
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'assets', 'audio')
os.makedirs(OUT, exist_ok=True)
rnd = random.Random(7)
TAU = math.pi * 2


def buf(sec):
    return [0.0] * int(SR * sec)


def mix(b, start_sec, smp, vol=1.0):
    s = int(start_sec * SR)
    n = min(len(smp), len(b) - s)
    for i in range(max(0, n)):
        b[s + i] += smp[i] * vol


def env(n, a=0.005, r=0.08, sustain=1.0):
    out = []
    an, rn = max(1, int(a * SR)), max(1, int(r * SR))
    for i in range(n):
        if i < an:
            v = i / an
        elif i > n - rn:
            v = max(0.0, (n - i) / rn) * sustain
        else:
            v = sustain
        out.append(v)
    return out


def osc(freq, dur, kind='sine', vib=0.0):
    n = int(dur * SR)
    out, ph = [], 0.0
    for i in range(n):
        f = freq * (1 + vib * math.sin(TAU * 5.5 * i / SR))
        ph += f / SR
        x = ph % 1.0
        if kind == 'sine':
            v = math.sin(TAU * x)
        elif kind == 'square':
            v = 1.0 if x < 0.5 else -1.0
        elif kind == 'saw':
            v = 2 * x - 1
        else:
            v = 1 - 4 * abs(x - 0.5)
        out.append(v)
    return out


def note(freq, dur, kind='triangle', vol=1.0, a=0.005, r=0.06, vib=0.0):
    o = osc(freq, dur, kind, vib)
    e = env(len(o), a, r)
    return [o[i] * e[i] * vol for i in range(len(o))]


def pluck(freq, dur, bright=0.5):
    n = int(dur * SR)
    period = max(2, int(SR / freq))
    ring = [rnd.uniform(-1, 1) for _ in range(period)]
    out = []
    for i in range(n):
        v = ring[i % period]
        nxt = ring[(i + 1) % period]
        ring[i % period] = (v * (1 - bright) + nxt * bright) * 0.996
        out.append(v)
    e = env(n, 0.001, 0.05)
    return [out[i] * e[i] for i in range(n)]


def kick(vol=1.0):
    n = int(0.28 * SR)
    out, ph = [], 0.0
    for i in range(n):
        t = i / SR
        f = 45 + 110 * math.exp(-t * 28)
        ph += f / SR
        out.append(math.sin(TAU * ph) * math.exp(-t * 11) * vol)
    return out


def snare(vol=1.0):
    n = int(0.2 * SR)
    return [(rnd.uniform(-1, 1) * 0.8 + 0.4 * math.sin(TAU * 190 * i / SR)) * math.exp(-i / SR * 22) * vol for i in range(n)]


def hat(vol=1.0, length=0.05):
    n = int(length * SR)
    out, prev = [], 0.0
    for i in range(n):
        w = rnd.uniform(-1, 1)
        out.append((w - prev) * math.exp(-i / SR * 70) * vol)
        prev = w
    return out


def tabla(low=True, vol=1.0):
    n = int(0.35 * SR)
    out, ph = [], 0.0
    for i in range(n):
        t = i / SR
        if low:
            f = 85 + 60 * math.exp(-t * 18)
            v = math.sin(TAU * ph) * math.exp(-t * 9)
        else:
            f = 520
            v = (math.sin(TAU * ph) + 0.4 * math.sin(TAU * ph * 2.7)) * math.exp(-t * 30)
        ph += f / SR
        out.append(v * vol)
    return out


def power_chord(freq, dur, vol=1.0, mute=True):
    n = int(dur * SR)
    out, p1, p2, p3 = [], 0.0, 0.0, 0.0
    for i in range(n):
        p1 += freq / SR
        p2 += freq * 1.498 / SR
        p3 += freq * 2.0 / SR
        x = (2 * (p1 % 1) - 1) + (2 * (p2 % 1) - 1) * 0.8 + (2 * (p3 % 1) - 1) * 0.4
        x = math.tanh(x * 3.5)
        decay = math.exp(-i / SR * (14 if mute else 2.5))
        out.append(x * decay * vol)
    return out


def write(name, b, peak=0.85):
    m = max(1e-6, max(abs(v) for v in b))
    g = peak / m
    with wave.open(os.path.join(OUT, name + '.wav'), 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(b''.join(struct.pack('<h', int(max(-1, min(1, v * g)) * 32000)) for v in b))


def midi(m):
    return 440.0 * 2 ** ((m - 69) / 12.0)


def music_home():
    bpm = 112
    beat = 60.0 / bpm
    bars = 8
    b = buf(bars * 4 * beat + 0.4)
    # playful "Dhaka bazaar" melody, Bhairav-flavoured scale
    scale = [60, 61, 64, 65, 67, 68, 71, 72, 73, 76]
    phrase = [4, 3, 4, 6, 7, 6, 4, 3, 2, 3, 4, 2, 1, 0, 1, 2,
              4, 6, 7, 9, 8, 7, 6, 4, 3, 4, 3, 2, 1, 2, 0, 0]
    for i in range(bars * 8):
        deg = phrase[i % len(phrase)]
        t = i * beat / 2
        if i % 16 == 15:
            continue
        mix(b, t, pluck(midi(scale[deg] + 12), beat * 0.9, 0.45), 0.55)
    bass = [48, 48, 53, 55, 48, 52, 53, 55]
    for bar in range(bars):
        root = bass[bar % len(bass)]
        for k in range(4):
            mix(b, (bar * 4 + k) * beat, note(midi(root - 12 + (7 if k % 2 else 0)), beat * 0.8, 'triangle', 0.5, r=0.1))
    for i in range(bars * 8):
        t = i * beat / 2
        if i % 4 == 0:
            mix(b, t, tabla(True), 0.75)
        elif i % 4 == 3:
            mix(b, t, tabla(True), 0.45)
        else:
            mix(b, t, tabla(False), 0.35)
        mix(b, t, hat(0.25), 1.0)
    return b[:int(bars * 4 * beat * SR)]


def music_kombat():
    bpm = 168
    beat = 60.0 / bpm
    bars = 8
    b = buf(bars * 4 * beat + 0.5)
    riff = [40, 40, 40, 43, 40, 40, 45, 43, 40, 40, 40, 46, 45, 43, 41, 43]
    for bar in range(bars):
        for i in range(8):
            t = (bar * 4 + i * 0.5) * beat
            m = riff[(bar % 2) * 8 + i]
            if bar >= 6:
                m += 2
            mix(b, t, power_chord(midi(m), beat * 0.5, 0.5, mute=(i % 4 != 0)), 1.0)
        for i in range(16):
            t = (bar * 4 + i * 0.25) * beat
            if i % 2 == 0 or bar % 2 == 1:
                mix(b, t, kick(), 0.9)
            if i % 8 == 4:
                mix(b, t, snare(), 0.85)
            mix(b, t, hat(0.3, 0.03), 1.0)
    lead = [76, 74, 76, 79, 76, 74, 71, 74]
    for bar in range(4, 8):
        for i in range(8):
            mix(b, (bar * 4 + i * 0.5) * beat, note(midi(lead[i]), beat * 0.45, 'saw', 0.18, vib=0.006), 1.0)
    return b[:int(bars * 4 * beat * SR)]


def music_run():
    bpm = 146
    beat = 60.0 / bpm
    bars = 8
    b = buf(bars * 4 * beat + 0.4)
    mel = [72, 74, 76, 79, 76, 74, 72, 69, 72, 74, 76, 74, 72, 69, 67, 69]
    for i in range(bars * 8):
        t = i * beat / 2
        mix(b, t, note(midi(mel[i % 16] + (2 if (i // 32) % 2 else 0)), beat * 0.42, 'square', 0.16, r=0.04), 1.0)
    for bar in range(bars):
        root = [45, 45, 41, 43][bar % 4]
        for k in range(8):
            mix(b, (bar * 4 + k * 0.5) * beat, note(midi(root), beat * 0.4, 'saw', 0.3, r=0.03), 1.0)
        for k in range(4):
            mix(b, (bar * 4 + k) * beat, kick(), 0.8)
            if k % 2 == 1:
                mix(b, (bar * 4 + k) * beat, snare(), 0.6)
        for k in range(8):
            mix(b, (bar * 4 + k * 0.5) * beat, hat(0.3), 1.0)
    return b[:int(bars * 4 * beat * SR)]


def sweep(f0, f1, dur, kind='sine', vol=1.0, decay=6.0):
    n = int(dur * SR)
    out, ph = [], 0.0
    for i in range(n):
        t = i / n
        f = f0 + (f1 - f0) * t
        ph += f / SR
        x = ph % 1
        v = math.sin(TAU * x) if kind == 'sine' else (1.0 if x < 0.5 else -1.0)
        out.append(v * math.exp(-t * decay) * vol)
    return out


def noise(dur, decay=10.0, vol=1.0):
    n = int(dur * SR)
    return [rnd.uniform(-1, 1) * math.exp(-i / SR * decay) * vol for i in range(n)]


def sfx():
    write('sfx_click', sweep(900, 1300, 0.05, 'sine', 1.0, 3))
    b = buf(0.3)
    mix(b, 0, note(988, 0.08, 'square', 0.5))
    mix(b, 0.07, note(1319, 0.2, 'square', 0.5, r=0.15))
    write('sfx_coin', b)
    b = buf(0.35)
    mix(b, 0, sweep(260, 60, 0.3, 'sine', 1.0, 4))
    mix(b, 0, noise(0.08, 40, 0.7))
    write('sfx_bonk', b)
    b = buf(0.4)
    smp = noise(0.35, 4, 1.0)
    out, lp = [], 0.0
    for i, v in enumerate(smp):
        a = 0.05 + 0.5 * math.sin(math.pi * i / len(smp))
        lp += (v - lp) * a
        out.append(lp * math.sin(math.pi * i / len(smp)))
    write('sfx_whoosh', out)
    b = buf(0.4)
    for k in range(12):
        mix(b, k * 0.028, sweep(rnd.uniform(500, 1600), rnd.uniform(200, 900), 0.03, 'square', 0.5, 2))
    write('sfx_zap', b)
    b = buf(0.3)
    mix(b, 0, kick(1.0))
    mix(b, 0, noise(0.12, 25, 0.8))
    write('sfx_hit', b)
    b = buf(1.0)
    for k, m in enumerate([72, 76, 79, 84]):
        mix(b, k * 0.12, note(midi(m), 0.35, 'square', 0.35, r=0.2))
    write('sfx_win', b)
    b = buf(1.0)
    for k, m in enumerate([67, 63, 60]):
        mix(b, k * 0.2, note(midi(m), 0.3, 'triangle', 0.6, r=0.2, vib=0.02))
    write('sfx_lose', b)
    write('sfx_power', sweep(300, 1500, 0.4, 'square', 0.6, 2))
    write('sfx_pop', sweep(500, 1000, 0.08, 'sine', 1.0, 4))
    b = buf(0.7)
    for k, m in enumerate([79, 84, 88]):
        mix(b, k * 0.07, note(midi(m), 0.4, 'sine', 0.6, r=0.3))
    write('sfx_heal', b)
    write('sfx_boing', sweep(180, 520, 0.35, 'sine', 1.0, 3))
    write('sfx_miss', sweep(400, 250, 0.15, 'triangle' if False else 'sine', 0.7, 5))


if __name__ == '__main__':
    write('music_home', music_home(), 0.6)
    write('music_kombat', music_kombat(), 0.6)
    write('music_run', music_run(), 0.6)
    sfx()
    print('Audio ready:', len(os.listdir(OUT)), 'files')
