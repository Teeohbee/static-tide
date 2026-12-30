extends GdUnitTestSuite
# What's in Home's music, by what's come home and the time of day

const NOTHING: Array[String] = []

func _layer(file: String) -> int:
	var files := []
	for voice: Array in Music.PIECES.home:
		files.append_array(voice)
	return files.find(file)

func _heard(layers: Array[float]) -> Array:
	return range(layers.size()).filter(func(i: int) -> bool: return layers[i] > 0.0)

func test_day_and_evening_each_have_their_own_and_cross_without_getting_louder() -> void:
	assert_array(_heard(HomeMix.layers(NOTHING, NOTHING, 0.0))).is_equal([_layer("home-day")])
	assert_array(_heard(HomeMix.layers(NOTHING, NOTHING, 1.0))).is_equal([_layer("home-evening")])
	for percent in 101:
		var layers := HomeMix.layers(NOTHING, NOTHING, percent / 100.0)
		assert_float(layers[0] + layers[1]).is_equal_approx(1.0, 0.0001)

func test_each_returned_thing_adds_its_owners_part_and_no_other() -> void:
	var owners := {"rui": "rui", "hex": "hex", "courier": "pell", "bo": "bo", "yuki": "yuki", "watcher": "ines"}
	assert_array(HomeMix.PARTS.keys()).contains_exactly_in_any_order(Treasures.ids(Treasures.ITEM))
	for id in Treasures.ids(Treasures.ITEM):
		for evening: float in [0.0, 1.0]:
			var without := _heard(HomeMix.layers(NOTHING, NOTHING, evening))
			var with_it := _heard(HomeMix.layers([id], NOTHING, evening))
			var part := _layer("part-" + owners[Treasures.record(id).owner])
			assert_int(part).is_greater(1)
			assert_array(with_it).override_failure_message(id).is_equal(without + [part])

func test_each_lit_sign_adds_its_own_hum_and_only_in_the_evening() -> void:
	assert_array(HomeMix.SIGNS.keys()).contains_exactly_in_any_order(Treasures.ids(Treasures.SIGN))
	for id in Treasures.ids(Treasures.SIGN):
		assert_array(_heard(HomeMix.layers(NOTHING, [id], 0.0))).is_equal([_layer("home-day")])
		var hum := _layer("hum-" + id.trim_prefix("neon_").trim_suffix("_sign"))
		assert_int(hum).is_greater(1)
		assert_array(_heard(HomeMix.layers(NOTHING, [id], 1.0))).override_failure_message(id).is_equal([_layer("home-evening"), hum])

func test_the_groove_and_every_part_go_round_in_step() -> void:
	var together := Music._streams.home[0] as AudioStreamSynchronized
	for i in together.stream_count:
		assert_float(together.get_sync_stream(i).get_length()).is_equal_approx(HomeMusic.ROUND, 0.001)

func test_with_everything_home_the_accordion_has_the_tune_in_place_of_its_part() -> void:
	var returned := Treasures.ids(Treasures.ITEM)
	var plainly := _heard(HomeMix.layers(returned, NOTHING, 0.0))
	var with_it := _heard(HomeMix.layers(returned, NOTHING, 0.0, true))
	plainly.erase(_layer("part-bo"))
	assert_array(with_it).is_equal(plainly + [_layer("part-bo-tune")])
