@abstract
class_name BargeHull
extends RefCounted
# One long rounded hull that slides along what it touches and swings to lie along a wall it glances. No nodes.

const ALONG := [-2.9, 2.9, -2.2, 2.2, -1.45, 1.45, -0.7, 0.7, 0.0]  # Circles down the hull's middle, ends first
const RADIUS := 1.5
const SHOVE := 1.5  # Metres a second a hull already touching something is eased off it
const TURNING_WEIGHT := 6.0  # How much a shove on the bow moves the tug rather than turns it
const PASSES := 4
const ALONGSIDE := 0.9  # Radians a second it swings to lie along a wall it's sliding down...
const SLIDING := 1.2  # ...at this many metres a second or more
const GLANCING := PI * 0.42  # Only when it's this near to lying along it already

var is_touching := false

# Where the hull ends up, meaning to go to `next`. Returns {position, heading, velocity, wall}:
# wall points off whatever it ran into, or is zero
@abstract func settle(next: Vector3, heading: float, velocity: Vector3, delta: float) -> Dictionary

# Sliding down a wall at a slant, the hull comes round to lie along it
static func _swing_alongside(heading: float, wall: Vector3, velocity: Vector3, delta: float) -> float:
	if velocity.length() < SLIDING:
		return heading
	var ahead := Vector3(-sin(heading), 0, -cos(heading))
	var along := Vector3(-wall.z, 0, wall.x)
	if along.dot(ahead) < 0.0:
		along = -along
	var off := angle_difference(heading, atan2(-along.x, -along.z))
	if absf(off) > GLANCING or ahead.dot(wall) * signf(velocity.dot(ahead)) >= 0.0:
		return heading
	return heading + clampf(off, -ALONGSIDE * delta, ALONGSIDE * delta)
