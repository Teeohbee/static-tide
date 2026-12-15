class_name ProbeClock
extends RefCounted
# The reflection probes capture once, so they keep whatever light they first saw. This says when to take them
# again: once night has fully fallen and once day has fully come, with a gap between so a dusk can't flicker it.

const NIGHT_BELOW := 0.1
const DAY_ABOVE := 0.9

var _is_day := -1  # -1 before the first look, then 0 night or 1 day as last captured

func needs_recapture(daylight: float) -> bool:
	var now := _is_day
	if daylight < NIGHT_BELOW:
		now = 0
	elif daylight > DAY_ABOVE:
		now = 1
	elif _is_day < 0:
		now = 1 if daylight >= 0.5 else 0
	var changed := _is_day >= 0 and now != _is_day
	_is_day = now
	return changed
