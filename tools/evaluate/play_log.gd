class_name PlayLog
extends RefCounted
# What happened in a played game and when, kept from outside the game. No nodes.

var now := 0.0  # Seconds of play
var night := 0  # 0 until the first time out
var spans: Array[Dictionary] = []  # {doing, seconds, night}
var notes: Array[Dictionary] = []
var _night_began: Array[float] = []
var _stretch := {}
var _longest := {}

func spend(doing: String, seconds: float) -> void:
	now += seconds
	if spans.is_empty() or spans[-1].doing != doing or spans[-1].night != night:
		spans.append({"doing": doing, "seconds": 0.0, "night": night})
	spans[-1].seconds += seconds

func note(what: String, about := {}) -> void:
	var made := {"what": what, "at": now, "night": night}
	made.merge(about)
	notes.append(made)

func begin_night() -> void:
	night += 1
	_night_began.append(now)

# How long something has gone on without a break
func watch(what: String, is_so: bool, seconds: float) -> void:
	_stretch[what] = _stretch.get(what, 0.0) + seconds if is_so else 0.0
	_longest[what] = maxf(_longest.get(what, 0.0), _stretch[what])

func longest_stretch(what: String) -> float:
	return _longest.get(what, 0.0)

func all(what: String) -> Array[Dictionary]:
	return notes.filter(func(it: Dictionary) -> bool: return it.what == what)

func total(doing: String) -> float:
	return spans.reduce(func(sum: float, it: Dictionary) -> float: return sum + (it.seconds if it.doing == doing else 0.0), 0.0)

func longest(doing: String) -> float:
	return spans.reduce(func(most: float, it: Dictionary) -> float: return maxf(most, it.seconds if it.doing == doing else 0.0), 0.0)

func night_lengths() -> Array[float]:
	var lengths: Array[float] = []
	for i in _night_began.size():
		lengths.append((_night_began[i + 1] if i + 1 < _night_began.size() else now) - _night_began[i])
	return lengths

func most_quiet_nights(what: String) -> int:
	var loud := all(what).map(func(it: Dictionary) -> int: return it.night)
	var most := 0
	var run := 0
	for n in range(1, night + 1):
		run = 0 if n in loud else run + 1
		most = maxi(most, run)
	return most
