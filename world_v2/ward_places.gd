class_name WardPlaces
extends RefCounted
# Where the game's places are in the ward, and what the tug and the camera can't go through. No nodes.

const BARGE_START := Vector3(1.2, 0, 9.5)
const BARGE_HEADING := 0.0

const SPOTS := {
	"canal": Vector3(1.2, 0, -8.0),
	"market": Vector3(19.4, 0, 5.8),
	"drain": Vector3(-13.6, 0, -24.0),
	"arcade": Vector3(-21.0, 0, 6.3),
	"floodgate": Vector3(14.0, 0, -50.0),
	"estuary": Vector3(38.0, 0, -31.0),
}
const LANDMARKS := {
	"canal": Vector3(-2.9, 0, -9.5),
	"market": Vector3(22.6, 0, 2.6),
	"drain": Vector3(-16.8, 0, -21.2),
	"arcade": Vector3(-24.5, 0, 3.5),
	"floodgate": Vector3(18.5, 0, -53.0),
	"estuary": Vector3(41.5, 0, -34.0),
}
const LANDMARK_RADIUS := 0.9

# Where the tug ties up, and where the gangplank comes down
const DOCKS := {
	"jetty": {"name": "Fuel Landing", "barge": Vector3(1.9, 0, -1.2), "heading": -2.07, "step": Vector3(-3.2, 0.5, -2.1)},
	"home": {"name": "The Lookout", "barge": Vector3(0, 0, 27.5), "heading": PI / 2, "step": Vector3(0, 0.5, 25.0)},
	"drain": {"name": "Raft Garden", "barge": Vector3(3.3, 0, -19.6), "heading": 0.3, "step": Vector3(-0.1, 0.4, -20.9)},
}

const LANDING_Y := 0.5
const GALLERY_A_Y := 2.0
const GALLERY_B_Y := 5.0
# Tower B's front runs this way, u metres along it and so far out
static func on_front_b(u: float, out: float, y: float) -> Vector3:
	var p := WardPlan.face_b(u) + Vector2(-cos(WardPlan.TURN_B), sin(WardPlan.TURN_B)) * out
	return Vector3(p.x, y, p.y)

static func on_front_a(u: float, out: float, y: float) -> Vector3:
	var p := WardPlan.face_a(u) + Vector2(cos(WardPlan.TURN_A), sin(WardPlan.TURN_A)) * out
	return Vector3(p.x, y, p.y)

const FACING_OUT_A := PI / 2.0 - WardPlan.TURN_A + PI
const FACING_OUT_B := -(PI / 2.0 - WardPlan.TURN_B) + PI

# Where the two named locals keep shop: Rui behind the counter under the SOUP sign, Hex on the landing by the fuel
static func local(id: String) -> Vector3:
	return on_front_b(7.5, 0.95, 5.5) if id == "rui" else Vector3(-5.85, LANDING_Y, -3.15)

const LOCALS := ["rui", "hex"]
const LOCAL_FACING := {"rui": FACING_OUT_B, "hex": PI}

static func rui_door() -> Vector3:
	return on_front_b(10.5, 0.9, GALLERY_B_Y)

# t along the main bridge from tower A's end, and so far toward the open water
static func on_the_main_bridge(t: float, aside: float) -> Vector3:
	var a := WardPlan.on_a(6.6, WardPlan.MAIN_BRIDGE_Y, 0.8, 0.4)
	var b := WardPlan.on_b(12.2, WardPlan.MAIN_BRIDGE_Y - 0.1, -0.9, 0.3)
	return WardMesher.along_cable(a, b, 0.28, t) + Vector3(a.z - b.z, 0, b.x - a.x).normalized() * aside

# People who'll stop for a word: where they stand, which way they face, how they stand
static func passersby() -> Dictionary:
	return {
		"courier": [on_front_b(3.6, 2.5, GALLERY_B_Y), FACING_OUT_B + PI, FigureKit.Pose.STAND],
		"watcher": [on_the_main_bridge(0.42, -0.42), PI, FigureKit.Pose.LEAN],
		"bo": [Vector3(-0.75, 0.4, -20.1), PI, FigureKit.Pose.STAND],
		"yuki": [on_front_a(9.6, 2.5, GALLERY_A_Y), FACING_OUT_A, FigureKit.Pose.LEAN],
	}

