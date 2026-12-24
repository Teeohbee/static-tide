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
	var taken := PackedByteArray()  # Its WardFootprints map

	func _init(from: Vector3, to: Vector3, half: float, dip := 0.0) -> void:
		a = from
		b = to
		half_width = half
		sag = dip

	# How far along the strip p is, 0 to 1, or -1 off it
	func along(p: Vector2) -> float:
		var from := Vector2(a.x, a.z)
		var way := run()
		var t := (p - from).dot(way) / way.length_squared()
		if t < 0.0 or t > 1.0 or absf((p - from).cross(way.normalized())) > half_width:
			return -1.0
		return t

	func height(t: float) -> float:
		return WardMesher.along_cable(a, b, sag, t).y

	func run() -> Vector2:
		return Vector2(b.x - a.x, b.z - a.z)

	func size() -> Vector2i:
		return Vector2i(ceili(run().length() / WardFootprints.CELL), ceili(half_width * 2.0 / WardFootprints.CELL))

	func middle_of(cell: Vector2i) -> Vector3:
		var along_it := run().normalized()
		var p := Vector2(a.x, a.z) + along_it * (cell.x + 0.5) * WardFootprints.CELL \
			+ along_it.orthogonal() * ((cell.y + 0.5) * WardFootprints.CELL - half_width)
		return Vector3(p.x, height(clampf((cell.x + 0.5) * WardFootprints.CELL / run().length(), 0.0, 1.0)), p.y)

	# Whether something drawn on the deck is where a body at p would be
	func is_taken(p: Vector2) -> bool:
		if taken.is_empty():
			return false
		var off := p - Vector2(a.x, a.z)
		var along_it := run().normalized()
		var cell := Vector2i((Vector2(off.dot(along_it), off.dot(along_it.orthogonal()) + half_width) / WardFootprints.CELL).floor())
		cell = cell.clamp(Vector2i.ZERO, size() - Vector2i.ONE)
		return taken[cell.y * size().x + cell.x] == 1

var strips: Array[Strip] = []
var footprints: WardFootprints
var people: Array = []  # [where they stand, radius]
var links: Array[Dictionary] = []  # {at, to, facing, radius, text, cue}

const FOOTPRINTS := "res://world_v2/ward_footprints.res"

static func of_the_ward(with_footprints := true) -> WardDecks:
	var map := WardDecks.new()
	map._lay_decks()
	map._hang_doors()
	if with_footprints and ResourceLoader.exists(FOOTPRINTS):
		map.footprints = load(FOOTPRINTS)
		for i in map.strips.size():
			map.strips[i].taken = map.footprints.maps[i]
	return map

func on_floor(p: Vector2) -> bool:
	return not is_nan(_level(p))

func floor_at(p: Vector2) -> float:
	var y := _level(p)
	return near_y if is_nan(y) else y

func _level(p: Vector2) -> float:
	var strip := strip_under(p)
	return NAN if strip == null else strip.height(strip.along(p))

func strip_under(p: Vector2) -> Strip:
	var best := NAN
	var found: Strip = null
	for strip in strips:
		var t := strip.along(p)
		if t < 0.0:
			continue
		var y := strip.height(t)
		if absf(y - near_y) <= STEP_UP and (is_nan(best) or y > best):  # The higher one, so stairs lead up off a flat
			best = y
			found = strip
	return found

func add_person(at: Vector3, radius := 0.4) -> void:
	people.append([at, radius])

func circles_near(y: float) -> Array:
	return people.filter(func(person: Array) -> bool: return absf(person[0].y - y) < STOREY) \
		.map(func(person: Array) -> Array: return [Vector2(person[0].x, person[0].z), person[1]])

func can_stand(p: Vector2, radius := 0.3) -> bool:
	for q: Vector2 in [p, p + Vector2(radius, 0), p - Vector2(radius, 0), p + Vector2(0, radius), p - Vector2(0, radius)]:
		if not on_floor(q):
			return false
	if strip_under(p).is_taken(p):
		return false
	return circles_near(near_y).all(func(person: Array) -> bool: return p.distance_to(person[0]) >= person[1] + radius)

# Whether a deck, or the rail along it, is where the camera would be
func is_in_a_deck(at: Vector3) -> bool:
	for strip in strips:
		var t := strip.along(Vector2(at.x, at.z))
		if t >= 0.0 and at.y - strip.height(t) > -0.9 and at.y - strip.height(t) < 0.25:
			return true
	return false

