class_name HomeHull
extends BargeHull
# The tug's hull against the rough Home's water instead of the ward's

var water: HomeWater

func _init(home_water: HomeWater) -> void:
	water = home_water

func settle(next: Vector3, heading: float, velocity: Vector3, delta: float) -> Dictionary:
	var wall := Vector3.ZERO
	var part := _tightest(next, heading)
	is_touching = water.clearance(part) < WardPlaces.HULL_RADIUS
	if is_touching:
		var out := water.way_out(part)
		wall = Vector3(out.x, 0, out.y)
		var most := velocity.length() * delta + SHOVE * delta
		for attempt in PASSES:
			for along: float in WardPlaces.HULL:
				var eased := _ease_off(next, heading, along, most)
				next = eased.position
				heading = eased.heading
			if water.clearance(_tightest(next, heading)) >= WardPlaces.HULL_RADIUS:
				break
		velocity = BargeMotion.bounce(velocity, wall)
		heading = _swing_alongside(heading, wall, velocity, delta)
	return {"position": Vector3(next.x, 0, next.z), "heading": heading, "velocity": velocity, "wall": wall}

func _tightest(p: Vector3, heading: float) -> Vector2:
	var ahead := Vector2(-sin(heading), -cos(heading))
	var tightest := Vector2(p.x, p.z)
	var best := INF
	for along: float in WardPlaces.HULL:
		var there := Vector2(p.x, p.z) + ahead * along
		var room := water.clearance(there)
		if room < best:
			best = room
			tightest = there
	return tightest

func _ease_off(from: Vector3, heading: float, along: float, most: float) -> Dictionary:
	var ahead := Vector2(-sin(heading), -cos(heading))
	var part := Vector2(from.x, from.z) + ahead * along
	var depth := WardPlaces.HULL_RADIUS - water.clearance(part)
	if depth <= 0.0:
		return {"position": from, "heading": heading}
	var out := water.way_out(part)
	var lever := along * Vector2(ahead.y, -ahead.x).dot(out)
	var share := minf(depth, most) / (1.0 + lever * lever / TURNING_WEIGHT)
	return {"position": from + Vector3(out.x, 0, out.y) * share, "heading": heading + lever / TURNING_WEIGHT * share}
