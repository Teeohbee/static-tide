extends GdUnitTestSuite
# The reel plays the same for everyone: these tests play casts with simple players and check the feel holds.

const DT := 1.0 / 60.0

func make_session(id: String, tier: int, seed_value: int) -> FishingSession:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return FishingSession.new(FishDb.get_fish(id), tier, rng)

# Cast at half power, hook as soon as it bites
func cast_and_hook(session: FishingSession) -> void:
	for i in 24:
		session.update(DT, true, i == 0, 0.0, 0.0)
	session.update(DT, false, false, 0.0, 0.0)
	assert_int(session.state).is_equal(FishingSession.State.WAITING)
	var guard := 0
	while session.state == FishingSession.State.WAITING and guard < 6000:
		session.update(DT, false, false, 0.0, 0.0)
		guard += 1
	assert_int(session.state).is_equal(FishingSession.State.BITE)
	session.update(DT, true, true, 0.0, 0.0)
	assert_int(session.state).is_equal(FishingSession.State.REELING)

# A sensible player: reels while the tension is low, lets go when it climbs, and steers against each run
func play_sensibly(session: FishingSession, steer_against := true) -> void:
	var reeling := true
	var guard := 0
	while not session.is_over() and guard < 60 * 120:
		if session.tension > 0.75:
			reeling = false
		elif session.tension < 0.35:
			reeling = true
		var steer := -float(session.fish_dir) if steer_against else 0.0
		session.update(DT, false, false, 1.0 if reeling else 0.0, steer)
		guard += 1

func land_rate(id: String, tier: int, steer_against := true, tries := 40) -> float:
	return play_many(id, tier, steer_against, tries).x

# x: share landed, y: mean seconds of reeling for those landed
func play_many(id: String, tier: int, steer_against: bool, tries := 40) -> Vector2:
	var landed := 0
	var time := 0.0
	for i in tries:
		var session := make_session(id, tier, 1000 + i)
		cast_and_hook(session)
		play_sensibly(session, steer_against)
		if session.state == FishingSession.State.CAUGHT:
			landed += 1
			time += session.time_reeling
	return Vector2(float(landed) / tries, time / maxi(landed, 1))

func test_holding_reel_flat_out_snaps_the_line() -> void:
	var session := make_session("chrome_carp", 1, 7)
	cast_and_hook(session)
	while not session.is_over():
		session.update(DT, false, false, 1.0, 0.0)
	assert_str(session.lost_reason).is_equal("snapped")

func test_a_sensible_player_lands_the_small_fish() -> void:
	assert_float(land_rate("glowfin_minnow", 1)).is_greater_equal(0.95)
	assert_float(land_rate("chrome_carp", 1)).is_greater_equal(0.9)
	assert_float(land_rate("static_eel", 1)).is_greater_equal(0.85)

func test_steering_against_the_run_helps() -> void:
	var with_steer := play_many("static_eel", 1, true)
	var without := play_many("static_eel", 1, false)
	assert_float(with_steer.y).is_less(without.y * 0.8)

func test_heavy_fish_need_the_upgraded_reel() -> void:
	assert_float(land_rate("rustback_catfish", 1)).is_less_equal(0.1)
	assert_float(land_rate("cablejaw_pike", 1)).is_less_equal(0.1)
	assert_float(land_rate("rustback_catfish", 2)).is_greater_equal(0.8)
	assert_float(land_rate("cablejaw_pike", 2)).is_greater_equal(0.8)

func test_pressing_before_the_bite_pulls_in_empty() -> void:
	var session := make_session("glowfin_minnow", 1, 3)
	session.update(DT, true, true, 0.0, 0.0)
	session.update(DT, false, false, 0.0, 0.0)
	session.update(DT, true, true, 0.0, 0.0)
	assert_str(session.lost_reason).is_equal("too_early")

func test_missing_the_bite_loses_the_fish() -> void:
	var session := make_session("glowfin_minnow", 1, 3)
	session.update(DT, true, true, 0.0, 0.0)
	session.update(DT, false, false, 0.0, 0.0)
	var guard := 0
	while not session.is_over() and guard < 6000:
		session.update(DT, false, false, 0.0, 0.0)
		guard += 1
	assert_str(session.lost_reason).is_equal("missed")

func test_doing_nothing_while_hooked_lets_it_slip() -> void:
	var session := make_session("smog_perch", 1, 11)
	cast_and_hook(session)
	var guard := 0
	while not session.is_over() and guard < 60 * 300:
		session.update(DT, false, false, 0.0, 0.0)
		guard += 1
	assert_str(session.lost_reason).is_equal("slipped")
