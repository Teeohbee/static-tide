# The night's music: heading out, the twelve fragments, the note held through a haul, and Homeward in layers.
# Needs fluidsynth and the soundfont (README.md). Writes audio/music-*.ogg, then measures them
import sys
from concurrent.futures import ThreadPoolExecutor

import numpy as np

import stings
from haul import OUT, low_pass
from measure import SR, check, join, loop_lufs, read, true_peak_db, whole_lufs, write_ogg
from stings import BIG, RHODES, add, bowed_glass, faded, heard_in, hz, panned, played, saw, strings, swell, tremolo

VIBES, NYLON, BASS, BRUSHES = 11, 24, 33, -40
STEPS = {"C": 0, "C#": 1, "D": 2, "E": 4, "F#": 6, "G": 7, "G#": 8, "A": 9, "B": 11}
# Rhoda's tune, then its three answers: beat, length, note
TUNE = ((0, 0.5, "A4"), (0.5, 0.5, "B4"), (1, 1.5, "D5"), (2.5, 0.5, "F#5"), (3, 3, "E5"))
ANSWERS = (
    ((8, 0.5, "A4"), (8.5, 0.5, "B4"), (9, 1.5, "D5"), (10.5, 0.5, "B4"), (11, 3, "A4")),
    ((16, 0.5, "A4"), (16.5, 0.5, "B4"), (17, 1.5, "D5"), (18.5, 0.5, "F#5"), (19, 2, "A5"), (21, 1, "F#5"), (22, 2, "E5")),
    ((24, 1, "F#5"), (25, 0.5, "E5"), (25.5, 1.5, "D5"), (27, 1, "B4"), (28, 3.5, "D5")),
)
CHORDS = {
    "D": ("D2", ("F#3", "A3", "C#4", "E4")),
    "Bm": ("B1", ("A3", "C#4", "D4", "F#4")),
    "G": ("G1", ("F#3", "A3", "B3", "D4")),
    "A": ("A1", ("G3", "B3", "D4", "F#4")),
    "F#m": ("F#1", ("E3", "A3", "C#4", "E4")),
    "Em": ("E1", ("G3", "B3", "D4", "F#4")),
}


def note(name):
    return STEPS[name[:-1]] + 12 * (int(name[-1]) + 1)


def upper(chord):
    return [note(n) for n in CHORDS[chord][1]]


def root(chord):
    """Kept where a small speaker can play it"""
    low = note(CHORDS[chord][0])
    return low + 12 if low < 28 else low


def phrase(notes, hard, after=0.0, longer=1.0):
    return [(beat + after, length * longer, note(name), hard) for beat, length, name in notes]


def by_hand(events, seed, late=0.008):
    r = np.random.default_rng(seed)
    return [(beat + r.normal(0, late), length, n, int(np.clip(hard + r.normal(0, 6), 12, 120))) for beat, length, n, hard in events]


def lead(n, seconds, loud, top, rises=0.05, falls=0.5):
    count = int((seconds + falls) * SR)
    x = saw(hz(n), count, top, vibrato=0.006) + 0.5 * saw(hz(n) * 1.004, count, top, odd=True)
    return panned(x * swell(count, rises, falls), 0) * loud


def worn_tape(x):
    t = np.arange(len(x))
    behind = 0.0009 * SR * (1 + np.sin(2 * np.pi * 0.7 * t / SR) + 0.35 * np.sin(2 * np.pi * 5.3 * t / SR))
    return np.stack([np.interp(np.clip(t - behind, 0, len(x) - 1), t, x[:, side]) for side in (0, 1)], 1)


def warmed(x):
    return np.tanh(x * 1.6) / 1.6


def rising(x, seconds):
    n = int(seconds * SR)
    x[:n] *= np.sin(np.linspace(0, np.pi / 2, n))[:, None] ** 2
    return x


def gain_to(x, want):
    return 10 ** ((want - whole_lufs(x)) / 20)


