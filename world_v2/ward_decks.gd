class_name WardDecks
extends WalkMap
# The ward's decks, one over another: bridges, galleries, rafts and stairs, each a strip from a to b. near_y says
# which level the walker is on. Doors and ladders join the levels.

const STEP_UP := 0.65
const STOREY := 2.0
const SLIDES := [0.0, 0.35, -0.35, 0.7, -0.7, 1.05, -1.05, 1.35, -1.35]

class Strip:
	var a: Vector3
	var b: Vector3
	var half_width: float
	var sag: float

	func _init(from: Vector3, to: Vector3, half: float, dip := 0.0) -> void:
		a = from
		b = to
		half_width = half
		sag = dip

	# How far along the strip p is, 0 to 1, or -1 off it
	func along(p: Vector2) -> float:
		var from := Vector2(a.x, a.z)
		var run := Vector2(b.x, b.z) - from
		var t := (p - from).dot(run) / run.length_squared()
		if t < 0.0 or t > 1.0 or absf((p - from).cross(run.normalized())) > half_width:
			return -1.0
		return t

	func height(t: float) -> float:
		return WardMesher.along_cable(a, b, sag, t).y

var strips: Array[Strip] = []
var people: Array = []  # [where they stand, radius]
var links: Array[Dictionary] = []  # {at, to, facing, radius, text, cue}

static func of_the_ward() -> WardDecks:
	var map := WardDecks.new()
	map._lay_decks()
	map._hang_doors()
	return map

func on_floor(p: Vector2) -> bool:
	return not is_nan(_level(p))

func floor_at(p: Vector2) -> float:
	var y := _level(p)
	return near_y if is_nan(y) else y

func _level(p: Vector2) -> float:
	var best := NAN
	for strip in strips:
		var t := strip.along(p)
		if t < 0.0:
			continue
		var y := strip.height(t)
		if absf(y - near_y) <= STEP_UP and (is_nan(best) or y > best):  # The higher one, so stairs lead up off a flat
			best = y
	return best

func add_person(at: Vector3, radius := 0.4) -> void:
	people.append([at, radius])

func circles_near(y: float) -> Array:
	return people.filter(func(person: Array) -> bool: return absf(person[0].y - y) < STOREY) \
		.map(func(person: Array) -> Array: return [Vector2(person[0].x, person[0].z), person[1]])

func can_stand(p: Vector2, radius := 0.3) -> bool:
	for q: Vector2 in [p, p + Vector2(radius, 0), p - Vector2(radius, 0), p + Vector2(0, radius), p - Vector2(0, radius)]:
		if not on_floor(q):
			return false
	return circles_near(near_y).all(func(person: Array) -> bool: return p.distance_to(person[0]) >= person[1] + radius)

# Whether a deck, or the rail along it, is where the camera would be
func is_in_a_deck(at: Vector3) -> bool:
	for strip in strips:
		var t := strip.along(Vector2(at.x, at.z))
		if t >= 0.0 and at.y - strip.height(t) > -0.9 and at.y - strip.height(t) < 0.25:
			return true
	return false

# Whether at is where someone standing on a deck would be
func is_on_a_deck(at: Vector3) -> bool:
	const HEADROOM := 2.8
	for strip in strips:
		var t := strip.along(Vector2(at.x, at.z))
		if t >= 0.0 and at.y > strip.height(t) - 0.9 and at.y < strip.height(t) + HEADROOM:
			return true
	return false

# The decks run every which way, so a blocked step swings round until it fits
func slide(p: Vector2, step: Vector2, radius := 0.3) -> Vector2:
	for turn: float in SLIDES:
		var to := p + step.rotated(turn) * cos(turn)
		if can_stand(to, radius):
			return to
	return p

func link_near(p: Vector3) -> Dictionary:
	var nearest := {}
	var best := INF
	for link in links:
		var away: float = p.distance_to(link.at)
		if away < link.radius and away < best:
			nearest = link
			best = away
	return nearest

func stand_at(tower: int, u: float, out: float, y: float) -> Vector3:
	var n := Vector2(cos(WardPlan.TURN_A), sin(WardPlan.TURN_A)) if tower == 0 else Vector2(-cos(WardPlan.TURN_B), sin(WardPlan.TURN_B))
	var p := (WardPlan.face_a(u) if tower == 0 else WardPlan.face_b(u)) + n * out
	return Vector3(p.x, y, p.y)

func _lay_decks() -> void:
	const BRIDGE := WardPlan.MAIN_BRIDGE_Y
	strips = [
		Strip.new(WardPlan.on_a(6.6, BRIDGE, 0.8, 0.4), WardPlan.on_b(12.2, BRIDGE - 0.1, -0.9, 0.3), 0.75, 0.28),
		Strip.new(WardPlan.on_a(12.6, 14.1, 0.5), WardPlan.on_b(4.4, 14.1, -0.5), 0.65, 0.5),
		Strip.new(stand_at(0, 1.4, 1.95, 2.0), stand_at(0, 14.6, 1.95, 2.0), 0.7),
		Strip.new(stand_at(1, 0.6, 1.95, 5.0), stand_at(1, 14.4, 1.95, 5.0), 0.7),
		Strip.new(Vector3(-9.4, 0.5, -1.55), Vector3(-2.0, 0.5, -1.95), 0.9),
		Strip.new(Vector3(-7.9, 2.0, -2.95), Vector3(-6.0, 0.5, -1.45), 0.6),
		Strip.new(Vector3(-1.1, 0.4, -20.65), Vector3(0.65, 0.4, -21.2), 1.15),
		Strip.new(Vector3(-2.9, WardMore.LOOKOUT_Y, 21.45), Vector3(2.9, WardMore.LOOKOUT_Y, 21.45), 1.65),
		Strip.new(Vector3(2.2, WardMore.LOOKOUT_Y, 22.9), Vector3(2.2, 0.5, 25.4), 0.55),
		Strip.new(Vector3(-2.9, 0.5, 25.0), Vector3(2.9, 0.5, 25.0), 0.8),
	]
	for step: Array in WardMore.DOORSTEPS:
		strips.append(Strip.new(stand_at(step[0], step[1], 0.1, step[3]), stand_at(step[0], step[1], 1.6, step[3]), step[2]))

# Indoor stairs join the doors of one tower, floor by floor
func _hang_doors() -> void:
	const DOOR := 0.62
	var a := [stand_at(0, 4.5, DOOR, 2.0), stand_at(0, 7.5, DOOR, 8.1), stand_at(0, 13.5, DOOR, 14.1)]
	var b := [stand_at(1, 1.5, DOOR, 5.0), stand_at(1, 13.5, DOOR, 8.0), stand_at(1, 4.5, DOOR, 14.1)]
	for flight: Array in [a, b]:
		var out := PI / 2.0 - WardPlan.TURN_A + PI if flight == a else -(PI / 2.0 - WardPlan.TURN_B) + PI
		for i in 3:
			var up := i < 2
			links.append({"at": flight[i], "to": flight[(i + 1) % 3], "facing": out, "radius": 1.0,
				"text": "Take the stairs up" if up else "Take the stairs down", "cue": "door"})
	var foot := stand_at(1, 11.6, 2.1, 5.0)
	var top := stand_at(1, 11.9, 1.75, 8.0)
	links.append({"at": foot, "to": top, "facing": PI / 2.0, "radius": 0.9, "text": "Climb the ladder", "cue": "ui_select"})
	links.append({"at": top, "to": foot, "facing": -(PI / 2.0 - WardPlan.TURN_B) + PI, "radius": 0.7, "text": "Climb down", "cue": "ui_select"})
