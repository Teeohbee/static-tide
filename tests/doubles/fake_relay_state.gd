class_name FakeRelayState
extends RelayState
# A RelayState a test sets by hand, so RelayDirector can be tested without GameState. Starts as a new game: nothing
# played, no runs, no pressure, not won, no zones fished, no antenna.

var played_script_ids: Array[String] = []
var runs: int = 0
var pressure: int = 0
var won: bool = false
var fished_zone_ids: Array[String] = []
var flags_set: Array[String] = []
var antenna: int = 0
var day: int = 1
var days_played: Dictionary = {}  # script id -> the day it was heard

func mark_played(script_id: String) -> void:
	played_script_ids.append(script_id)
	days_played[script_id] = day

func has_played(script_id: String) -> bool:
	return script_id in played_script_ids

func run_count() -> int:
	return runs

func pressure_level() -> int:
	return pressure

func has_won() -> bool:
	return won

func has_flag(flag_name: String) -> bool:
	return flag_name in flags_set

func has_fished_zone(zone_id: String) -> bool:
	return zone_id in fished_zone_ids

func antenna_level() -> int:
	return antenna

func today() -> int:
	return day

func day_played(script_id: String) -> int:
	return int(days_played.get(script_id, 0))
