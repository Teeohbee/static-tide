extends GdUnitTestSuite
# Which music Home asks for, played as rules alone

const STEP := 0.1
const Place := HomeMusic.Place

var music: HomeMusic

func before_test() -> void:
	music = HomeMusic.new()

func test_the_title_plays_until_the_opening_does_and_a_skip_goes_to_its_last_chord() -> void:
	assert_str(music.step(Place.TITLE, STEP, false)).is_equal("title")
	assert_str(music.step(Place.OPENING, STEP, true)).is_equal("opening")
	assert_str(music.step(Place.CARD, STEP, true)).is_equal("opening_end")

func test_the_opening_rings_on_under_the_talk_that_follows() -> void:
	for ending: Place in [Place.OPENING, Place.CARD]:
		var piece := music.step(ending, STEP, true)
		assert_str(music.step(Place.HOME, STEP, true)).is_equal(piece)
		assert_str(music.step(Place.HOME, STEP, false)).is_not_equal(piece)

func test_the_title_ends_as_the_game_goes_on() -> void:
	music.step(Place.TITLE, STEP, false)
	assert_str(music.step(Place.HOME, STEP, true)).is_empty()

# What it asks for over some seconds: [piece, when it began]
func _play(seconds: float) -> Array:
	var asked := []
	var was := music.piece
	for i in roundi(seconds / STEP):
		var now := music.step(Place.HOME, STEP, was != "")
		if now != was:
			asked.append([now, i * STEP])
		was = now
	return asked

func test_it_goes_round_three_times_then_rests_45_to_90_seconds() -> void:
	var asked := _play(1500.0)
	assert_str(asked[0][0]).is_equal("home")
	for i in range(0, asked.size() - 2, 2):
		assert_str(asked[i + 1][0]).is_empty()
		assert_float(asked[i + 1][1] - asked[i][1] + HomeMusic.FALLS.home).is_equal_approx(3.0 * HomeMusic.ROUND, 3.0 * STEP)
		assert_float(asked[i + 2][1] - asked[i + 1][1]).is_between(45.0 - STEP, 90.0 + 2.0 * STEP)

func test_it_waits_for_whatever_is_still_ringing_out() -> void:
	for i in 100:
		assert_str(music.step(Place.HOME, STEP, true)).is_empty()
	assert_str(music.step(Place.HOME, STEP, false)).is_equal("home")

func test_it_starts_again_if_something_stopped_it() -> void:
	_play(10.0)
	assert_str(music.step(Place.HOME, STEP, false)).is_equal("home")
	assert_float(music._played).is_equal(0.0)

func test_it_ends_as_she_sets_off() -> void:
	_play(10.0)
	assert_str(music.step(Place.AWAY, STEP, true)).is_empty()

func test_dusk_takes_four_bars_to_change_the_music_and_waking_to_it_none() -> void:
	_play(10.0)
	music.is_evening = true
	_play(HomeMusic.DUSK_TAKES / 2.0)
	assert_float(music.layers()[1]).is_equal_approx(0.5, 0.02)
	_play(HomeMusic.DUSK_TAKES / 2.0 + STEP)
	assert_float(music.layers()[1]).is_equal(1.0)
	music = HomeMusic.new()
	music.is_evening = true
	_play(STEP)
	assert_float(music.layers()[1]).is_equal(1.0)

func test_a_new_part_waits_until_the_groove_next_comes_round() -> void:
	music.returned = ["soup_pot"]
	_play(10.0)
	music.returned = ["soup_pot", "accordion"]
	_play(HomeMusic.ROUND - 10.0 - 2.0 * STEP)
	assert_array(music.layers()).is_equal(HomeMix.layers(["soup_pot"], [], 0.0))
	_play(4.0 * STEP)
	assert_array(music.layers()).is_equal(HomeMix.layers(["soup_pot", "accordion"], [], 0.0))

func test_what_came_back_during_the_rest_is_in_from_the_start() -> void:
	_play(3.0 * HomeMusic.ROUND)
	music.returned = ["star_globe"]
	while music.piece == "":
		_play(STEP)
	assert_array(music.layers()).is_equal(HomeMix.layers(["star_globe"], [], 0.0))

func test_the_first_morning_has_two_bars_before_the_groove_and_only_once() -> void:
	music.is_first_morning = true
	var asked := _play(300.0)
	assert_array(asked.map(func(it: Array) -> String: return it[0])).is_equal(["morning", "home", "", "home"])
	assert_float(asked[1][1] - asked[0][1]).is_equal_approx(HomeMusic.TWO_BARS, 2.0 * STEP)

func test_everything_found_comes_in_as_the_groove_comes_round_and_goes_with_the_visit() -> void:
	music.returned = Treasures.ids(Treasures.ITEM)
	_play(10.0)
	music.is_everything_home = true
	_play(STEP)
	assert_array(music.layers()).is_equal(HomeMix.layers(music.returned, [], 0.0))
	_play(HomeMusic.ROUND)
	assert_array(music.layers()).is_equal(HomeMix.layers(music.returned, [], 0.0, true))
