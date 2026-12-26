class_name HomePlan
extends RefCounted
# Where everything in the rough Home is, in metres, with no nodes. The deck has its own frame: x out from tower A's
# canal side, z from its corner toward the open water.

const DECK_Y := 0.5
const LAYOUTS: Array[Dictionary] = [
	{"name": "Towers as now", "spread": 0.0, "terrace": 3.0},
	{"name": "Towers further apart", "spread": 5.0, "terrace": 3.0},
	{"name": "Further apart, lower terrace", "spread": 5.0, "terrace": 2.2},
]
const RAIL := 0.05  # Half its thickness

const BLOCK := Rect2(0, -6.5, 6, 6.5)  # Rui's kitchen and Hex's workshop, with the terrace for a roof
const DECK: Array[Rect2] = [Rect2(2.2, 0, 7.8, 9), Rect2(0, 4.2, 2.2, 4.8), Rect2(6, -6.5, 3, 6.5), Rect2(7, -8.7, 2, 2.2)]
const TERRACE: Array[Rect2] = [Rect2(0, -6.5, 6, 6.5), Rect2(0, -8.7, 3, 2.2)]
# Each stair's footprint, and where its middle line starts at the top and ends at the bottom
const STAIRS: Array[Dictionary] = [
	{"rect": Rect2(0, 0, 2.2, 4.2), "top": Vector2(1.1, 0), "foot": Vector2(1.1, 4.2)},
	{"rect": Rect2(3, -8.7, 4, 2.2), "top": Vector2(3, -7.6), "foot": Vector2(7, -7.6)},
]
const RAILS: Array[Rect2] = [Rect2(2.2 - RAIL, 0, RAIL * 2, 4.2), Rect2(3, -6.5 - RAIL, 4, RAIL * 2)]

const LOW_CLUTTER := {
	"bar": Rect2(2.2, 0, 3.8, 1.1),
	"sofa": Rect2(0, 7.6, 2.4, 1.4),
	"bench": Rect2(2.4, 8.4, 1.8, 0.6),
	"planters": Rect2(7.2, 8.3, 2.8, 0.7),
	"table": Rect2(9.0, 2.9, 1.0, 2.5),
}
const HIGH_CLUTTER := {
	"beds": Rect2(0, -5.5, 0.9, 3.5),
	"seat": Rect2(4.9, -3.7, 1.1, 1.7),
}
const BODY := 0.35
const NORTH := 0.0
const WEST := PI / 2.0
const SOUTH := PI
const EAST := -PI / 2.0
# Where each stands in the deck's frame, whether up on the terrace, which way they face, and where you'd stand to talk
const PEOPLE := {
	"rui": {"at": Vector2(4.1, -0.5), "up": false, "faces": SOUTH, "from": Vector2(4.1, 1.45)},
	"hex": {"at": Vector2(5.1, -3.5), "up": false, "faces": EAST, "from": Vector2(6.5, -3.5)},
	"courier": {"at": Vector2(9.6, 0.4), "up": false, "faces": WEST, "from": Vector2(8.6, 0.9)},
	"bo": {"at": Vector2(9.6, 7.9), "up": false, "faces": WEST, "from": Vector2(8.6, 7.5)},
	"yuki": {"at": Vector2(5.65, -6.15), "up": true, "faces": WEST, "from": Vector2(4.6, -5.6)},
	"watcher": {"at": Vector2(0.35, -8.35), "up": true, "faces": NORTH, "from": Vector2(1.4, -7.8)},
}
const GANGPLANK := Vector2(5.7, 8.6)

