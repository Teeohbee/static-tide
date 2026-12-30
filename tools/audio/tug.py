# The tug's three engines and the water along her hull. Writes audio/engine-*.ogg and audio/hull-*.ogg, then measures them
import sys
from pathlib import Path

import numpy as np
from scipy.signal import resample

from measure import SR, join, loop_lufs, over_150_hz, read, true_peak_db, write_ogg

OUT = Path(__file__).resolve().parents[2] / "audio"
# Strokes a second for each layer, ticking over to flat out, and strokes in every loop
ENGINES = {
    "rusty": {"rates": (8, 14.5, 22, 29), "strokes": 288, "seed": 291657, "lift": 4.6},
    "diesel": {"rates": (9, 16, 24, 32), "strokes": 288, "seed": 43183, "lift": 4.2},
    "electric": {"rates": (2.72, 4.08, 6.11, 8.16), "strokes": 60, "seed": 39763, "lift": 1},
}
ENGINE_LUFS = (-31, -29, -27.5, -26)
WATER_LUFS = {"wash": -27, "laps": -39.2}
WATER_SECONDS = 19


def shape(x, curve):
    spectrum = np.fft.rfft(x, axis=0)
    gain = curve(np.maximum(np.fft.rfftfreq(len(x), 1 / SR), 1))
    return np.fft.irfft(spectrum * (gain if x.ndim == 1 else gain[:, None]), len(x), axis=0)


def low(cut, order=2):
    return lambda f: 1 / np.sqrt(1 + (f / cut) ** (2 * order))


def band(bottom, top, order=2):
    return lambda f: low(top, order)(f) * (1 - low(bottom, order)(f) ** 2) ** 0.5


def unit(x):
    return x / np.sqrt((x**2).mean())


def ring(n, modes):
    """What a pipe or a hull does when it's struck: (Hz, decay in seconds, loudness)"""
    m = min(n, int(0.8 * SR))
    t = np.arange(m) / SR
    out = np.zeros(n)
    for hz, decay, loud in modes:
        out[:m] += loud * np.sin(2 * np.pi * hz * t) * np.exp(-t / decay)
    return out


def convolve(x, h):
    if h.ndim != x.ndim:
        return np.fft.irfft(np.fft.rfft(x, axis=0) * np.fft.rfft(h)[:, None], len(x), axis=0)
    return np.fft.irfft(np.fft.rfft(x, axis=0) * np.fft.rfft(h, axis=0), len(x), axis=0)


def put(out, x, at):
    out[(int(at) + np.arange(len(x))) % len(out)] += x


def through_the_deck(x, rng, mix=0.35):
    n, m = len(x), int(0.5 * SR)
    room = np.zeros((n, 2))
    room[:m] = rng.normal(0, 1, (m, 2)) * np.exp(-np.arange(m) / SR / 0.07)[:, None]
    room = shape(room, band(70, 520))
    room /= np.sqrt((room**2).sum(0))
    both = np.stack([x, x], 1)
    return both + mix * convolve(both, room)


def knock(starts, ends, decay, n):
    t = np.arange(n) / SR
    phase = 2 * np.pi * (ends * t + (starts - ends) * 0.02 * (1 - np.exp(-t / 0.02)))
    return np.sin(phase) * np.exp(-t / decay) * np.minimum(t / 0.003, 1)


def puff(rng, decay, attack, n):
    t = np.arange(n) / SR
    return rng.normal(0, 1, n) * np.exp(-t / decay) * (1 - np.exp(-t / attack))


def diesel(n, strokes, rng):
    step = n / strokes
    thump, hit, puffs, tick = (np.zeros(n) for _ in range(4))
    jitter, uneven = rng.normal(0, 1, strokes), rng.normal(0, 1, strokes)
    cylinders = ((0, 1), (0.05, 0.82), (-0.03, 0.94), (0.03, 0.76))
    for k in range(strokes):
        late, loud = cylinders[k % 4]
        at = (k + late + 0.02 * jitter[k]) * step
        loud *= 1 + 0.08 * uneven[k]
        put(thump, loud * knock(120, 74, 0.03, int(0.2 * SR)), at)
        put(hit, loud * puff(rng, 0.003, 0.0005, int(0.03 * SR)), at)
        put(puffs, loud * puff(rng, 0.018, 0.004, int(0.12 * SR)), at + 0.006 * SR)
        if k % 2:
            put(tick, puff(rng, 0.002, 0.0003, 900), at + 0.4 * step)
    pipe = ring(n, ((73.4, 0.13, 1), (110, 0.1, 0.9), (147, 0.08, 0.8), (220, 0.05, 0.5), (294, 0.035, 0.3), (440, 0.02, 0.15)))
    return 0.9 * unit(thump) + 0.75 * unit(convolve(hit, pipe)) + 0.28 * unit(shape(puffs, band(120, 520))) + 0.03 * unit(shape(tick, band(900, 2200)))