const REGION_NAMES := {"saltlight": "Saltlight Ward", "washline": "Washline Cut", "floodgate": "The Floodgate",
	"halcyon": "Halcyon Estuary"}

const LIMIT := Rect2(-44, -60, 100, 98)  # As far as the tug goes. The city's wall is at z -125.
const TOWERS := [
	{"corner": WardPlan.CORNER_A, "turn": PI / 2.0 - WardPlan.TURN_A, "size": Vector2(15, 13), "roof": 24.0},
	{"corner": WardPlan.CORNER_B, "turn": -(PI / 2.0 - WardPlan.TURN_B), "size": Vector2(15, 13), "roof": 16.5},
	{"corner": Vector2(-18.2, -37.1), "turn": 0.21, "size": Vector2(14, 12), "roof": 27.0},
]
const BALCONIES := 1.5
# Things afloat or too low to pass under: centre, half size, turn
const RAFTS := [
	[Vector2(-5.7, -2.3), Vector2(3.85, 1.7), -0.05],
	[Vector2(6.1, -6.5), Vector2(1.9, 0.6), 1.2],
	[Vector2(-3.2, -20.0), Vector2(2.1, 1.4), 0.3],
	[Vector2(-0.24, -20.9), Vector2(1.05, 1.25), 0.3],
	[Vector2(0, 22.6), Vector2(3.2, 3.2), 0.0],
]
# From, to, half width
const LOW_BEAMS := [
	[Vector2(0.5, -25.4), Vector2(-9.8, -21.8), 0.8],
	[Vector2(-5.2, -38.0), Vector2(3.4, -27.4), 0.8],
	[Vector2(4.3, -27.0), Vector2(4.3, -27.0), 1.5],
]
const BUOYS := [Vector2(-2.7, -17.0), Vector2(6.0, -18.5), Vector2(2.6, -31.0)]
const BUOY_RADIUS := 0.6

# --- On the water ---

# How far p is from the nearest thing a boat would hit; below zero inside it
static func clearance(p: Vector2) -> float:
	var nearest := _inside(LIMIT, p)
	for tower: Dictionary in TOWERS:
		nearest = minf(nearest, _tower_distance(tower, p) - BALCONIES)
	for i in 2:
		nearest = minf(nearest, _gallery_distance(i, p))
	for raft: Array in RAFTS:
		nearest = minf(nearest, _box_distance(p - raft[0], raft[1], raft[2]))
	for beam: Array in LOW_BEAMS:
		nearest = minf(nearest, Geometry2D.get_closest_point_to_segment(p, beam[0], beam[1]).distance_to(p) - float(beam[2]))
	for buoy: Vector2 in BUOYS:
		nearest = minf(nearest, buoy.distance_to(p) - BUOY_RADIUS)
	for spot: String in LANDMARKS:
		nearest = minf(nearest, Vector2(LANDMARKS[spot].x, LANDMARKS[spot].z).distance_to(p) - LANDMARK_RADIUS)
	return nearest

# The way out from whatever is nearest p
static func way_out(p: Vector2) -> Vector2:
	const STEP := 0.05
	var slope := Vector2(clearance(p + Vector2(STEP, 0)) - clearance(p - Vector2(STEP, 0)),
		clearance(p + Vector2(0, STEP)) - clearance(p - Vector2(0, STEP)))
	return slope.normalized() if slope.length() > 0.001 else Vector2.RIGHT

# The tug's hull is three circles down its keel
const HULL := [-2.7, 0.0, 2.7]
const HULL_RADIUS := 1.4

# How far a hull lying at p is from touching something; below zero when it does
static func hull_clearance(p: Vector3, heading: float) -> float:
	return clearance(_tightest(p, heading)) - HULL_RADIUS

