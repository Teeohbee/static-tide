class_name HelmPose
extends RefCounted
# The fisher sat in the stern, steering: a hand on the tiller, the other on a knee, eyes the way the barge is going.
# step() takes the helm's rudder and throttle and gives the body's pose (FigurePose); the barge solves the hand onto
# the tiller.

const SEAT := Vector3(0.58, 0.69, 3.93)  # The deck under them, in the barge hull's frame
const HIP_DROP := 0.37  # From standing down onto the locker
const FOOT_AHEAD := 0.3
const KNEES_APART := 0.09
const EASE := 7.0
const LOOK_INTO_TURN := 0.45  # Radians
const LOOK_ASTERN := Vector2(0.45, 0.85)  # Chest and head, over the shoulder
const LEAN_INTO_TURN := 0.07
const HAND_ON_KNEE := Vector3(0.17, 0.62, -0.3)
const ELBOW_HINTS := {"l": Vector3(-0.4, -0.6, 0.5), "r": Vector3(0.6, -0.3, 0.4)}

var rudder := 0.0
var _astern := 0.0
var _legs := {}

func _init(figure: Node3D) -> void:
	var segs: Dictionary = figure.get_meta("segments")
	for side: String in ["l", "r"]:
		var shin: Node3D = segs["shin_" + side]
		var ankle: Vector3 = shin.get_meta("tip")
		var hip: float = segs.pelvis.position.y + segs["thigh_" + side].position.y - HIP_DROP
		var foot_height: float = hip + HIP_DROP + shin.position.y + ankle.y
		_legs[side] = FisherFigure._solve_leg(shin.position, ankle, Vector3(0, foot_height - hip, -FOOT_AHEAD))

func step(p_rudder: float, throttle: float, delta: float) -> Dictionary:
	var weight := 1.0 - exp(-EASE * delta)
	rudder = lerpf(rudder, p_rudder, weight)
	_astern = lerpf(_astern, 1.0 if throttle < 0.0 else 0.0, weight)
	var look := -rudder * LOOK_INTO_TURN * (1.0 - _astern)
	var pose := {
		"torso": Vector3(-0.06, look * 0.3 - LOOK_ASTERN.x * _astern, -rudder * LEAN_INTO_TURN),
		"head": Vector3(0.02, look * 0.7 - LOOK_ASTERN.y * _astern, rudder * LEAN_INTO_TURN * 0.6),
	}
	for side: String in _legs:
		pose["thigh_" + side] = Vector3(_legs[side].x, KNEES_APART * (1.0 if side == "l" else -1.0), 0)
		pose["shin_" + side] = Vector3(_legs[side].y, 0, 0)
	return pose
