class_name BargeMotion
extends RefCounted
# How the barge answers the stick, without the scene. The stick arrives already turned to the camera's view
# (x right, y down the screen), so "push where you want to go" holds in both models.
#   boat:   the stick names a heading. The rudder steers toward it, harder at speed; thrust runs along the
#           heading; the keel kills sideways drift; pointing behind you backs up at REVERSE_SHARE of top speed.
#   simple: the old drift. Velocity swings straight to the stick and the hull turns to face it (Simple steering).
# Each returns {"velocity": Vector3, "heading": float}; Barge.drive keeps it on the water.

const DEADZONE := 0.0001  # The stick arrives with its deadzone already taken (WardInput.stick): any push counts
const DRAG := 2.2  # Simple steering's slow-down when let go, metres a second a second
const TURN_SPEED := 2.6  # Simple steering's turn toward the stick
const COAST_DRAG := 1.2  # The boat's slow-down along the heading when let go: it carries way
const KEEL := 2.0  # How hard sideways drift dies away: e^-KEEL a second
const TURN_AT_REST := 0.5  # Radians a second the rudder manages standing still...
const TURN_AT_SPEED := 1.6  # ...and at top speed
const MIN_TURN_THRUST := 0.3  # Share of thrust kept while steering hard across
const REVERSE_ANGLE := PI * 0.75  # A stick pointing further than this from the bow backs up
const REVERSE_SHARE := 0.4
const BANK_MAX := deg_to_rad(4.0)
const PITCH_MAX := deg_to_rad(2.0)
const COAST_PITCH := deg_to_rad(1.0)  # The bow's dip when coasting under COAST_DRAG alone
const SQUAT_MAX := 0.04  # Metres the stern settles at full throttle
const BOB_RATE_AT_SPEED := 1.6
const RESTITUTION := 0.4  # Share of the speed into a quay the barge bounces back with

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

# The hull's lean under way, in radians and metres. speed runs along the heading, yaw_rate is radians a second
# (positive turns left) and surge is speed's change, metres a second a second
static func pose(speed: float, yaw_rate: float, surge: float, max_speed: float, accel: float) -> Dictionary:
	var turning := speed * yaw_rate / (max_speed * TURN_AT_SPEED)
	var gaining := surge * signf(speed) if speed != 0.0 else absf(surge)  # Speeding up either way lifts the bow
	var pitch := gaining / accel * PITCH_MAX if gaining >= 0.0 else gaining / COAST_DRAG * COAST_PITCH
	return {
		"bank": clampf(turning, -1.0, 1.0) * BANK_MAX,
		"pitch": clampf(pitch, -PITCH_MAX, PITCH_MAX),
		"squat": clampf(gaining / accel, 0.0, 1.0) * SQUAT_MAX,
	}

# Off a quay whose face points along wall_normal: the speed into it comes back at RESTITUTION, the speed along it stays
static func bounce(velocity: Vector3, wall_normal: Vector3) -> Vector3:
	var into := velocity.dot(wall_normal)
	if into >= 0.0:
		return velocity
	return velocity - wall_normal * into * (1.0 + RESTITUTION)

static func bob_rate(speed: float, max_speed: float) -> float:
	return lerpf(1.0, BOB_RATE_AT_SPEED, clampf(absf(speed) / max_speed, 0.0, 1.0))

static func _forward(heading: float) -> Vector3:
	return Vector3(-sin(heading), 0, -cos(heading))
