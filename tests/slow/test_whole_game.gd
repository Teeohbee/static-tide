extends GameSuite
# The simulated player gets from the title through a night and back out again on the pad alone, and says so when it can't

var game: WholeGame

func before_test() -> void:
	super()
	game = auto_free(WholeGame.new())

func after_test() -> void:
	game.home_pad.let_go()
	Zone.back_from_sea = Zone.Back.TITLE
	super()

func _play_to_the_end() -> void:
	add_child(game)
	while not game.is_over:
		await get_tree().process_frame

@warning_ignore("unused_parameter")  # gdUnit reads it
func test_two_nights_from_the_title(timeout := 3600000) -> void:
	game.most_nights = 2
	await _play_to_the_end()
	assert_str(game.stuck).is_empty()
	assert_array(game.log.all("no_way") + game.log.all("lost")).is_empty()
	assert_int(game.log.all("landed").size()).is_greater_equal(HaulNight.HOLD)
	assert_int(game.log.all("bought").size()).is_greater(0)
	assert_int(game.log.all("returned").size()).is_greater(0)
	assert_int(GameState.credits).is_greater_equal(0)

@warning_ignore("unused_parameter")
func test_it_carries_on_from_wherever_random_pressing_left_it(timeout := 3600000) -> void:
	game.wanders_for = 60.0
	game.most_nights = 1
	await _play_to_the_end()
	assert_array(game.log.all("wandered")).has_size(1)
	assert_str(game.stuck).is_empty()

func test_it_buys_all_it_can_afford_before_casting_off() -> void:
	var home: Home = auto_free((load(Home.SCENE) as PackedScene).instantiate())
	add_child(home)
	home._start_game(true)
	GameState.credits = 60
	var pad := HomePad.new(PlayLog.new())
	pad._chatted = HomePad.CHATS
	for frame in 1800:
		pad.play(home, get_process_delta_time())
		await get_tree().process_frame
		if home.fx.is_busy():
			break
	pad.let_go()
	assert_dict(GameState.upgrades).contains_keys(["lanterns", "wind_chimes"])

func test_somebody_it_cant_walk_to_is_noticed() -> void:
	var home: Home = auto_free((load(Home.SCENE) as PackedScene).instantiate())
	add_child(home)
	home._start_game(true)
	for id: String in RooftopPlan.PEOPLE.keys() + ["tug"]:
		assert_array(HomePad.way_to(home, id)).override_failure_message(id).is_not_empty()
	(home.walk_map as RooftopDecks)._low.append(Rect2(-11, -2.6, 22, 0.6))
	assert_array(HomePad.way_to(home, "yuki")).is_empty()
