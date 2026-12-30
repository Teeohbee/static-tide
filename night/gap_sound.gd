class_name GapSound
extends RefCounted
# What the next gap asks to be played: ticks while the load would catch on it, quicker the worse it is, and a note once it won't

const SLOWEST := 0.5  # Seconds between ticks
const QUICKEST := 0.1
const WORST := 1.6  # Metres that would catch, for the quickest
const SINKS_FROM := -0.5  # Metres a second. On its way down there's nothing to line up for
const LOST := 0.25  # Metres that would catch again before it can have a second note

var _ticks_in := 0.0
var _noted: SteerHaul.Storey  # The floor that's had its note

# The cue due since the last step, or ""
func step(haul: SteerHaul, ahead: SteerHaul.Ahead, delta: float) -> String:
	_ticks_in = maxf(_ticks_in - delta, 0.0)
	if not haul.hooked:
		_noted = null
	if ahead == null or ahead.is_too_wide or haul.speed < SINKS_FROM:
		return ""
	if not ahead.is_lined_up:
		return _tick(ahead)
	if not ahead.is_steady or ahead.storey == _noted:
		return ""
	_noted = ahead.storey
	return "gap_lined_up"

func _tick(ahead: SteerHaul.Ahead) -> String:
	if ahead.off > LOST:
		_noted = null
	var every := every_so_often(ahead.off)
	_ticks_in = minf(_ticks_in, every)
	if _ticks_in > 0.0:
		return ""
	_ticks_in = every
	return "gap_tick_left" if ahead.side < 0.0 else "gap_tick_right"

static func every_so_often(off: float) -> float:
	return lerpf(SLOWEST, QUICKEST, clampf(off / WORST, 0.0, 1.0))
