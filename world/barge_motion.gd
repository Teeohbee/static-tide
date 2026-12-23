class_name BargeMotion
extends RefCounted
# How the barge answers the helm, without the scene. The throttle pushes along the heading, ahead or astern at
# REVERSE_SHARE of top speed; the rudder turns the bow the way the stick goes, harder at speed; the keel kills
# sideways drift. Barge.drive keeps it on the water.

const COAST_DRAG := 1.2  # The boat's slow-down along the heading when let go: it carries way
const KEEL := 2.0  # How hard sideways drift dies away: e^-KEEL a second
const TURN_AT_REST := 0.8  # Radians a second at full rudder standing still...
const TURN_AT_SPEED := 1.6  # ...and at top speed
const FULL_RUDDER_AT := 0.5  # Share of top speed by which the rudder has all its bite
const REVERSE_SHARE := 0.4
const BANK_MAX := deg_to_rad(4.0)
const PITCH_MAX := deg_to_rad(2.0)
const COAST_PITCH := deg_to_rad(1.0)  # The bow's dip when coasting under COAST_DRAG alone
const SQUAT_MAX := 0.04  # Metres the stern settles at full throttle
const BOB_RATE_AT_SPEED := 1.6
const RESTITUTION := 0.4  # Share of the speed into a quay the barge bounces back with, running into it hard
const SOFT_TOUCH := 1.0  # Metres a second into it that don't bounce at all...
const HARD_KNOCK := 2.5  # ...and that bounce all they will

# rudder is -1 left to 1 right, throttle -1 astern to 1 ahead. Returns {"velocity": Vector3, "heading": float}
static func boat(velocity: Vector3, heading: float, rudder: float, throttle: float, max_speed: float, accel: float, delta: float) -> Dictionary:
	var way := clampf(absf(velocity.dot(_forward(heading))) / (max_speed * FULL_RUDDER_AT), 0.0, 1.0)
	heading = wrapf(heading - rudder * lerpf(TURN_AT_REST, TURN_AT_SPEED, way) * delta, -PI, PI)
	var ahead := _forward(heading)
	var side := Vector3(-ahead.z, 0, ahead.x)
	var forward_speed := velocity.dot(ahead)
	var side_speed := velocity.dot(side) * exp(-KEEL * delta)
	if throttle != 0.0:
		forward_speed = move_toward(forward_speed, max_speed * throttle * (1.0 if throttle > 0.0 else REVERSE_SHARE), accel * delta)
	else:
		forward_speed = move_toward(forward_speed, 0.0, COAST_DRAG * delta)
	return {"velocity": ahead * forward_speed + side * side_speed, "heading": heading}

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
	return velocity - wall_normal * into * (1.0 + RESTITUTION * smoothstep(SOFT_TOUCH, HARD_KNOCK, -into))

static func bob_rate(speed: float, max_speed: float) -> float:
	return lerpf(1.0, BOB_RATE_AT_SPEED, clampf(absf(speed) / max_speed, 0.0, 1.0))

static func _forward(heading: float) -> Vector3:
	return Vector3(-sin(heading), 0, -cos(heading))