# One weak cylinder, the odd stroke missed and a loose exhaust shield that comes and goes
def rusty(n, strokes, rng, fast):
    step = n / strokes
    thump, hit, puffs, tick = (np.zeros(n) for _ in range(4))
    jitter, uneven = rng.normal(0, 1, strokes), rng.normal(0, 1, strokes)
    cylinders = ((0, 1), (0.13, 0.5), (-0.05, 0.95), (0.08, 0.74))
    missed = set(rng.choice(np.arange(5, strokes - 5), 13, replace=False))
    shake = rng.random(3)
    for k in range(strokes):
        late, loud = cylinders[k % 4]
        at = (k + late + 0.035 * jitter[k]) * step
        loud *= (1 + 0.13 * uneven[k]) * (0.12 if k in missed else 1.25 if k - 1 in missed else 1)
        put(thump, loud * knock(122, 76, 0.032, int(0.2 * SR)), at)
        put(hit, loud * puff(rng, 0.003, 0.0005, int(0.03 * SR)), at)
        put(puffs, loud * puff(rng, 0.022, 0.004, int(0.12 * SR)), at + 0.006 * SR)
        loose = 0.45 + 0.3 * np.sin(2 * np.pi * (3 * k / strokes + shake[0])) + 0.25 * np.sin(2 * np.pi * (7 * k / strokes + shake[1]))
        for j in range(3):
            rattle = loud * loose * 0.62**j * rng.uniform(0.5, 1) * puff(rng, 0.0022, 0.0003, 700)
            put(tick, rattle, at + (0.010 + 0.019 * j + 0.004 * rng.random()) * SR)
    pipe = ring(n, ((73.4, 0.13, 0.9), (110, 0.1, 0.9), (147, 0.08, 0.9), (220, 0.05, 0.6), (294, 0.035, 0.4), (440, 0.02, 0.2)))
    shield = ring(n, ((610, 0.012, 1), (925, 0.009, 0.8), (1430, 0.006, 0.5), (2050, 0.004, 0.25)))
    return 0.85 * unit(thump) + 0.8 * unit(convolve(hit, pipe)) + 0.36 * unit(shape(puffs, band(130, 620))) + (0.20 - 0.05 * fast) * unit(convolve(tick, shield))


# Every part turns a whole number of times a loop. Returns stereo: a room would cancel as two layers cross
def electric(n, turns, rng, lift):
    t = np.arange(n) / n
    turn = 2 * np.pi * turns * t
    x = np.zeros(n)
    for harmonic, loud in ((1, 1), (2, 0.55), (3, 0.3), (4, 0.12), (6, 0.06)):
        for off in (0, 1, -2):
            x += loud * np.sin(2 * np.pi * (18 * turns * harmonic + off * harmonic) * t + harmonic + off) * (0.7 if off else 1)
    blade = 0.62 + 0.38 * np.cos(turn) ** 2 * np.sign(np.cos(turn)).clip(0) + 0.06 * np.cos(turn / 4)
    pulse = np.clip(np.cos(turn - 0.6), 0, 1) ** 2
    churn = shape(rng.normal(0, 1, n), band(80, 420)) * (0.25 + pulse)
    whine = sum(np.sin(2 * np.pi * (18 * turns * m + off) * t + off) for m, off in ((8, 0), (8, 3), (12, -2)))
    x = lifted(1.0 * unit(x * blade) + 0.55 * unit(churn) + 0.035 * unit(whine), lift)
    wake = [unit(shape(rng.normal(0, 1, n), band(120, 480))) * (0.2 + 0.3 * pulse) for _ in range(2)]
    return unit(x)[:, None] * np.ones(2) + 0.5 * np.stack(wake, 1)


