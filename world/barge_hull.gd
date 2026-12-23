class_name BargeHull
extends RefCounted
# The tug against the ward: one long rounded hull that slides along what it touches and swings to lie along a wall it
# glances. No nodes.

const SHOVE := 1.5  # Metres a second a hull already touching something is eased off it
const TURNING_WEIGHT := 6.0  # How much a shove on the bow moves the tug rather than turns it
const PASSES := 4
const ALONGSIDE := 0.9  # Radians a second it swings to lie along a wall it's sliding down...
const SLIDING := 1.2  # ...at this many metres a second or more
const GLANCING := PI * 0.42  # Only when it's this near to lying along it already

var is_touching := false

# Where the hull ends up, meaning to go to `next`. Returns {position, heading, velocity, wall}:
# wall points off whatever it ran into, or is zero
func settle(next: Vector3, heading: float, velocity: Vector3, delta: float) -> Dictionary:
	var wall := Vector3.ZERO
	is_touching = false
	if WardPlaces.hull_clearance(next, heading) < 0.0:
		is_touching = true
		wall = WardPlaces.hull_way_out(next, heading)
		var most := velocity.length() * delta + SHOVE * delta
		for attempt in PASSES:
			for along: float in WardPlaces.HULL:
				var eased := _ease_out(next, heading, along, most)
				next = eased.position
				heading = eased.heading
			if WardPlaces.hull_clearance(next, heading) >= 0.0:
				break
		velocity = BargeMotion.bounce(velocity, wall)
		heading = _swing_alongside(heading, wall, velocity, delta)
	return {"position": Vector3(next.x, 0, next.z), "heading": heading, "velocity": velocity, "wall": wall}

# One part of the hull, eased out of whatever it's in: some by sliding the tug, some by turning it
static func _ease_out(at: Vector3, heading: float, along: float, most: float) -> Dictionary:
	var ahead := Vector2(-sin(heading), -cos(heading))
	var part := Vector2(at.x, at.z) + ahead * along
	var depth := WardPlaces.HULL_RADIUS - WardPlaces.clearance(part)
	if depth <= 0.0:
		return {"position": at, "heading": heading}
	var out := WardPlaces.way_out(part)
	var lever := along * Vector2(ahead.y, -ahead.x).dot(out)
	var share := minf(depth, most) / (1.0 + lever * lever / TURNING_WEIGHT)
	return {"position": at + Vector3(out.x, 0, out.y) * share, "heading": heading + lever / TURNING_WEIGHT * share}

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
