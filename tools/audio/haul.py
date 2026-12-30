# Winch, cable, brake, line, knocks and surfacing. Writes the haul's files in audio/, then measures them
import sys
from pathlib import Path

import numpy as np
from scipy.signal import butter, sosfilt

from measure import SR, both, check, loop_lufs, loudest_lufs, read, write_ogg
from tug import band, low, shape, unit

OUT = Path(__file__).resolve().parents[2] / "audio"
SOURCES = Path(__file__).resolve().parent / "sources"
MONO = 0.5**0.5  # What a mono file is stored at, as both speakers play it


def times(seconds):
    return np.arange(int(seconds * SR)) / SR


def rng_of(seed):
    return np.random.default_rng(seed)


def noise(seconds, seed):
    return rng_of(seed).normal(0, 1, int(seconds * SR))


def filtered(x, kind, hz, order=2):
    return sosfilt(butter(order, hz, kind, fs=SR, output="sos"), x, axis=0)


def low_pass(x, hz):
    return filtered(x, "low", hz)


def high_pass(x, hz, order=2):
    return filtered(x, "high", hz, order)


def band_pass(x, bottom, top):
    return filtered(x, "band", [bottom, top])


def struck(seconds, modes, seed=0, attack=0.0008):
    """What a thing does when it's hit: (Hz, decay in seconds, loudness)"""
    t, rng = times(seconds), rng_of(seed)
    out = np.zeros(len(t))
    for hz, decay, loud in modes:
        out += loud * np.sin(2 * np.pi * hz * t + rng.random() * 0.6) * np.exp(-t / decay)
    return out * np.minimum(t / attack, 1)


def burst(seconds, decay, seed, bottom, top, attack=0.002):
    t = times(seconds)
    return unit(band_pass(noise(seconds, seed), bottom, top)) * np.exp(-t / decay) * np.minimum(t / attack, 1)


def slide(starts, ends, seconds, decay, quick=0.03):
    t = times(seconds)
    phase = 2 * np.pi * (ends * t + (starts - ends) * quick * (1 - np.exp(-t / quick)))
    return np.sin(phase) * np.exp(-t / decay) * np.minimum(t / 0.002, 1)


def hum(hz, harmonics, fall):
    phase = 2 * np.pi * np.cumsum(hz) / SR
    return sum(np.sin(k * phase) / k**fall for k in range(1, harmonics + 1))


def put(out, x, at, loud=1.0):
    first = int(at * SR)
    n = min(len(x), len(out) - first)
    if n > 0:
        out[first : first + n] += x[:n] * loud


def put_round(out, x, at, loud=1.0):
    out[(int(at * SR) + np.arange(len(x))) % len(out)] += x * loud


def rattle(seconds, seed, count, hz, loud=1.0):
    """Loose fittings, each settling"""
    out, rng, at = np.zeros(int(seconds * SR)), rng_of(seed), 0.02
    for k in range(count):
        hit = struck(0.12, [(f * rng.uniform(0.97, 1.03), 0.022, 1 / (j + 1)) for j, f in enumerate(hz)], k)
        put(out, hit, at, loud * rng.uniform(0.4, 1) * 0.82**k)
        at += rng.uniform(0.028, 0.07) * (1 + 0.06 * k)
    return out


def recorded(source, begins, ends, fade_in=0.004, fade_out=0.05):
    x = read(SOURCES / f"{source}.mp3")[int(begins * SR) : int(ends * SR)].copy()
    into, out_of = int(fade_in * SR), int(fade_out * SR)
    x[:into] *= np.linspace(0, 1, into)[:, None]
    x[-out_of:] *= np.cos(np.linspace(0, np.pi / 2, out_of))[:, None] ** 2
    return x


def from_the_hit(x):
    loud = abs(both(x)).max(1)
    return x[max(0, int(np.argmax(loud > 0.12 * loud.max())) - int(0.006 * SR)) :]


def slowed(x, by):
    at = np.linspace(0, len(x) - 1, int(len(x) * by))
    if x.ndim == 1:
        return np.interp(at, np.arange(len(x)), x)
    return np.stack([np.interp(at, np.arange(len(x)), x[:, side]) for side in (0, 1)], 1)


