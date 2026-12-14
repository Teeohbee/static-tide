class_name GameRelayState
extends RelayState
# The relay's questions answered from GameState. Deadcast's runs are Static Tide's nights dived to the end and its
# zones are dive sites; Static Tide has no debt to fall behind on and no win, so pressure is 0 and has_won false
# until the relay lines (plan row C2) ask something else.

func has_played(script_id: String) -> bool:
	return script_id in GameState.relay_played

func run_count() -> int:
	return GameState.dives_done

func pressure_level() -> int:
	return 0

func has_won() -> bool:
	return false

func has_flag(flag_name: String) -> bool:
	return GameState.flag(flag_name)

func has_fished_zone(zone_id: String) -> bool:
	return GameState.dive_found.has(zone_id)

func antenna_level() -> int:
	return Upgrades.antenna_range(GameState.upgrades)

func today() -> int:
	return GameState.day

func day_played(script_id: String) -> int:
	return int(GameState.relay_played_days.get(script_id, 0))
