class_name WardFooting
extends RefCounted
# Walks every deck in the drawn ward: is there a floor underfoot, is anything in the way, and is there a rail or a wall
# where a deck ends.

const STEP := 0.25
const FLOOR_SLACK := 0.2
const PLANK_GAP := 0.13
const LOW_DECK := 0.8  # Low enough to step off into the water: no rail needed
const REACH := 0.75
const CLOSED := 0.95  # Boat height above the deck a rail or a rope has to be in the way of, at least once
const ROUND := [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]

var solids: WardSolids
var decks: WardDecks
var trodden: Array[Vector3] = []

func _init(p_solids: WardSolids, p_decks: WardDecks) -> void:
	solids = p_solids
	decks = p_decks
	for dock: String in WardPlaces.DOCKS:
		for cell: Dictionary in WardRoute.reachable(decks, WardPlaces.DOCKS[dock].step).values():
			if not trodden.has(cell.at):
				trodden.append(cell.at)

func problems() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for at in trodden:
		if not _has_a_floor(at):
			found.append({"kind": "no floor", "at": at, "what": "walks on air"})
		for shape in _in_the_way(at):
			found.append({"kind": "walks through", "at": at, "what": shape.part + " " + WardPalette.Role.find_key(shape.role)})
		for way: Vector2 in ROUND:
			if at.y > LOW_DECK and _is_an_edge(at, way) and not _is_guarded(at, way) and not _is_by_a_ladder(at):
				found.append({"kind": "open edge", "at": at + Vector3(way.x, 0, way.y) * 0.4, "what": "%.1f m drop" % at.y})
	return found

func _is_by_a_ladder(at: Vector3) -> bool:
	const GAP := 0.9
	return decks.links.any(func(link: Dictionary) -> bool: return link.at.distance_to(at) < GAP and link.cue != "door")

func _has_a_floor(at: Vector3) -> bool:
	for way: Vector2 in [Vector2.ZERO] + ROUND:
		if not is_nan(solids.floor_under(Vector2(at.x, at.z) + way * PLANK_GAP, at.y - FLOOR_SLACK, at.y + FLOOR_SLACK)):
			return true
	return false

func _in_the_way(at: Vector3) -> Array[WardSolids.Shape]:
	return WardFootprints.in_the_way(solids, at, WardFootprints.DEEP + WardFootprints.CELL)

func _is_an_edge(at: Vector3, way: Vector2) -> bool:
	const PARTS := 6
	decks.near_y = at.y
	for i in range(1, PARTS + 1):
		var p := Vector2(at.x, at.z) + way * (Walker.RADIUS + STEP + 0.05) * i / PARTS
		if not decks.on_floor(p):
			return true
		decks.near_y = decks.floor_at(p)
	return false

# Something between knee and chest within a step beyond the edge: a rail, a rope, a wall, a counter
func _is_guarded(at: Vector3, way: Vector2) -> bool:
	var from := at + Vector3(0, 0.3, 0)
	var middle := from + Vector3(way.x, 0, way.y) * REACH * 0.75
	var across := Vector3(absf(way.x) * REACH * 0.75 + 0.05, 0, absf(way.y) * REACH * 0.75 + 0.05)
	return not solids.inside(WardFootprints.block(middle, across, CLOSED), PackedVector3Array(), 0.0, true).is_empty()

# Neighbouring problems of one kind, gathered into one with a count
static func gather(found: Array[Dictionary], within := 1.6) -> Array[Dictionary]:
	var groups: Array[Dictionary] = []
	for problem in found:
		var joined := false
		for group in groups:
			if group.kind == problem.kind and group.what == problem.what and group.at.distance_to(problem.at) < within:
				group.count += 1
				joined = true
				break
		if not joined:
			var group := problem.duplicate()
			group.count = 1
			groups.append(group)
	return groups
