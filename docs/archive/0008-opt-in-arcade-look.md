> **Outdated: this describes the old world and must not be followed.** See the world and art direction note in `CLAUDE.md`.

# Trial the native Arcade look on the gameplay camera

Status: accepted for the trial (2026-12-20)

The still comparison kept the HI-SCORE lettering and trim clearest at native resolution with RGB555 dithering off. The trial uses the normal gameplay camera and framing, with no 270-line Retro pass in the district. Display scaling still follows the game's output policy. The HUD, terminal and CAM 02 keep their existing viewports.

Display settings offer **Arcade look trial**, off by default. Fog and ambient lighting blend into the trial across the Washline Cut and Arcade Basin. The gameplay camera gets its own environment so the regular ward's weather, clock, probes and terminal feed continue to use the normal world environment. Keep the existing reflections and water motion while evaluating water separately.

Turning the trial off restores the existing camera environment and the player's Retro preference immediately. Compare the current and trial Arcade routes in the 800p performance probe. A controller playthrough and the Deck target of 40 fps average and 33 fps 1% low are required before making the look the district default.
