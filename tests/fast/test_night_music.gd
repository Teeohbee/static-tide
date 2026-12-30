extends GdUnitTestSuite
# Which music a night asks for, played as rules alone

const STEP := 0.1

var places := HaulPlaces.new(NightMap.new())
var night: HaulNight
var music: NightMusic

func before_test() -> void:
	night = _a_night()
	music = NightMusic.new(1)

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

func _bring_up() -> void:
	_haul()
	night.land()
	_play(2.0)
	night.stow(Vector2(200, 0))

func test_heading_out_plays_once_a_night_and_isnt_picked_up_after_a_haul() -> void:
	assert_str(music.piece).is_equal("heading_out")
	assert_array(_play(65.0)).is_empty()
	assert_array(_play(5.0).map(func(it: Array) -> String: return it[0])).is_equal([""])
	music = NightMusic.new(1)
	_play(5.0)
	_haul()
	night.leave()
	_play(10.0)
	assert_str(music.piece).is_empty()

func test_no_fragments_until_its_dark() -> void:
	night.sail_to(Vector2(HaulNight.DARK_BY * (NightMusic.DARK - 0.05), 0))
	_play(70.0)
	assert_array(_play(300.0)).is_empty()
	night.sail_to(Vector2(HaulNight.DARK_BY * (NightMusic.DARK + 0.05), 0))
	assert_array(_play(300.0)).is_not_empty()

func test_fragments_come_20_to_60_seconds_apart_never_the_same_twice_running_and_all_of_them_in_time() -> void:
	night.sail_to(Vector2(HaulNight.DARK_BY, 0))
	_play(70.0)
	var asked := _play(7200.0)
	var heard := {}
	for i in range(0, asked.size() - 2, 2):
		assert_str(asked[i + 1][0]).is_empty()
		assert_float(asked[i + 1][1] - asked[i][1]).is_equal_approx(NightMusic.FRAGMENT_LASTS, 2.0 * STEP)
		assert_float(asked[i + 2][1] - asked[i + 1][1]).is_between(NightMusic.APART.x - 2.0 * STEP, NightMusic.APART.y + 2.0 * STEP)
		assert_str(asked[i + 2][0]).is_not_equal(asked[i][0])
		heard[asked[i][0]] = true
	assert_int(heard.size()).is_equal(NightMusic.FRAGMENTS)

func test_a_seed_gives_the_same_music_every_time_and_another_seed_other_music() -> void:
	var asked := []
	for its_seed: int in [3, 3, 4]:
		night = _a_night()
		night.sail_to(Vector2(HaulNight.DARK_BY, 0))
		music = NightMusic.new(its_seed)
		asked.append(_play(600.0))
	assert_array(asked[1]).is_equal(asked[0])
	assert_array(asked[2]).is_not_equal(asked[0])

func test_a_haul_has_only_the_held_note_and_the_find_is_left_to_its_own_tune() -> void:
	night.sail_to(Vector2(HaulNight.DARK_BY, 0))
	_play(70.0)
	night.begin(night.lying[0].at)
	assert_str(music.step(night, STEP)).is_equal("held")
	assert_array(_play(300.0)).is_empty()
	night.land()
	assert_str(music.step(night, STEP)).is_empty()
	assert_array(_play(300.0)).is_empty()

func test_music_comes_back_3_seconds_after_stowing() -> void:
	night.sail_to(Vector2(HaulNight.DARK_BY, 0))
	_play(200.0)
	night.begin(night.lying[0].at)
	_play(100.0)
	night.land()
	_play(2.0)
	night.stow(Vector2(200, 0))
	var asked := _play(10.0)
	assert_str(asked[0][0]).starts_with("night_")
	assert_float(asked[0][1]).is_equal_approx(NightMusic.BACK_AFTER, 2.0 * STEP)

func test_homeward_begins_as_you_turn_back_and_comes_back_after_a_haul_on_the_way() -> void:
	night.sail_to(Vector2(200, 0))
	_play(5.0)
	night.sail_to(Vector2(90, 0))
	assert_str(music.step(night, STEP)).is_equal("homeward")
	assert_array(_play(300.0)).is_empty()
	_bring_up()
	assert_array(_play(5.0).map(func(it: Array) -> String: return it[0])).is_equal(["homeward"])

func test_homeward_begins_with_a_full_hold() -> void:
	night.hold = 1
	night.sail_to(Vector2(200, 0))
	_bring_up()
	assert_array(_play(5.0).map(func(it: Array) -> String: return it[0])).is_equal(["homeward"])

