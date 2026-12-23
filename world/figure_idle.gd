class_name FigureIdle
extends Node
# A segmented figure standing still: it breathes, shifts its weight every 4-8 s and now and then plays its fidget.
# Attached to a named figure it runs itself, turning to face whoever it's told to (face) with the head leading, and
# watching look_target while it's near and in front; the fisher's figure calls step() and blends it with the walk.

const BREATH := 0.01  # Torso scale either way
const BREATH_SECONDS := 4.0
const SHIFT_EVERY := Vector2(4.0, 8.0)
const FIDGET_EVERY := Vector2(10.0, 20.0)
const TURN_RATE := 10.0  # Per second: a body turn is all but done in 0.3 s
const LOOK_RATE := 8.0
const LOOK_RANGE := 4.5  # Metres
const LOOK_CONE := 1.3  # Radians either side of straight ahead
const LOOK_LIMIT := Vector2(1.0, 0.4)  # The head turns this far at most: yaw, pitch
const HEAD_HEIGHT := 1.55
const FIDGETS := {
	"sky": {"length": 3.0, "loop": false, "keys": [
		[0.0, {}],
		[0.7, {"head": Vector3(0.5, 0.2, 0), "torso": Vector3(0.06, 0, 0)}],
		[1.6, {"head": Vector3(0.45, -0.25, 0), "torso": Vector3(0.06, 0, 0)}],
		[2.2, {"head": Vector3(0.4, -0.2, 0), "torso": Vector3(0.04, 0, 0)}],
		[3.0, {}],
	]},
	"visor": {"length": 2.4, "loop": false, "keys": [
		[0.0, {}],
		[0.6, {"upper_arm_r": Vector3(1.45, 0, -0.3), "forearm_r": Vector3(1.65, 0, 0), "head": Vector3(-0.05, 0.1, 0)}],
		[1.2, {"upper_arm_r": Vector3(1.5, 0, -0.35), "forearm_r": Vector3(1.75, 0, 0), "head": Vector3(0.0, 0.1, 0)}],
		[1.6, {"upper_arm_r": Vector3(1.45, 0, -0.3), "forearm_r": Vector3(1.65, 0, 0), "head": Vector3(-0.05, 0.1, 0)}],
		[2.4, {}],
	]},
	"wipe": {"length": 3.6, "loop": false, "keys": [
		[0.0, {}],
		[0.6, {"upper_arm_r": Vector3(0.1, 0.0, 0), "forearm_r": Vector3(-0.11, -0.87, 0.64), "torso": Vector3(-0.12, 0, 0), "head": Vector3(-0.2, 0, 0)}],
		[1.2, {"upper_arm_r": Vector3(0.1, 0.25, 0), "forearm_r": Vector3(-0.11, -0.87, 0.64), "torso": Vector3(-0.12, 0.05, 0), "head": Vector3(-0.2, 0, 0)}],
		[1.8, {"upper_arm_r": Vector3(0.1, -0.25, 0), "forearm_r": Vector3(-0.11, -0.87, 0.64), "torso": Vector3(-0.12, -0.05, 0), "head": Vector3(-0.2, 0, 0)}],
		[2.4, {"upper_arm_r": Vector3(0.1, 0.25, 0), "forearm_r": Vector3(-0.11, -0.87, 0.64), "torso": Vector3(-0.12, 0.05, 0), "head": Vector3(-0.2, 0, 0)}],
		[3.0, {"upper_arm_r": Vector3(0.1, 0.0, 0), "forearm_r": Vector3(-0.11, -0.87, 0.64), "torso": Vector3(-0.12, 0, 0), "head": Vector3(-0.2, 0, 0)}],
		[3.6, {}],
	]},
	"stir": {"length": 4.4, "loop": false, "keys": [
		[0.0, {}],
		[0.7, {"upper_arm_r": Vector3(0.45, 0.0, 0.05), "forearm_r": Vector3(0.75, 0.0, 0.0), "torso": Vector3(-0.08, 0, 0), "head": Vector3(-0.2, -0.15, 0)}],
		[1.3, {"upper_arm_r": Vector3(0.55, 0.15, 0.12), "forearm_r": Vector3(0.7, 0.0, 0.1), "torso": Vector3(-0.08, 0.03, 0), "head": Vector3(-0.22, -0.15, 0)}],
		[1.9, {"upper_arm_r": Vector3(0.62, 0.0, 0.02), "forearm_r": Vector3(0.62, 0.0, 0.0), "torso": Vector3(-0.09, 0, 0), "head": Vector3(-0.22, -0.12, 0)}],
		[2.5, {"upper_arm_r": Vector3(0.52, -0.12, -0.06), "forearm_r": Vector3(0.72, 0.0, -0.1), "torso": Vector3(-0.08, -0.03, 0), "head": Vector3(-0.22, -0.15, 0)}],
		[3.1, {"upper_arm_r": Vector3(0.48, 0.0, 0.05), "forearm_r": Vector3(0.78, 0.0, 0.0), "torso": Vector3(-0.08, 0, 0), "head": Vector3(-0.2, -0.1, 0)}],
		[3.6, {"upper_arm_r": Vector3(0.7, 0.0, 0.05), "forearm_r": Vector3(1.1, 0.0, 0.0), "head": Vector3(0.05, 0, 0)}],
		[4.4, {}],
	]},
}

