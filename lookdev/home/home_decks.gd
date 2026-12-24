class_name HomeDecks
extends WalkMap
# HomePlan's deck, stairs and terrace to walk on. Everything lies along the deck's own two directions, so a body slides
# along those and not the ward's.

const STEP_UP := 0.65
const STOREY := 1.6

var plan: HomePlan

func _init(home: HomePlan) -> void:
	super(HomePlan.DECK_Y)
	plan = home
	near_y = HomePlan.DECK_Y

func _is_up() -> bool:
	return near_y > (HomePlan.DECK_Y + plan.terrace_y()) * 0.5

# The floor under p nearest to the walker's height, in the deck's frame, or NAN
func _level(p: Vector2) -> float:
	var best := NAN
	for level: Array in [[HomePlan.DECK, HomePlan.DECK_Y], [HomePlan.TERRACE, plan.terrace_y()]]:
		if absf(float(level[1]) - near_y) <= STEP_UP and (level[0] as Array).any(func(r: Rect2) -> bool: return r.has_point(p)):
			best = level[1]
	for stair in HomePlan.STAIRS:
		if (stair.rect as Rect2).has_point(p):
			var y := plan.height_on(stair, p)
			if absf(y - near_y) <= STEP_UP:
				best = y
	return best

func on_floor(p: Vector2) -> bool:
	return not is_nan(_level(HomePlan.from_ward(p)))

func floor_at(p: Vector2) -> float:
	var y := _level(HomePlan.from_ward(p))
	return near_y if is_nan(y) else y

func circles_near(y: float) -> Array:
	var found := []
	for id: String in HomePlan.PEOPLE:
		var stands := plan.stands_at(id)
		if absf(stands.y - y) < STOREY:
			found.append([Vector2(stands.x, stands.z), HomePlan.BODY])
	return found

func can_stand(p: Vector2, radius := 0.3) -> bool:
	return _fits(HomePlan.from_ward(p), radius)

func _fits(p: Vector2, radius: float) -> bool:
	for q: Vector2 in [p, p + Vector2(radius, 0), p - Vector2(radius, 0), p + Vector2(0, radius), p - Vector2(0, radius)]:
		if is_nan(_level(q)):
			return false
	for r in plan.in_the_way(_is_up()):
		if r.grow(radius).has_point(p):
			return false
	return plan.people_on(_is_up()).all(func(person: Vector2) -> bool: return p.distance_to(person) >= HomePlan.BODY + radius)

func slide(p: Vector2, step: Vector2, radius := 0.3) -> Vector2:
	var from := HomePlan.from_ward(p)
	var way := step.rotated(-WardPlan.TURN_A)
	for to: Vector2 in [from + way, _round_a_person(from, way, radius), from + Vector2(way.x, 0), from + Vector2(0, way.y)]:
		if to != from and _fits(to, radius):
			return HomePlan.to_ward(to)
	return p

func _round_a_person(p: Vector2, step: Vector2, radius: float) -> Vector2:
	for person in plan.people_on(_is_up()):
		if (p + step).distance_to(person) < HomePlan.BODY + radius:
			return p + step.slide((p - person).normalized())
	return p