def one_shot(x, want, fade=0.012):
    x = x.copy()
    out_of, into = int(fade * SR), int(0.0008 * SR)
    ease = np.cos(np.linspace(0, np.pi / 2, out_of)) ** 2
    rise = np.linspace(0, 1, into)
    x[-out_of:] *= ease if x.ndim == 1 else ease[:, None]
    x[:into] *= rise if x.ndim == 1 else rise[:, None]
    return x, want, False


def loop(x, want):
    return x, want, True


def winches():
    """The old winch is gravel and a wobble, the rebuilt one half of both, the tram's a clean hum with a little gear whine"""
    n = 8 * SR
    t = np.arange(n) / SR
    rng = rng_of(5)

    def drifting(slowest, fastest, seed):
        parts = zip(range(slowest, fastest), rng_of(seed).random(fastest - slowest))
        return sum(np.sin(2 * np.pi * (k * t / 8 + late)) for k, late in parts) / np.sqrt(fastest - slowest)

    kinds = ((98, 1, 0.030, 0.05, 0.75), (98, 0.5, 0.012, 0.08, 0.95), (110, 0.13, 0.003, 0.13, 1.15))
    for i, (hz, rough, wobble, whine, fall) in enumerate(kinds):
        drift = drifting(3, 17, 9)
        phase = 2 * np.pi * hz * t + hz * wobble * np.cumsum(drift - drift.mean()) / SR * 2 * np.pi
        x = sum(np.sin(k * phase + k * k) / k**fall for k in range(1, 11))
        x *= 1 + rough * (0.34 * np.sin(2 * np.pi * (hz / 4) * t) + 0.16 * drifting(20, 60, 4))
        grit = shape(rng.normal(0, 1, n), band(260, 900)) * (np.clip(np.sin(2 * np.pi * (hz / 2) * t), 0, 1) ** 3)
        x = unit(x) + rough * 0.55 * unit(grit) + whine * np.sin(2 * np.pi * hz * 8 * t) * (1 + 0.2 * drifting(2, 9, 3))
        x = shape(x, lambda f: low(950)(f) * (1 + 1.4 * (1 - low(190)(f))) * np.sqrt(1 - low(60)(f) ** 2))
        yield f"winch-growl-{i + 1}", loop(x, -27)
        for v in range(3):
            tooth = (980, 1080, 1240)[i] * rng_of(30 + i * 9 + v).uniform(0.96, 1.04)
            modes = [(tooth, 0.010, 1), (tooth * 1.53, 0.007, 0.6 * (1, 0.7, 0.35)[i]), (tooth * 2.4, 0.004, 0.35 * (1, 0.6, 0.2)[i]), (310, 0.016, 0.55)]
            x = struck(0.09, modes, v) + (0.5, 0.28, 0.1)[i] * burst(0.09, 0.004, 40 + v + i, 900, 3800) * 0.4
            if i == 0:
                put(x, struck(0.05, [(tooth * 0.82, 0.008, 1)], v), 0.017, 0.35)  # The old pawl drops twice
            yield f"winch-click-{i + 1}-{v + 1}", one_shot(x, -37)


def cable():
    """A low string, and steel giving a little at a time"""
    n = 10 * SR
    t = np.arange(n) / SR
    string, creaks, rng = np.zeros(n), np.zeros(n), rng_of(8)
    for k, loud in ((1, 0.55), (2, 1), (3, 0.7), (4, 0.35), (5, 0.4), (7, 0.18)):
        for off in (0, 0.3, -0.2):
            hz = round((146.8 * k * (1 + 0.0004 * k * k) + off) * 10) / 10  # Whole turns a loop
            string += loud * np.sin(2 * np.pi * hz * t + k + off * 9)
    string = unit(string) * (1 + 0.12 * np.sin(2 * np.pi * 0.3 * t))
    for at in np.arange(0.3, 10, 1.25) + rng.uniform(-0.3, 0.3, 8):
        gap = 0.022
        for _ in range(rng.integers(7, 15)):
            tick = struck(0.05, [(410 * rng.uniform(0.95, 1.05), 0.010, 1), (733, 0.008, 0.7), (1190, 0.005, 0.4)], 1)
            put_round(creaks, tick, at, rng.uniform(0.4, 1))
            at += gap
            gap *= rng.uniform(0.9, 1.13)
    yield "cable-strain", loop(shape(string + 0.75 * unit(creaks), low(1800)), -30)


