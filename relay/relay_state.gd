@abstract
class_name RelayState
extends RefCounted
# What RelayDirector needs to know about the game, and nothing else. In Deadcast the director read the GameState
# autoload directly; here it asks one of these, so the rules can be tested with a hand-set double
# (tests/doubles/fake_relay_state.gd) and the save can change shape without touching the relay.
#
# The questions are still Deadcast's (runs, pressure, victory, zones), because the trigger conditions in the
# placeholder scripts use them. An adapter over GameState comes with the RELAY terminal app, and the questions
# change with Static Tide's own relay lines (plan row C2): a run becomes a night's dive, a zone a site.

# Whether a script has been heard to the end (or its text delivered), so it isn't offered again.
@abstract func has_played(script_id: String) -> bool

# How many dives the player has finished. Triggers with "from_run" wait for it.
@abstract func run_count() -> int

# How far behind the player is. Triggers with "min_pressure" wait for it.
@abstract func pressure_level() -> int

# Whether the game has been won. Triggers with "requires_victory" wait for it.
@abstract func has_won() -> bool

# Whether a story flag is set. Triggers with "after_flag" wait for it, and with "after_flags" for every one listed.
@abstract func has_flag(flag_name: String) -> bool

# Whether any finished dive was in this zone. Triggers with "after_fishing_zone" wait for it.
@abstract func has_fished_zone(zone_id: String) -> bool

# How far the barge's antenna hears (0 without one). Triggers with "min_antenna" wait for it.
@abstract func antenna_level() -> int

# Today's day number, and the day a script was heard (0 if never). Triggers with "days_after_script" wait for them.
@abstract func today() -> int
@abstract func day_played(script_id: String) -> int
