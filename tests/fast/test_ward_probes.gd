extends GameSuite
# The canal's reflection probes are taken again as night falls and day comes, a probe a frame

@warning_ignore("unused_parameter")
func before(do_skip := true, skip_reason := "The old world's look; the game now runs in world_v2") -> void:
	pass

var ward: Variant

func before_test() -> void:
	super()
	ward = auto_free(load("res://world/ward.tscn").instantiate())
	add_child(ward)
	ward._start_game(true)
	await get_tree().process_frame
	await _settle()

func _settle() -> void:
	for frame: int in ward.builder.reflection_probes.size() * 2 + 2:
		await get_tree().process_frame

func _turn_to(hour: float) -> void:
	GameState.hour = hour
	ward._apply_time_of_day()

func test_nightfall_retakes_every_probe_a_frame_at_a_time() -> void:
	_turn_to(13.0)
	await _settle()
	_turn_to(23.0)
	assert_int(ward.probes_to_retake()).is_equal(ward.builder.reflection_probes.size())
	await get_tree().process_frame
	assert_int(ward.probes_to_retake()).is_greater(ward.builder.reflection_probes.size() - 3)
	await _settle()
	assert_int(ward.probes_to_retake()).is_equal(0)

func test_an_hour_passing_in_the_night_leaves_them_alone() -> void:
	_turn_to(23.0)
	await _settle()
	_turn_to(1.0)
	assert_int(ward.probes_to_retake()).is_equal(0)

func test_starting_or_loading_a_game_retakes_them_once() -> void:
	ward._start_game(false)
	assert_int(ward.probes_to_retake()).is_equal(ward.builder.reflection_probes.size())
	await _settle()
	ward._apply_time_of_day(true)
	assert_int(ward.probes_to_retake()).is_equal(0)
