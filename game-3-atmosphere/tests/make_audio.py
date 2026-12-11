"""Generates every sound and music loop of Fristlos into assets/audio/.

All audio is synthesised here from sine/noise oscillators: no samples, no
third-party material, so the files are our own work and free to use for the
university submission and itch.io (see assets/audio/LICENSE.txt).
Standard library only. Run from game-3-atmosphere/:  python tests/make_audio.py
Output: 22.05 kHz mono 16-bit WAV; Godot compresses them on import (QOA).
"""
import array
import math
import os
import random
import wave

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
random.seed(105)


def note(name):
    """'A4' -> Hz."""
    names = {"C": -9, "D": -7, "E": -5, "F": -4, "G": -2, "A": 0, "B": 2}
    n = names[name[0]]
    rest = name[1:]
    if rest.startswith("#"):
        n += 1
        rest = rest[1:]
    elif rest.startswith("b"):
        n -= 1
        rest = rest[1:]
    return 440.0 * 2 ** ((n + (int(rest) - 4) * 12) / 12)


def buf(seconds):
    return [0.0] * int(seconds * SR)


def add(dst, src, at, gain=1.0, wrap=False):
    start = int(at * SR)
    n = len(dst)
    for i, v in enumerate(src):
        j = start + i
        if j >= n:
            if not wrap:
                break
            j %= n
        dst[j] += v * gain


def env(i, n, attack, release_shape=4.0):
    t = i / SR
    a = min(1.0, t / attack) if attack > 0 else 1.0
    return a * math.exp(-release_shape * i / n)


def tone(freq, seconds, wave_kind="sine", decay=4.0, attack=0.004, glide=None, vibrato=0.0):
    n = int(seconds * SR)
    out = [0.0] * n
    phase = 0.0
    for i in range(n):
        f = freq
        if glide:
            f = freq + (glide - freq) * (i / n)
        if vibrato:
            f *= 1.0 + vibrato * math.sin(2 * math.pi * 5.0 * i / SR)
        phase += 2 * math.pi * f / SR
        if wave_kind == "sine":
            s = math.sin(phase)
        elif wave_kind == "tri":
            s = 2 / math.pi * math.asin(math.sin(phase))
        elif wave_kind == "square":
            s = 0.6 if math.sin(phase) >= 0 else -0.6
        elif wave_kind == "keys":   # soft electric piano: fundamental + bell partial
            s = math.sin(phase) + 0.25 * math.sin(2 * phase) * math.exp(-8 * i / SR) + 0.08 * math.sin(3 * phase)
        else:
            s = math.sin(phase)
        out[i] = s * env(i, n, attack, decay)
    return out


def noise(seconds, decay=8.0, attack=0.002, lowpass=1.0):
    n = int(seconds * SR)
    out = [0.0] * n
    y = 0.0
    for i in range(n):
        y += lowpass * (random.uniform(-1, 1) - y)
        out[i] = y * env(i, n, attack, decay)
    return out


def kick(seconds=0.32, top=110.0, bottom=42.0):
    n = int(seconds * SR)
    out = [0.0] * n
    phase = 0.0
    for i in range(n):
        f = bottom + (top - bottom) * math.exp(-i / (0.035 * SR))
        phase += 2 * math.pi * f / SR
        out[i] = math.sin(phase) * math.exp(-5.0 * i / n)
    return out


def snare(seconds=0.22, gain_tone=0.4):
    body = tone(185, seconds, decay=10)
    rattle = noise(seconds, decay=9, lowpass=0.55)
    return [b * gain_tone + r * 0.7 for b, r in zip(body, rattle)]


def hat(seconds=0.05):
    out = noise(seconds, decay=12, lowpass=1.0)
    # crude high-pass: difference of neighbours
    return [out[i] - (out[i - 1] if i else 0.0) for i in range(len(out))]


