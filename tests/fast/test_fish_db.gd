extends GdUnitTestSuite
# Which fish bite where and when, and the rules that keep the story moving.

const NIGHT := 22.0
const DAY := 12.0

func ids(list: Array) -> Array:
	return list.map(func(f): return f.id)

func test_every_entry_is_complete() -> void:
	for fish in FishDb.all():
		for key in ["id", "name", "kind", "spots", "time", "weight", "strength", "value", "rarity", "color", "desc"]:
			assert_bool(fish.has(key)).override_failure_message("%s has no %s" % [fish.get("id"), key]).is_true()
		for spot in fish.spots:
			assert_array(FishDb.SPOTS).contains([spot])

func test_day_and_night_fish() -> void:
	assert_array(ids(FishDb.candidates("market", DAY, {}, {}))).contains(["chrome_carp"])
	assert_array(ids(FishDb.candidates("market", NIGHT, {}, {}))).not_contains(["chrome_carp"])
	assert_array(ids(FishDb.candidates("drain", NIGHT, {}, {}))).contains(["static_eel"])
	assert_array(ids(FishDb.candidates("drain", DAY, {}, {}))).not_contains(["static_eel"])

func test_shards_come_in_order_and_only_once() -> void:
	assert_array(ids(FishDb.candidates("canal", DAY, {}, {}))).contains(["shard_1"])
	assert_array(ids(FishDb.candidates("market", DAY, {}, {}))).not_contains(["shard_2"])
	var caught := {"shard_1": {}}
	assert_array(ids(FishDb.candidates("canal", DAY, caught, {}))).not_contains(["shard_1"])
	assert_array(ids(FishDb.candidates("market", DAY, caught, {}))).contains(["shard_2"])

func test_the_ghost_koi_waits_for_the_story() -> void:
	assert_array(ids(FishDb.candidates("canal", NIGHT, {}, {}))).not_contains(["ghost_koi"])
	assert_array(ids(FishDb.candidates("canal", NIGHT, {}, {"koi_released": true}))).contains(["ghost_koi"])
	assert_array(ids(FishDb.candidates("canal", DAY, {}, {"koi_released": true}))).not_contains(["ghost_koi"])

func test_a_waiting_shard_is_sure_to_bite_after_a_few_empty_casts() -> void:
	var rng := RandomNumberGenerator.new()
	for i in 50:
		rng.seed = i
		assert_str(FishDb.pick("canal", DAY, {}, {}, FishDb.SHARD_PITY, rng).id).is_equal("shard_1")

func test_bigger_fish_sell_for_more() -> void:
	var carp := FishDb.get_fish("chrome_carp")
	assert_int(FishDb.price(carp, 1.5)).is_equal(25)
	assert_int(FishDb.price(carp, 4.5)).is_equal(65)  # Double at the top, and a trophy's three stars
	assert_int(FishDb.price(carp, 3.0)).is_between(26, 49)

func test_quality_stars_come_from_size() -> void:
	var carp := FishDb.get_fish("chrome_carp")
	assert_int(FishDb.stars(carp, 1.5)).is_equal(0)
	assert_int(FishDb.stars(carp, 3.0)).is_equal(1)
	assert_int(FishDb.stars(carp, 3.8)).is_equal(2)
	assert_int(FishDb.stars(carp, 4.5)).is_equal(3)
	assert_int(FishDb.stars(FishDb.get_fish("shard_1"), 0.3)).is_equal(0)

func test_seasonal_fish_wait_for_their_season() -> void:
	var bloom := {"season": "bloom", "weather": "drizzle"}
	var sleet := {"season": "sleet", "weather": "drizzle"}
	assert_array(ids(FishDb.candidates("market", DAY, {}, {}, bloom))).contains(["petal_ray"])
	assert_array(ids(FishDb.candidates("market", DAY, {}, {}, sleet))).not_contains(["petal_ray"])
	assert_array(ids(FishDb.candidates("market", DAY, {}, {}, sleet))).contains(["sleet_smelt"])
	assert_array(ids(FishDb.candidates("market", DAY, {}, {}))).not_contains(["petal_ray", "sleet_smelt"])