func fills_the_lens(at: Vector3) -> bool:
	return footprints != null and footprints.fills_the_lens(at)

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
	if can_stand(p + step, radius):
		return p + step
	var beside := _step_round(p, step, radius)
	if beside != p:
		return beside
	for turn: float in SLIDES:
		var to := p + step.rotated(turn) * cos(turn)
		if can_stand(to, radius):
			return to
	return p

func links_from(y: float) -> Array:
	return links.filter(func(link: Dictionary) -> bool: return absf(link.at.y - y) < STEP_UP)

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
	const OUT := WardPlan.GALLERY_OUT
	strips = [
		Strip.new(WardPlan.on_a(6.6, BRIDGE, 0.8, 0.4), WardPlan.on_b(12.2, BRIDGE - 0.1, -0.9, 0.3), 0.75, 0.28),
		Strip.new(WardPlan.on_a(12.6, 14.1, 0.5), WardPlan.on_b(4.4, 14.1, -0.5), 0.65, 0.5),
		Strip.new(WardPlan.out_from_a(WardPlan.GALLERY_A_FROM, OUT, 2.0), WardPlan.out_from_a(WardPlan.GALLERY_A_TO, OUT, 2.0), WardPlan.GALLERY_WIDTH * 0.5),
		Strip.new(WardPlan.out_from_b(WardPlan.GALLERY_B_FROM, OUT, 5.0), WardPlan.out_from_b(WardPlan.GALLERY_B_TO, OUT, 5.0), WardPlan.GALLERY_WIDTH * 0.5),
		Strip.new(Vector3(-9.5, 0.5, -2.1), Vector3(-1.9, 0.5, -2.5), 1.45),
		Strip.new(WardPlan.out_from_a(WardPlan.STAIR_U, OUT + 0.3, 2.0), WardPlan.stair_top(), WardPlan.STAIR_WIDTH * 0.5),
		Strip.new(WardPlan.stair_top(), WardPlan.stair_foot(), WardPlan.STAIR_WIDTH * 0.5),
		Strip.new(_on_the_float(-1.0), _on_the_float(1.0), 1.15),
		Strip.new(Vector3(-2.95, WardMore.LOOKOUT_Y, 21.4), Vector3(2.95, WardMore.LOOKOUT_Y, 21.4), 1.75),
		Strip.new(Vector3(2.2, WardMore.LOOKOUT_Y, 22.9), Vector3(2.2, 0.5, WardMore.LOOKOUT_FLOAT_Z), 0.55),
		Strip.new(Vector3(-3.0, 0.5, WardMore.LOOKOUT_FLOAT_Z), Vector3(3.0, 0.5, WardMore.LOOKOUT_FLOAT_Z), 0.85),
	]
	for step: Array in WardMore.DOORSTEPS:
		strips.append(Strip.new(stand_at(step[0], step[1], 0.1, step[3]), stand_at(step[0], step[1], WardMore.reach_of(step) + 0.15, step[3]), step[2]))

static func _on_the_float(along: float) -> Vector3:
	var p := WardPlan.RAFT_FLOAT + Vector2(cos(WardPlan.RAFT_TURN), -sin(WardPlan.RAFT_TURN)) * along
	return Vector3(p.x, 0.4, p.y)

# Indoor stairs join the doors of one tower, floor by floor
func _hang_doors() -> void:
	const DOOR := 1.0
	var a := [stand_at(0, 4.5, DOOR, 2.0), stand_at(0, 7.5, DOOR, 8.1), stand_at(0, 13.5, DOOR, 14.1)]
	var b := [stand_at(1, 1.5, DOOR, 5.0), stand_at(1, 13.5, DOOR, 8.0), stand_at(1, 4.5, DOOR, 14.1)]
	for flight: Array in [a, b]:
		var out := PI / 2.0 - WardPlan.TURN_A + PI if flight == a else -(PI / 2.0 - WardPlan.TURN_B) + PI
		for i in 3:
			var up := i < 2
			links.append({"at": flight[i], "to": flight[(i + 1) % 3], "facing": out, "radius": 1.0,
				"text": "Take the stairs up" if up else "Take the stairs down", "cue": "door"})
	var foot := stand_at(1, WardPlan.LADDER_U - 0.45, WardPlan.GALLERY_OUT, 5.0)
	var top := stand_at(1, WardPlan.LADDER_U - 0.55, 1.75, 8.0)
	links.append({"at": foot, "to": top, "facing": PI / 2.0, "radius": 0.9, "text": "Climb the ladder", "cue": "ui_select"})
	links.append({"at": top, "to": foot, "facing": -(PI / 2.0 - WardPlan.TURN_B) + PI, "radius": 0.7, "text": "Climb down", "cue": "ui_select"})
