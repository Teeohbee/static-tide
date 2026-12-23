extends GameSuite
# The ward sounds like its places: buzzing signs, Rui's broth, the arcade, the drain, gulls by day, the city by night

const MOST_AT_ONCE := 6

var ward: Ward

func before_test() -> void:
	super()
	ward = auto_free(load("res://world/ward.tscn").instantiate())
	add_child(ward)

func _emitters() -> Array:
	return ward.get_tree().get_nodes_in_group(SoundEmitters.GROUP)

func test_every_kind_of_place_has_its_sound() -> void:
	var kinds := {}
	for e: AudioStreamPlayer3D in _emitters():
		kinds[e.get_meta("kind")] = true
	assert_array(kinds.keys()).contains_exactly_in_any_order(SoundEmitters.SPECS.keys())
	assert_int(_emitters().filter(func(e: AudioStreamPlayer3D) -> bool: return e.get_meta("kind") == "neon").size()).is_between(3, 8)

func test_every_emitter_is_on_the_ambient_bus_and_fades_out() -> void:
	for e: AudioStreamPlayer3D in _emitters():
		assert_str(e.bus).is_equal(Audio.AMBIENT_BUS)
		assert_float(e.max_distance).is_greater(0.0)
		assert_bool((e.stream as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD).is_true()

func test_no_more_than_six_are_heard_anywhere_you_stop() -> void:
	var spots: Array = WardPlaces.SPOTS.values() + WardPlaces.LOCALS.map(WardPlaces.local)
	for spot: Vector3 in spots:
		var heard := _emitters().filter(func(e: AudioStreamPlayer3D) -> bool: return e.global_position.distance_to(spot) < e.max_distance)
		assert_int(heard.size()).override_failure_message(str(spot)).is_less_equal(MOST_AT_ONCE)

func test_gulls_by_day_and_the_city_by_night() -> void:
	SoundEmitters.follow_daylight(ward.get_tree(), 1.0)
	assert_bool(_kind("gulls").playing).is_true()
	assert_bool(_kind("city").playing).is_false()
	SoundEmitters.follow_daylight(ward.get_tree(), 0.0)
	assert_bool(_kind("gulls").playing).is_false()
	assert_bool(_kind("city").playing).is_true()

func test_indoors_ducks_them_and_a_storm_makes_the_signs_buzz_louder() -> void:
	var sign: AudioStreamPlayer3D = _kind("neon")
	var calm := sign.volume_db
	SoundEmitters.mix(ward.get_tree(), true, false)
	assert_float(sign.volume_db).is_equal_approx(calm - Audio.INDOORS_DUCK_DB, 0.01)
	SoundEmitters.mix(ward.get_tree(), false, true)
	assert_float(sign.volume_db).is_greater(calm)
	SoundEmitters.mix(ward.get_tree(), false, false)
	assert_float(sign.volume_db).is_equal_approx(calm, 0.01)

func _kind(kind: String) -> AudioStreamPlayer3D:
	return _emitters().filter(func(e: AudioStreamPlayer3D) -> bool: return e.get_meta("kind") == kind)[0]
