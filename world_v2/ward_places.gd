class_name WardPlaces
extends RefCounted
# Where the game's places are in the ward, and what the tug and the camera can't go through. No nodes.

const BARGE_START := Vector3(1.2, 0, 9.5)
const BARGE_HEADING := 0.0

const SPOTS := {
	"canal": Vector3(0.9, 0, -8.0),
	"market": Vector3(19.1, 0, 5.8),
	"drain": Vector3(-15.9, 0, -25.2),
	"arcade": Vector3(-19.8, 0, 6.05),
	"floodgate": Vector3(14.0, 0, -50.0),
	"estuary": Vector3(37.7, 0, -31.0),
}
const LANDMARKS := {
	"canal": Vector3(-4.9, 0, -13.3),
	"market": Vector3(25.8, 0, 5.2),
	"drain": Vector3(-15.40, 0, -18.55),
	"arcade": Vector3(-26.0, 0, 7.0),
	"floodgate": Vector3(18.5, 0, -53.0),
	"estuary": Vector3(42.6, 0, -35.0),
}
const LANDMARK_ROOM := {"canal": 0.95, "market": 2.0, "drain": 0.9, "arcade": 1.6, "floodgate": 0.9, "estuary": 1.6}  # Each one's size, round its foot
const LANDMARK_TURNS := {"drain": PI - WardPlan.TURN_A, "market": -PI / 2.0, "arcade": 1.3, "floodgate": -0.98, "estuary": -0.88}  # Faces the boat; the outfall backs onto tower A

# Where the tug ties up, and where the gangplank comes down
const DOCKS := {
	"jetty": {"name": "Fuel Landing", "barge": Vector3(-3.7, 0, 1.1), "heading": -PI / 2 - 0.05, "step": Vector3(-3.7, 0.5, -1.45)},
	"home": {"name": "The Lookout", "barge": Vector3(0, 0, 28.9), "heading": PI / 2, "step": Vector3(0, 0.5, WardMore.LOOKOUT_FLOAT_Z)},
	"drain": {"name": "Raft Garden", "barge": Vector3(2.1, 0, -21.4), "heading": 0.12, "step": Vector3(-0.85, 0.4, -23.0)},
}

const LANDING_Y := WardPlan.LANDING_Y
const GALLERY_A_Y := WardPlan.GALLERY_A_Y
const GALLERY_B_Y := WardPlan.GALLERY_B_Y
# Tower B's front runs this way, u metres along it and so far out
static func on_front_b(u: float, out: float, y: float) -> Vector3:
	var p := WardPlan.face_b(u) + Vector2(-cos(WardPlan.TURN_B), sin(WardPlan.TURN_B)) * out
	return Vector3(p.x, y, p.y)

static func on_front_a(u: float, out: float, y: float) -> Vector3:
	var p := WardPlan.face_a(u) + Vector2(cos(WardPlan.TURN_A), sin(WardPlan.TURN_A)) * out
	return Vector3(p.x, y, p.y)

const FACING_OUT_A := PI / 2.0 - WardPlan.TURN_A + PI
const FACING_OUT_B := -(PI / 2.0 - WardPlan.TURN_B) + PI

# Where the two named locals keep shop: Rui behind the counter under her own sign, Hex on the landing by the fuel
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

# People who'll stop for a word: where they stand and which way they face
static func passersby() -> Dictionary:
	return {
		"courier": [on_front_b(13.7, 2.6, GALLERY_B_Y), FACING_OUT_B + PI],
		"watcher": [on_the_main_bridge(0.42, -0.42), PI],
		"bo": [Vector3(-1.9, 0.4, -22.65), PI],
		"yuki": [on_front_a(13.0, 2.6, GALLERY_A_Y), FACING_OUT_A],
	}

