extends GameSuite
# The settings and clock that drive the ward's look

var ward: Ward

func before_test() -> void:
	super()
	ward = auto_free(load("res://world/ward.tscn").instantiate())
	add_child(ward)
	ward._start_game(true)

func test_people_can_be_left_out_of_the_outlines_and_the_choice_is_kept() -> void:
	assert_bool(ward.look.ink_on_people).is_true()
	var page := SettingsMenu.new(ward)
	page.group = SettingsMenu.Group.DISPLAY
	ward.open_menu(page)
	page.choose("ink_on_people")
	assert_bool(ward.look.ink_on_people).is_false()
	assert_bool(GameSettings.load_from(Ward.settings_path).ink_on_people).is_false()

func test_held_dusk_and_waking_look_like_the_references_dusk_and_dawn() -> void:
	assert_float(Ward.look_hour(18.0)).is_equal_approx(19.4, 0.2)
	assert_float(Ward.look_hour(7.0)).is_equal_approx(6.4, 0.2)

func test_stairs_carry_the_fisher_to_the_next_floor() -> void:
	ward.shore.go("jetty")
	var link: Dictionary = ward.builder.walk_map.links[0]
	ward.walker.place(ward.builder.walk_map, link.at, 0.0)
	assert_str(ward.walking.way_up_or_down().text).is_equal("Take the stairs up")
	ward.walking.take(link)
	for frame in 60:
		await get_tree().process_frame
	assert_float(ward.walker.position.distance_to(link.to)).is_less(0.1)

func test_a_game_opened_at_night_has_its_lamps_lit() -> void:
	GameState.hour = 23.0
	ward._apply_time_of_day(true)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_int(ward.look.lamps_lit).is_greater(20)
