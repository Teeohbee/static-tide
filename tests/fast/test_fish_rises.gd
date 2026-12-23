extends GameSuite
# Fish moving on the water at a spot as you come up to it, true to what FishDb says is feeding there now

const CLEAR_SPRING := {"season": "bloom", "weather": "drizzle"}
const DAY := 13.0
const NIGHT := 22.0

func _feeding(spot: String, hour: float, conditions := CLEAR_SPRING, flags := {}) -> FishRises.Feeding:
	return FishRises.feeding(spot, hour, {}, flags, conditions)

func test_the_water_is_lively_when_a_fish_that_isnt_always_there_is_feeding() -> void:
	assert_int(_feeding("drain", DAY)).is_equal(FishRises.Feeding.STEADY)
	assert_int(_feeding("drain", NIGHT)).is_equal(FishRises.Feeding.LIVELY)
	assert_int(_feeding("market", NIGHT)).is_equal(FishRises.Feeding.STEADY)
	assert_int(_feeding("market", DAY)).is_equal(FishRises.Feeding.LIVELY)

func test_the_weather_and_the_season_bring_fish_up() -> void:
	assert_int(_feeding("market", NIGHT, {"season": "bloom", "weather": "fog"})).is_equal(FishRises.Feeding.LIVELY)
	assert_int(_feeding("drain", DAY, {"season": "typhoon", "weather": "drizzle"})).is_equal(FishRises.Feeding.LIVELY)
	assert_int(_feeding("drain", DAY, {"season": "bloom", "weather": "storm"})).is_equal(FishRises.Feeding.LIVELY)

func test_nothing_moves_where_nothing_feeds() -> void:
	assert_int(_feeding("nowhere", DAY)).is_equal(FishRises.Feeding.STILL)

func test_it_never_says_how_many_kinds_there_are() -> void:
	var one_more: Dictionary = {"season": "bloom", "weather": "fog"}
	var with_koi := {"koi_released": true}
	assert_int(_feeding("canal", NIGHT)).is_equal(_feeding("canal", NIGHT, one_more, with_koi))

# --- On the water ---

var ward: Ward

func _sail_to(at: Vector3, hour := DAY) -> FishRises:
	ward = auto_free(load("res://world/ward.tscn").instantiate())
	add_child(ward)
	ward._start_game(true)
	ward.barge.position = at
	GameState.hour = hour
	return ward.builder.markers.rises

func _rises_in(seconds: float, rises: FishRises) -> Array[Vector3]:
	var seen: Array[Vector3] = []
	var was := rises.count
	for frame in int(seconds * 30.0):
		ward._animate_world(1.0 / 30.0)
		if rises.count != was:
			was = rises.count
			seen.append(rises.last_at)
	return seen

func test_fish_rise_at_the_spot_ahead_clear_of_the_barge_and_the_landmark() -> void:
	for spot: String in WardPlaces.SPOTS:
		var centre: Vector3 = WardPlaces.SPOTS[spot]
		var rises := _sail_to(centre)
		var seen := _rises_in(60.0, rises)
		assert_int(seen.size()).override_failure_message(spot).is_greater(3)
		for at in seen:
			var what := "%s at %s" % [spot, at]
			assert_float(at.distance_to(centre)).override_failure_message(what).is_less(FishRises.REACH + 0.01)
			assert_float(at.distance_to(ward.barge.position)).override_failure_message(what).is_greater(FishRises.BARGE_CLEARANCE)
			assert_bool(WardPlaces.in_water(at, FishRises.CLEARANCE)).override_failure_message(what).is_true()

func test_the_drain_moves_more_by_night_than_by_day() -> void:
	var from: Vector3 = WardPlaces.SPOTS.drain
	var by_day := _rises_in(60.0, _sail_to(from)).size()
	var by_night := _rises_in(60.0, _sail_to(from, NIGHT)).size()
	assert_int(by_night).is_greater(by_day * 2)

func test_nothing_moves_far_from_any_spot() -> void:
	assert_array(_rises_in(20.0, _sail_to(Vector3(-40, 0, -200)))).is_empty()

func test_the_water_settles_where_your_float_is() -> void:
	var rises := _sail_to(WardPlaces.SPOTS.canal)
	ward.start_fishing()
	assert_array(_rises_in(20.0, rises)).is_empty()
