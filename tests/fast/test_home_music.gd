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
