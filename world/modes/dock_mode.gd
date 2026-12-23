class_name DockMode
extends WardMode
# Tying up and casting off, played out: the barge eases into the mooring, bumps the quay and the fisher walks down
# the gangplank; boarding, the fisher walks back up it. A skips to the end after the first moment.

enum Step { GLIDE, WALK_OFF, WALK_ON }

const LEAST_GLIDE := 1.0  # Seconds, from right beside the mooring...
const MOST_GLIDE := 2.4  # ...and from the edge of its reach
const WALK_SECONDS := 1.0
const SKIP_AFTER := 0.3

var step := Step.GLIDE
var dock := ""
var elapsed := 0.0  # Since the sequence began
var _step_time := 0.0
var _from_position := Vector3.ZERO
var _from_heading := 0.0
var _to_heading := 0.0
var _swing := 0.6
var _under_way := 0.0
var glide_seconds := LEAST_GLIDE

func arrive(at_dock: String) -> void:
	dock = at_dock
	_from_position = ward.barge.position
	_from_heading = ward.barge.heading
	var d: Dictionary = WardPlaces.DOCKS[dock]
	_to_heading = DockingPath.way_round(_from_heading, d.heading)
	_swing = DockingPath.clear_swing(_from_position, _from_heading, d.barge, _to_heading)
	_under_way = clampf(ward.barge.velocity.dot(ward.barge.forward()) / ward.barge.max_speed, 0.0, 1.0)
	glide_seconds = lerpf(LEAST_GLIDE, MOST_GLIDE, clampf(_from_position.distance_to(d.barge) / Ashore.DOCK_RADIUS, 0.0, 1.0))
	ward.barge.velocity = Vector3.ZERO
	ward.barge.can_move = false
	_begin(Step.GLIDE)

func depart() -> void:
	dock = ward.shore.dock
	_begin(Step.WALK_ON)

func _begin(first: Step) -> void:
	elapsed = 0.0
	_step_time = 0.0
	step = first
	ward._set_mode(Ward.Mode.DOCK)

func is_arriving() -> bool:
	return step != Step.WALK_ON

func process(delta: float, input: WardInput) -> void:
	GameState.advance_time(delta)
	elapsed += delta
	_step_time += delta
	ward.hud.set_prompts([["A", "Skip"]] if elapsed >= SKIP_AFTER else [])
	if elapsed >= SKIP_AFTER and input.act_pressed:
		finish()
		return
	match step:
		Step.GLIDE:
			_glide()
		Step.WALK_OFF:
			_walk_plank(_step_time / WALK_SECONDS, false)
			if _step_time >= WALK_SECONDS:
				finish()
		Step.WALK_ON:
			_walk_plank(_step_time / WALK_SECONDS, true)
			if _step_time >= WALK_SECONDS:
				finish()

# The end state, whether played out or skipped to
func finish() -> void:
	if is_arriving():
		ward.shore.go(dock, _to_heading)
	else:
		ward.shore.board()

func _glide() -> void:
	var d: Dictionary = WardPlaces.DOCKS[dock]
	var pose := DockingPath.pose(_from_position, _from_heading, d.barge, _to_heading, _step_time / glide_seconds, _swing, _under_way)
	ward.barge.position = pose.position
	ward.barge.heading = pose.heading
	ward.barge.velocity = Vector3.ZERO
	if _step_time >= glide_seconds:
		Haptics.play("dock")
		Audio.play_cue("hull_bump")
		ward.shore.tie_up(dock, _to_heading)
		ward.camera_rig.yaw = ward.camera_rig.clear_yaw(ward.walker.heading)
		_step_time = 0.0
		step = Step.WALK_OFF
		_walk_plank(0.0, false)

# Along the gangplank: down it to the quay, or back up it aboard
func _walk_plank(t: float, aboard: bool) -> void:
	var walker := ward.walker
	var top: Vector3 = ward.shore.plank_top
	var foot: Vector3 = ward.shore.plank_foot
	var s := clampf(t, 0.0, 1.0)
	var from := foot if aboard else top
	var to := top if aboard else foot
	walker.position = from.lerp(to, s)
	var along := (to - from) / WALK_SECONDS
	walker.velocity = Vector3(along.x, 0, along.z) if s < 1.0 else Vector3.ZERO
	walker.heading = atan2(-along.x, -along.z)