def brake():
    for v in range(3):
        hz = 1450 * (1 + 0.02 * (v - 1))
        x = struck(0.08, [(hz, 0.007, 1), (hz * 1.9, 0.004, 0.4), (520, 0.012, 0.8)], v) + 0.25 * burst(0.08, 0.003, 60 + v, 800, 3500)
        yield f"brake-tick-{v + 1}", one_shot(x, -34)
    n, teeth = 4 * SR, 36
    t = np.arange(n) / SR
    x, rng = np.zeros(n), rng_of(3)
    tooth = struck(0.03, [(640, 0.006, 1), (1180, 0.004, 0.5), (330, 0.009, 0.7)], 2)
    for k in range(4 * teeth):
        put_round(x, tooth, (k + rng.normal(0, 0.05)) / teeth, 1 + 0.25 * (k % 6 == 0) + rng.normal(0, 0.08))
    x = unit(x) + 0.4 * unit(shape(rng.normal(0, 1, n), band(350, 1500))) * (1 + 0.3 * np.sin(2 * np.pi * 6 * t))
    yield "brake-whirr", loop(shape(x, low(2600)), -28)
    for v in range(2):
        x = slide(210, 150, 0.35, 0.05) + struck(0.35, [(392 * (1 + 0.03 * v), 0.035, 0.7), (610, 0.025, 0.5), (955, 0.012, 0.35)], v)
        x += 0.4 * burst(0.35, 0.006, 70 + v, 600, 3000)
        put(x, struck(0.1, [(760, 0.012, 1)], v), 0.045, 0.25)
        yield f"brake-catch-{v + 1}", one_shot(x, -25)


def lowering():
    t = times(0.8)
    swell, rng, x = np.sin(np.pi * np.minimum(t / 0.75, 1)) ** 0.7, rng_of(4), np.zeros(len(t))
    at, gap = 0.05, 0.03  # A dry pivot, no squeal
    while at < 0.66:
        put(x, struck(0.08, [(285 * rng.uniform(0.97, 1.03), 0.016, 1), (470, 0.012, 0.7), (820, 0.007, 0.4)], 3), at, rng.uniform(0.5, 1))
        at += gap
        gap = max(0.014, gap * rng.uniform(0.88, 1.1))
    x = unit(x) * swell + 0.12 * unit(band_pass(rng.normal(0, 1, len(t)), 200, 900)) * swell
    put(x, struck(0.14, [(210, 0.03, 1), (560, 0.02, 0.6)], 1), 0.66, 3)
    yield "lower-swing", one_shot(x, -31)

    x = np.zeros(int(0.4 * SR))
    for k, at in enumerate((0, 0.05, 0.093, 0.13)):
        put(x, struck(0.12, [(900 + 40 * k, 0.009, 1), (1650, 0.005, 0.4), (340, 0.02, 0.8)], k), at, 1 - 0.15 * k)
    put(x, slide(230, 170, 0.2, 0.04), 0, 0.8)
    yield "lower-ratchet", one_shot(x, -29)

    t = times(1.75)
    phase = 2 * np.pi * np.cumsum(330 - 95 * t) / SR
    flutter = 0.65 + 0.35 * np.sin(2 * np.pi * np.cumsum(24 - 7 * t) / SR)
    x = (np.sin(phase) + 0.45 * np.sin(2 * phase) + 0.2 * np.sin(3 * phase)) * flutter + 0.25 * unit(band_pass(noise(1.75, 12), 300, 1200))
    yield "lower-cable", one_shot(x * np.interp(t, [0, 0.12, 1.4, 1.75], [0, 1, 0.8, 0]), -32, 0.05)

    for v, (source, begins, ends) in enumerate(((178732, 0.94, 1.42), (233975, 19.55, 20.02), (233975, 5.18, 5.62))):
        yield f"lower-plip-{v + 1}", one_shot(from_the_hit(high_pass(recorded(source, begins, ends, 0.004, 0.18).mean(1), 150)), -29)
    x = slide(190, 135, 0.4, 0.05) + 0.5 * burst(0.4, 0.07, 9, 160, 750, 0.006) + struck(0.4, [(310, 0.03, 0.35)], 2)
    yield "lower-bed", one_shot(x, -29)


