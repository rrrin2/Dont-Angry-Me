#!/usr/bin/env python3
"""Generates the game's music loops and sound effects (no outside files needed)."""
import math
import os
import random
import struct
import wave

SR = 22050
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "audio")
rnd = random.Random(7)
TAU = math.pi * 2


def buf(sec):
    return [0.0] * int(SR * sec)


def mix(b, t, smp, vol=1.0):
    s = int(t * SR)
    for i in range(max(0, min(len(smp), len(b) - s))):
        b[s + i] += smp[i] * vol


def midi(m):
    return 440.0 * 2 ** ((m - 69) / 12.0)


def note(f, dur, kind="tri", vol=1.0, rel=0.06, vib=0.0):
    n = int(dur * SR)
    out, ph = [], 0.0
    an, rn = int(0.005 * SR), max(1, int(rel * SR))
    for i in range(n):
        ph += f * (1 + vib * math.sin(TAU * 5.5 * i / SR)) / SR
        x = ph % 1.0
        if kind == "sq":
            v = 1.0 if x < 0.5 else -1.0
        elif kind == "saw":
            v = 2 * x - 1
        elif kind == "sin":
            v = math.sin(TAU * x)
        else:
            v = 1 - 4 * abs(x - 0.5)
        e = min(1.0, i / max(1, an), (n - i) / rn)
        out.append(v * e * vol)
    return out


def pluck(f, dur, bright=0.45):
    n = int(dur * SR)
    period = max(2, int(SR / f))
    ring = [rnd.uniform(-1, 1) for _ in range(period)]
    out = []
    for i in range(n):
        v = ring[i % period]
        ring[i % period] = (v * (1 - bright) + ring[(i + 1) % period] * bright) * 0.996
        out.append(v * min(1.0, (n - i) / (0.05 * SR)))
    return out


def kick():
    out, ph = [], 0.0
    for i in range(int(0.26 * SR)):
        t = i / SR
        ph += (45 + 110 * math.exp(-t * 28)) / SR
        out.append(math.sin(TAU * ph) * math.exp(-t * 11))
    return out


def snare():
    return [(rnd.uniform(-1, 1) * 0.8 + 0.4 * math.sin(TAU * 190 * i / SR)) * math.exp(-i / SR * 22) for i in range(int(0.2 * SR))]


def hat(length=0.05):
    out, prev = [], 0.0
    for i in range(int(length * SR)):
        w = rnd.uniform(-1, 1)
        out.append((w - prev) * math.exp(-i / SR * 70))
        prev = w
    return out


def tabla(low=True):
    out, ph = [], 0.0
    for i in range(int(0.32 * SR)):
        t = i / SR
        if low:
            ph += (85 + 60 * math.exp(-t * 18)) / SR
            out.append(math.sin(TAU * ph) * math.exp(-t * 9))
        else:
            ph += 520 / SR
            out.append((math.sin(TAU * ph) + 0.4 * math.sin(TAU * ph * 2.7)) * math.exp(-t * 30))
    return out


def power_chord(f, dur, mute=True):
    out, p1, p2, p3 = [], 0.0, 0.0, 0.0
    for i in range(int(dur * SR)):
        p1 += f / SR
        p2 += f * 1.498 / SR
        p3 += f * 2.0 / SR
        x = (2 * (p1 % 1) - 1) + (2 * (p2 % 1) - 1) * 0.8 + (2 * (p3 % 1) - 1) * 0.4
        out.append(math.tanh(x * 3.5) * math.exp(-i / SR * (14 if mute else 2.5)) * 0.5)
    return out


def sweep(f0, f1, dur, kind="sin", decay=6.0):
    n = int(dur * SR)
    out, ph = [], 0.0
    for i in range(n):
        t = i / n
        ph += (f0 + (f1 - f0) * t) / SR
        x = ph % 1
        v = math.sin(TAU * x) if kind == "sin" else (1.0 if x < 0.5 else -1.0)
        out.append(v * math.exp(-t * decay))
    return out


def noise(dur, decay=10.0):
    return [rnd.uniform(-1, 1) * math.exp(-i / SR * decay) for i in range(int(dur * SR))]


def write(name, b, peak=0.85):
    m = max(1e-6, max(abs(v) for v in b))
    g = peak / m
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, v * g)) * 32000)) for v in b))


def music_home():
    beat = 60.0 / 112
    bars = 8
    b = buf(bars * 4 * beat + 0.4)
    scale = [60, 61, 64, 65, 67, 68, 71, 72, 73, 76]
    phrase = [4, 3, 4, 6, 7, 6, 4, 3, 2, 3, 4, 2, 1, 0, 1, 2, 4, 6, 7, 9, 8, 7, 6, 4, 3, 4, 3, 2, 1, 2, 0, 0]
    for i in range(bars * 8):
        if i % 16 != 15:
            mix(b, i * beat / 2, pluck(midi(scale[phrase[i % 32]] + 12), beat * 0.9), 0.55)
    bass = [48, 48, 53, 55, 48, 52, 53, 55]
    for bar in range(bars):
        for k in range(4):
            mix(b, (bar * 4 + k) * beat, note(midi(bass[bar] - 12 + (7 if k % 2 else 0)), beat * 0.8, "tri", 0.5, 0.1))
    for i in range(bars * 8):
        t = i * beat / 2
        mix(b, t, tabla(i % 4 in (0, 3)), 0.7 if i % 4 == 0 else 0.4)
        mix(b, t, hat(), 0.25)
    return b[: int(bars * 4 * beat * SR)]


