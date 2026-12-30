# What plays as a find comes up: Rhodes for salvage, the owner's instrument for something lost, a neon tube for a sign.
# Needs fluidsynth and the soundfont (README.md). Writes audio/sting-*.ogg, then measures them
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
from scipy.signal import fftconvolve

from haul import OUT, filtered, high_pass, low_pass, times
from measure import SR, check, whole_lufs, write_ogg

RHODES, CELESTE, ACCORDION, TRUMPET, CLARINET = 4, 8, 21, 59, 71  # The soundfont's instruments
D2, G2, D3, A3, B3, D4, E4, FS4, A4, B4, D5, E5, FS5 = 38, 43, 50, 57, 59, 62, 64, 66, 69, 71, 74, 76, 78
TUNE = ((0, 0.5, A4), (0.5, 0.5, B4), (1, 1.5, D5), (2.5, 0.5, FS5), (3, 3, E5))  # Rhoda's: beat, length, note
BEAT = 0.56  # Seconds
SALVAGE = ((D4, FS4, A4), (E4, A4, B4), (A4, B4, D5), (B3, D4, FS4), (FS4, A4, D5))
SIGNS = {"moon": D3, "bath": A3, "open": D4, "cat": FS4, "peach": B4, "swallow": E5}
PLAYED = {"rui": (CLARINET, -12, 1), "pell": (TRUMPET, 0, 0.8), "bo": (ACCORDION, 0, 0.8), "yuki": (CELESTE, 12, 1)}  # Instrument, semitones up, loudness


def hz(note):
    return 440.0 * 2 ** ((note - 69) / 12)


def midi(events, instrument, bpm):
    """events: (beat, length, note, how hard). An instrument below 0 is a drum kit"""
    ticks, channel = 960, 9 if instrument < 0 else 0
    messages = [(0, 1, bytes([0xC0 | channel, abs(instrument)]))]
    for at, length, note, hard in events:
        begins = round(at * ticks)
        messages += [(begins, 2, bytes([0x90 | channel, note, hard])), (begins + max(1, int(length * ticks)), 0, bytes([0x80 | channel, note, 0]))]
    track, last = b"\0\xff\x51\x03" + struct.pack(">I", int(60_000_000 / bpm))[1:], 0
    for at, _, message in sorted(messages, key=lambda m: m[:2]):
        track += variable_length(at - last) + message
        last = at
    track += b"\0\xff\x2f\0"
    return b"MThd" + struct.pack(">IHHH", 6, 0, 1, ticks) + b"MTrk" + struct.pack(">I", len(track)) + track


def variable_length(n):
    out = [n & 127]
    while n := n >> 7:
        out.insert(0, n & 127 | 128)
    return bytes(out)


def played(events, instrument, seconds, bpm=60):
    with tempfile.TemporaryDirectory() as folder:
        song, raw = Path(folder) / "song.mid", Path(folder) / "song.raw"
        song.write_bytes(midi([*events, (seconds * bpm / 60, 0.01, 1, 1)], instrument, bpm))
        subprocess.run(["fluidsynth", "-ni", "-q", "-R", "0", "-C", "0", "-g", "0.7", "-r", str(SR), "-O", "float", "-T", "raw", "-F", raw, SOUNDFONT, song], check=True, capture_output=True)
        x = np.fromfile(raw, "<f4").reshape(-1, 2).astype(float)
    out = np.zeros((int(seconds * SR), 2))
    out[: len(x)] = x[: len(out)]
    return out


def panned(x, at):
    turn = (at + 1) * np.pi / 4
    return np.stack([x * np.cos(turn), x * np.sin(turn)], 1)


def add(out, x, at, loud=1.0):
    first = int(at * SR)
    n = min(len(x), len(out) - first)
    out[first : first + n] += x[:n] * loud


def swell(n, rises, falls):
    out = np.ones(n)
    rises, falls = min(n, int(rises * SR)), min(n, int(falls * SR))
    out[:rises] *= np.sin(np.linspace(0, np.pi / 2, rises)) ** 2
    out[-falls:] *= np.cos(np.linspace(0, np.pi / 2, falls)) ** 2
    return out


def saw(f, n, top, start=0.0, odd=False, vibrato=0.0):
    t = np.arange(n) / SR
    phase = 2 * np.pi * (f * t + vibrato * f / 5.1 / 6.283 * np.sin(2 * np.pi * 5.1 * t)) + start
    return sum(np.sin(k * phase) / k * np.cos(min(1, k * f / top) * np.pi / 2) for k in range(1, max(2, int(top / f) + 1), 2 if odd else 1))


def strings(notes, seconds, rises, falls, top, loud):
    n = int((seconds + falls) * SR)
    out, t = np.zeros((n, 2)), np.arange(n) / SR
    for j, note in enumerate(notes):
        for i, cents in enumerate((-7, 0, 6)):
            x = saw(hz(note) * 2 ** (cents / 1200), n, top, j * 1.3 + i * 2.1)
            out += panned(x * (1 + 0.12 * np.sin(2 * np.pi * (0.6 + 0.13 * i) * t + i + j)), (-0.7, 0, 0.7)[i])
    return high_pass(out, 170) * swell(n, rises, falls)[:, None] * loud


