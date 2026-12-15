class_name BargeMotion
extends RefCounted
# How the barge answers the stick, without the scene. The stick arrives already turned to the camera's view
# (x right, y down the screen), so "push where you want to go" holds in both models.
#   boat:   the stick names a heading. The rudder steers toward it, harder at speed; thrust runs along the
#           heading; the keel kills sideways drift; pointing behind you backs up at REVERSE_SHARE of top speed.
#   simple: the old drift. Velocity swings straight to the stick and the hull turns to face it (Simple steering).
# Each returns {"velocity": Vector3, "heading": float}; Barge.drive keeps it on the water.

const DEADZONE := 0.02  # Below this the stick is let go: the input map's own deadzone (0.15) has already taken the drift
const DRAG := 2.2  # Simple steering's slow-down when let go, metres a second a second
const TURN_SPEED := 2.6  # Simple steering's turn toward the stick
const COAST_DRAG := 1.2  # The boat's slow-down along the heading when let go: it carries way
const KEEL := 2.0  # How hard sideways drift dies away: e^-KEEL a second
const TURN_AT_REST := 0.5  # Radians a second the rudder manages standing still...
const TURN_AT_SPEED := 1.6  # ...and at top speed
const MIN_TURN_THRUST := 0.3  # Share of thrust kept while steering hard across
const REVERSE_ANGLE := PI * 0.75  # A stick pointing further than this from the bow backs up
const REVERSE_SHARE := 0.4

static func boat(velocity: Vector3, heading: float, stick: Vector2, max_speed: float, accel: float, delta: float) -> Dictionary:
	var strength := minf(stick.length(), 1.0)
	var forward_speed := velocity.dot(_forward(heading))
	var target_speed := 0.0
	if strength >= DEADZONE:
		var wanted := atan2(-stick.x, -stick.y)
		var off := angle_difference(heading, wanted)
		var steer_to := wanted
		if absf(off) > REVERSE_ANGLE:
			steer_to = wanted + PI  # Backing up: the stern swings toward the stick
			target_speed = -max_speed * REVERSE_SHARE * strength
		else:
			target_speed = max_speed * strength * maxf(cos(off), MIN_TURN_THRUST)
		var turn_rate := lerpf(TURN_AT_REST, TURN_AT_SPEED, clampf(absf(forward_speed) / max_speed, 0.0, 1.0))
		var turn := clampf(angle_difference(heading, steer_to), -turn_rate * delta, turn_rate * delta)
		heading = wrapf(heading + turn, -PI, PI)
	var ahead := _forward(heading)
	var side := Vector3(-ahead.z, 0, ahead.x)
	forward_speed = velocity.dot(ahead)
	var side_speed := velocity.dot(side) * exp(-KEEL * delta)
	if strength >= DEADZONE:
		forward_speed = move_toward(forward_speed, target_speed, accel * delta)
	else:
		forward_speed = move_toward(forward_speed, 0.0, COAST_DRAG * delta)
	return {"velocity": ahead * forward_speed + side * side_speed, "heading": heading}

static func simple(velocity: Vector3, heading: float, stick: Vector2, max_speed: float, accel: float, delta: float) -> Dictionary:
	var want := Vector3(stick.x, 0, stick.y) * max_speed
	if want.length() > 0.1:
		velocity = velocity.move_toward(want, accel * delta)
		heading = lerp_angle(heading, atan2(-want.x, -want.z), clampf(TURN_SPEED * delta, 0.0, 1.0))
	else:
		velocity = velocity.move_toward(Vector3.ZERO, DRAG * delta)
	return {"velocity": velocity, "heading": heading}

static func _forward(heading: float) -> Vector3:
	return Vector3(-sin(heading), 0, -cos(heading))
