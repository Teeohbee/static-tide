# You sail out to haul salvage; records stay on the terminal

Status: accepted (2026-12-24). Supersedes the part of [0004](0004-fishing-in-the-world-hauling-on-the-terminal.md) that keeps all hauling on the terminal. Its choice at dusk between a site and the sea is changed by [0016](0016-home-is-a-new-zone.md): from Home, a night is always out hauling. When salvage is paid for is changed by [0018](0018-finds-come-home-and-hex-buys-them.md).

ADR 0004 put hauling on the terminal because it was machine work. In play the haul was thin: about eight seconds each, and neither longer hauls nor a choice of signals improved it. A prototype that sails out over the drowned ward, looks for still water and steers the load up through the wreckage on a deck sonar did. Looking for things turned out to be fun in itself.

So at dusk you choose: moor at a site for a terminal night, or go out hauling. Going out brings home salvage, paid into the same wallet. The terminal still lands the records, and the story still needs them.

The alternatives were to move records out to sea as well, which means reworking the story before we know the loop holds up in the full game, and to leave the terminal as the only night, which leaves its thinnest part as it is.

## Consequences

- A night is one or the other, so hauling costs a night of the story.
- The night at sea is its own scene in `night/`, and its rules are nodeless like the rest. The ward hands over at dusk and gets the player back in the morning.
- Nothing about a night at sea is saved until you're home. Quitting partway restarts at dusk, as a terminal night does.
- A full hold pays more than a day's fish and less than any job, so jobs stay the main income.