def hooking():
    for v in range(2):
        t = times(0.62)
        x = np.zeros(len(t))
        bite = struck(0.25, [(640 * (1 + 0.05 * v), 0.022, 1), (1010, 0.016, 0.8), (1730, 0.009, 0.45), (290, 0.03, 0.8)], v)
        put(x, bite + 0.4 * burst(0.25, 0.003, 80 + v, 900, 4000), 0, 1.2)
        takes_up = np.interp(t, [0, 0.05, 0.32, 0.62], [150, 150, 232 + 14 * v, 240 + 14 * v])
        x += hum(takes_up, 7, 1.1) * np.interp(t, [0, 0.05, 0.2, 0.62], [0, 0, 0.42, 0]) ** 1.3
        yield f"hook-bite-{v + 1}", one_shot(low_pass(x, 4200), -24, 0.06)


def silt():
    """Wellies in a puddle, slowed to a crawl"""
    n = 6 * SR
    x, rng = np.zeros((n, 2)), rng_of(2)
    for k in range(16):
        begins = rng.uniform(2.2, 11.8)
        squelch = slowed(low_pass(recorded(167927, begins, begins + 0.42, 0.1, 0.2), 2600), 2.4)
        x[(int(k * 6 / 16 * SR) + np.arange(len(squelch))) % n] += unit(squelch) * rng.uniform(0.6, 1)
    yield "silt-strain", loop(np.tanh(unit(shape(x, band(170, 1100))) * 0.6), -29)
    for v, (begins, ends) in enumerate(((10.80, 11.22), (4.90, 5.30), (7.93, 8.33))):
        t = times(1.1)
        x = np.zeros(len(t))
        squelch = high_pass(low_pass(slowed(recorded(167927, begins, ends, 0.006, 0.15).mean(1), 1.7 + 0.15 * v), 1700), 120)
        put(x, squelch / abs(squelch).max(), 0)
        put(x, slide(95, 205 + 15 * v, 0.32, 0.075, 0.09), 0.05, 0.75)  # A low note that jumps up as the hole closes
        twang = np.interp(t, [0, 0.12, 0.2, 1.1], [300, 300, 196, 185]) * (1 + 0.012 * np.sin(2 * np.pi * 13 * t) * np.exp(-t / 0.3))
        rings = np.where(t > 0.12, np.exp(-(t - 0.12) / 0.2), 0) * np.minimum(np.maximum(t - 0.12, 0) / 0.004, 1)
        yield f"silt-free-{v + 1}", one_shot(x + hum(twang, 8, 1.2) * rings * 0.34, -20, 0.08)


def setting_down():
    for v in range(2):
        x = slide(170, 118, 0.9, 0.075) * 0.8 + 0.6 * burst(0.9, 0.13, 90 + v, 150, 620, 0.012) + struck(0.9, [(262, 0.05, 0.4)], v)
        put(x, rattle(0.6, 20 + v, 6, (690, 1130), 0.16), 0.11)
        yield f"set-down-{v + 1}", one_shot(x, -25)


def splinter(kind, rng, k):
    if kind == "metal":
        modes = ((430, 0.03, 1), (730, 0.022, 0.8), (1260, 0.014, 0.55), (1990, 0.008, 0.3))
        return struck(0.16, [(hz * rng.uniform(0.9, 1.12), decay, loud) for hz, decay, loud in modes], k)
    if kind == "wood":
        snap = 0.55 * burst(0.09, rng.uniform(0.004, 0.013), 200 + k, 500, 2600, 0.0006)
        return snap + struck(0.09, [(rng.uniform(330, 520), 0.012, 1), (rng.uniform(700, 980), 0.007, 0.7)], k)
    modes = [(rng.uniform(1250, 1900), 0.03, 0.9), (rng.uniform(2100, 3100), 0.02, 0.6), (rng.uniform(3300, 4300), 0.010, 0.3)]
    return struck(0.2, modes, k) + 0.3 * burst(0.2, 0.003, 300 + k, 1500, 5000, 0.0005)


