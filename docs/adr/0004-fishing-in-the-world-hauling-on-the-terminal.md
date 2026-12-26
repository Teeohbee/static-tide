# Fishing happens in the world; the night haul stays on the terminal

Status: accepted (2026-12-14); its choice to keep all hauling on the terminal is superseded by [0015](0015-sail-out-to-haul-salvage.md), which sails out for salvage. Records are still hauled there. The ward it describes is parked by [0016](0016-home-is-a-new-zone.md).

Day fishing moved from a 3D overlay into the terminal's REEL app in December 2026 (5569851), on the reasoning that fish were steady money rather than the core verb. The look and feel review found the opposite in play: fishing is where players spend their time, and fishing it through a picture-in-picture camera feed reads as a spreadsheet with a window. So we split by what you look at: by day you fish from the bow, full screen, in the world, with a slim instrument overlay; by night the haul stays on the terminal, because hauling records is machine work, and the rig shows in the world through the terminal's camera inset.

## Consequences

- `FishMode` (world/modes/fish_mode.gd) drives a `ReelApp` directly. `ReelApp` and `FishingSession` stay the rules; only the presentation moved. The camera rig has a shot per beat (`FISH_CAST`, `FISH_FLOAT`, `FISH_FIGHT`, `FISH_LAND`).
- The terminal's REEL app and its view stayed until the new mode was built, then went in one PR (B10), so the rollback is one revert. `ReelApp` keeps its name: it's the rules `FishMode` plays.
- Fishing's feel (personalities, nibbles, the hook-set, the catch reveal) is now built in the world's language: picture, sound and rumble on one frame. The terminal keeps the green look for the haul, the relay and the board.
- Revisits the spec's Q5 and Q5c ("the reel needs no skill fix"; picture-in-picture for the float).
