extends GameSuite
# The settings and clock that drive Home's look

var home: Home

func before_test() -> void:
	super()
	home = auto_free((load(Home.SCENE) as PackedScene).instantiate())
	add_child(home)
	home._start_game(true)

func test_people_have_no_outlines_until_asked_for_and_the_choice_is_kept() -> void:
	assert_bool(home.look.ink_on_people).is_false()
	var page := SettingsMenu.new(home)
	page.group = SettingsMenu.Group.DISPLAY
	home.open_menu(page)
	page.choose("ink_on_people")
	assert_bool(home.look.ink_on_people).is_true()
	assert_bool(GameSettings.load_from(Zone.settings_path).ink_on_people).is_true()

func test_held_dusk_and_waking_look_like_the_references_dusk_and_dawn() -> void:
	assert_float(Zone.look_hour(18.0)).is_equal_approx(19.4, 0.2)
	assert_float(Zone.look_hour(7.0)).is_equal_approx(6.4, 0.2)

func test_a_game_opened_at_night_has_its_lamps_lit() -> void:
	GameState.hour = 23.0
	home._apply_time_of_day(true)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_int(home.look.lamps_lit).is_greater(20)
