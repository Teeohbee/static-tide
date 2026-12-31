# Making the sounds

These scripts write the files in `audio/`, then measure each one as finished: loudness, peak, and the step where a loop comes
round. They print `FAIL` and exit 1 if any is off. They aren't in the exported game.

    python3 -m venv .venv && .venv/bin/pip install numpy scipy    # also needs ffmpeg and oggenc (vorbis-tools) on the path
    .venv/bin/python tools/audio/tug.py                           # the three engines, and the water along the hull
    .venv/bin/python tools/audio/haul.py                          # the winch, brake, knocks, surfacing and stowing
    .venv/bin/python tools/audio/guides.py                        # what guides you: gaps, still water and the buoy's bell
    .venv/bin/python tools/audio/stings.py MuseScore_General.sf3  # what plays as a find comes up. Also needs fluidsynth
    .venv/bin/python tools/audio/night_music.py MuseScore_General.sf3  # the night's music. Needs fluidsynth too, and takes two minutes
    .venv/bin/python tools/audio/home_music.py MASTERS            # Home's music, cut from its lossless masters

Running one again gives the same files. A new loop needs `loop=true` in its `.import`, and every new file a line in `audio/CREDITS.md`.
Homeward's three layers also need the `loop_offset` it prints: they start at the top, then go round from the seventh bar.
`sources/` has the CC0 recordings `haul.py` cuts up. The credits say whose they are.

Home's masters (`music-*.flac`, 64 MB) are too big for git, so they're kept outside it. They were made with the soundfont below.

## The soundfont

Instruments come from MuseScore General (MIT, 39 MB), which is too big for git. Get `MuseScore_General.sf3` from
<https://ftp.osuosl.org/pub/musescore/soundfont/MuseScore_General/> and keep it out of the repo. SHA-256:

    5b85b6c2c61d10b2b91cddd41efcce7b25cd31c8271d511c73afafbef20b6fa3