# The buildings: a corner in the ward, with x along the front from it and z out of the front, as WardKit.facade has them.
# Tiers are what each is made of, bottom up: a footprint in that frame (z back from the front) and its roof's height.
const LIVED_IN: Array[Dictionary] = [
	{"id": "tall", "corner": WardPlan.CORNER_A, "turn": PI / 2.0 - WardPlan.TURN_A, "tiers": [[Rect2(0, 0, 15, 13), 30.0]]},
	{"id": "stepped", "corner": WardPlan.CORNER_B, "turn": WardPlan.TURN_B - PI / 2.0, "moves": true, "tiers": [[Rect2(0, 0, 15, 13), 10.5], [Rect2(4, 3, 9, 9), 19.5]]},
	{"id": "wide", "corner": Vector2(-18.2, -37.1), "turn": 0.21, "tiers": [[Rect2(0, 0, 18, 12), 12.0]]},
]
const ABANDONED: Array[Dictionary] = [
	{"id": "last_floor", "corner": Vector2(26, 34), "turn": -0.5, "tiers": [[Rect2(0, 0, 15, 9), 2.6]]},
	{"id": "leaning", "corner": Vector2(-54, -20), "turn": 0.9, "lean": 0.075, "tiers": [[Rect2(0, 0, 9, 9), 18.0]]},
	{"id": "awash", "corner": Vector2(-38, 38), "turn": 0.35, "hut": true, "tiers": [[Rect2(0, 0, 12, 8), 0.7]]},
	{"id": "far_block", "corner": Vector2(36, -54), "turn": -0.2, "tiers": [[Rect2(0, 0, 12, 10), 9.0]]},
]
const AWNING := Rect2(2.2, 0, 3.8, 3.2)  # Over the bar
const MOORED := Vector2(5.7, 10.85)  # The tug's middle, lying along the deck's open side
const STEP := Vector2(5.7, 8.55)

var layout: Dictionary

func _init(which := 0) -> void:
	layout = LAYOUTS[which]

func terrace_y() -> float:
	return DECK_Y + float(layout.terrace)

# Low enough for the terrace to see the boat over
func awning_y() -> float:
	return DECK_Y + minf(3.0, float(layout.terrace) + 0.3)

func height_on(stair: Dictionary, p: Vector2) -> float:
	var run: Vector2 = stair.foot - stair.top
	return lerpf(terrace_y(), DECK_Y, clampf((p - stair.top).dot(run) / run.length_squared(), 0.0, 1.0))

func corner_of(building: Dictionary) -> Vector2:
	return building.corner + Vector2(layout.spread if building.get("moves", false) else 0.0, 0)

func buildings() -> Array[Dictionary]:
	return LIVED_IN + ABANDONED

# The ways a boat goes, which bend round the deck and the towers where these have moved
func routes() -> Dictionary:
	var found := WardPlaces.ROUTES.duplicate(true)
	found["south water"].by = [Vector2(-32, 20), Vector2(0, 21), Vector2(32, 18)]
	(found["the gap"].by as Array).push_front(Vector2(0, 21))
	found["west side"].by[0] = Vector2(-32, 20)
	found["east side"].by[0] = Vector2(32, 18)
	for route: String in ["east side", "out to the estuary"]:
		for i: int in found[route].by.size():
			if found[route].by[i].x > 30.0:
				found[route].by[i].x += layout.spread
	return found

# What a body can't walk through on one of the levels
func in_the_way(up: bool) -> Array[Rect2]:
	var found: Array[Rect2] = RAILS.duplicate()
	found.append_array((HIGH_CLUTTER if up else LOW_CLUTTER).values())
	return found

func people_on(up: bool) -> Array[Vector2]:
	var found: Array[Vector2] = []
	for id: String in PEOPLE:
		if PEOPLE[id].up == up:
			found.append(PEOPLE[id].at)
	return found

# --- The deck's frame in the ward ---

static func to_ward(p: Vector2) -> Vector2:
	return WardPlan.CORNER_A + p.rotated(WardPlan.TURN_A)

static func from_ward(p: Vector2) -> Vector2:
	return (p - WardPlan.CORNER_A).rotated(-WardPlan.TURN_A)

static func at(p: Vector2, y: float) -> Vector3:
	var q := to_ward(p)
	return Vector3(q.x, y, q.y)

func stands_at(id: String) -> Vector3:
	return at(PEOPLE[id].at, terrace_y() if PEOPLE[id].up else DECK_Y)

func talks_from(id: String) -> Vector3:
	return at(PEOPLE[id].from, terrace_y() if PEOPLE[id].up else DECK_Y)

static func facing(turn: float) -> float:
	return turn - WardPlan.TURN_A
