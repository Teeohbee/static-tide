# One game, built on Static Tide

Status: accepted (2026-12-13)

Deadcast and Static Tide were the same world drawn twice: a barge, a drowned neon city, data fished out of the water, a corporate flood conspiracy. Deadcast's design remake (its issue #58) was heading towards a finite, cosy game with nights, regulars and places shown outside the terminal, which is what Static Tide already is. We decided to make one game, in this repo: Static Tide's 3D ward, tone and story shell, plus Deadcast's discovery (hauling records and the deduce board) and its shipping layer (input glyphs, display scaling, lifecycle log, audio cues).

Deadcast's code is **ported** in, copied and adapted with its tests, never merged as git history. Deadcast's repo stays untouched and its last release stays playable until this game replaces it, so there is always something to roll back to. Static Tide's own code is changed strangler-fig style, with characterisation tests before any split.

## Considered options

- **Refactor Deadcast in place and lift Static Tide's look kit.** Rejected: Deadcast is a terminal game with a global state reached from 31 scenes; giving it a 3D ward is a rebuild anyway.
- **Keep two games in one setting.** Rejected: both would stay half-finished.

The decision passed two gates first: an hour's play, and a run on the Deck and the Steam Machine.
