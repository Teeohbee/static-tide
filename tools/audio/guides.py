# Gap ticks, the lined-up note, the too-wide groan, still water and the buoy's bell. Writes them in audio/, then measures them
import sys

import numpy as np

from haul import OUT, band_pass, burst, levelled, loop, low_pass, one_shot, put, rng_of, struck, times
from measure import SR, check, write_ogg
from tug import band, shape, unit


def note(midi):
    return 440 * 2 ** ((midi - 69) / 12)


A3, D4, A4, E5 = 57, 62, 69, 76


def gaps():
    for v in range(3):
        hz = 1720 * (1 + 0.025 * (v - 1))
        yield f"gap-tick-{v + 1}", one_shot(struck(0.07, [(hz, 0.009, 1), (hz * 2.7, 0.004, 0.25), (690, 0.010, 0.45)], v), -31)
    hz = note(D4)
    yield "gap-lined-up", one_shot(struck(1.5, [(hz, 0.42, 1), (2 * hz, 0.30, 0.5), (3 * hz, 0.16, 0.16), (4 * hz, 0.12, 0.10)], 0, 0.006), -25, 0.2)


def groans():
    """Steel taking a load it doesn't like, twice, the second lower"""
    for v in range(2):
        x, rng = np.zeros(int(1.25 * SR)), rng_of(v + 1)
        for at, seconds, starts, ends in ((0, 0.48, 122, 104), (0.56, 0.62, 112, 88)):
            t = times(seconds)
            hz = np.interp(t, [0, 0.12, seconds], [starts * 0.93, starts, ends]) * (1 + 0.03 * v) * (1 + 0.018 * np.sin(2 * np.pi * 17 * t))
            phase = 2 * np.pi * np.cumsum(hz) / SR
            steel = sum(np.sin(k * phase + k) / k**0.55 * np.exp(-(((k * 105 - 430) / 330) ** 2)) for k in range(1, 13))
            steel *= 1 + 0.35 * np.sin(phase / 2)
            grit = unit(band_pass(rng.normal(0, 1, len(t)), 300, 1300))
            swell = np.sin(np.pi * np.minimum(t / seconds, 1))
            put(x, unit(steel) * np.maximum(swell, 0) ** 0.6 + 0.10 * grit * swell, at)
        yield f"gap-groan-{v + 1}", one_shot(x, -21, 0.05)


def still_water():
    """What's left when the sea goes quiet, and the bloop when the line can go down"""
    n = 16 * SR
    t = np.arange(n) / SR
    x = np.zeros((n, 2))
    for key, loud in ((A3, 0.8), (D4, 1), (A4, 0.45), (E5, 0.12)):
        hz = round(note(key) * 16) / 16  # Whole turns a loop
        for side, off in ((0, -3), (1, 4)):
            x[:, side] += loud * np.sin(2 * np.pi * (hz + off / 16) * t + key + side) * (1 + 0.25 * np.sin(2 * np.pi * ((key % 3 + 1) / 16) * t + key))
    air = unit(shape(rng_of(3).normal(0, 1, (n, 2)), band(420, 460, 2)))
    yield "still-hum", loop(x + 0.12 * air * abs(x).mean(), -37)
    t = times(0.55)
    phase = 2 * np.pi * np.cumsum(np.interp(t, [0, 0.16, 0.55], [330, 587, 594])) / SR
    bloop = np.sin(phase) + 0.22 * np.sin(2 * phase) + 0.07 * np.sin(3 * phase)
    yield "still-ready", one_shot(bloop * np.minimum(t / 0.012, 1) * np.exp(-np.maximum(t - 0.12, 0) / 0.13), -24, 0.08)


def bell():
    """Iron on a buoy: a dull stroke, never a clean chime"""
    for v in range(3):
        rng = rng_of(v + 60)
        ring = [(0.5, 1.1, 0.35), (1, 1.3, 1), (1.004, 1.2, 0.6), (1.19, 0.8, 0.5), (1.5, 0.7, 0.35), (2.01, 0.6, 0.55), (2.62, 0.35, 0.22), (3.4, 0.2, 0.14)]
        x = struck(3.2, [(293.7 * r * rng.uniform(0.998, 1.002), decay, loud * rng.uniform(0.75, 1.2)) for r, decay, loud in ring], v, 0.0015)
        put(x, burst(0.05, 0.006, v, 500, 2400), 0, 0.35)
        yield f"buoy-bell-{v + 1}", one_shot(low_pass(x, 3600), -23, 0.5)


if __name__ == "__main__":
    good = []
    for makes in (gaps, groans, still_water, bell):
        for name, (x, want, loops) in makes():
            write_ogg(OUT / f"{name}.ogg", levelled(x, want, loops))
            good.append(check(OUT / f"{name}.ogg", want, loops))
    sys.exit(not all(good))