func test_weather_fish_wait_for_their_weather() -> void:
	assert_array(ids(FishDb.candidates("drain", DAY, {}, {}, {"season": "smog", "weather": "storm"}))).contains(["thunder_gar"])
	assert_array(ids(FishDb.candidates("drain", DAY, {}, {}, {"season": "smog", "weather": "fog"}))).not_contains(["thunder_gar"])
	assert_array(ids(FishDb.candidates("canal", NIGHT, {}, {}, {"season": "smog", "weather": "fog"}))).contains(["smog_lantern"])
	assert_array(ids(FishDb.candidates("canal", DAY, {}, {}, {"season": "smog", "weather": "fog"}))).not_contains(["smog_lantern"])

func test_every_season_and_weather_named_in_the_data_exists() -> void:
	for fish in FishDb.all():
		for x in fish.get("seasons", []):
			assert_array(Calendar.SEASONS).contains([x])
		for x in fish.get("weather", []):
			assert_array(Calendar.WEATHERS).contains([x])

func count_picks(id: String, bait: String, conditions := {"season": "bloom", "weather": "drizzle"}, spot := "canal", hour := DAY) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var n := 0
	for i in 2000:
		if FishDb.pick(spot, hour, {"shard_1": {}}, {}, 0, rng, conditions, bait).id == id:
			n += 1
	return n

func test_shrimp_brings_the_big_fish_and_puts_off_the_small() -> void:
	assert_int(count_picks("cablejaw_pike", "shrimp")).is_greater(count_picks("cablejaw_pike", "worm"))
	assert_int(count_picks("glowfin_minnow", "shrimp")).is_less(count_picks("glowfin_minnow", "worm"))

func test_the_spark_lure_draws_glitchy_fish() -> void:
	var night := {"season": "bloom", "weather": "drizzle"}
	assert_int(count_picks("static_eel", "spark", night, "drain", NIGHT)).is_greater(count_picks("static_eel", "worm", night, "drain", NIGHT))

func test_shrimp_and_roe_push_the_weight_up() -> void:
	var carp := FishDb.get_fish("chrome_carp")
	var worm_total := 0.0
	var shrimp_total := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 500:
		worm_total += FishDb.roll_weight(carp, rng, Bait.size_bias("worm"))
		shrimp_total += FishDb.roll_weight(carp, rng, Bait.size_bias("shrimp"))
	assert_float(shrimp_total).is_greater(worm_total)

func test_every_spot_has_something_to_catch_day_and_night() -> void:
	for spot in FishDb.SPOTS:
		for hour in [DAY, NIGHT]:
			assert_array(FishDb.candidates(spot, hour, {}, {})).is_not_empty()

func test_the_new_spots_have_their_own_fish() -> void:
	assert_array(ids(FishDb.candidates("arcade", NIGHT, {}, {}))).contains(["token_tetra", "crane_crab"])
	assert_array(ids(FishDb.candidates("floodgate", NIGHT, {}, {}))).contains(["sluice_bream", "rivet_sturgeon", "lantern_jelly"])
	assert_array(ids(FishDb.candidates("estuary", DAY, {}, {}))).contains(["skyline_mackerel", "old_halcyon"])
	assert_array(ids(FishDb.candidates("estuary", NIGHT, {}, {}))).contains(["beacon_ray", "lantern_jelly"])

func test_every_spot_has_a_place_in_the_ward() -> void:
	for spot in FishDb.SPOTS:
		assert_bool(WardBuilder.SPOTS.has(spot)).override_failure_message(spot).is_true()
		assert_bool(FishDb.SPOT_NAMES.has(spot)).override_failure_message(spot).is_true()

func test_shards_are_listed_in_story_order() -> void:
	assert_array(FishDb.shard_ids()).is_equal(["shard_1", "shard_2", "shard_3", "shard_4", "shard_5", "shard_6"])
	assert_bool(Story.SHARD_LOGS.has("shard_6")).is_true()