def heading_out():
    beat, seconds = 60 / 72, 66
    bars = ["D", "D", "Bm", "G", "D", "F#m", "G", "A", "Bm", "G", "D", "A", "G", "Em", "Bm", "A", "D", "D"]
    level = [0.3, 0.45, 0.6, 0.7, 0.8, 0.9, 1, 1, 1, 1, 0.95, 0.9, 0.75, 0.6, 0.45, 0.35, 0.25, 0.15]
    wide, tune = np.zeros((seconds * SR, 2)), np.zeros((seconds * SR, 2))
    for i, chord in enumerate(bars):
        notes = [n + (12 if j > 1 and 6 <= i < 12 else 0) for j, n in enumerate(upper(chord))]
        add(wide, strings([*notes, root(chord) + 12], 4 * beat, 0.9, 1.6, 1200 + 2400 * level[i], 0.042 * level[i]), i * 4 * beat)
    for loud, notes in ((0.075, TUNE), (0.075, ANSWERS[0]), (0.075, ANSWERS[1]), (0.055, ANSWERS[2])):
        for at, length, name in notes:
            add(tune, lead(note(name), length * beat, loud, 2300, 0.06, 0.7), (at + 16) * beat)
    piano = [
        (i * 4 + at + j * 0.02, length, n, int(hard * (0.55 + 0.45 * level[i])))
        for i, chord in enumerate(bars)
        for at, length, hard in ((0, 2.4, 64), (2.5, 1.4, 52))
        for j, n in enumerate(upper(chord))
    ] + phrase(TUNE, 50, 60, 1.4)
    bass = [(i * 4 + k * 0.5, 0.42, root(bars[i]), int((72 if k % 4 == 0 else 50) * (0.5 + 0.5 * level[i]))) for i in range(2, 15) for k in range(8)]
    drums = []
    for i in range(6, 13):
        drums += [(i * 4, 0.3, 36, 66), (i * 4 + 2, 0.4, 38, 46), (i * 4 + 2.5, 0.3, 36, 44), *((i * 4 + k * 0.5, 0.2, 42, 28) for k in range(8))]
    drums += [(24, 3, 49, 56), (32, 3, 49, 46)]
    x = tremolo(low_pass(played(by_hand(piano, 1), RHODES, seconds, 72), 3800)) * 0.8
    x += low_pass(played(by_hand(bass, 2, 0.004), BASS, seconds, 72), 1300) * 0.85
    x += played(by_hand(drums, 3), BRUSHES, seconds, 72) * 0.6
    x = faded(rising(warmed(heard_in(BIG, x + worn_tape(wide) + tune, 0.34)), 0.4), 6)
    return x * gain_to(x, -17)


def fragments():
    seconds = 11

    def after(at, x):
        out = np.zeros((seconds * SR, 2))
        add(out, x, at)
        return out

    def piano(names, at=0, hard=50, length=6):
        return played([(at + j * 0.06, length, note(name), hard - 3 * j) for j, name in enumerate(names)], RHODES, seconds) * 1.1

    def vibes(notes, hard=52):
        return tremolo(played([(at, 3, note(name), hard) for at, name in notes], VIBES, seconds), 4.2, 0.35) * 0.8

    def held(names, loud=0.03):
        return after(0, strings([note(name) for name in names], 6, 2.6, 3, 1300, loud))

    def bowed(name, at, length, rises, loud):
        return after(at, bowed_glass(note(name), length, rises, 3, loud))

    made = (
        piano(("D3", "A3", "E4")) + piano(("G3", "D4", "B4"), 3, 44),
        held(("D3", "A3")) + vibes([(3, "F#5")]),
        vibes([(0, "A4"), (0.9, "B4"), (1.9, "D5")]),
        held(("E3", "B3")) + piano(("D4", "F#4"), 3.4, 38),
        piano(("B2", "F#3", "C#4"), 0, 48) + piano(("A3", "E4"), 3.2, 40),
        vibes([(0, "E5"), (2.6, "B4")], 46) + held(("D3",), 0.04),
        bowed("A4", 0, 5, 2, 0.07) + bowed("E5", 2.5, 3, 1.6, 0.045),
        piano(("G2", "D3", "B3", "F#4"), 0, 46, 8),
        vibes([(0, "D5"), (0.35, "F#5"), (3.2, "E5")], 44),
        held(("B2", "D3"), 0.034) + vibes([(4, "A4")], 44),
        after(0, lead(note("D4"), 2.4, 0.045, 900, 0.5, 1.6)) + after(3, lead(note("A3"), 3, 0.045, 900, 0.5, 1.6)),
        piano(("A4", "B4"), 0, 40, 3) + piano(("D5",), 1.7, 40, 5),
    )
    for x in made:
        x = faded(rising(heard_in(BIG, x, 0.6), 0.05), 3)
        yield x * gain_to(x, -22)


DAWN_BEAT = 60 / 66
LAST_BAR, AGAIN_FROM, LOOPS_TO = 60, 16, 24  # Beats. It ends on its last bar, and until then goes round from the fifth
ROUND = LAST_BAR - AGAIN_FROM  # 40 seconds