# One gesture a line, as the line starts (gesture_for picks one if the line doesn't name it)
const GESTURES := {
	"open_hand": {"length": 1.4, "loop": false, "keys": [
		[0.0, {}],
		[0.35, {"upper_arm_r": Vector3(0.7, 0.0, -0.25), "forearm_r": Vector3(0.9, 0.0, 0.3), "head": Vector3(0.0, 0.0, 0.06)}],
		[1.0, {"upper_arm_r": Vector3(0.65, 0.0, -0.3), "forearm_r": Vector3(0.85, 0.0, 0.35), "head": Vector3(0.0, 0.0, 0.04)}],
		[1.4, {}],
	]},
	"shrug": {"length": 1.2, "loop": false, "keys": [
		[0.0, {}],
		[0.3, {"upper_arm_l": Vector3(0.2, 0.0, -0.35), "upper_arm_r": Vector3(0.2, 0.0, 0.35), "forearm_l": Vector3(0.6, 0.0, 0.0),
			"forearm_r": Vector3(0.6, 0.0, 0.0), "head": Vector3(0.0, 0.0, 0.12), "torso": Vector3(0.04, 0.0, 0.0)}],
		[0.8, {"upper_arm_l": Vector3(0.15, 0.0, -0.3), "upper_arm_r": Vector3(0.15, 0.0, 0.3), "forearm_l": Vector3(0.5, 0.0, 0.0),
			"forearm_r": Vector3(0.5, 0.0, 0.0), "head": Vector3(0.0, 0.0, 0.1)}],
		[1.2, {}],
	]},
	"point": {"length": 1.3, "loop": false, "keys": [
		[0.0, {}],
		[0.3, {"upper_arm_r": Vector3(1.35, 0.0, -0.15), "forearm_r": Vector3(0.15, 0.0, 0.0), "torso": Vector3(-0.03, -0.08, 0.0)}],
		[0.9, {"upper_arm_r": Vector3(1.3, 0.0, -0.15), "forearm_r": Vector3(0.2, 0.0, 0.0), "torso": Vector3(-0.03, -0.08, 0.0)}],
		[1.3, {}],
	]},
	"lean_in": {"length": 1.5, "loop": false, "keys": [
		[0.0, {}],
		[0.4, {"torso": Vector3(-0.16, 0.0, 0.0), "head": Vector3(0.1, 0.0, 0.0)}],
		[1.1, {"torso": Vector3(-0.15, 0.0, 0.0), "head": Vector3(0.08, 0.0, 0.0)}],
		[1.5, {}],
	]},
}
const GESTURE_FADE := 0.25  # Seconds a cut-short gesture takes to fade out
const NOD_TIME := 0.32  # Seconds for the nod that each voice blip gets
const NOD_DEPTH := 0.07  # Radians the head dips

var figure: Node3D
var fidget := {}
var auto := true
var look_target := Vector3.INF  # A point in the world to watch, or INF
var face_yaw := NAN  # The yaw the body is turning to, or NAN to stay as it is
var _look := Vector2.ZERO  # The head's turn now, eased: yaw, pitch
var _gesture := {}
var _gesture_t := 0.0
var _fading := {}  # The gesture a new one cut short, fading out under it
var _fade_t := 0.0
var _nod := -1.0  # Seconds into the nod, or negative at rest
var _t := 0.0
var _shift := 0.0
var _shift_to := 0.0
var _next_shift := 0.0
var _fidget_at := 0.0
var _rng := RandomNumberGenerator.new()

static func attach(p_figure: Node3D, fidget_name: String, rng_seed := 0) -> FigureIdle:
	var idle := FigureIdle.new()
	idle.name = "Idle"
	idle.figure = p_figure
	idle.fidget = FIDGETS.get(fidget_name, {})
	idle._rng.seed = rng_seed if rng_seed != 0 else hash(p_figure.get_instance_id())
	idle._next_shift = idle._rng.randf_range(SHIFT_EVERY.x, SHIFT_EVERY.y) * 0.5
	idle._fidget_at = idle._rng.randf_range(FIDGET_EVERY.x, FIDGET_EVERY.y) * 0.5
	p_figure.add_child(idle)
	return idle

# This frame's pose, from rest
func step(delta: float) -> Dictionary:
	_t += delta
	if _t >= _next_shift:
		_shift_to = -1.0 if _shift_to > 0.0 else 1.0
		_next_shift = _t + _rng.randf_range(SHIFT_EVERY.x, SHIFT_EVERY.y)
	_shift = move_toward(_shift, _shift_to, delta * 0.8)
	var eased := smoothstep(-1.0, 1.0, _shift) * 2.0 - 1.0
	var pose := {"torso": Vector3(0, 0, 0.03 * eased), "head": Vector3(0, 0, -0.025 * eased)}
	if not fidget.is_empty() and _t >= _fidget_at:
		var into := _t - _fidget_at
		if into >= float(fidget["length"]):
			_fidget_at = _t + _rng.randf_range(FIDGET_EVERY.x, FIDGET_EVERY.y)
		else:
			pose.merge(FigurePose.sample(fidget, into), true)
	return pose

