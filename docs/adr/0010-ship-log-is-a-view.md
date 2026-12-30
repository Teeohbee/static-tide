# The ship log is a view over the save, not a quest system

Status: superseded by [0019](0019-a-small-finished-game.md): there is no log. Accepted 2026-12-22.

Players lose track of open jobs between nights, and a landed record can't be read again once its card closes. The ship log on Y gathers jobs, records and fish in one place, and the HUD shows one lead.

`ShipLog` works every line out from what `GameState` already saves: the job book, the records found at each site, the upgrades and the story flags. It stores nothing, so the save format doesn't change and the log can't disagree with the game. The alternative, objectives with their own state, would need migrating and keeping in step with each story change.

The log says where to look and what's missing, never what a record means, because working that out is the game. A test holds every open job's page to that. A record out of the winch's reach is only mentioned once a night has been spent at its site.

The input action keeps its old id, `fish_log`, so saved control bindings still work.
