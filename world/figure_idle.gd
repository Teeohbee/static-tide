class_name FigureIdle
extends Node
# A segmented figure standing still: it breathes, shifts its weight every 4-8 s and now and then plays its fidget.
# Attached to a named figure it runs itself; the fisher's figure calls step() and blends it with the walk.

const BREATH := 0.01  # Torso scale either way
const BREATH_SECONDS := 4.0
const SHIFT_EVERY := Vector2(4.0, 8.0)
const FIDGET_EVERY := Vector2(10.0, 20.0)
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
}

var figure: Node3D
var fidget := {}
var auto := true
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

func breath() -> float:
	return 1.0 + BREATH * sin(_t * TAU / BREATH_SECONDS)

func _process(delta: float) -> void:
	if not auto or figure == null:
		return
	FigurePose.apply(figure, step(delta))
	var torso: Node3D = figure.get_meta("segments", {}).get("torso")
	if torso:
		torso.scale.y = breath()
