class_name WakeTrail
extends RefCounted
# The barge's wake, without the scene: points dropped behind the stern a SPACING apart, each widening and fading
# over LIFETIME seconds. BargeWake draws them as a ribbon on the water.

const MAX_POINTS := 40
const SPACING := 0.5
const LIFETIME := 2.5
const START_WIDTH := 1.6
const END_WIDTH := 3.4
const SPRAY_FROM := 0.6  # Share of top speed
const SEND_MOVE := 0.1  # Metres the bow moves, or...
const SEND_SHARE := 0.05  # ...share of top speed it gains or loses, before the water shader hears of it

var points: Array[Dictionary] = []  # {at, side, age, strength}, oldest first

func step(stern: Vector3, side: Vector3, strength: float, delta: float) -> void:
	for point in points:
		point.age += delta
	while not points.is_empty() and points[0].age >= LIFETIME:
		points.pop_front()
	if strength <= 0.0:
		return
	if points.is_empty() or points[-1].at.distance_to(stern) >= SPACING:
		points.append({"at": stern, "side": side.normalized(), "age": 0.0, "strength": strength})
		if points.size() > MAX_POINTS:
			points.pop_front()

# Each point's two edges, alpha and life (0 new, 1 gone), oldest first
func ribbon() -> Array[Dictionary]:
	var pieces: Array[Dictionary] = []
	for point in points:
		var life: float = point.age / LIFETIME
		var half: float = lerpf(START_WIDTH, END_WIDTH, life) * 0.5
		pieces.append({
			"left": point.at - point.side * half,
			"right": point.at + point.side * half,
			"alpha": point.strength * (1.0 - life),
			"life": life,
		})
	return pieces

static func spraying(speed_share: float) -> bool:
	return speed_share > SPRAY_FROM

# hull is (bow x, bow z, speed share)
static func worth_sending(sent: Vector3, hull: Vector3) -> bool:
	if hull.z == 0.0:
		return sent.z != 0.0
	return Vector2(hull.x - sent.x, hull.y - sent.y).length() >= SEND_MOVE or absf(hull.z - sent.z) >= SEND_SHARE