static func hull_way_out(p: Vector3, heading: float) -> Vector3:
	var out := way_out(_tightest(p, heading))
	return Vector3(out.x, 0, out.y)

static func _tightest(p: Vector3, heading: float) -> Vector2:
	var ahead := Vector2(-sin(heading), -cos(heading))
	var tightest := Vector2(p.x, p.z)
	var best := INF
	for along: float in HULL:
		var at := Vector2(p.x, p.z) + ahead * along
		var room := clearance(at)
		if room < best:
			best = room
			tightest = at
	return tightest

static func in_water(p: Vector3, margin := 1.6) -> bool:
	return clearance(Vector2(p.x, p.z)) > margin

static func region_at(p: Vector3) -> String:
	if p.z < -40.0:
		return "floodgate"
	if p.x > 28.0:
		return "halcyon"
	return "washline" if p.x < -15.0 else "saltlight"

# --- In the air ---

# How far a point is from the towers' walls and roofs
static func wall_clearance(p: Vector3) -> float:
	var nearest := INF
	for tower: Dictionary in TOWERS:
		var beside := _tower_distance(tower, Vector2(p.x, p.z))
		var above: float = p.y - tower.roof
		nearest = minf(nearest, maxf(beside, above) if above <= 0.0 or beside <= 0.0 else Vector2(maxf(beside, 0.0), above).length())
	return nearest

# How much room a line of sight has past the walls, the landmarks and the gallery over the water
static func sight_clearance(from: Vector3, to: Vector3) -> float:
	const STEPS := 16
	const LANDMARK_TOP := 4.8
	var nearest := INF
	for i in STEPS + 1:
		var p := from.lerp(to, float(i) / STEPS)
		nearest = minf(nearest, wall_clearance(p))
		if p.y > GALLERY_A_Y - 0.4 and p.y < GALLERY_A_Y + 1.2:
			nearest = minf(nearest, _gallery_distance(0, Vector2(p.x, p.z)))
		if p.y < LANDMARK_TOP:
			for spot: String in LANDMARKS:
				nearest = minf(nearest, Vector2(LANDMARKS[spot].x, LANDMARKS[spot].z).distance_to(Vector2(p.x, p.z)) - LANDMARK_RADIUS)
	return nearest

# p, moved straight out from a tower it's this side of until there's room between them
static func off_the_wall(p: Vector3, room: float) -> Vector3:
	const STEP := 0.05
	var near := wall_clearance(p)
	if near <= 0.0 or near >= room:
		return p
	var slope := Vector3(wall_clearance(p + Vector3(STEP, 0, 0)) - wall_clearance(p - Vector3(STEP, 0, 0)), 0,
		wall_clearance(p + Vector3(0, 0, STEP)) - wall_clearance(p - Vector3(0, 0, STEP)))
	return p + slope.normalized() * (room - near)

static func _tower_distance(tower: Dictionary, p: Vector2) -> float:
	var size: Vector2 = tower.size
	var middle: Vector2 = tower.corner + _turned(Vector2(size.x, -size.y) / 2.0, tower.turn)
	return _box_distance(p - middle, size / 2.0, tower.turn)

# The galleries down the two towers' canal faces: 1.9 m out from the wall
static func _gallery_distance(tower: int, p: Vector2) -> float:
	var t: Dictionary = TOWERS[tower]
	return _box_distance(p - (t.corner + _turned(Vector2(7.5, 1.9), t.turn)), Vector2(7.2, 0.7), t.turn)

# Turns a tower's x and z by an angle about y, as Godot does
static func _turned(v: Vector2, turn: float) -> Vector2:
	return v.rotated(-turn)

static func _box_distance(from_middle: Vector2, half: Vector2, turn: float) -> float:
	var q := from_middle.rotated(turn).abs() - half
	return q.max(Vector2.ZERO).length() + minf(maxf(q.x, q.y), 0.0)

static func _inside(r: Rect2, p: Vector2) -> float:
	return minf(minf(p.x - r.position.x, r.end.x - p.x), minf(p.y - r.position.y, r.end.y - p.y))