def knocks():
    for v in range(5):  # A thud through water, the line recoiling, things loose on deck
        by, t = rng_of(100 + v).uniform(0.93, 1.08), times(0.95)
        x = slide(235 * by, 128 * by, 0.95, 0.085)
        x += 0.75 * struck(0.95, [(196 * by, 0.10, 0.8), (287 * by, 0.075, 0.8), (431 * by, 0.045, 0.5), (655 * by, 0.022, 0.25)], v)
        x += 0.55 * burst(0.95, 0.045, v, 180, 900, 0.001)
        recoil = np.sin(2 * np.pi * (165 * t + 3 * np.sin(2 * np.pi * 7 * t) * np.exp(-t / 0.2))) + 0.6 * np.sin(2 * np.pi * 330 * t)
        put(x, recoil * np.exp(-t / 0.17) * np.minimum(t / 0.03, 1), 0.05, 0.22)
        put(x, rattle(0.7, v, 7, (520 * by, 870, 1420), 0.13), 0.07)
        yield f"bump-{v + 1}", one_shot(low_pass(x, 2600), -17, 0.05)
    for m, kind in enumerate(("metal", "wood", "glass")):
        for size, (length, gap, want) in enumerate(((0.14, 0.030, -26), (0.42, 0.034, -23), (0.95, 0.040, -21))):
            rng, x = rng_of(m * 10 + size), np.zeros(int((length + 0.28) * SR))
            at, k = 0, 0
            while at < length:
                piece = splinter(kind, rng, k)
                put(x, piece, at, (1 - 0.72 * at / length) * rng.uniform(0.45, 1) * (1.5 if k == 0 else 1))
                at += gap * rng.lognormal(0, 0.45)
                k += 1
            yield f"crack-{kind}-{size + 1}", one_shot(low_pass(x, 4600), want, 0.05)
    for v in range(2):
        hz = 220 * (1 + 0.09 * v)
        x = struck(1.1, [(hz, 0.17, 1), (hz * 2.02, 0.11, 0.55), (hz * 3.03, 0.05, 0.2)], v, 0.004) + 0.5 * slide(200, 140, 1.1, 0.05)
        yield f"bump-safe-{v + 1}", one_shot(x, -19, 0.08)
    for v in range(4):
        rng, seconds = rng_of(50 + v), 0.30 + 0.04 * v
        t = times(seconds)
        x, at, gap = np.zeros(len(t)), 0, 1 / rng.uniform(62, 85)
        while at < seconds - 0.02:
            put(x, struck(0.06, [(330 * rng.uniform(0.94, 1.06), 0.012, 1), (560, 0.010, 0.8), (905, 0.006, 0.45)], 1), at, rng.uniform(0.35, 1))
            at += gap * rng.uniform(0.75, 1.3)
        x = unit(x) + 0.7 * unit(band_pass(rng.normal(0, 1, len(t)), 240, 1300))
        drag = np.sin(np.pi * np.minimum(t / seconds, 1)) ** 0.6 * (1 - 0.4 * t / seconds)
        yield f"scrape-{v + 1}", one_shot(low_pass(x * drag, 1900), -24, 0.03)


def surfacing():
    """Coming up from below, then a tub's worth of water off it"""
    x = slowed(high_pass(low_pass(recorded(679410, 3.35, 4.36, 0.6, 0.03), 2600), 300, 4), 0.9)
    yield "surface-rise", one_shot(x * np.linspace(0, 1, len(x))[:, None] ** 1.3, -27, 0.05)
    pours = {"light": (8.72, 13.2, 1.0, -21), "mid": (20.95, 27.0, 1.08, -19.5), "heavy": (36.45, 44.0, 1.22, -18)}
    for name, (begins, ends, by, want) in pours.items():
        x = from_the_hit(high_pass(slowed(recorded(480851, begins, ends, 0.03, 1.6), by), 150))
        late = int(0.011 * SR)
        wide = np.stack([x[:, 0], np.concatenate([np.zeros(late), x[:-late, 0]])], 1)
        x = 0.8 * x.mean(1)[:, None] + 0.35 * (wide - wide.mean(1)[:, None])
        yield f"surface-{name}", one_shot(x, want, 0.6)
    yield "surface-drips", loop(drips(), -35)


