class_name HelmPose
extends RefCounted
# The fisher steering: eyes and chest the way the tug is going. step() takes the helm's rudder and throttle and gives the
# upper body's pose (FigurePose).

const EASE := 7.0
const LOOK_INTO_TURN := 0.45  # Radians
const LOOK_ASTERN := Vector2(0.45, 0.85)  # Chest and head, over the shoulder
const LEAN_INTO_TURN := 0.07

var rudder := 0.0
var _astern := 0.0

func step(p_rudder: float, throttle: float, delta: float) -> Dictionary:
	var weight := 1.0 - exp(-EASE * delta)
	rudder = lerpf(rudder, p_rudder, weight)
	_astern = lerpf(_astern, 1.0 if throttle < 0.0 else 0.0, weight)
	var look := -rudder * LOOK_INTO_TURN * (1.0 - _astern)
	return {
		"torso": Vector3(-0.06, look * 0.3 - LOOK_ASTERN.x * _astern, -rudder * LEAN_INTO_TURN),
		"head": Vector3(0.02, look * 0.7 - LOOK_ASTERN.y * _astern, rudder * LEAN_INTO_TURN * 0.6),
	}