def music_kombat():
    beat = 60.0 / 168
    bars = 8
    b = buf(bars * 4 * beat + 0.5)
    riff = [40, 40, 40, 43, 40, 40, 45, 43, 40, 40, 40, 46, 45, 43, 41, 43]
    for bar in range(bars):
        for i in range(8):
            m = riff[(bar % 2) * 8 + i] + (2 if bar >= 6 else 0)
            mix(b, (bar * 4 + i * 0.5) * beat, power_chord(midi(m), beat * 0.5, i % 4 != 0))
        for i in range(16):
            t = (bar * 4 + i * 0.25) * beat
            if i % 2 == 0 or bar % 2 == 1:
                mix(b, t, kick(), 0.9)
            if i % 8 == 4:
                mix(b, t, snare(), 0.85)
            mix(b, t, hat(0.03), 0.3)
    lead = [76, 74, 76, 79, 76, 74, 71, 74]
    for bar in range(4, 8):
        for i in range(8):
            mix(b, (bar * 4 + i * 0.5) * beat, note(midi(lead[i]), beat * 0.45, "saw", 0.18, vib=0.006))
    return b[: int(bars * 4 * beat * SR)]


def music_run():
    beat = 60.0 / 146
    bars = 8
    b = buf(bars * 4 * beat + 0.4)
    mel = [72, 74, 76, 79, 76, 74, 72, 69, 72, 74, 76, 74, 72, 69, 67, 69]
    for i in range(bars * 8):
        mix(b, i * beat / 2, note(midi(mel[i % 16] + (2 if (i // 32) % 2 else 0)), beat * 0.42, "sq", 0.16, 0.04))
    for bar in range(bars):
        root = [45, 45, 41, 43][bar % 4]
        for k in range(8):
            mix(b, (bar * 4 + k * 0.5) * beat, note(midi(root), beat * 0.4, "saw", 0.3, 0.03))
            mix(b, (bar * 4 + k * 0.5) * beat, hat(), 0.3)
        for k in range(4):
            mix(b, (bar * 4 + k) * beat, kick(), 0.8)
            if k % 2:
                mix(b, (bar * 4 + k) * beat, snare(), 0.6)
    return b[: int(bars * 4 * beat * SR)]


def sfx():
    write("sfx_click", sweep(900, 1300, 0.05, "sin", 3))
    b = buf(0.3)
    mix(b, 0, note(988, 0.08, "sq", 0.5))
    mix(b, 0.07, note(1319, 0.2, "sq", 0.5, 0.15))
    write("sfx_coin", b)
    b = buf(0.35)
    mix(b, 0, sweep(260, 60, 0.3, "sin", 4))
    mix(b, 0, noise(0.08, 40), 0.7)
    write("sfx_bonk", b)
    smp = noise(0.35, 4)
    out, lp = [], 0.0
    for i, v in enumerate(smp):
        a = 0.05 + 0.5 * math.sin(math.pi * i / len(smp))
        lp += (v - lp) * a
        out.append(lp * math.sin(math.pi * i / len(smp)))
    write("sfx_whoosh", out)
    b = buf(0.4)
    for k in range(12):
        mix(b, k * 0.028, sweep(rnd.uniform(500, 1600), rnd.uniform(200, 900), 0.03, "sq", 2), 0.5)
    write("sfx_zap", b)
    b = buf(0.3)
    mix(b, 0, kick())
    mix(b, 0, noise(0.12, 25), 0.8)
    write("sfx_hit", b)
    b = buf(1.0)
    for k, m in enumerate([72, 76, 79, 84]):
        mix(b, k * 0.12, note(midi(m), 0.35, "sq", 0.35, 0.2))
    write("sfx_win", b)
    b = buf(1.0)
    for k, m in enumerate([67, 63, 60]):
        mix(b, k * 0.2, note(midi(m), 0.3, "tri", 0.6, 0.2, 0.02))
    write("sfx_lose", b)
    write("sfx_power", sweep(300, 1500, 0.4, "sq", 2))
    write("sfx_pop", sweep(500, 1000, 0.08, "sin", 4))
    b = buf(0.7)
    for k, m in enumerate([79, 84, 88]):
        mix(b, k * 0.07, note(midi(m), 0.4, "sin", 0.6, 0.3))
    write("sfx_heal", b)
    write("sfx_boing", sweep(180, 520, 0.35, "sin", 3))
    write("sfx_miss", sweep(400, 250, 0.15, "sin", 5))
    write("sfx_flap", sweep(300, 700, 0.12, "sin", 6))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    write("music_home", music_home(), 0.6)
    write("music_kombat", music_kombat(), 0.6)
    write("music_run", music_run(), 0.6)
    sfx()
    print("Audio ready:", len(os.listdir(OUT)), "files")