def drips():
    """Single drops out of the same tub"""
    tub = high_pass(recorded(480851, 44.5, 53.4, 0.01, 0.05).mean(1), 420)
    loud, found = np.convolve(abs(tub), np.ones(200) / 200, "same"), []
    for i in np.argsort(loud)[::-1]:
        if all(abs(i - j) > 0.13 * SR for j in found) and 0.02 * SR < i < len(tub) - 0.12 * SR:
            found.append(i)
        if len(found) == 22:
            break
    n, count = 12 * SR, 40
    out, rng, t = np.zeros((n, 2)), rng_of(7), times(0.11)
    window = np.minimum(t / 0.003, 1) * np.exp(-t / 0.045)
    for k, i in enumerate(np.resize(found, count)):
        drop = tub[i - int(0.006 * SR) :][: len(t)] * window
        drop = slowed(drop / abs(drop).max(), rng.uniform(0.85, 1.35))
        side = rng.uniform(0.3, 0.7)
        at = (int((k + rng.uniform(-0.35, 0.35)) * n / count) + np.arange(len(drop))) % n
        out[at] += drop[:, None] * np.array([1 - side, side]) * rng.uniform(0.25, 1)
    return out


def stowing():
    """Boxy planks, then the lashings pulled tight"""
    weights = {"light": (1.25, 0.05, 2, -25), "mid": (1.0, 0.07, 3, -23), "heavy": (0.82, 0.095, 4, -21)}
    for name, (by, decay, lashings, want) in weights.items():
        x = np.zeros(int(1.5 * SR))
        hit = slide(205 * by, 140 * by, 0.5, decay)
        hit += struck(0.5, [(182 * by, decay * 1.1, 0.9), (263 * by, decay * 0.8, 0.8), (418 * by, decay * 0.5, 0.5), (640 * by, decay * 0.25, 0.3)], lashings)
        hit += 0.35 * burst(0.5, 0.012, lashings, 300, 1500)
        put(x, hit, 0)
        put(x, hit[: int(0.3 * SR)], 0.085, 0.3)
        for k in range(lashings):
            t = times(0.17)
            rope = unit(band_pass(noise(0.17, k + lashings * 7), 350, 1900)) * np.sin(np.pi * t / 0.17) ** 2 * (1 + 0.8 * np.sin(2 * np.pi * (38 + 9 * k) * t))
            put(x, rope, 0.42 + k * 0.21, 0.13)
            put(x, struck(0.08, [(300 * by, 0.016, 1), (610, 0.01, 0.5)], k), 0.42 + k * 0.21 + 0.15, 0.3)
        yield f"stow-{name}", one_shot(x[: int((0.42 + lashings * 0.21 + 0.2) * SR)], want, 0.05)


def levelled(x, want, loops):
    """At its loudness once it's in both speakers, with the tallest peaks rounded off"""
    for _ in range(4):
        x = x * 10 ** ((want - (loop_lufs if loops else loudest_lufs)(both(x, MONO))) / 20)
        if abs(x).max() > 0.8:
            x = np.where(abs(x) > 0.55, np.sign(x) * (0.55 + 0.27 * np.tanh((abs(x) - 0.55) / 0.27)), x)
    return x if x.ndim == 2 else x * MONO


if __name__ == "__main__":
    good = []
    for makes in (winches, cable, brake, lowering, hooking, silt, setting_down, knocks, surfacing, stowing):
        for name, (x, want, loops) in makes():
            write_ogg(OUT / f"{name}.ogg", levelled(x, want, loops))
            good.append(check(OUT / f"{name}.ogg", want, loops))
    sys.exit(not all(good))