# A gesture for this line: the one it names, or one picked from its words so the same line always moves the same
static func gesture_for(line: Dictionary) -> String:
	if GESTURES.has(line.get("gesture", "")):
		return line.gesture
	var names := GESTURES.keys()
	return names[absi(hash(String(line.get("text", "")))) % names.size()]

# A new gesture takes over from one still playing, which fades out under it rather than snapping to rest
func gesture(gesture_name: String) -> void:
	if not _gesture.is_empty():
		_fading = FigurePose.sample(_gesture, _gesture_t)
		_fade_t = 0.0
	_gesture = GESTURES.get(gesture_name, {})
	_gesture_t = 0.0

func _gesture_pose(delta: float) -> Dictionary:
	if _gesture.is_empty():
		return {}
	_gesture_t += delta
	if _gesture_t >= float(_gesture["length"]):
		_gesture = {}
		return {}
	return FigurePose.sample(_gesture, _gesture_t)

# Adds a layer's turns on top of the pose (both from rest)
static func _layer(pose: Dictionary, layer: Dictionary) -> void:
	for seg: String in layer:
		pose[seg] = pose.get(seg, Vector3.ZERO) + (layer[seg] as Vector3)

# A voice blip: the head nods once
func speak() -> void:
	_nod = 0.0

# Turn to this yaw (radians about y, 0 facing -z), the head first; instantly puts the body straight there
func face(yaw: float, instantly := false) -> void:
	face_yaw = yaw
	if instantly and figure:
		figure.rotation.y = yaw
		_look = Vector2.ZERO

# The yaw that faces from one point to another
static func yaw_toward(from: Vector3, to: Vector3) -> float:
	return atan2(-(to.x - from.x), -(to.z - from.z))

# How far the head turns (yaw, pitch) from a body at body_yaw with its head at head to watch target: zero when the
# target is out of range or behind the body's cone, and never past LOOK_LIMIT
static func head_look(body_yaw: float, head: Vector3, target: Vector3) -> Vector2:
	if target == Vector3.INF:
		return Vector2.ZERO
	var flat := Vector2(target.x - head.x, target.z - head.z)
	if flat.length() > LOOK_RANGE or flat.length() < 0.01:
		return Vector2.ZERO
	var yaw := angle_difference(body_yaw, yaw_toward(head, target))
	if absf(yaw) > LOOK_CONE:
		return Vector2.ZERO
	var pitch := atan2(target.y - head.y, flat.length())
	return Vector2(clampf(yaw, -LOOK_LIMIT.x, LOOK_LIMIT.x), clampf(pitch, -LOOK_LIMIT.y, LOOK_LIMIT.y))

# Turns the body toward face_yaw and eases the head toward what it wants to watch; the head's turn, from rest
func regard(delta: float) -> Vector2:
	var body_yaw := figure.rotation.y
	var want := head_look(body_yaw, figure.global_position + Vector3(0, HEAD_HEIGHT, 0), look_target)
	if not is_nan(face_yaw):
		var left := angle_difference(body_yaw, face_yaw)
		want.x = clampf(left, -LOOK_LIMIT.x, LOOK_LIMIT.x)  # The head leads the turn
		figure.rotation.y = body_yaw + left * (1.0 - exp(-TURN_RATE * delta))
		if absf(left) < 0.05:
			want = head_look(figure.rotation.y, figure.global_position + Vector3(0, HEAD_HEIGHT, 0), look_target)
	_look = _look.lerp(want, 1.0 - exp(-LOOK_RATE * delta))
	return _look

func breath() -> float:
	return 1.0 + BREATH * sin(_t * TAU / BREATH_SECONDS)

func _process(delta: float) -> void:
	if not auto or figure == null:
		return
	var pose := step(delta)
	_layer(pose, _gesture_pose(delta))
	if not _fading.is_empty():
		_fade_t += delta
		var weight := 1.0 - smoothstep(0.0, GESTURE_FADE, _fade_t)
		var fading := {}
		for seg: String in _fading:
			fading[seg] = (_fading[seg] as Vector3) * weight
		_layer(pose, fading)
		if weight <= 0.0:
			_fading = {}
	var nod := 0.0
	if _nod >= 0.0:
		_nod += delta
		nod = -NOD_DEPTH * sin(PI * minf(_nod / NOD_TIME, 1.0))
		if _nod >= NOD_TIME:
			_nod = -1.0
	var look := regard(delta)
	pose["head"] = pose.get("head", Vector3.ZERO) + Vector3(look.y + nod, look.x, 0.0)
	FigurePose.apply(figure, pose)
	var torso: Node3D = figure.get_meta("segments", {}).get("torso")
	if torso:
		torso.scale.y = breath()
