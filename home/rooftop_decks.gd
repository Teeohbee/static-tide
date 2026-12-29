class_name RooftopDecks
extends WalkMap
# Home's floors on foot: the roof, the garden over it and the stairs between

const STEP_UP := 0.65
const STOREY := 1.6
const RAIL := 0.05

var _low: Array[Rect2] = []
var _high: Array[Rect2] = []
var keepsakes: Array[String] = []  # The returned things that are standing about
var _low_round: Array = []
var _high_round: Array = []

func _init() -> void:
	super(RooftopPlan.DECK_Y)
	near_y = RooftopPlan.DECK_Y
	_low.assign([RooftopPlan.PENTHOUSE, RooftopPlan.LIFT_HOUSE, RooftopPlan.JUKEBOX, RooftopPlan.kiosk_rect()])
	_low.append(RooftopPlan.bar_rect(RooftopPlan.RUIS_BAR, RooftopPlan.RUIS_WIDE))
	_low.append(RooftopPlan.bar_rect(RooftopPlan.HEXS_BAR, RooftopPlan.HEXS_WIDE))
	_low.append_array(RooftopPlan.SOFAS + RooftopPlan.BEDS)
	_high.append_array([RooftopPlan.GARDEN_SOFA] + RooftopPlan.GARDEN_BEDS)
	for post in RooftopPlan.POSTS:
		_low_round.append([post, 0.1])
	for stool in RooftopPlan.stools(RooftopPlan.RUIS_BAR, RooftopPlan.RUIS_WIDE):
		_low_round.append([stool, 0.2])
	for table in RooftopPlan.TABLES:
		_low_round.append([table, 0.55])
		for stool in RooftopPlan.table_stools(table):
			_low_round.append([stool, 0.2])
	_high_round.append([RooftopPlan.TELESCOPE, 0.35])

# The floor under p that's within a step of the walker, or NAN
func _level(p: Vector2) -> float:
	var y := NAN
	if RooftopPlan.stair_rect().has_point(p):
		y = RooftopPlan.stair_y(p)
	elif near_y > (RooftopPlan.DECK_Y + RooftopPlan.GARDEN_Y) / 2.0:
		if RooftopPlan.GARDEN.has_point(p):
			y = RooftopPlan.GARDEN_Y
	elif RooftopPlan.DECK.grow(-RooftopPlan.PARAPET.x).has_point(p):
		y = RooftopPlan.DECK_Y
	return y if absf(y - near_y) <= STEP_UP else NAN

func on_floor(p: Vector2) -> bool:
	return not is_nan(_level(p))

func floor_at(p: Vector2) -> float:
	var y := _level(p)
	return near_y if is_nan(y) else y

func circles_near(y: float) -> Array:
	var found := (_high_round if y > (RooftopPlan.DECK_Y + RooftopPlan.GARDEN_Y) / 2.0 else _low_round).duplicate()
	for id: String in RooftopPlan.PEOPLE:
		var stands: Vector3 = RooftopPlan.PEOPLE[id][0]
		if absf(stands.y - y) < STOREY:
			found.append([Vector2(stands.x, stands.z), RooftopPlan.BODY])
	for id in keepsakes:
		var at: Vector3 = RooftopPlan.KEEPSAKES[id][0]
		if RooftopPlan.KEEPSAKES[id][2] > 0.0 and absf(at.y - y) < STOREY:
			found.append([Vector2(at.x, at.z), RooftopPlan.KEEPSAKES[id][2]])
	return found

func can_stand(p: Vector2, radius := 0.3) -> bool:
	for q: Vector2 in [p, p + Vector2(radius, 0), p - Vector2(radius, 0), p + Vector2(0, radius), p - Vector2(0, radius)]:
		if not on_floor(q):
			return false
	var up := near_y > (RooftopPlan.DECK_Y + RooftopPlan.GARDEN_Y) / 2.0
	for r in (_high if up else _low) + _handrails():
		if r.grow(radius).has_point(p):
			return false
	return circles_near(near_y).all(func(circle: Array) -> bool: return p.distance_to(circle[0]) >= float(circle[1]) + radius)

func _handrails() -> Array[Rect2]:
	var r := RooftopPlan.stair_rect()
	var along := Vector2(RooftopPlan.STAIR_FOOT.x - r.position.x, RAIL)
	return [Rect2(r.position, along), Rect2(Vector2(r.position.x, r.end.y - RAIL), along)]