# More above 190 Hz, so small speakers get it too
def lifted(x, lift):
    return shape(x, lambda f: 1 + (lift - 1) * (1 - low(190)(f)))


def engine(name, i):
    made = ENGINES[name]
    n = round(made["strokes"] / made["rates"][i] * SR)
    rng = np.random.default_rng(made["seed"])
    if name == "electric":
        rng.normal(0, 1, 2 * made["strokes"])  # The diesels' share of the seed
        y = electric(n, made["strokes"], rng, made["lift"])
    else:
        x = diesel(n, made["strokes"], rng) if name == "diesel" else rusty(n, made["strokes"], rng, i / 3)
        y = through_the_deck(unit(lifted(x, made["lift"])), rng)
    y = np.tanh(unit(y) * 0.55)
    y = shape(y, lambda f: low(2600)(f) * np.sqrt(1 - low(38)(f) ** 2))
    return y * 10 ** ((ENGINE_LUFS[i] - loop_lufs(y)) / 20)


def water(kind):
    n = WATER_SECONDS * SR
    rng = np.random.default_rng(3 + len(kind))
    out = np.zeros((n, 2))

    def drifting(slowest, fastest, seed):
        r = np.random.default_rng(seed)
        t = np.arange(n) / n
        return np.exp(sum(r.uniform(0.3, 1) * np.sin(2 * np.pi * (k * t + r.random())) for k in range(slowest, fastest)) * 0.9 / np.sqrt(fastest - slowest))

    def pink():
        return shape(rng.normal(0, 1, (n, 2)), lambda f: f**-0.5)

    if kind == "wash":
        for j, (bottom, top, loud, slow, fast) in enumerate(((140, 420, 1, 3, 14), (420, 1100, 0.8, 6, 28), (1100, 3200, 0.42, 9, 50))):
            out += loud * unit(shape(pink(), band(bottom, top))) * np.stack([drifting(slow, fast, 20 + j), drifting(slow, fast, 40 + j)], 1)
    else:
        for at in np.cumsum(rng.uniform(0.7, 2.1, 40)) * SR:
            if at > n - SR * 0.6:
                break
            m = int(0.55 * SR)
            t = np.arange(m) / m
            side = rng.uniform(0.2, 0.8)
            lap = rng.normal(0, 1, m) * np.sin(np.pi * t) ** 2 * np.exp(-2 * t) * rng.uniform(0.4, 1)
            put(out[:, 0], lap * (1 - side), at)
            put(out[:, 1], lap * side, at)
        out = unit(shape(out, band(140, 480, 3))) + 0.10 * unit(shape(pink(), band(200, 900)))
    y = shape(out, low(3800))
    return y * 10 ** ((WATER_LUFS[kind] - loop_lufs(y)) / 20)


def report(name, want, speed=1.0):
    x = read(OUT / f"{name}.ogg")
    lufs, peak, (step, ordinary) = loop_lufs(x, speed), true_peak_db(x), join(x)
    good = abs(lufs - want) <= 0.5 and peak < -0.9 and step <= ordinary
    print(f"{name:18s} {len(x):7d} samples  {lufs:6.1f} LUFS (want {want})  peak {peak:6.1f} dB  join {step:.4f} of {ordinary:.4f}  over 150 Hz {over_150_hz(x, speed):3.0f}%  {'pass' if good else 'FAIL'}")
    return good, len(x)


if __name__ == "__main__":
    good = []
    for name, made in ENGINES.items():
        layers = [engine(name, i) for i in range(4)]
        n = len(layers[1])  # All four at one length with the same strokes, so one pitch drives them and they can't drift
        for i, x in enumerate(layers):
            write_ogg(OUT / f"engine-{name}-{i + 1}.ogg", resample(x, n, axis=0))
        found = [report(f"engine-{name}-{i + 1}", ENGINE_LUFS[i], n / len(x)) for i, x in enumerate(layers)]
        good += [passed and length == n for passed, length in found]
        print(f"{name} sounds as made at pitches", [round(n / len(x), 4) for x in layers])
    for kind, want in WATER_LUFS.items():
        write_ogg(OUT / f"hull-{kind}.ogg", water(kind))
        good.append(report(f"hull-{kind}", want)[0])
    sys.exit(not all(good))
