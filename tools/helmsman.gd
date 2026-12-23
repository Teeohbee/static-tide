class_name Helmsman
extends RefCounted
# A steady hand for the tools and tests that know which way they want to go: turns a direction on the water into
# rudder and throttle.

const FULL_RUDDER_OFF := 0.2  # Radians off course that earn full rudder
const ASTERN_BEYOND := PI * 0.75  # Wanting to go further round than this from the bow, back up instead...
const STILL_ASTERN := PI * 0.58  # ...until it's come this far round
const EASE_OFF := 0.5  # Share of the throttle closed at full rudder
const BACKING_UP := 0.15

# way: x east, y south, as long as the throttle should be open (0 to 1). Returns (rudder, throttle)
static func helm(barge: Barge, way: Vector2) -> Vector2:
	if way.is_zero_approx():
		return Vector2.ZERO
	var off := angle_difference(barge.heading, atan2(-way.x, -way.y))
	var ahead := 1.0
	if absf(off) > (STILL_ASTERN if barge.velocity.dot(barge.forward()) < -BACKING_UP else ASTERN_BEYOND):
		off = angle_difference(barge.heading, atan2(way.x, way.y))
		ahead = -1.0
	var rudder := clampf(-off / FULL_RUDDER_OFF, -1.0, 1.0)
	return Vector2(rudder, ahead * minf(way.length(), 1.0) * maxf(cos(off), 0.0) * (1.0 - EASE_OFF * absf(rudder)))

static func sail(barge: Barge, way: Vector2, delta: float) -> void:
	var controls := helm(barge, way)
	barge.drive(controls.x, controls.y, delta)