func test_tying_up_plays_homewards_last_bar() -> void:
	night.sail_to(Vector2(200, 0))
	night.sail_to(Vector2(10, 0))
	_play(5.0)
	night.tie_up()
	assert_str(music.step(night, STEP)).is_equal("homeward_end")
	assert_array(_play(60.0)).is_empty()

func test_a_night_that_never_turned_for_home_ends_in_quiet() -> void:
	night.sail_to(Vector2(60, 0))
	night.sail_to(Vector2(10, 0))
	_play(5.0)
	night.tie_up()
	assert_str(music.step(night, STEP)).is_empty()

func test_homewards_layers_come_in_a_third_of_the_way_apart_and_none_leaves() -> void:
	assert_array(NightMusic.homeward_layers(0.0)).is_equal([1.0, 0.0, 0.0])
	assert_array(NightMusic.homeward_layers(0.33)).is_equal([1.0, 0.0, 0.0])
	assert_array(NightMusic.homeward_layers(0.5)).is_equal([1.0, 1.0, 0.0])
	assert_array(NightMusic.homeward_layers(0.66)).is_equal([1.0, 1.0, 0.0])
	assert_array(NightMusic.homeward_layers(1.0)).is_equal([1.0, 1.0, 1.0])
	var was := NightMusic.homeward_layers(0.0)
	for percent in 101:
		var now := NightMusic.homeward_layers(percent / 100.0)
		for layer in 3:
			assert_float(now[layer]).is_greater_equal(was[layer])
		was = now

func test_homewards_layers_follow_the_way_home_and_not_the_clock() -> void:
	night.sail_to(Vector2(200, 0))
	night.sail_to(Vector2(90, 0))
	music.step(night, STEP)
	var at_the_turn := music.layers(night)
	_play(600.0)
	assert_array(music.layers(night)).is_equal(at_the_turn)
	night.sail_to(Vector2(50, 0))
	assert_array(music.layers(night)).is_equal([1.0, 1.0, 0.0])

func test_the_held_note_tightens_with_height_and_eases_if_it_sinks() -> void:
	_haul(0.2)
	var haul := night.current.haul
	assert_array(music.layers(night)).is_equal([0.5, 0.0, 0.5, 0.0, 0.0, 0.5, 0.0])
	haul.hooked = true
	var spread := []
	var bright := []
	for lift: float in [0.0, 20.0, 40.0, 20.0]:
		haul.lift = lift
		_play(1.0)
		var pitches := music.pitches(night)
		spread.append(1200.0 * log(pitches[2] / pitches[0]) / log(2.0))
		bright.append(music.layers(night)[1])
	assert_float(spread[0]).is_equal_approx(10.0, 0.01)
	assert_float(spread[1]).is_equal_approx(16.0, 0.01)
	assert_float(spread[2]).is_equal_approx(22.0, 0.01)
	assert_float(spread[3]).is_equal(spread[1])
	assert_float(bright[2]).is_greater(bright[1])
	assert_float(bright[1]).is_greater(bright[0])
	assert_float(bright[3]).is_equal(bright[1])

func test_music_drops_back_near_something_until_the_hold_is_full() -> void:
	var it := night.lying[0].at
	var far := it + Vector2(5000, 0)
	assert_float(music.hush_db(night, far)).is_equal(0.0)
	assert_float(music.hush_db(night, it)).is_equal(NightMusic.HUSHED_DB.heading_out)
	music.piece = "night_1"
	assert_float(music.hush_db(night, it)).is_equal(NightMusic.HUSHED_OTHERWISE_DB)
	night.hold = 0
	assert_float(music.hush_db(night, it)).is_equal(0.0)

func test_the_music_draws_nothing_from_the_nights_own_chances() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var state := rng.state
	music = NightMusic.new(rng.seed)
	_play(300.0)
	assert_int(rng.state).is_equal(state)

func test_heading_out_and_the_fragments_last_as_long_as_their_files() -> void:
	assert_float((Music._streams.heading_out[0] as AudioStream).get_length()).is_equal_approx(NightMusic.HEADING_OUT_LASTS, 0.01)
	for i in range(1, NightMusic.FRAGMENTS + 1):
		assert_float((Music._streams["night_%d" % i][0] as AudioStream).get_length()).is_equal_approx(NightMusic.FRAGMENT_LASTS, 0.01)

func test_homeward_goes_round_a_whole_number_of_its_beats() -> void:
	var guitar := (Music._streams.homeward[0] as AudioStreamSynchronized).get_sync_stream(0) as AudioStreamOggVorbis
	assert_float((guitar.get_length() - guitar.loop_offset) / NightMusic.BEAT).is_equal_approx(44.0, 0.001)
