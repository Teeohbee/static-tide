class_name Lightning
extends RefCounted
# A strike's light on the sky and the water: 1 as a near one hits, and gone in under a second. Screen effects soften it or put it out

const FAR := 0.55  # How bright the farthest strike is beside the nearest
const FADES := 4.5  # A second
const SOFT := 0.3  # How bright at most with effects REDUCED...
const SOFT_RISES := 1.0  # ...and how much brighter it gets a second, so it never jumps
const SOFT_FADES := 1.5
const OUT := 0.02

var effects := GameSettings.EFFECTS_FULL:
	set(value):
		effects = value
		light = 0.0
		_rising_to = 0.0
var light := 0.0
var _rising_to := 0.0

# closeness: 0 far to 1 near
func strike(closeness: float) -> void:
	var bright := lerpf(FAR, 1.0, closeness)
	match effects:
		GameSettings.EFFECTS_FULL:
			light = bright
		GameSettings.EFFECTS_REDUCED:
			_rising_to = bright * SOFT

func step(delta: float) -> void:
	if _rising_to > light:
		light = minf(light + SOFT_RISES * delta, _rising_to)
		return
	_rising_to = 0.0
	light *= exp(-(FADES if effects == GameSettings.EFFECTS_FULL else SOFT_FADES) * delta)
	if light < OUT:
		light = 0.0
