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
	"rui": {"at": Vector2(4.1, -0.7), "up": false, "faces": SOUTH, "from": Vector2(4.1, 1.45)},
	"hex": {"at": Vector2(5.1, -3.5), "up": false, "faces": EAST, "from": Vector2(6.5, -3.5)},
	"courier": {"at": Vector2(9.6, 0.4), "up": false, "faces": WEST, "from": Vector2(8.6, 0.9)},
	"bo": {"at": Vector2(9.6, 7.9), "up": false, "faces": WEST, "from": Vector2(8.6, 7.5)},
	"yuki": {"at": Vector2(5.65, -6.15), "up": true, "faces": WEST, "from": Vector2(4.6, -5.6)},
	"watcher": {"at": Vector2(0.35, -8.35), "up": true, "faces": NORTH, "from": Vector2(1.4, -7.8)},
}
const GANGPLANK := Vector2(5.7, 8.6)

var layout: Dictionary

func _init(which := 0) -> void:
	layout = LAYOUTS[which]

func terrace_y() -> float:
	return DECK_Y + float(layout.terrace)

func height_on(stair: Dictionary, p: Vector2) -> float:
	var run: Vector2 = stair.foot - stair.top
	return lerpf(terrace_y(), DECK_Y, clampf((p - stair.top).dot(run) / run.length_squared(), 0.0, 1.0))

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
