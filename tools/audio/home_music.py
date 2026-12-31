# Home's music, cut from its lossless masters: the title, the opening, the first morning's two bars, and the loop in layers.
# The masters are too big for git (README.md). Writes audio/music-*.ogg, then measures them and every mix of the layers
import sys
from itertools import product
from pathlib import Path

from haul import OUT
from measure import SR, check, loop_lufs, read, true_peak_db, whole_lufs, write_ogg

OVERLAP = SR // 4  # At each end of a master that loops
TWO_BARS = int(8 * 60 / 78 * SR)
TIMES = ("day", "evening")
PARTS = ("rui", "hex", "pell", "bo", "yuki", "ines")
SIGNS = ("moon", "bath", "open", "cat", "peach", "swallow")
LOOPS = [f"home-{time}" for time in TIMES] + [f"part-{part}" for part in (*PARTS, "bo-tune")] + [f"hum-{sign}" for sign in SIGNS]


def finished(name):
    return OUT / f"music-{name}.ogg"


def check_mixes():
    """Every mix there can be, with all the signs humming at their loudest at once"""
    heard = {name: read(finished(name)) for name in LOOPS}
    hums = sum(abs(heard[f"hum-{sign}"]).max() for sign in SIGNS)
    good = []
    for time in TIMES:
        mixes = set()
        for given in product((False, True), repeat=len(PARTS)):
            parts = tuple(part for part, back in zip(PARTS, given, strict=True) if back)
            mixes |= {parts, tuple("bo-tune" if part == "bo" else part for part in parts)}
        peaks = {mix: abs(heard[f"home-{time}"] + sum(heard[f"part-{part}"] for part in mix)).max() for mix in mixes}
        mix = max(peaks, key=peaks.get)
        peak = 10 ** (true_peak_db(heard[f"home-{time}"] + sum(heard[f"part-{part}"] for part in mix)) / 20) + hums * (time == "evening")
        print(f"loudest of {len(mixes)} mixes by {time}: {peak:.2f} of full, {', '.join(mix)}")
        good.append(peak < 0.95)
    return all(good)


if __name__ == "__main__":
    masters = Path(sys.argv[1])
    good = []
    for name in ("title", "opening", "morning", *LOOPS):
        x = read(masters / f"music-{name}.flac")
        if name in LOOPS:
            x = x[OVERLAP:-OVERLAP]
        elif name == "morning":
            x = x[:TWO_BARS]
        write_ogg(finished(name), x)
        loud = loop_lufs if name in LOOPS else whole_lufs
        good.append(check(finished(name), round(loud(x), 1), loops=name in LOOPS, loud=loud, carries=0 if name.startswith("hum") else 50))
    lengths = {len(read(finished(name))) for name in LOOPS if not name.startswith("hum")}
    good += [check_mixes(), len(lengths) == 1]
    sys.exit(not all(good))
