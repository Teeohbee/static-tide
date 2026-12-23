> **Outdated: this describes the old world and must not be followed.** See the world and art direction note in `CLAUDE.md`.

# Make the Arcade look the default

Status: accepted (2026-12-22)

ADR 0009 held the Arcade look back until it had passed controller play and the Deck budget. Nothing has been released, so make it the default first and check it on the Deck as the look we intend to ship. Later lighting work is then tuned once, against the right look.

The look is on for a new player and for a settings file from before the toggle existed, unless that file has the retro filter on, which the look would hide. A saved choice is kept under its original key, `arcade_trial`. The earlier look stays selectable in Display settings.

The Deck budget of 40 fps average and 33 fps 1% low still has to pass before a release. If it doesn't, tune the look or revert this default. The performance probe now measures the Arcade look unless given `--arcade=current`.
