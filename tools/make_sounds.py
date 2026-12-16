#!/usr/bin/env python3
"""Generates the UI sounds in ../sounds (tiny synthesized WAVs). Run it again after editing."""
import math
import struct
import wave
from pathlib import Path

SR = 44100
OUT = Path(__file__).resolve().parent.parent / "sounds"


def voice(freq, dur, vol=0.3, decay=6.0, attack=0.004, overtone=0.25):
    n = int(SR * dur)
    out = []
    for i in range(n):
        t = i / SR
        env = min(1.0, t / attack) * math.exp(-decay * t / dur)
        s = math.sin(2 * math.pi * freq * t) + overtone * math.sin(4 * math.pi * freq * t)
        out.append(vol * env * s)
    return out


def mix(parts):
    total = max(off + len(s) for off, s in parts)
    buf = [0.0] * total
    for off, s in parts:
        for i, v in enumerate(s):
            buf[off + i] += v
    return buf


def save(name, samples):
    peak = max(1e-9, max(abs(v) for v in samples))
    scale = min(1.0, 0.9 / peak)
    with wave.open(str(OUT / name), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, v * scale)) * 32767)) for v in samples))


def at(sec):
    return int(sec * SR)


OUT.mkdir(exist_ok=True)
save("move.wav", voice(1250, 0.06, 0.35, decay=7))
save("select.wav", mix([(0, voice(740, 0.12, 0.3, 6)), (at(0.06), voice(1110, 0.2, 0.3, 6))]))
save("back.wav", mix([(0, voice(660, 0.1, 0.3, 6)), (at(0.06), voice(440, 0.18, 0.3, 6))]))
notes = [196.0, 293.66, 392.0, 587.33, 783.99]
save("startup.wav", mix([(at(0.16 * i), voice(f, 1.9 - 0.16 * i, 0.22, decay=4.5, attack=0.02, overtone=0.35))
                         for i, f in enumerate(notes)]))
print("wrote", sorted(p.name for p in OUT.glob("*.wav")))
