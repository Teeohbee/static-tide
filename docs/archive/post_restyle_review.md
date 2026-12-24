> **Outdated: a record of the game on 2026-12-23, before its findings were acted on.** The Deck frame-rate check it asks for (F18) is still to do.

# Post-restyle review

Status: acted on in #166 to #169 and #171 (reviewed 2026-12-23).

**Compared:** `ca8ece1` (06:32, the parent of world v2's first commit) with `42c1afd`. Code at `ca8ece1` is identical to the last merge before it, `2f6ce74`; the two commits between only retire docs. Where it helps, `914cf31` (after world v2, before the new cast) is used as a midpoint to tell the two restyles apart. Main has since gained `793cd6d` and `5ab01d9`, which only touch `steam/`.

**Words used:** *confirmed* means measured, run or seen. *Suspected* means read from code or one picture. "World v2" is #162, "the cast and 1974 pass" is #163. "Older" means it was there at `ca8ece1`.

## 1. Verdict

**Healthy, and safe to keep. Not ready to tag a release.** Both restyles are already merged, so "safe to merge" is settled. The game imports without errors, all tests that run pass, the whole story can be played to the end with a pad, an old save loads, and it runs better than before.

But the restyles did not leave gameplay and layout unchanged. World v2 replaced the map, handling, docking and prompts on purpose, and lost some weather by the look of it by accident.

Top five:

1. **Weather mostly stopped showing (F1).** Clear and amber-sky days look the same, there are no stars, and a neon storm no longer slants the rain or breaks the signs.
2. **The first job points to the wrong place (F2).** The log says Yuki is "By the Washline Cut". Yuki now stands outside the area the game calls that.
3. **The documented "safe to remove now" list breaks the game (F3).** Tried in a copy: every start fails to load six resources.
4. **The build grew from 13.3 MB to 57.0 MB (F4).** 35.5 MB is cast textures; about 10 MB is files the game never uses.
5. **Green tests cover less than they seem to (F5).** 25 cases are switched off, and several suites test people who are no longer in the ward.

## 2. Findings

Effort: S under an hour, M half a day, L more. Those are sizes for a person.

### Breakage and changed behaviour

| ID | Issue | Evidence | Impact | Effort | Risk of fixing | Recommendation |
|---|---|---|---|---|---|---|
| F1 | World v2 draws only rain, mist and bob from the weather. Sky colours, stars, sun, wind and sign flicker are still defined but never read. *Confirmed.* | `world/ward.gd` `apply_weather_look` reads `fog` and `bob` only; `WeatherLook.SKIES`, `wind` and `flicker` have no live reader. Stills of six weathers in both builds. World v2 also deleted the tests for it (`test_ward_weather.gd`: storm, stars, sky). | Six weathers read as about four. The HUD says "AMBER SKY" over an ordinary dusk. | M | Low to medium: touches the picture shader | Wanted (D1). Give `WardLook` a sky tint, wind and storm flicker, and bring the tests back |
| F2 | Job 1 sends you to the wrong place. *Confirmed.* | `core/ship_log.gd:154` and `data/jobs/job_1.json:14` say "by the Washline Cut". `WardPlaces.region_at` starts that region at x -15; Yuki is at x -4.4, in "saltlight". No mooring is in the Washline Cut. | A new player searches the wrong water in the first job | S | Low | Change the words (D2) |
| F3 | `WORLD_V2.md` "Safe to remove now" is wrong. *Confirmed by trying it.* | `world/ward.gd:133` loads `look/environment/grade_post.gdshader`. `barge_dressing.gd:37` and `WardBuilder.new` (barge, night rig) create a `DistrictKit`, which loads `look/surfaces/*`, `canal_water.tres` and `window_glass.gdshader`. | Anyone who follows the doc breaks the game | S | None | Correct the list first, before any clean-up |
| F6 | World v2 changed gameplay and layout, which the restyles were meant to leave alone. *Confirmed, and deliberate by its commits.* | New map: start to estuary is 54 m, was 142 m. Moorings moved and renamed. Docking reach 5.5 m, was 3.0. Hailing reach 7.0 m, was 7.5. Turning, reversing and wall contact rewritten (`barge_motion.gd`, `barge_hull.gd`). One prompt at a time, plus a new `next_target` button. Casts stop short of walls. | Sailing is shorter and easier. Fish, reel, economy, dive and story rules have no changes at all | - | High to undo | Keep (D3) |
| F7 | Pell's conversation shot is blocked by a lantern and a canopy. *Confirmed from one standing spot.* | Same shot at `914cf31` and now. The cast and 1974 pass added a pink neon tube across it. | You can hardly see Pell while they talk | S | Low | Add a clear eye for that spot, or move the lantern |

Nothing broken was found in: missing resources, node paths, signals, animations, attachments, navigation, collision or interactions. The ward audit reports 0 problems in all 14 checks. Saves are unchanged: `core/game_state.gd` has no diff, and a day-9 save written by the old build loaded with everything intact and the tug in clear water.

### Unfinished work

| ID | Issue | Evidence | Impact | Effort | Risk of fixing | Recommendation |
|---|---|---|---|---|---|---|
| F8 | Ink cracks on tellies and rounded ends. *Confirmed; flicker in motion is suspected.* | `WardPeriod.telly()` builds two boxes and four tubes whose front faces share a plane. Seen on both tellies, the stall counter end and the BAIT NOODLES board. The audit passes them; probably each overlap is under its 0.06 m2 limit. | Small, but it is at Rui's, which everyone sees | S | Low: needs a re-bake | Set each piece back a few millimetres |
| F9 | Sefa's knee looks detached and the shin meets the foot rail. *Suspected, one angle.* | Still from behind the stool | Minor | S | Low | Look at it in the game first |
| F10 | The rod is still plain black and Bo's raft keeps some blue. *Confirmed.* | Stills | Cosmetic | S | Low | Leave unless it bothers you |

Every named character (Rui, Hex, Pell, Ines, Bo, Yuki, Sefa) and the player uses a new model with a matching portrait. No old figure is left in the ward, and no real TODO was found in code.

### Dead weight

| ID | Issue | Evidence | Impact | Effort | Risk of fixing | Recommendation |
|---|---|---|---|---|---|---|
| F4 | Build size: 13.3 MB, then 19.3 MB after world v2, now 57.0 MB. *Confirmed by exporting all three.* | 26 cast textures at 1024 px, 1,365 KB each. | Bigger download; not a speed problem | S | Low: a look check at 512 px | Leave for now and watch pack size (D4). If it grows, try 512 px for the extras first |
| F11 | About 10 MB in the build is never used. *Confirmed.* | `docs/screenshots/on-foot` 6.8 MB (no `.gdignore`), old Kenney kits 3.2 MB, `lookdev` and `world_v2/tools` under 0.1 MB. All but the last are older. | Waste | S | Low | Add a `.gdignore` and export filters. This needs no deletions |
| F12 | The old world is still loaded for a few helpers. *Confirmed.* | `ward_builder.gd`, `outer_ward.gd`, `rui_shop.gd` and `district_kit.gd` (about 118 KB) build nothing you see, but the tug, night rig and markers use their materials and shapes. | Blocks most of the clean-up | M | Medium: touches the tug's looks | Move the helpers to one small file, then delete |

No orphaned `.uid` or `.import` files.

### Duplication

| ID | Issue | Evidence | Impact | Effort | Risk of fixing | Recommendation |
|---|---|---|---|---|---|---|
| F13 | Three 1974 palettes. *Confirmed.* | `WardPalette.PAINT`, constants in `HarbourProps`, and hardcoded copies in `ui/portrait_kit.gd:44` | A colour change needs three edits | S | Low | Point the portraits at the `HarbourProps` constants. Leave the ward's own |
| F14 | City light `show()` exists twice by hand. *Confirmed.* | `ward_surface.gdshaderinc:105` and `ward_picture.glsl:117`; ADR 0013 says they must match | Could drift apart | S | Low | Add a test that compares the two texts |

### Structure

| ID | Issue | Evidence | Impact | Effort | Risk of fixing | Recommendation |
|---|---|---|---|---|---|---|
| F5 | Tests that no longer guard the game. *Confirmed.* | 1,225 cases and 0 skipped before; 1,267 and 25 skipped now. World v2 switched off 7 suites and removed or replaced about 49 cases. `test_dialogue_staging`, `test_look_and_turn`, `test_walk_cycle` and others still build the old Rui, Hex or fisher. `test_walk_cycle.gd:114` expects Rui to wipe; the live one stirs. `test_walk_map.gd:35` checks the old map's moorings and shop door. | A break in the new cast's staging could pass | M | Low | Point staging tests at `HarbourCast`; delete the 7 suites with the old world |
| F15 | Docs that no longer match. *Confirmed.* | `WORLD_V2.md:106` says outlines on people are on by default (now off). `README.md:46` names the old moorings. `ui/portrait_kit.gd:5` and its test mention bone faces. Four comments cite ADR 0006, now archived. ADR 0005 is marked accepted, but the cast now uses skinned models. `docs/harbour-cast.md` reads as work in progress on a merged branch. | Misleads the next person | S | None | One docs commit |
| F16 | `world/ward.gd` is 935 lines. *Confirmed; older, and world v2 made it smaller.* | `wc -l` | None today | L | Medium | Leave |

### Performance

Deck preset, 1280x800, on an M4 MacBook Air. Three alternating runs of each build with nothing else running. **None of this was measured on a Deck.**

| | Before world v2 | Now |
|---|---|---|
| Average fps over the tour | 57.3 to 57.6 | 61.8 to 61.9 |
| 1% low | 42.0 to 47.4 | 53.4 to 55.0 |
| Draw calls, tour average | about 576 | 221 |
| Texture memory | 864 MB | 352 MB |
| Buffer memory | 190 MB | 123 MB |
| Time to build the ward | 6.6 s | 1.1 s |

The display held some legs at 60 fps, so the real gain is probably larger. Memory was measured in one oversized window, the same for every build, so compare the columns and ignore the absolute values.

- The cast and 1974 pass cost nothing measurable in frame rate against `914cf31`. It added 35.5 MB of textures and 8 MB of buffers.
- The probe's "peak VRAM" is no use for comparing builds: the same build reported from 530 to 807 MB, because the driver reserves memory in blocks.
- Lights and fog: the ward uses its own shaders, so Godot's shadowed lights and fog no longer cost anything there.

| ID | Issue | Evidence | Impact | Effort | Risk of fixing | Recommendation |
|---|---|---|---|---|---|---|
| F17 | A single long frame while walking. *Confirmed; the cause is unknown.* | 125 and 145 ms in 2 of 7 current runs, 136 ms in 1 of 4 at `914cf31`, none in 4 before world v2 | A rare hitch, possibly the first draw of the shop | M | Low | Check on the Deck before fixing |
| F18 | No Deck or Linux measurement. *Confirmed.* | Docs and this review are Mac only | The 40/33 fps budget is unproven where it counts | S | None | Do this before any `v*` tag |

### Visual consistency

People, places and portraits now share one palette, by day, dusk and night. Apart from F7 to F10, two small points: at night Ines, in dark red, is hard to pick out against the towers, and Bo's face is hidden in conversation because Bo looks away over the water (older staging). Neither is worth changing without your eye on it.

## 3. Deletion candidates

Nothing has been deleted. Sizes are files in git.

**Safe** - removed together in a copy; see "Trial" below.

| Path | Size | Why it looks unused | Confidence |
|---|---|---|---|
| `lookdev/`, with `tests/fast/test_n64_preview.gd` | 10.2 MB | Only its own test and tools load it | High |
| `world/spot_landmarks.gd` | 12 KB | Replaced by `ward_marks.gd`; one comment mentions it | High |
| `world/probe_clock.gd`, with its test | 1 KB | Only its test uses it | High |
| `terminal/terminal_screen_material.gdshader` | 1 KB | Replaced by `ward_screen.gdshader` | High |

Trial: with exactly these gone from a copy, it imports cleanly, the game starts, and the fast suite and the whole-story test pass. The Kenney kits were in the first attempt too. The game and the whole-story test did not miss them, but 5 test cases did, so they moved to "needs checking".

**Archive outside the project**

| Path | Size | Why | Confidence |
|---|---|---|---|
| `docs/fixes/` | 2.8 MB | Before and after pictures of finished work; `FIXES.md` links to them | High |
| `docs/screenshots/on-foot/` | 1.2 MB | Pictures of the old world, no links found. Takes 6.8 MB of the build | High |

**Needs checking** - do not delete yet

| Path | Size | What still uses it |
|---|---|---|
| `world/look/surfaces/`, `look/water/canal_water.*`, `look/props/steam.gdshader`, `window_glass.gdshader` | 18 KB | Loaded by `DistrictKit`. Goes with F12 |
| `world/look/environment/`, `look/rain/` | 21 KB | `grade_post.gdshader` is live. The fish and figure line-up tools use the night sky |
| `assets/kenney/city-commercial`, `city-industrial`, `retro-urban`, `watercraft` | 9.4 MB | Only the old-world builders and two test suites (`test_building_macro`, `test_walk_map`). Goes with F12. Keep `input-glyphs`, which the UI uses |
| `ward_builder.gd`, `outer_ward.gd`, `rui_shop.gd`, `district_kit.gd`, `look/holo`, `look/screens`, `look/skyline`, and the 7 skipped suites | about 132 KB plus tests | Goes with F12 |

**Space saved:** safe about 10.2 MB; archive about 4.0 MB; needs checking about 9.6 MB. Total about 24 MB of files. The build would shrink by about 10 MB, and F11 gets that without deleting anything. Git history keeps its size either way.

## 4. Leave alone

- **The 26 PNGs beside the cast models.** They look unused and duplicate the `.glb` files, but the imported models load them.
- **`data/jobs/` and `data/boards/`.** Found by folder scan, so a search shows no references.
- **`reference/ward/` (23 MB).** The project's source of truth, and Godot ignores it.
- **`world/figure_kit.gd`.** Looks replaced, but the fish, the portraits and the new figures use it.
- **`arcade_look` in the settings file.** Does nothing now, but keeps old settings files readable.
- **`ward.gd`, `barge.gd` and the colours in `barge_dressing.gd`.** Long, but working and well covered.
- **The 10,200 `is_inside_tree()` errors in the test log.** Same count at `914cf31` and now, tests only.
- **Story lines about the old map**, such as "The stall with the lanterns, west end". You plan to rework the story. F2 is listed separately because it misdirects the player.

## 5. Clean-up plan

One branch per batch, so `git revert` or dropping the branch undoes it. After every batch run `tests/run.sh`.

| Batch | Findings | What | Also test | Watch for afterwards |
|---|---|---|---|---|
| 1. Wrong directions | F2, F3 | Yuki's pointer; correct the deletion list | Play job 1 from a new game | - |
| 2. Weather | F1 | Sky, wind, storm flicker, tests | Stills of all six weathers; the frame-time probe before and after | Frame rate in a storm |
| 3. Small visual fixes | F7, F8, F9 | Pell's shot, the shared faces, Sefa's knee | Ward audit; talk to Pell and Sefa | - |
| 4. Build size | F11 | Export filters and `.gdignore` | Export and start the Linux build | Pack size on each release |
| 5. Tests and docs | F5, F13, F14, F15 | Staging tests on the real cast; docs; palette; `show()` check | - | Skipped count should fall |
| 6. Safe deletions | Section 3, safe and archive | Delete with `trash`, in one commit | Clean import, export, `tests/run.sh slow` | - |
| 7. Old world out | F12, rest of section 3 | Move the helpers, then delete the old builders, the Kenney kits and their suites | Tug, night rig and marker stills; slow tests; the probe | Tug fittings and upgrades |

Before any tag, whichever batches you choose: measure on the Deck (F17, F18).

**Decisions** (Toby, 2026-12-23)

- **D1. Yes.** Every weather should look different; it adds to the mood and atmosphere. Batch 2 goes ahead when picked.
- **D2. Change the words** for Yuki, as the smallest fix. The Washline Cut's edge stays put.
- **D3. All meant to stay.** World v2 replaced much of the base game on purpose. `next_target` is LB (C on a keyboard): with two or more things in reach, it moves the prompt to the next one.
- **D4. 57 MB is fine for now**, with pack size to watch. Batch 4 is only the export filters and `.gdignore`; texture sizes wait.

## 6. Not tested

- A Steam Deck, Linux, or the exported build running. The export was made and its contents read, but not started.
- A real gamepad, rumble, or sound by ear.
- High quality frame times, and long sessions (memory growth, heat).
- Weather other than the probe's default for frame times.
- Every conversation angle: one standing spot per person was photographed.
- Movement between stills: flicker, foot sliding and clipping during animation were not watched.
- Old saves beyond one made for this review.
