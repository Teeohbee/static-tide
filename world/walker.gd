class_name Walker
extends Node3D
# The fisher on foot: walks where the stick points (relative to the camera), turns to face the way it's going,
# and stays on its WalkMap. The figure bobs and leans with each step; see FisherFigure.animate for the hook a
# restyled figure plugs into.

signal stepped  # Each footfall, for footsteps or splashes

const SPEED := 2.2  # An unhurried walk at full tilt
const BRISK_SPEED := 3.4  # The Brisk walk setting
const SECONDS_TO_PACE := 0.2125  # From standing to full pace, or back, at either pace
const TURN_SPEED := 10.0
const RADIUS := 0.3
const STEPS_PER_METRE := 1.0  # About 2.2 steps a second at full pace
const BRISK_STEPS_PER_METRE := 1.35  # The old walk's quicker, shorter steps

var velocity := Vector3.ZERO
var brisk := false  # The Brisk walk setting
var heading := 0.0  # Radians about Y; 0 faces -z, like the barge
var map: WalkMap
var figure: Node3D
var body: Node3D  # Bobs and leans; the figure sits inside
var phase := 0.0
var _stride := 0.0

func _init() -> void:
	body = Node3D.new()
	add_child(body)
	set_figure(FisherFigure.new())

func set_figure(f: Node3D) -> void:
	if figure:
		figure.queue_free()
	figure = f
	body.add_child(f)

# Puts the walker down somewhere on a map, standing still
func place(on: WalkMap, at: Vector3, facing: float) -> void:
	map = on
	position = Vector3(at.x, on.floor_y, at.z)
	heading = facing
	velocity = Vector3.ZERO
	rotation.y = heading

# move: the stick, x right and y down, already turned to the camera's view (-z is up the screen)
func walk(move: Vector2, delta: float) -> void:
	if move.length() > 1.0:
		move = move.normalized()
	var pace := top_speed()
	var want := Vector3(move.x, 0, move.y) * pace
	velocity = velocity.move_toward(want, pace / SECONDS_TO_PACE * delta)
	if want.length() > 0.01:  # Any push turns them, so a light one never walks them sideways
		heading = lerp_angle(heading, atan2(-want.x, -want.z), clampf(TURN_SPEED * delta, 0.0, 1.0))
	var from := Vector2(position.x, position.z)
	var to := map.slide(from, Vector2(velocity.x, velocity.z) * delta, RADIUS)
	if delta > 0.0:
		var moved := (to - from) / delta
		velocity = Vector3(moved.x, 0, moved.y)
	position = Vector3(to.x, map.floor_y, to.y)

func top_speed() -> float:
	return BRISK_SPEED if brisk else SPEED

func speed() -> float:
	return Vector2(velocity.x, velocity.z).length()

func forward() -> Vector3:
	return Vector3(-sin(heading), 0, -cos(heading))

func _process(delta: float) -> void:
	rotation.y = heading
	var s := speed()
	_stride = lerpf(_stride, clampf(s / top_speed(), 0.0, 1.0), clampf(delta * 10.0, 0.0, 1.0))
	var before := floori(phase)
	phase += s * (BRISK_STEPS_PER_METRE if brisk else STEPS_PER_METRE) * delta
	if floori(phase) != before:
		stepped.emit()
	# A bounce on each step and a lean into the walk; a slow breath when standing
	var t := Time.get_ticks_msec() / 1000.0
	body.position.y = absf(sin(phase * PI)) * 0.05 * _stride + sin(t * 1.8) * 0.006 * (1.0 - _stride)
	body.rotation.x = -0.1 * _stride
	body.rotation.z = sin(phase * PI) * 0.035 * _stride
	if figure.has_method("animate"):
		figure.animate(_stride, phase)
