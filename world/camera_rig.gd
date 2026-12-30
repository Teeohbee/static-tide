@abstract
class_name CameraRig
extends RefCounted
# The game camera: how it gets to where it wants to be. HomeCamera and NightCamera say where that is for each kind of shot.
# The right stick (look) carries the follow shots round and over what they follow, and only leans the framed ones.

enum Shot {
	TITLE,  # A slow drift behind the title screen
	SAIL,  # Behind and above the tug, turned with it
	WALK,  # Behind the fisher, turned by the right stick
	FIRST_PERSON,  # Out of the fisher's own eyes, stood still
	TALK,  # Side on to the fisher and whoever they're talking to
	REST,  # Off the bow, looking back at the cabin and its lamp: going to sleep and waking
}

const TURN_SPEED := 1.6  # How quickly the camera swings round behind the tug
const FOLLOW_SPEED := 3.0  # How quickly the camera eases toward where it wants to be: 1 - exp(-k * dt), the same at any frame rate
const LOOK_SPEED := Vector2(2.4, 1.5)  # Radians a second
const WALK_TILT := Vector2(-0.35, 0.75)
const SAIL_TILT := Vector2(-0.22, 0.6)
const FIRST_PERSON_TILT := Vector2(-1.2, 1.1)
const GLANCE := Vector2(0.35, 0.2)
const GLANCE_EASE := 6.0
const HAND_FOLLOW_SPEED := 10.0  # The follow speed with a hand on the stick, so the camera keeps up with it
const HAND_OFF_SECONDS := 0.6
const RECENTRE_AFTER := 2.5  # Seconds under way before the sail shot goes back astern
const RECENTRE_SPEED := 1.2
const DRIFT_SPEED := 0.8
const DRIFT_WITHIN := 1.8  # Never swings round to face the fisher
const SHAKE_METRES := 0.08
const SHAKE_FADE := 12.0  # Per second: a shake is all but gone in a third of a second

var camera: Camera3D
var barge: Barge
var walker: Walker
var yaw := 0.0  # Which way the follow shots look from, in radians about Y
var swing := 0.0  # How far round from astern the player has turned the sail shot
var tilt := 0.0  # How far over the follow shots have been raised, looking down; below 0 looks up
var glance := Vector2.ZERO  # A framed shot's lean: x to the left, y up
var hold := false  # Tools that place the camera themselves set this, and the rig leaves it alone
var talk_focus := Vector3.INF  # Who the fisher is talking to, for the TALK shot
var menu_beside := false  # A menu sits on the right: the talk shot puts the two of them on the left
var title_time := 0.0
var _looked_at := Shot.TITLE  # The shot last looked round in
var _since_look := INF
var _shake := 0.0  # A rattle of the camera's position (a hull bump), dying away
var _shaken := Vector3.ZERO  # The offset the camera wears now
var _shake_time := 0.0

func _init(rig_camera: Camera3D, rig_barge: Barge, rig_walker: Walker) -> void:
	camera = rig_camera
	barge = rig_barge
	walker = rig_walker

@abstract func _target(shot: Shot) -> Transform3D

static func is_afloat(shot: Shot) -> bool:
	return shot in [Shot.TITLE, Shot.SAIL, Shot.REST]

# Jumps straight to the shot, facing the way the barge points when afloat
func snap(shot: Shot) -> void:
	if is_afloat(shot):
		yaw = barge.heading
	_face_front()
	camera.global_transform = target(shot)

func _face_front() -> void:
	swing = 0.0
	tilt = 0.0
	glance = Vector2.ZERO
	_since_look = INF

# push: the right stick, x right and y up
func look(push: Vector2, shot: Shot, delta: float) -> void:
	if shot != _looked_at:
		_looked_at = shot
		_face_front()
	_since_look = 0.0 if push != Vector2.ZERO else _since_look + delta
	var turn := push * LOOK_SPEED * delta
	match shot:
		Shot.TITLE:
			return
		Shot.WALK:
			yaw -= turn.x
			tilt = clampf(tilt - turn.y, WALK_TILT.x, WALK_TILT.y)
			if push == Vector2.ZERO:
				_drift_behind_the_fisher(delta)
		Shot.FIRST_PERSON:
			yaw -= turn.x
			tilt = clampf(tilt - turn.y, FIRST_PERSON_TILT.x, FIRST_PERSON_TILT.y)
		Shot.SAIL:
			swing = wrapf(swing - turn.x, -PI, PI)
			tilt = clampf(tilt - turn.y, SAIL_TILT.x, SAIL_TILT.y)
			if _since_look > RECENTRE_AFTER and barge.velocity.length() > 0.5:
				var left := exp(-RECENTRE_SPEED * delta)
				swing *= left
				tilt *= left
		_:
			glance = glance.lerp(Vector2(-push.x, push.y) * GLANCE, 1.0 - exp(-GLANCE_EASE * delta))

func _drift_behind_the_fisher(delta: float) -> void:
	if walker.speed() <= 0.5:
		return
	var weight := clampf(DRIFT_SPEED * delta, 0.0, 1.0)
	tilt = lerpf(tilt, 0.0, weight)
	if absf(angle_difference(yaw, walker.heading)) < DRIFT_WITHIN:
		yaw = lerp_angle(yaw, walker.heading, weight)

# Rattles the camera, amount 0 to 1, settling over a third of a second
func shake(amount: float) -> void:
	_shake = maxf(_shake, clampf(amount, 0.0, 1.0))

# Eases toward the shot. Afloat, the camera also swings round behind the barge.
func update(delta: float, shot: Shot) -> void:
	if shot == Shot.TITLE:
		title_time += delta
	if hold:
		return
	if is_afloat(shot):
		yaw = lerp_angle(yaw, barge.heading, 1.0 - exp(-TURN_SPEED * delta))
	var ease := lerpf(HAND_FOLLOW_SPEED, FOLLOW_SPEED, clampf(_since_look / HAND_OFF_SECONDS, 0.0, 1.0))
	var weight := 1.0 if shot == Shot.FIRST_PERSON else 1.0 - exp(-ease * delta)
	camera.global_position -= _shaken
	camera.global_transform = camera.global_transform.interpolate_with(target(shot), weight)
	_shake *= exp(-SHAKE_FADE * delta)
	_shake_time += delta
	var t := _shake_time
	_shaken = Vector3(sin(t * 53.0 + 0.7), sin(t * 41.0 + 1.9), sin(t * 47.0 + 3.1)) * _shake * SHAKE_METRES
	camera.global_position += _shaken

func target(shot: Shot) -> Transform3D:
	var framed := _target(shot)
	framed.basis = Basis(Vector3.UP, glance.x) * framed.basis * Basis(Vector3.RIGHT, glance.y)
	return framed

# The furthest point toward want that the camera can see from without going through anything
func pull_in(from: Vector3, want: Vector3, open_check: Callable) -> Vector3:
	var eye := from
	var steps := 24
	for i in range(1, steps + 1):
		var point := from.lerp(want, float(i) / steps)
		if not open_check.call(point):
			break
		eye = point
	return eye
