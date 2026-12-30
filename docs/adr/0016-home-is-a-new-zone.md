# Home is a new zone that replaces the ward

Status: superseded by [0019](0019-a-small-finished-game.md) where it parks the ward, which is deleted. Home stands as described. Accepted 2026-12-26; ended the ward's part in [0004](0004-fishing-in-the-world-hauling-on-the-terminal.md) and changed the choice at dusk in [0015](0015-sail-out-to-haul-salvage.md).

The ward was built to be sailed: six fishing sites, moorings, canals wide enough for the tug. Hauling moved the game's work out to sea and fishing is on its way out, so most of the ward is now room for things that are leaving. What the game needs between nights is a home.

So Home is a new place with a different job, not the ward reworked. It is one rooftop above the flood, on foot only: Rui's bar, Hex's workshop, neighbours to talk to, your tug moored in sight, and the sea, the sunken ward and the city all round. The tug is how you leave. Views and warmth come before things to do, and scenery is only scenery.

Three layouts were drawn: a courtyard between two towers, a rooftop, and a raft of lashed-up boats. The rooftop won because the sea is on every side of it. It borrows the courtyard's lit windows by standing its neighbours close.

The ward is replaced a piece at a time. Home is built beside it. Then one release sends new games, mornings, returns from sea and old saves to Home, and nothing leads to the ward. The ward is deleted only when everything parked has moved or been dropped, and Toby agrees.

The alternative was to rework the ward in place. That keeps its canals and moorings shaping a place nobody sails, and leaves the game half changed for as long as the work takes.

## Consequences

- What both places share (the screen, menus, talk, sleep, the hour and the weather) is `Zone`. `Ward` and `Home` each extend it and neither knows about the other, so the ward can be deleted without touching Home.
- Story that needs the ward's sites is parked: the eight jobs' records, the calls that offer them, and the ending. `core/parked.gd` says what is parked, and nothing parked is lost from a save. Until it moves, the game is Home and hauling.
- Gear that does nothing without the ward isn't sold at Home.
- The clock doesn't run at Home. Casting off starts the dusk, and sleeping, saving and the terminal stay in the tug's cabin.
- A save holds no position, so an old save opens at Home without a migration.
