---
name: look-loop
description: Improve how something in the game looks by rounds of shoot, judge, fix and compare, with a fresh judge each round.
argument-hint: "[what to improve] [target or checks] [rounds]"
disable-model-invocation: true
---

# Look loop

Improve `$ARGUMENTS`. Five rounds at most unless told otherwise.

## Before round 1

Settle these, asking only for what can't be worked out:

- **Target:** a reference picture, or today's version as the one to beat.
- **Checks:** three to five things a still or a number can fail, such as "reads at 40 m at night". Include what `docs/style-guide.md` asks of it.
- **Fixed:** collision, camera, animated part names, triangle count.
- **Shots:** the same views, light and weather every round, always including the camera the player sees it from.

Run each shot tool through `tools/render.sh <tool> --out=<folder>`; its usage is at the top of its `.gd` in `tools/`:

| Subject | Tool |
|---|---|
| Home | `home_shots` |
| A night out | `haul_shots` |
| Finds and salvage | `find_shots` |
| The tug | `tug_shots` |
| People | `figure_lineup`, `head_check`, `portrait_sheet` |

If none shows the subject, add a view to the nearest one. Shoot the starting version: it's the first **best**.

## Each round

1. Fix the worst fault, one change at a time.
2. Shoot, then open every still. Reshoot if one is blank, frozen or badly framed.
3. Give a fresh subagent only the stills, target, checks and style guide, never the code or your reasoning. Label the new version and the best A and B, shuffled. Ask which is better, which checks each fails, and the three worst faults with the still that shows each.
4. If the new version wins, it's the best. If it loses or ties, go back to the best, undoing only this loop's changes.
5. Log one line: tried, saw, changed, verdict.

Keep stills in the scratchpad, a folder per round. Keep the log with your planning notes, not in the repo.

## Stopping

Stop when every check passes, the rounds run out, or two rounds running bring no gain. In the last case, suggest a different approach instead of polishing.

Then run `tests/run.sh`, and `tools/render.sh perf_probe --out=<folder>` before and after if the change costs anything per frame. Show before and after stills, the checks still failing, and what stills can't judge: feel, motion and taste are Toby's.
