class_name WinchDrop
extends RefCounted
# Lowering the hook to a find: the arm swings out, the hook goes into the water, then down to the bed

const LOWERS_AT := 0.75  # Seconds in
const WET_AT := 1.45
const TAKES := 2.5
const UNDER := -0.85  # Height of the line's foot once it's in: deep enough that a storm's trough doesn't bare the hook

var _time := 0.0

# What happened, if anything: paying_out, wet or down
func step(delta: float) -> StringName:
	var was := _time
	_time = minf(_time + delta, TAKES)
	if was < WET_AT and is_wet():
		return &"wet"
	if was < TAKES and is_down():
		return &"down"
	return &"paying_out" if was <= LOWERS_AT and is_paying_out() else &""

func skip() -> void:
	_time = TAKES

func is_wet() -> bool:
	return _time >= WET_AT

func is_down() -> bool:
	return _time >= TAKES

func is_paying_out() -> bool:
	return _time > LOWERS_AT and not is_down()

func height() -> float:
	return lerpf(Rhoda.STOWED, UNDER, pow(clampf(inverse_lerp(LOWERS_AT, WET_AT, _time), 0.0, 1.0), 1.6))

# 0 at the surface to 1 at the bed
func sunk() -> float:
	return smoothstep(WET_AT, TAKES, _time)
