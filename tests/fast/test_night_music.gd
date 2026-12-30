extends GdUnitTestSuite
# Which music a night asks for, played as rules alone

const STEP := 0.1

var places := HaulPlaces.new(NightMap.new())
var night: HaulNight
var music: NightMusic

func before_test() -> void:
	night = _a_night()
	music = NightMusic.new()

func _a_night() -> HaulNight:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	return HaulNight.new(rng, places.deal(rng, HaulNight.THINGS, false), NightDeal.deal(rng, HaulNight.THINGS, {}, false))

# What it asks for over some seconds: [piece, when it began]
func _play(seconds: float) -> Array:
	var asked := []
	var was := music.piece
	for i in roundi(seconds / STEP):
		var now := music.step(night, STEP)
		if now != was:
			asked.append([now, i * STEP])
		was = now
	return asked

func _haul(seconds := 10.0) -> void:
	night.begin(night.lying[0].at)
	_play(seconds)

func test_heading_out_plays_once_a_night_and_isnt_picked_up_after_a_haul() -> void:
	assert_str(music.piece).is_equal("heading_out")
	assert_array(_play(65.0)).is_empty()
	assert_array(_play(5.0).map(func(it: Array) -> String: return it[0])).is_equal([""])
	music = NightMusic.new()
	_play(5.0)
	_haul()
	night.leave()
	_play(10.0)
	assert_str(music.piece).is_empty()

func test_a_night_that_never_turned_for_home_ends_in_quiet() -> void:
	night.sail_to(Vector2(60, 0))
	night.sail_to(Vector2(10, 0))
	_play(5.0)
	night.tie_up()
	assert_str(music.step(night, STEP)).is_empty()

func test_heading_out_lasts_as_long_as_its_file() -> void:
	assert_float((Music._streams.heading_out[0] as AudioStream).get_length()).is_equal_approx(NightMusic.HEADING_OUT_LASTS, 0.01)
