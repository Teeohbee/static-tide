# Finds come home, and Hex buys them

Status: accepted (2026-12-26). Changes the part of [0015](0015-sail-out-to-haul-salvage.md) that pays you on return. Follows [0016](0016-home-is-a-new-zone.md).

A night out used to end on a tally screen at sea that paid you there. What you hauled never reached Home, and Home had one less reason to walk across it.

Now the night fades to morning at Home. Your finds are on the tug's foredeck, and Hex pays for them in person, at the price each had when it came up.

The alternative was to keep the pay on return and only show the finds. That is simpler, but leaves them as scenery and Hex with nothing to do with hauling.

## Consequences

- Unsold finds are saved, in an optional key. An older save has none, and needs no migration.
- You can head out again with finds unsold. They wait at Home and take no room in the night's hold. The deck shows the latest four.
- A find keeps its price from the night it came up, so changing the prices in `data/salvage.json` leaves it alone.
- Giving up a night still brings back nothing.
- You can be out of pocket until you've seen Hex, so the morning says the haul is waiting.
