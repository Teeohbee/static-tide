class_name HomeWater
extends RefCounted
# What the tug and the camera can't go through at the rough Home. No nodes.

const BALCONIES := 2.1
const EAVES := 0.4  # Round an abandoned one
const FAR := 30.0
const AWNING := 0.2
const RAFTS := [
	[WardPlan.RAFT, Vector2(2.1, 1.4), WardPlan.RAFT_TURN],
	[WardPlan.RAFT_FLOAT, Vector2(1.05, 1.25), WardPlan.RAFT_TURN],
]

var plan: HomePlan
var _tiers: Array[Array] = []  # [middle, half size, turn, roof, round it, on the water]

func _init(home: HomePlan) -> void:
	plan = home
	for building in plan.buildings():
		for i: int in building.tiers.size():
			var r: Rect2 = building.tiers[i][0]
			var middle := plan.corner_of(building) + WardPlaces._turned(Vector2(r.get_center().x, -r.get_center().y), building.turn)
			_tiers.append([middle, r.size / 2.0, building.turn, building.tiers[i][1], BALCONIES if building in HomePlan.LIVED_IN else EAVES, i == 0])

# How far p is from the nearest thing a boat would hit; below zero inside it
func clearance(p: Vector2) -> float:
	var nearest := minf(FAR, WardPlaces._inside(WardPlaces.LIMIT, p))
	for tier in _tiers:
		if tier[5]:
			nearest = minf(nearest, WardPlaces._box_distance(p - tier[0], tier[1], tier[2]) - float(tier[4]))
	var on_deck := HomePlan.from_ward(p)
	for r in HomePlan.DECK + HomePlan.TERRACE:
		nearest = minf(nearest, WardPlaces._box_distance(on_deck - r.get_center(), r.size / 2.0, 0.0))
	for raft: Array in RAFTS:
		nearest = minf(nearest, WardPlaces._box_distance(p - raft[0], raft[1], raft[2]))
	for beam: Array in WardPlaces.LOW_BEAMS:
		nearest = minf(nearest, Geometry2D.get_closest_point_to_segment(p, beam[0], beam[1]).distance_to(p) - float(beam[2]))
	for buoy: Array in WardPlan.BUOYS:
		nearest = minf(nearest, buoy[0].distance_to(p) - WardPlaces.BUOY_RADIUS)
	for spot: String in WardPlaces.LANDMARKS:
		var mark: Vector3 = WardPlaces.LANDMARKS[spot]
		nearest = minf(nearest, Vector2(mark.x, mark.z).distance_to(p) - float(WardPlaces.LANDMARK_ROOM[spot]))
	return nearest

func way_out(p: Vector2) -> Vector2:
	const STEP := 0.05
	var slope := Vector2(clearance(p + Vector2(STEP, 0)) - clearance(p - Vector2(STEP, 0)),
		clearance(p + Vector2(0, STEP)) - clearance(p - Vector2(0, STEP)))
	return slope.normalized() if slope.length() > 0.001 else Vector2.RIGHT

# --- In the air ---

# How far a point is from the walls, the kitchen block, the stairs and the awning over the bar
func wall_clearance(p: Vector3) -> float:
	var nearest := FAR
	for tier in _tiers:
		nearest = minf(nearest, _under(WardPlaces._box_distance(Vector2(p.x, p.z) - tier[0], tier[1], tier[2]), p.y - float(tier[3])))
	var q := HomePlan.from_ward(Vector2(p.x, p.z))
	for r in HomePlan.TERRACE:
		nearest = minf(nearest, _under(WardPlaces._box_distance(q - r.get_center(), r.size / 2.0, 0.0), p.y - plan.terrace_y()))
	for r in HomePlan.DECK:
		nearest = minf(nearest, _under(WardPlaces._box_distance(q - r.get_center(), r.size / 2.0, 0.0), p.y - HomePlan.DECK_Y))
	for stair in HomePlan.STAIRS:
		var r: Rect2 = stair.rect
		nearest = minf(nearest, _under(WardPlaces._box_distance(q - r.get_center(), r.size / 2.0, 0.0), p.y - plan.height_on(stair, q)))
	var shade := HomePlan.AWNING
	return minf(nearest, _under(WardPlaces._box_distance(q - shade.get_center(), shade.size / 2.0, 0.0), absf(p.y - plan.awning_y()) - AWNING))

static func _under(beside: float, above: float) -> float:
	return maxf(beside, above) if above <= 0.0 or beside <= 0.0 else Vector2(beside, above).length()