# Silent people on balconies and the crane's bridge, where nobody can walk: model, look, where, facing
static func bystanders() -> Array[Array]:
	const LOWER := 5.2
	const UPPER := 8.2
	var along: Vector3 = WardPlan.CRANE_BRIDGE[1] - WardPlan.CRANE_BRIDGE[0]
	var over_the_rail := atan2(along.z, -along.x)
	return [
		["DocksideSoul", 0, WardMesher.along_cable(WardPlan.CRANE_BRIDGE[0], WardPlan.CRANE_BRIDGE[1], 0.35, 0.65), over_the_rail],
		["DocksideSoul", 1, on_front_a(1.6, 0.75, LOWER), FACING_OUT_A],
		["DiscoEelHunter", 0, on_front_a(10.6, 0.75, UPPER), FACING_OUT_A - 0.4],
		["DiscoEelHunter", 1, WardMesher.along_cable(WardPlan.CRANE_BRIDGE[0], WardPlan.CRANE_BRIDGE[1], 0.35, 0.35), over_the_rail + 0.5],
		["HarbourDetective", 0, on_front_b(1.7, 0.6, UPPER), FACING_OUT_B],
		["HarbourDetective", 1, WardMesher.along_cable(WardPlan.CRANE_BRIDGE[0], WardPlan.CRANE_BRIDGE[1], 0.35, 0.88), over_the_rail - 0.4],
	]

const REGION_NAMES := {"saltlight": "Saltlight Ward", "washline": "Washline Cut", "floodgate": "The Floodgate",
	"halcyon": "Halcyon Estuary"}

const LIMIT := Rect2(-44, -64, 100, 102)  # As far as the tug goes. The city's wall is at z -125.
const TOWERS := [
	{"corner": WardPlan.CORNER_A, "turn": PI / 2.0 - WardPlan.TURN_A, "size": Vector2(15, 13), "roof": 24.0},
	{"corner": WardPlan.CORNER_B, "turn": -(PI / 2.0 - WardPlan.TURN_B), "size": Vector2(15, 13), "roof": 16.5},
	{"corner": Vector2(-18.2, -37.1), "turn": 0.21, "size": Vector2(14, 12), "roof": 27.0},
]
const BALCONIES := 2.1
# Things afloat or too low to pass under: centre, half size, turn
static var RAFTS := [
	[Vector2(-5.7, -2.3), Vector2(3.85, 1.7), -0.05],
	[WardPlan.RAFT, Vector2(2.1, 1.4), WardPlan.RAFT_TURN],
	[WardPlan.RAFT_FLOAT, Vector2(1.05, 1.25), WardPlan.RAFT_TURN],
	[Vector2(0, 23.4), Vector2(3.1, 3.8), 0.0],
]
# From, to, half width
const LOW_BEAMS := [
	[Vector2(-0.8, -25.4), Vector2(-9.8, -22.6), 0.8],
	[WardPlan.BOOMS[0][0], WardPlan.BOOMS[0][1], 0.3],
	[CRANE_MAST, CRANE_MAST, 1.5],
]
const CRANE_MAST := Vector2(4.3, -27.0)
# The ways a boat goes. The main ones are at least MAIN_WIDTHS hulls wide, the side ones SIDE_WIDTHS, with room to
# turn end for end wherever one stops or meets another (tools/ward_audit.tscn measures them in the drawn ward).
const HULL_WIDTH := 3.14
const MAIN_WIDTHS := 2.5
const SIDE_WIDTHS := 1.75
const ROUTES := {
	"the gap": {"main": true, "by": [Vector2(0, 14), Vector2(2.4, 3), Vector2(2.2, -4), Vector2(0.9, -10), Vector2(2.0, -16), Vector2(6.0, -22), Vector2(14, -26)]},
	"south water": {"main": true, "by": [Vector2(-32, 14), Vector2(0, 14), Vector2(32, 13)]},
	"west side": {"main": true, "by": [Vector2(-32, 14), Vector2(-33, -8), Vector2(-24, -27)]},
	"east side": {"main": true, "by": [Vector2(32, 13), Vector2(31, -18), Vector2(14, -26)]},
	"under the crane bridge": {"main": true, "by": [Vector2(14, -26), Vector2(9, -34), Vector2(-1, -33), Vector2(-13.6, -28), Vector2(-24, -27)]},
	"out to the floodgate": {"main": true, "by": [Vector2(14, -26), Vector2(13, -40), Vector2(14, -50)]},
	"out to the estuary": {"main": true, "by": [Vector2(31, -18), Vector2(38, -31)]},
	"round the back": {"main": true, "by": [Vector2(13, -40), Vector2(6, -56), Vector2(-14, -58.5), Vector2(-28, -50), Vector2(-24, -27)]},
	"washline cut": {"main": false, "by": [Vector2(0.9, -10), Vector2(-0.2, -15.0), Vector2(-2.4, -17.4), Vector2(-6.6, -17.7), Vector2(-9.6, -19.1), Vector2(-12.0, -20.0), Vector2(-13.5, -21.9), Vector2(-14.4, -24.0), Vector2(-13.6, -28)]},
}
const BUOY_RADIUS := 0.6
# Signs hung at head height over a gallery, which a conversation mustn't be seen through: middle, radius
static var HANGING_SIGNS := [
	[WardPlan.SOUP_SIGN, 0.8],
]