def homeward():
    """Guitar, then piano, then bass and strings, each of them what it adds to the ones before; and the last bar by itself"""
    bars = ["D", "Bm", "G", "A", "D", "F#m", "G", "A", "Bm", "G", "D", "A", "G", "Em", "A", "D"]
    guitar, piano, bass = [], [], []
    for i, chord in enumerate(bars[:-1]):
        v, low = upper(chord), root(chord) + 12
        guitar += [(i * 4 + k * 0.5, 1.6, n, hard) for k, (n, hard) in enumerate(((low, 62), (v[1], 46), (v[2], 48), (v[3], 52), (v[2], 44), (v[1], 42), (v[3], 48), (v[2], 40)))]
        if i >= 4:
            piano += [(i * 4 + j * 0.03, 3.5, n, 40 + min(i, 10)) for j, n in enumerate(v)]
        if i >= 8:
            bass += [(i * 4, 2.8, root(chord), 64), (i * 4 + 3, 0.9, root(chord) + 7, 48)]
    guitar += phrase(TUNE, 66) + phrase(TUNE, 60, 16)
    piano += [event for answer in ANSWERS for event in phrase(answer, 62, 16)]
    piano += [(60 + j * 0.09, 6, note(n), 56) for j, n in enumerate(("D3", "A3", "C#4", "E4", "F#4"))]
    piano += phrase(((60.5, 0.5, "A4"), (61, 0.5, "B4"), (61.5, 5, "D5")), 56)
    guitar += [(60 + j * 0.09, 6, note(n), 52) for j, n in enumerate(("D3", "A3", "D4", "F#4"))]
    bass += [(60, 5, 38, 64)]
    played_by_hand = [list(zip(events, by_hand(events, seed), strict=True)) for seed, events in enumerate((guitar, piano, bass), 1)]

    def between(first, last):
        """What each layer sounds like when only these beats are played, and all that rings on after"""
        seconds = 72
        nylon, rhodes, low = ([made for written, made in part if first <= written[0] < last] for part in played_by_hand)
        wide = np.zeros((seconds * SR, 2))
        for i, chord in enumerate(bars):
            if i >= 8 and first <= i * 4 < last:
                notes = [n + 12 * (j > 1) for j, n in enumerate(upper(chord))]
                add(wide, strings(notes, 4 * DAWN_BEAT + (3 if i == 15 else 0), 1.3, 1.8, 1300 + 360 * (i - 8), 0.012 + 0.003 * min(i - 8, 5)), i * 4 * DAWN_BEAT)
        layers = (
            played(nylon, NYLON, seconds, 66) * 0.95,
            tremolo(low_pass(played(rhodes, RHODES, seconds, 66), 3600)) * 0.8,
            low_pass(played(low, BASS, seconds, 66), 1500) * 0.85 + worn_tape(wide),
        )
        return np.stack([heard_in(BIG, x, 0.32) for x in layers])

    def at(beat):
        return int(beat * DAWN_BEAT * SR)

    with ThreadPoolExecutor(3) as pool:
        body, last, again = pool.map(lambda beats: between(*beats), ((0, LAST_BAR), (LAST_BAR, 99), (AGAIN_FROM, LAST_BAR)))
    whole = faded(rising(warmed((body + last).sum(0)[: 68 * SR]), 0.3), 4)
    gain = gain_to(whole, -18)
    # Past the last bar's start it plays the fifth and sixth again over what's still ringing, then loops to the seventh
    end, early = at(LOOPS_TO) + 40 * SR, int(0.05 * SR)
    going_round = body[:, :end].copy()
    going_round[:, at(LAST_BAR) - early :] += again[:, at(LAST_BAR) - early - 40 * SR : end - 40 * SR]
    so_far = [warmed(going_round[: n + 1].sum(0)) * gain for n in range(3)]
    layers = [so_far[0].copy(), so_far[1] - so_far[0], so_far[2] - so_far[1]]
    rising(layers[0], 0.3)
    ending = faded(rising(warmed(last.sum(0)[at(LAST_BAR) - early : 68 * SR]), 0.02), 4) * gain
    return whole * gain, layers, ending


HELD_LOOP = round(295 * SR / hz(note("D3")))  # 295 turns of its D, and 442 of the A over it


