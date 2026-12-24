extends GdUnitTestSuite

const TICK := 1.0 / 60.0
const ERRAND := 20.0
const LONGEST := 60.0

func _walk(which: int, from: Vector3, to: Vector3) -> Dictionary:
	var plan := HomePlan.new(which)
	var decks := HomeDecks.new(plan)
	var walker: Walker = auto_free(Walker.new())
	walker.place(decks, from, 0.0)
	var stroller := HomeStroller.new()
	stroller.way = HomeStroller.find(decks, from, to)
	var seconds := 0.0
	var highest := walker.position.y
	while not stroller.way.is_empty() and seconds < LONGEST:
		walker.walk(stroller.push(walker.position), TICK)
		highest = maxf(highest, walker.position.y)
		seconds += TICK
	return {"arrived": walker.position.distance_to(to) < 0.8, "seconds": seconds, "highest": highest}

func _aboard() -> Vector3:
	return HomePlan.at(HomePlan.GANGPLANK, HomePlan.DECK_Y)

func test_rui_and_hex_are_a_short_walk_with_no_stairs() -> void:
	for which in HomePlan.LAYOUTS.size():
		for id: String in ["rui", "hex"]:
			var trip := _walk(which, _aboard(), HomePlan.new(which).talks_from(id))
			assert_bool(trip.arrived).is_true()
			assert_float(trip.seconds).is_less(ERRAND)
			assert_float(trip.highest).is_equal_approx(HomePlan.DECK_Y, 0.01)

func test_everyone_can_be_reached_from_the_boat_and_back() -> void:
	for which in HomePlan.LAYOUTS.size():
		var plan := HomePlan.new(which)
		for id: String in HomePlan.PEOPLE:
			assert_bool(_walk(which, _aboard(), plan.talks_from(id)).arrived).override_failure_message("Can't reach " + id).is_true()
			assert_bool(_walk(which, plan.talks_from(id), _aboard()).arrived).override_failure_message("Can't get back from " + id).is_true()

func test_the_terrace_is_a_loop() -> void:
	var plan := HomePlan.new()
	for stair in HomePlan.STAIRS:
		var up: Vector2 = (stair.foot as Vector2).move_toward(stair.top, -0.5)
		var top: Vector2 = (stair.top as Vector2).move_toward(stair.foot, -0.5)
		var trip := _walk(0, HomePlan.at(up, HomePlan.DECK_Y), HomePlan.at(top, plan.terrace_y()))
		assert_bool(trip.arrived).is_true()
		assert_float(trip.seconds).is_less(4.0)  # Up this stair, not round by the other

# Pushed any way at all, from anywhere, a quarter turn of the stick is enough to get moving
func test_nowhere_holds_you_fast() -> void:
	const STEP := Walker.SPEED * TICK
	const APART := 0.3
	for which in HomePlan.LAYOUTS.size():
		var plan := HomePlan.new(which)
		var decks := HomeDecks.new(plan)
		for x in 40:
			for z in 64:
				for up: bool in [false, true]:
					var p := HomePlan.to_ward(Vector2(-0.4 + x * APART, -9.0 + z * APART))
					decks.near_y = plan.terrace_y() if up else HomePlan.DECK_Y
					if not decks.can_stand(p):
						continue
					decks.near_y = decks.floor_at(p)
					for way in 16:
						var gone := 0.0
						for turn: float in [0.0, 0.8, -0.8, PI / 2.0, -PI / 2.0]:
							gone = maxf(gone, decks.slide(p, Vector2.RIGHT.rotated(way * TAU / 16.0 + turn) * STEP).distance_to(p))
						assert_float(gone).override_failure_message("Held at %s going %d" % [HomePlan.from_ward(p), way]).is_greater(STEP * 0.3)
