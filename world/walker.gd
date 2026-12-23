class_name Walker
extends Node3D
# The fisher on foot: walks where the stick points (relative to the camera), turns to face the way it's going,
# and stays on its WalkMap. phase counts steps, each whole number a foot coming down; see FisherFigure.animate for
# the hook a figure plugs into.

signal stepped  # Each footfall, for footsteps or splashes

const SPEED := 2.2  # An unhurried walk at full tilt
const BRISK_SPEED := 3.4  # The Brisk walk setting
const JOG_SPEED := 4.6  # The jog button, held
const SECONDS_TO_PACE := 0.2125  # From standing to full pace, or back, at either pace
const TURN_SPEED := 10.0
const RADIUS := 0.3
const STEP_LENGTH := Vector2(0.3, 0.68)  # Shortest and longest step, metres; the longest is what a leg reaches
const JOG_STEP := 1.25  # Metres, some of them in the air

var velocity := Vector3.ZERO
var brisk := false  # The Brisk walk setting
var jogging := false  # The jog button is held
var heading := 0.0  # Radians about Y; 0 faces -z, like the barge
var map: WalkMap
var figure: Node3D
var body: Node3D  # The figure sits inside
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
	map.near_y = at.y
	position = Vector3(at.x, on.floor_at(Vector2(at.x, at.z)), at.z)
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
	map.near_y = position.y
	var from := Vector2(position.x, position.z)
	var to := map.slide(from, Vector2(velocity.x, velocity.z) * delta, RADIUS)
	if delta > 0.0:
		var moved := (to - from) / delta
		velocity = Vector3(moved.x, 0, moved.y)
	position = Vector3(to.x, map.floor_at(to), to.y)

# Longer steps the faster the walk, up to what the legs reach; brisk past that is quicker steps, and a jog leaps
static func step_length(pace: float) -> float:
	return lerpf(clampf(0.3 + 0.17 * pace, STEP_LENGTH.x, STEP_LENGTH.y), JOG_STEP, jog_share(pace))

# 0 at any walk, 1 at a full jog
static func jog_share(pace: float) -> float:
	return clampf(inverse_lerp(BRISK_SPEED, JOG_SPEED, pace), 0.0, 1.0)

func top_speed() -> float:
	return JOG_SPEED if jogging else walking_pace()

func walking_pace() -> float:
	return BRISK_SPEED if brisk else SPEED

func speed() -> float:
	return Vector2(velocity.x, velocity.z).length()

func forward() -> Vector3:
	return Vector3(-sin(heading), 0, -cos(heading))

func _process(delta: float) -> void:
	rotation.y = heading
	var s := speed()
	_stride = lerpf(_stride, clampf(s / walking_pace(), 0.0, 1.0), clampf(delta * 10.0, 0.0, 1.0))
	var before := floori(phase)
	phase += s / step_length(s) * delta
	if floori(phase) != before:
		stepped.emit()
	if figure.has_method("animate"):
		figure.animate(_stride, phase, s, delta)