def held_note():
    """Three voices on one D, a dark and a bright one of each to fade between, and an A over the middle"""
    turn = 2 * np.pi * np.arange(HELD_LOOP) / HELD_LOOP
    loud = 0.05 * haul_gain()
    spectrum = abs(np.fft.rfft(BIG, 10 * SR, axis=0)) ** 2

    def tone(cycles, phase, across):
        """In the room, which moves under a held note: so it's added a quarter turn off, as loud as it is on average"""
        f = cycles * SR / HELD_LOOP
        room = 0.35 * np.sqrt(spectrum[int((f - 4) * 10) : int((f + 4) * 10)].mean(0))
        dry, late = panned(np.sin(cycles * turn + phase), across), panned(np.cos(cycles * turn + phase), across)
        return dry + late * room * (1, -1)

    for i, (side, across) in enumerate((("left", -0.6), ("middle", 0), ("right", 0.6))):
        for shade, falls in (("dark", 1.25), ("bright", 0.8)):
            yield f"{side}-{shade}", sum(tone(k * 295, i, across) / k**falls for k in range(1, 9)) * loud
    yield "top", tone(442, 0, 0) * 0.8 * loud


def haul_gain():
    """What puts the note at -29 LUFS over a whole haul: lowered, hooked at 5 s and up at 24"""
    t = np.arange(30 * SR) / SR
    rise = np.clip((t - 5.6) / 18.4, 0, 1)
    x = panned(np.sin(2 * np.pi * hz(note("A3")) * t), 0) * (rise**2 * 0.8)[:, None]
    for i, cents in enumerate((-5, 0, 5)):
        phase = 2 * np.pi * np.cumsum(hz(note("D3")) * 2 ** (cents * (1 + rise * 1.2) / 1200)) / SR
        x += panned(sum(np.sin(k * phase + i) / k ** (1.25 - 0.45 * rise) for k in range(1, 9)), (-0.6, 0, 0.6)[i])
    x *= np.interp(t, [0, 1.5, 5, 23.6, 24.1, 30], [0, 0.5, 0.6, 1, 0, 0])[:, None] * 0.05
    return gain_to(heard_in(BIG, x, 0.35), -29)


def check_homeward(whole, names):
    """The layers add back up to the piece, and go round without a step"""
    heard = sum(read(OUT / f"{name}.ogg") for name in names)
    first_time = int(LAST_BAR * DAWN_BEAT * SR) - SR // 10
    left = heard[:first_time] - whole[:first_time]
    off = 10 * np.log10((left**2).mean() / (whole[:first_time] ** 2).mean())
    step, ordinary = join(heard[int(LOOPS_TO * DAWN_BEAT * SR) :])
    lufs, want = whole_lufs(heard[:first_time]), whole_lufs(whole[:first_time])
    good = off < -20 and step <= ordinary and abs(lufs - want) <= 0.5 and true_peak_db(heard) < -0.9
    print(f"homeward's layers together: {lufs:.1f} LUFS (want {want:.1f})  peak {true_peak_db(heard):.1f} dB  off the piece by {off:.0f} dB  join {step:.4f} of {ordinary:.4f}  {'pass' if good else 'FAIL'}")
    return good


def check_held(names):
    good = True
    for name in names:
        x = read(OUT / f"{name}.ogg")
        step, steepest = join(x)[0], abs(np.diff(x, axis=0)).max()  # A steady tone may well join where it's steepest
        fine = step <= 1.25 * steepest and len(x) == HELD_LOOP and true_peak_db(x) < -0.9
        good = good and fine
        print(f"{name:26s} {len(x) / SR:5.2f} s  {loop_lufs(x):6.1f} LUFS  join {step:.4f} of {steepest:.4f}  {'pass' if fine else 'FAIL'}")
    return good


if __name__ == "__main__":
    stings.SOUNDFONT = sys.argv[1]
    good = []
    for name, x, want in (("music-heading-out", heading_out(), -17), *((f"music-night-{i:02d}", x, -22) for i, x in enumerate(fragments(), 1))):
        write_ogg(OUT / f"{name}.ogg", x)
        good.append(check(OUT / f"{name}.ogg", want, loud=whole_lufs))
    whole, layers, ending = homeward()
    names = [f"music-homeward-{part}" for part in ("guitar", "piano", "strings")]
    for name, x in (*zip(names, layers, strict=True), ("music-homeward-end", ending)):
        write_ogg(OUT / f"{name}.ogg", x)
    good.append(check_homeward(whole, names))
    good.append(abs(whole_lufs(read(OUT / "music-homeward-end.ogg")) - whole_lufs(ending)) <= 0.5)
    print(f"Homeward loops to {(int(LOOPS_TO * DAWN_BEAT * SR) + 0.5) / SR:.6f} s: loop_offset in its three .import files")
    held = []
    for name, x in held_note():
        held.append(f"music-held-{name}")
        write_ogg(OUT / f"{held[-1]}.ogg", x, quality=9)
    good.append(check_held(held))
    sys.exit(not all(good))
