class_name BargeHull
extends RefCounted
# The tug against the ward: one long rounded hull that slides along what it touches, swings to lie along a wall it
# glances, and eases itself out when it's been pinned for a while. No nodes.

const SHOVE := 1.5  # Metres a second a hull already touching something is eased off it
const TURNING_WEIGHT := 6.0  # How much a shove on the bow moves the tug rather than turns it
const PASSES := 4
const ALONGSIDE := 0.9  # Radians a second it swings to lie along a wall it's sliding down...
const SLIDING := 1.2  # ...at this many metres a second or more
const GLANCING := PI * 0.42  # Only when it's this near to lying along it already
const PINNED_AFTER := 1.0  # Seconds of pushing and getting nowhere before it frees itself
const NOWHERE := 0.35  # Metres a second the way the stick points that count as getting nowhere
const TURNING := 0.4  # Radians a second that count as still coming round
const FREEING_SPEED := 0.6
const OUTWARD := 0.45  # How far off the wall it's guided, against along it
const MOST_FREEING := 5.0
const LEAST_PUSH := 0.2
const NEW_PUSH := 0.6  # Radians the stick swings that make it a new push
const ELSEWHERE := 12.0  # Metres off that make it a new place

var pinned_for := 0.0
var freeing_for := 0.0  # Above zero while it eases itself out
var is_touching := false
var _way_round := 1.0
var _tried: Array[float] = []  # The ways round it has already gone for this push
var _tried_at := Vector3.ZERO
var _tried_push := Vector2.ZERO

# Where the hull ends up, meaning to go from `from` to `next`. push is the stick. Returns {position, heading, velocity, wall}:
# wall points off whatever it ran into, or is zero
func settle(from: Vector3, next: Vector3, from_heading: float, heading: float, velocity: Vector3, push: Vector2, delta: float) -> Dictionary:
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
	_time_the_pinning(from, next, from_heading, heading, push, delta)
	if freeing_for > 0.0:
		var drifted := next + Vector3(wall.x, 0, wall.z) * FREEING_SPEED * delta
		if WardPlaces.hull_clearance(drifted, heading) > WardPlaces.hull_clearance(next, heading):
			next = drifted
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

func _time_the_pinning(from: Vector3, to: Vector3, from_heading: float, heading: float, push: Vector2, delta: float) -> void:
	if delta <= 0.0:
		return
	if push.length() < LEAST_PUSH or absf(push.angle_to(_tried_push)) > NEW_PUSH:
		pinned_for = 0.0
		freeing_for = 0.0
		_tried.clear()
		_tried_push = push
		return
	if to.distance_to(_tried_at) > ELSEWHERE:
		_tried.clear()
	if freeing_for > 0.0:
		freeing_for = maxf(freeing_for - delta, 0.0)
		if _is_open(to, push):
			freeing_for = 0.0
			pinned_for = 0.0
		return
	var goes_nowhere := (to - from).dot(Vector3(push.x, 0, push.y).normalized()) / delta < NOWHERE and absf(angle_difference(from_heading, heading)) / delta < TURNING
	pinned_for = pinned_for + delta if is_touching and goes_nowhere else maxf(pinned_for - delta * 2.0, 0.0)
	if pinned_for > PINNED_AFTER:
		pinned_for = 0.0
		_way_round = _side_to_take(to, push, _tried)
		if _way_round != 0.0:
			freeing_for = MOST_FREEING
			_tried.append(_way_round)
			_tried_at = to

# The stick while it frees itself: off the wall and along it, the way the stick leans, until where it points is open
func guided(stick: Vector2, at: Vector3) -> Vector2:
	if freeing_for <= 0.0 or stick.length() < LEAST_PUSH:
		return stick
	var out := WardPlaces.way_out(Vector2(at.x, at.z))
	return (out * OUTWARD + out.orthogonal() * _way_round).normalized() * stick.length()

# Which way round what it's up against is shorter, or 0 when there's no way round close by: then it just lies there
static func _side_to_take(at: Vector3, push: Vector2, tried: Array[float]) -> float:
	const REACH := 10
	const OFF := 0.8
	var out := WardPlaces.way_out(Vector2(at.x, at.z))
	var along := out.orthogonal()
	var lean := 1.0 if along.dot(push) >= 0.0 else -1.0
	var is_barred := {lean: lean in tried, -lean: -lean in tried}
	for metres in REACH + 1:
		for side: float in [lean, -lean]:
			var there := Vector2(at.x, at.z) + out * OFF + along * side * metres
			is_barred[side] = is_barred[side] or WardPlaces.clearance(there) < WardPlaces.HULL_RADIUS
			if not is_barred[side] and _is_open(Vector3(there.x, 0, there.y), push):
				return side
	return 0.0

static func _is_open(at: Vector3, push: Vector2) -> bool:
	const LOOK := 7
	var way := push.normalized()
	for metres in range(1, LOOK + 1):
		if WardPlaces.clearance(Vector2(at.x, at.z) + way * metres) < WardPlaces.HULL_RADIUS:
			return false
	return true
