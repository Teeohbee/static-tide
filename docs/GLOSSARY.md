# Static Tide glossary

The words the game, the code and the plans use for its world and its loop. One word per thing; the words to avoid are listed so they don't creep back in.

## The world

**Ward**:
Saltlight Ward, the flooded neon district at the bottom of the hill, where the game takes place.
_Avoid_: Sump, city

**Home**:
The rooftop above the flood where the player lives between nights, on foot, with the tug moored alongside.
_Avoid_: hub, base

**Zone**:
A place the player lives in: Home, or the old ward. In code, both extend `Zone`.
_Avoid_: level, map

**Parked**:
Still in the game's files but not offered at Home, until it moves there or is dropped.

**Upper Halcyon**:
The dry district up the hill, where Axiom runs things and the flood was decided.
_Avoid_: the hill (fine in dialogue, not in docs)

**Axiom**:
The corporation behind Upper Halcyon. It ordered the flood.

**Barge**:
The player's boat, a tug: where they sleep, keep the terminal and fit upgrades.
_Avoid_: trawler, rig (a rig is the winch and line gear on the barge)

**Regular**:
A named local the player sees again and again, with a role and a small arc of their own: Rui, Hex and Marta, and
the dock regulars on the quays (Pell, Ines, Old Bo, Sefa), who are clients of their own jobs.
_Avoid_: NPC, villager

**Passerby**:
A local on the quays who isn't a regular. In code, `Story.passerby` still voices the dock regulars, who began as
passersby.

## The rhythm

**Day**:
The half of the calendar day spent at Home: talk, buy, rest. Its clock stands still until the player rests or casts off.

**Dusk**:
The moment between day and night. Casting off from Home starts it.

**Night**:
The half of the day with one site to dive, from the terminal, or a **night's hauling** instead. The barge can still roam and fish until the player rests.

**Rest**:
Sleeping on the barge, which ends the night and starts the next day with its messages.

## The terminal

**Terminal**:
The screen on the barge where the night's work happens: the Signal trace, the relay and the board. Day fishing is from the bow, not here.
_Avoid_: computer, OS, console

**Relay**:
The terminal's messaging app: calls and messages from regulars and clients.

**Signal trace**:
The night interface for hauling: the line, the load, the timing.

## Fishing (by day)

**Fish**:
A living catch, sold to Rui or kept in the tank. Each kind has a fish log entry.

**Fish log**:
The record of every kind of fish caught, with sizes and stars.
_Avoid_: collection, bestiary

**Fight**:
How a kind of fish behaves on the line: its pattern (calm, darter, sulker, jumper, glitch, heavy) and the timings in its `fight` block in `data/fish.json`.

**Nibble**:
A fish trying the bait before it bites: a small dip of the float. Striking on one spooks the fish.

**Quick hook**:
Striking in the first 40% of the bite. The line starts slack; a late hook starts it with some strain already on.

**Run**:
A fish pulling hard one way. Steer against it or the line takes far more strain.

**Tell**:
The moment before a run, when the fish shows which way it's going. The chevrons flicker by the float.

**Tired**:
A fish worn down by reeling while it rests: no runs, and the reel winds faster, until it gets its breath back.

## Diving (by night)

**Site**:
A place under the water where records lie. A night is spent at one site.
_Avoid_: spot (a spot is a day fishing place, though sites sit under spots), level, zone

**Dive**:
A night's work at one site: two or three hauls.
_Avoid_: run (nothing resets)

**Haul**:
One pull of data up the line during a dive. It lands one record, cleanly or messily.
_Avoid_: catch (that's fish), cast

**Record**:
A piece of old data a haul lands: a letter, a log, a ticket. Its underlined words go to the bank.
_Avoid_: clue, file, document

**Messy haul**:
A haul that lands its record with some underlined words redacted, until a later haul at that site.

**Salvage**:
What a night brings up only to sell. On the terminal it's a record with no story value, which Hex buys; out hauling it's a thing off
the drowned streets, kept on the tug's deck until Hex buys it at a price set by its condition.
_Avoid_: loot, treasure

**Lore**:
A record about ward life. Some of its words go to the bank and act as decoys on later boards.

**Junk**:
A corrupt record worth nothing, or scrap.

## Out hauling (by night)

**Night's hauling**:
A whole night out over the drowned ward in the barge, instead of a night at a site. It starts from the tug at Home and ends tied up
at home.

**Still water**:
A smooth patch on the sea with something lying under it.

**Hold**:
The barge's room for what comes up: four things a night.

**Deck sonar**:
The screen, dials and levers the barge is steered and the winch is worked from out there. The terminal isn't used.
_Avoid_: console

**Shard**:
One of TIDEWARDEN's six logs, which tell why the ward flooded. They're records now, hauled by night: three for the
finale (job 7), three for the epilogue (job 8).

## Solving

**Job**:
One small mystery someone asks the player to solve. It spans two to four nights and at least two sites.
_Avoid_: case, quest, contract

**Client**:
The person a job is for, and whose reaction is its reward.

**Word**:
An underlined word from a landed record, tagged by kind (name, place, status, thing).
_Avoid_: clue, keyword, token

**Bank**:
Every word the player has collected, shared across jobs.
_Avoid_: inventory, word list

**Decoy**:
A word in the bank that fits a board line's kind but is the wrong answer.

**Board**:
A job's fill-in sentences, answered with words from the bank and checked as a batch.
_Avoid_: deduce screen, puzzle

**Job book**:
The jobs offered so far and how far each has got: open, solved or told. The player reads it on the ship log's jobs page.
_Avoid_: quest log, journal

**Ship log**:
The player's book on Y: jobs, the records landed, and the fish log. It says where to look and what's missing, never what a record means.
_Avoid_: quest log, journal

**Lead**:
Where a job, or the story, points next: a water that still holds something, or someone to see. The HUD shows one.
_Avoid_: objective, waypoint, hint

**Telling**:
Taking a solved job's answer to the client. The player always tells.
