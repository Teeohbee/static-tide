> **Outdated: this describes the old world and must not be followed.** See the world and art direction note in `CLAUDE.md`.

# Extend the Arcade look across the ward

Status: accepted (2026-12-20); its condition for the default is superseded by [0011](0011-arcade-look-by-default.md)

The playable Arcade trial establishes the native-resolution presentation, indigo fog and cool ambient light. Extend that treatment to the gameplay camera across the ward while keeping the Arcade and Washline at full strength. Elsewhere start at a reduced strength and tune each route against the trial. Use the fisher's position when ashore and the barge's position when aboard, so the district blend follows the player.

The gameplay camera owns the environment override. The HUD, terminal and CAM 02 retain their viewports and the existing output scaling policy. The world environment continues to drive weather, daylight and reflection probes. The player's existing Arcade trial selection remains opt-in during rollout. Turning it off restores the base camera environment and Retro preference immediately.

The look becomes the default only after controller play and the Deck budget of 40 fps average and 33 fps 1% low pass. Keep the current look selectable for rollback and preserve saved choices when promoting the setting.