def bowed_glass(note, seconds, rises, falls, loud):
    n, f = int((seconds + falls) * SR), hz(note)
    out, t = np.zeros((n, 2)), np.arange(n) / SR
    for k, share, off in ((1, 1, 0.7), (2.003, 0.28, 1.1), (3.01, 0.10, 0.5), (4.2, 0.035, 1.7)):
        out += panned(share * np.sin(2 * np.pi * f * k * t), -0.35) + panned(share * np.sin(2 * np.pi * (f * k + off) * t + 1), 0.35)
    bow = filtered(np.random.default_rng(note).normal(0, 1, n), "band", [f * 0.98, f * 1.02 + 20]) * 0.5
    return (out + bow[:, None]) * swell(n, rises, falls)[:, None] * loud * (1 + 0.15 * np.sin(2 * np.pi * 4.3 * t))[:, None]


def room(seconds, bright, seed, late):
    n = int(seconds * SR)
    x = np.random.default_rng(seed).normal(0, 1, (n, 2)) * np.exp(-np.arange(n) / SR / (seconds / 5.5))[:, None]
    x = np.vstack([np.zeros((int(late * SR), 2)), high_pass(low_pass(x, bright), 220)])
    return x / np.sqrt((x**2).sum(0))


SMALL, BIG = room(2.4, 4200, 5, 0.018), room(5.0, 3200, 9, 0.035)


def heard_in(where, x, amount):
    return x + amount * np.stack([fftconvolve(x[:, side], where[:, side])[: len(x)] for side in (0, 1)], 1)


def tremolo(x, rate=4.6, depth=0.22):
    turn = np.sin(2 * np.pi * rate * np.arange(len(x)) / SR) * depth
    return x * np.stack([1 + turn, 1 - turn], 1)


def faded(x, seconds):
    n = int(seconds * SR)
    x[-n:] *= np.cos(np.linspace(0, np.pi / 2, n))[:, None] ** 2
    return x


def salvage(notes):
    events = [(j * 0.17, 1.6 if j == 2 else 0.5, note, 64 + 4 * j) for j, note in enumerate(notes)]
    x = tremolo(played([*events, (0.34, 1.6, notes[0] - 12, 44)], RHODES, 3.2))
    return faded(heard_in(SMALL, x, 0.3), 1)


def lost(owner):
    seconds = 6.5
    tune = [(beat * BEAT, length * BEAT, note) for beat, length, note in TUNE]
    x = np.zeros((int(seconds * SR), 2))
    if owner == "hex":
        for at, length, note in tune:
            n = int((length + 0.12) * SR)
            add(x, panned(saw(hz(note), n, 3600, odd=True, vibrato=0.005) * swell(n, 0.006, 0.12), 0), at, 0.10)
    elif owner == "ines":
        for at, length, note in tune:
            add(x, bowed_glass(note, max(length, 0.4), 0.16, 1.1, 0.13), at)
    else:
        instrument, up, loud = PLAYED[owner]
        x = played([(at, length * (1.4 if owner == "yuki" else 1), note + up, 82) for at, length, note in tune], instrument, seconds) * loud
    chord = tremolo(played([(3 * BEAT + j * 0.05, 3.5, note, 44) for j, note in enumerate((G2, D3, A3, B3))], RHODES, seconds)) * 0.8
    return faded(heard_in(BIG, x + chord, 0.45), 1.6)


def sign(note):
    """A tube that catches at the third try, then settles on its note"""
    seconds = 4.6
    t = times(seconds)
    lit = np.interp(t, [0, 0.12, 0.121, 0.22, 0.221, 0.34, 0.341, 0.4, 0.401, 0.55, seconds], [1, 1, 0, 0, 1, 1, 0, 0, 1, 1, 1])
    f = hz(note)
    phase = 2 * np.pi * np.cumsum(f * 2 ** (np.interp(t, [0, 0.4, 1.1, seconds], [-5, -5, 0, 0]) / 12)) / SR
    softens = np.interp(t, [0, 0.8, 1.6], [0.8, 1, 1.7])
    tube = sum(np.sin(k * phase) / k**softens for k in range(1, 14) if k * f < 7000) * lit * np.interp(t, [0, 0.6, 1.4, seconds], [0.5, 0.7, 1, 0])
    buzz = sum(np.sin(2 * np.pi * 50 * k * t) / k**0.5 for k in range(3, 30, 2)) * lit * np.interp(t, [0, 0.6, 1.4, seconds], [0.12, 0.1, 0.02, 0])
    chord = np.zeros((len(t), 2))
    add(chord, strings((D3, A3, FS4, B4, note), 1.5, 0.5, 2, 3000, 0.035), 0.7)
    return faded(heard_in(BIG, panned(tube * 0.09 + buzz * 0.10, 0) + chord, 0.35), 1)


def levelled(x, want):
    x = x * 10 ** ((want - whole_lufs(x)) / 20)
    if abs(x).max() > 0.85:
        x = np.where(abs(x) > 0.6, np.sign(x) * (0.6 + 0.3 * np.tanh((abs(x) - 0.6) / 0.3)), x)
    return x * np.minimum(np.arange(len(x)) / (0.002 * SR), 1)[:, None]


if __name__ == "__main__":
    SOUNDFONT = sys.argv[1]
    made = {f"sting-salvage-{i + 1}": (salvage(notes), -18) for i, notes in enumerate(SALVAGE)}
    made |= {f"sting-lost-{owner}": (lost(owner), -19) for owner in ("rui", "hex", "pell", "bo", "yuki", "ines")}
    made |= {f"sting-sign-{name}": (sign(note), -19) for name, note in SIGNS.items()}
    good = []
    for name, (x, want) in made.items():
        write_ogg(OUT / f"{name}.ogg", levelled(x, want))
        good.append(check(OUT / f"{name}.ogg", want, loud=whole_lufs))
    sys.exit(not all(good))