def lowpass(samples, amount):
    y = 0.0
    out = [0.0] * len(samples)
    for i, v in enumerate(samples):
        y += amount * (v - y)
        out[i] = y
    return out


def loop_lowpass(samples, amount):
    """Low-pass for a loop: filter two copies and keep the second, so the
    filter state at the start equals the one at the end (no click)."""
    return lowpass(samples + samples, amount)[len(samples):]


def save(name, samples, peak=0.85):
    m = max(1e-6, max(abs(v) for v in samples))
    scale = peak / m * 32767
    data = array.array("h", (int(max(-32767, min(32767, v * scale))) for v in samples))
    os.makedirs(OUT, exist_ok=True)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())
    print("%-14s %5.2f s" % (name, len(samples) / SR))


# --- Music --------------------------------------------------------------------

def music_campus():
    """Calm lo-fi loop for menu and walking around: 78 bpm, 8 bars,
    Am7 - Fmaj7 - Cmaj7 - G6, soft keys, round bass, lazy drums, vinyl hiss."""
    bpm = 78
    beat = 60 / bpm
    bars = 8
    out = buf(bars * 4 * beat)
    chords = [
        ["A3", "C4", "E4", "G4"], ["F3", "A3", "C4", "E4"],
        ["C4", "E4", "G4", "B4"], ["G3", "B3", "D4", "E4"],
    ]
    roots = ["A2", "F2", "C2", "G2"]
    for bar in range(bars):
        ch = chords[(bar // 2) % 4]
        t0 = bar * 4 * beat
        for hit, length in ((0.0, 1.6), (2.5, 1.4)):
            for k, nm in enumerate(ch):
                strum = k * 0.018
                add(out, tone(note(nm), length * beat + 0.8, "keys", decay=3.0, attack=0.01), t0 + hit * beat + strum, 0.16, wrap=True)
        root = note(roots[(bar // 2) % 4])
        add(out, tone(root, 1.4 * beat, "tri", decay=2.5, attack=0.01), t0, 0.42, wrap=True)
        add(out, tone(root, 0.9 * beat, "tri", decay=3.0, attack=0.01), t0 + 2.5 * beat, 0.32, wrap=True)
        # little melody on every second bar
        if bar % 2 == 1:
            mel = ch[3]
            add(out, tone(note(mel) * 2, 0.9 * beat, "sine", decay=4, attack=0.01, vibrato=0.004), t0 + 1.5 * beat, 0.08, wrap=True)
            add(out, tone(note(ch[2]) * 2, 1.4 * beat, "sine", decay=3, attack=0.01, vibrato=0.004), t0 + 2.0 * beat, 0.07, wrap=True)
        # drums, slightly swung
        add(out, kick(), t0, 0.55, wrap=True)
        add(out, kick(), t0 + 2.5 * beat, 0.45, wrap=True)
        add(out, snare(), t0 + 1 * beat, 0.22, wrap=True)
        add(out, snare(), t0 + 3 * beat, 0.22, wrap=True)
        for e in range(8):
            swing = 0.06 * beat if e % 2 else 0.0
            add(out, hat(), t0 + e * 0.5 * beat + swing, 0.10 if e % 2 else 0.14, wrap=True)
    hiss = noise(len(out) / SR, decay=0.0, lowpass=0.25)
    out = [o + h * 0.012 for o, h in zip(out, hiss)]
    return loop_lowpass(out, 0.45)


def music_focus():
    """Driving loop for minigames: 112 bpm, 8 bars, Dm - Bb - F - C,
    16th-note pluck arpeggio, bass on eighths, four-on-the-floor."""
    bpm = 112
    beat = 60 / bpm
    bars = 8
    out = buf(bars * 4 * beat)
    chords = [["D4", "F4", "A4", "D5"], ["Bb3", "D4", "F4", "Bb4"],
              ["F3", "A3", "C4", "F4"], ["C4", "E4", "G4", "C5"]]
    roots = ["D2", "Bb1", "F2", "C2"]
    pattern = [0, 1, 2, 3, 2, 1, 0, 2, 1, 3, 2, 1, 0, 1, 2, 3]
    for bar in range(bars):
        ch = chords[bar % 4]
        t0 = bar * 4 * beat
        for s, k in enumerate(pattern):
            add(out, tone(note(ch[k]), 0.25 * beat + 0.15, "tri", decay=9, attack=0.002), t0 + s * 0.25 * beat, 0.13, wrap=True)
        root = note(roots[bar % 4])
        for e in range(8):
            add(out, tone(root * (2 if e % 2 else 1), 0.45 * beat, "square", decay=6, attack=0.003), t0 + e * 0.5 * beat, 0.16, wrap=True)
        for q in range(4):
            add(out, kick(0.25, 130, 48), t0 + q * beat, 0.6, wrap=True)
            add(out, hat(0.04), t0 + (q + 0.5) * beat, 0.16, wrap=True)
        add(out, snare(0.18, 0.3), t0 + 1 * beat, 0.25, wrap=True)
        add(out, snare(0.18, 0.3), t0 + 3 * beat, 0.25, wrap=True)
        if bar == bars - 1:   # small fill into the loop
            for f in range(4):
                add(out, snare(0.12, 0.3), t0 + (3 + f * 0.25) * beat, 0.15 + 0.04 * f, wrap=True)
    return loop_lowpass(out, 0.6)


# --- Sounds -------------------------------------------------------------------

def seq(notes, step, kind="tri", length=None, decay=6.0, gain=1.0):
    total = step * (len(notes) - 1) + (length or step) + 0.05
    out = buf(total)
    for i, nm in enumerate(notes):
        f = note(nm) if isinstance(nm, str) else nm
        add(out, tone(f, length or step, kind, decay=decay), i * step, gain)
    return out


def sounds():
    s = {}
    s["click"] = tone(880, 0.05, "sine", decay=8, glide=620)
    s["open"] = seq(["E5", "B5"], 0.06, "sine", 0.09, decay=6)
    s["close"] = seq(["B5", "E5"], 0.06, "sine", 0.09, decay=6)
    ding = buf(0.6)
    add(ding, tone(note("E6"), 0.5, "sine", decay=6), 0.0, 0.6)
    add(ding, tone(note("A6"), 0.45, "sine", decay=6), 0.09, 0.5)
    add(ding, tone(note("A6") * 2.01, 0.2, "sine", decay=10), 0.09, 0.1)
    s["message"] = ding
    s["good"] = seq(["E5", "B5"], 0.07, "tri", 0.12, decay=5)
    s["bad"] = tone(150, 0.2, "square", decay=5, glide=95)
    s["note"] = seq(["C6", "E6", "G6", "C7"], 0.045, "sine", 0.16, decay=7, gain=0.8)
    s["finish"] = seq(["C5", "E5", "G5", "C6"], 0.11, "tri", 0.5, decay=3.5)
    s["fail"] = seq(["G4", "Eb4", "C4"], 0.22, "tri", 0.4, decay=3.0)
    wh = noise(0.45, decay=0.0, lowpass=0.12)
    n = len(wh)
    s["whoosh"] = [v * math.sin(math.pi * i / n) ** 2 for i, v in enumerate(wh)]
    st = buf(0.3)
    add(st, kick(0.25, 90, 40), 0.0, 1.0)
    add(st, noise(0.08, decay=14, lowpass=0.5), 0.0, 0.6)
    s["stamp"] = st
    s["tick"] = tone(1500, 0.03, "sine", decay=14)
    s["step_in"] = seq(["G4", "C5", "E5"], 0.08, "sine", 0.2, decay=5)
    return s


if __name__ == "__main__":
    save("music_campus", music_campus(), peak=0.7)
    save("music_focus", music_focus(), peak=0.7)
    for name, data in sounds().items():
        save("sfx_" + name, data)
