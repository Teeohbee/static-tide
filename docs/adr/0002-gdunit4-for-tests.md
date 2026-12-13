# gdUnit4 is the test framework

Status: accepted (2026-12-13)

Deadcast used GUT (890 tests), Static Tide gdUnit4 (101, including 24 full-ward playthroughs). We kept gdUnit4, the host's, and port Deadcast's tests into it rather than run two frameworks. The code coming across is small (the haul sim, relay runner, input glyphs, display scaling, lifecycle log and audio cues), and its golden-run tests are plain assertions that port easily, while the full-ward flows would be costly to rewrite.

gdUnit4 is installed by gd-plug (`plug.gd`) and is not committed; `tests/run.sh` runs it headless.