# --- On the water ---

# How far p is from the nearest thing a boat would hit; below zero inside it
static func clearance(p: Vector2) -> float:
	var nearest := _inside(LIMIT, p)
	for tower: Dictionary in TOWERS:
		nearest = minf(nearest, _tower_distance(tower, p) - BALCONIES)
	nearest = minf(nearest, _gallery_distance(0, p))
	for raft: Array in RAFTS:
		nearest = minf(nearest, _box_distance(p - raft[0], raft[1], raft[2]))
	for beam: Array in LOW_BEAMS:
		nearest = minf(nearest, Geometry2D.get_closest_point_to_segment(p, beam[0], beam[1]).distance_to(p) - float(beam[2]))
	for buoy: Array in WardPlan.BUOYS:
		nearest = minf(nearest, buoy[0].distance_to(p) - BUOY_RADIUS)
	for spot: String in LANDMARKS:
		nearest = minf(nearest, Vector2(LANDMARKS[spot].x, LANDMARKS[spot].z).distance_to(p) - float(LANDMARK_ROOM[spot]))
	return nearest

# The way out from whatever is nearest p
static func way_out(p: Vector2) -> Vector2:
	const STEP := 0.05
	var slope := Vector2(clearance(p + Vector2(STEP, 0)) - clearance(p - Vector2(STEP, 0)),
		clearance(p + Vector2(0, STEP)) - clearance(p - Vector2(0, STEP)))
	return slope.normalized() if slope.length() > 0.001 else Vector2.RIGHT

# The tug's hull is one long rounded shape: circles close enough together down its keel to have no corners between them
const HULL := [-2.9, 2.9, -2.2, 2.2, -1.45, 1.45, -0.7, 0.7, 0.0]
const HULL_RADIUS := 1.5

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
				nearest = minf(nearest, Vector2(LANDMARKS[spot].x, LANDMARKS[spot].z).distance_to(Vector2(p.x, p.z)) - float(LANDMARK_ROOM[spot]))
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

# The galleries down the two towers' canal faces. The tug passes under tower B's.
static func _gallery_distance(tower: int, p: Vector2) -> float:
	var t: Dictionary = TOWERS[tower]
	return _box_distance(p - (t.corner + _turned(Vector2(8.0 if tower == 0 else 7.5, WardPlan.GALLERY_OUT), t.turn)), Vector2(6.7 if tower == 0 else 7.0, WardPlan.GALLERY_WIDTH * 0.5 + 0.1), t.turn)

# Turns a tower's x and z by an angle about y, as Godot does
static func _turned(v: Vector2, turn: float) -> Vector2:
	return v.rotated(-turn)

static func _box_distance(from_middle: Vector2, half: Vector2, turn: float) -> float:
	var q := from_middle.rotated(turn).abs() - half
	return q.max(Vector2.ZERO).length() + minf(maxf(q.x, q.y), 0.0)

static func _inside(r: Rect2, p: Vector2) -> float:
	return minf(minf(p.x - r.position.x, r.end.x - p.x), minf(p.y - r.position.y, r.end.y - p.y))
