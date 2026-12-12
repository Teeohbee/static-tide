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
	assert_int(FishDb.price(carp, 4.5)).is_equal(50)
	assert_int(FishDb.price(carp, 3.0)).is_between(26, 49)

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
