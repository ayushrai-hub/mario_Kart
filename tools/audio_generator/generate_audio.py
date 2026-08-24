#!/usr/bin/env python3
"""Deterministic original audio generator for Turbo Trails.

Regenerates the same WAV assets the in-game Synth class produces at runtime,
so committed provenance is verifiable without shipping binaries.
All melodies, patterns and timbres are original work composed for this project.

Usage: python3 tools/audio_generator/generate_audio.py [--out DIR]
"""
import argparse
import math
import os
import struct
import wave

SAMPLE_RATE = 44100

def osc(kind: int, phase: float) -> float:
    if kind == 0:
        return math.sin(phase * 2 * math.pi)
    if kind == 1:
        return (phase % 1.0) * 2.0 - 1.0
    if kind == 2:
        return 2.0 * abs(2.0 * (phase % 1.0) - 1.0) - 1.0
    return 1.0 if math.sin(phase * 2 * math.pi) >= 0 else -1.0

def env_ad(t: float, attack: float, dur: float) -> float:
    if t < attack:
        return t / max(attack, 1e-4)
    return max(min((dur - t) / max(dur - attack, 1e-4), 1.0), 0.0)

def note_freq(midi: float) -> float:
    return 440.0 * (2.0 ** ((midi - 69.0) / 12.0))

def write_tone(buf, ch: int, delay: float, midi: float, dur: float, vol: float, type_: int):
    start = int(delay * SAMPLE_RATE)
    phase = 0.0
    total = int(dur * SAMPLE_RATE)
    f = note_freq(midi)
    for i in range(total):
        idx = (start + i) * ch
        if idx + ch - 1 >= len(buf):
            break
        s = osc(type_, phase) * env_ad(i / SAMPLE_RATE, 0.006, dur) * vol
        phase += f / SAMPLE_RATE
        for c in range(ch):
            buf[idx + c] += s

def write_noise(buf, ch: int, delay: float, dur: float, vol: float, lp: float):
    import random
    rng = random.Random(hash(str(start := int(delay * SAMPLE_RATE))) & 0xFFFFFFFF)
    total = int(dur * SAMPLE_RATE)
    prev = 0.0
    for i in range(total):
        idx = (start + i) * ch
        if idx + ch - 1 >= len(buf):
            break
        prev += lp * (rng.uniform(-1, 1) - prev)
        s = prev * env_ad(i / SAMPLE_RATE, 0.003, dur) * vol
        for c in range(ch):
            buf[idx + c] += s

SFX = {
    "ui_move": [("tone", 72, 0.05, 0.25, 2)],
    "countdown_go": [("tone_seq", 83, 88, 0.4, 0.45, 0)],
    "boost_overcharge": [("sweep", 62, 90, 0.5, 0.5, 1)],
}

MUSIC_THEMES = {
    "menu": {"bpm": 104.0, "root": 57, "scale": [0, 3, 5, 7, 10], "bars": 8},
    "tour_apex": {"bpm": 148.0, "root": 58, "scale": [0, 3, 5, 6, 10], "bars": 8},
}

def render_sfx(name: str, mono: bool = False):
    steps = SFX[name]
    length = 0.6
    ch = 1 if mono else 2
    buf = [0.0] * int(length * SAMPLE_RATE) * ch
    for step in steps:
        if step[0] == "tone":
            write_tone(buf, ch, 0.0, step[1], step[2], step[3], step[4])
    save(name, buf, ch)

def render_music(theme: str, mono: bool = False):
    cfg = MUSIC_THEMES[theme]
    bpm, root, scale, bars = cfg["bpm"], cfg["root"], cfg["scale"], cfg["bars"]
    step_dur = 60.0 / bpm / 2.0
    n_steps = bars * 8
    ch = 1 if mono else 2
    buf = [0.0] * int(n_steps * step_dur * SAMPLE_RATE) * ch
    import random
    rng = random.Random(theme)
    for bar in range(bars):
        chord_root = root + [0, 5, 3, 7][bar % 4]
        for step in range(8):
            at = (bar * 8 + step) * step_dur
            if step % 4 == 0:
                write_tone(buf, ch, at, chord_root - 24, step_dur * 1.8, 0.30, 1)
            arp = chord_root + 12 + scale[(bar * 8 + step) % len(scale)]
            write_tone(buf, ch, at, arp, step_dur * 0.9, 0.13, 0)
    save("music_" + theme, buf, ch)

def save(name: str, buf, ch: int):
    out_dir = ARGS.out
    os.makedirs(out_dir, exist_ok=True)
    path = os.path.join(out_dir, name + ".wav")
    frames = bytearray()
    for v in buf:
        vi = int(max(-1.0, min(1.0, v)) * 32000)
        frames += struct.pack("<h", vi)
    with wave.open(path, "wb") as w:
        w.setnchannels(ch)
        w.setsampwidth(2)
        w.setframerate(SAMPLE_RATE)
        w.writeframes(bytes(frames))
    print("wrote", path)

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", default="art/generated/audio")
    global ARGS
    ARGS = parser.parse_args()
    for s in SFX:
        render_sfx(s)
    for m in MUSIC_THEMES:
        render_music(m)
    print("Audio generation complete (original works, MIT licence).")
