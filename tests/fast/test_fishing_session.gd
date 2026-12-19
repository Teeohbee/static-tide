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
	assert_int(session.state).is_equal(FishingSession.State.FLYING)
	var guard := 0
	while session.state in [FishingSession.State.FLYING, FishingSession.State.WAITING] and guard < 6000:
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
	assert_float(with_steer.y).is_less(without.y * 0.92)  # And far safer: see the uncountered run test

func test_heavy_fish_need_the_upgraded_reel() -> void:
	# A sensible player with a person's reactions (ReelPlayer); the frame-perfect one above lands more
	var heavy := FishDb.all().filter(func(fish: Dictionary) -> bool: return fish.get("heavy", false))
	var starter := 0.0
	for fish: Dictionary in heavy:
		starter += ReelPlayer.land_rate(fish, 1, ReelPlayer.Profile.SENSIBLE, 40).x
	assert_float(starter / heavy.size()).is_less_equal(0.25)
	assert_float(land_rate("rustback_catfish", 2)).is_greater_equal(0.8)
	assert_float(land_rate("cablejaw_pike", 2)).is_greater_equal(0.8)

# A fish without a fight block, waiting on the float
func _legacy_waiting() -> FishingSession:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var session := FishingSession.new(_without_fight("glowfin_minnow"), 1, rng)
	session.power = 0.5
	session.cast()
	session.update(FishingSession.MAX_FLIGHT_SECONDS + DT, false, false, 0.0, 0.0)
	assert_int(session.state).is_equal(FishingSession.State.WAITING)
	return session

func test_pressing_before_the_bite_pulls_in_empty() -> void:
	var session := _legacy_waiting()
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

# --- Personalities (FishDb.fight) ---

# The legacy reel, pinned: a fish without a fight block plays exactly as it did before personalities. These are
# [landed, frames, summed tension] over 20 seeded fights with a sensible player, recorded from the old rules.
const LEGACY_GOLDEN := {"chrome_carp_t1": [20, 10890, 5770.056], "chrome_carp_t2": [20, 7590, 3893.754],
	"glowfin_minnow_t1": [20, 8472, 4358.817], "glowfin_minnow_t2": [20, 6577, 3285.968],
	"rustback_catfish_t1": [0, 134826, 74342.03], "rustback_catfish_t2": [20, 10046, 5319.266],
	"static_eel_t1": [20, 11911, 6335.441], "static_eel_t2": [20, 7875, 4106.978]}

func _without_fight(id: String) -> Dictionary:
	var fish: Dictionary = FishDb.get_fish(id).duplicate(true)
	fish.erase("fight")
	return fish

func test_a_fish_without_a_fight_block_fights_as_it_always_did() -> void:
	for key: String in LEGACY_GOLDEN:
		var id: String = key.left(key.length() - 3)
		var tier := int(key.right(1))
		var fish := _without_fight(id)
		var landed := 0
		var frames := 0
		var tension_sum := 0.0
		for i in 20:
			var rng := RandomNumberGenerator.new()
			rng.seed = 900 + i
			var s := FishingSession.new(fish, tier, rng)
			s.power = 0.5
			s.cast()
			s.state = FishingSession.State.BITE
			s.update(DT, true, true, 0, 0)
			var reeling := true
			var guard := 0
			while not s.is_over() and guard < 60 * 120:
				if s.tension > 0.75:
					reeling = false
				elif s.tension < 0.35:
					reeling = true
				s.update(DT, false, false, 1.0 if reeling else 0.0, -float(s.fish_dir))
				tension_sum += s.tension
				guard += 1
			frames += guard
			if s.state == FishingSession.State.CAUGHT:
				landed += 1
		var golden: Array = LEGACY_GOLDEN[key]
		assert_int(landed).override_failure_message(key).is_equal(int(golden[0]))
		assert_int(frames).override_failure_message(key).is_equal(int(golden[1]))
		assert_float(snappedf(tension_sum, 0.001)).override_failure_message(key).is_equal_approx(float(golden[2]), 0.002)

func test_every_fish_has_a_valid_fight() -> void:
	for fish: Dictionary in FishDb.all():
		assert_array(FishDb.fight_errors(fish)).override_failure_message(fish.id).is_empty()
		assert_str(FishDb.fight(fish).get("pattern", "")).override_failure_message(fish.id).is_not_empty()

func test_a_broken_fight_block_is_caught() -> void:
	assert_array(FishDb.fight_errors({"id": "x", "fight": {"pattern": "wobbler"}})).is_not_empty()
	assert_array(FishDb.fight_errors({"id": "x", "fight": {"pattern": "calm", "run": [2.0, 1.0]}})).is_not_empty()

# A hooked fish with a personality, at rest
func _hooked(id: String, seed_value := 5, tier := 1) -> FishingSession:
	var session := make_session(id, tier, seed_value)
	session.power = 0.5
	session.cast()
	session.state = FishingSession.State.BITE
	session.update(DT, true, true, 0.0, 0.0)
	assert_bool(session.has_fight()).is_true()
	return session

func test_the_weight_is_rolled_at_the_hook() -> void:
	var session := _hooked("chrome_carp")
	var fish: Dictionary = session.fish
	assert_float(session.weight).is_between(float(fish.weight[0]), float(fish.weight[1]))

func test_a_bigger_fish_pulls_harder() -> void:
	var session := _hooked("chrome_carp")
	session.weight = session.fish.weight[0]
	var smallest := session.weight_pull()
	session.weight = session.fish.weight[1]
	var biggest := session.weight_pull()
	assert_float(smallest).is_equal_approx(1.0 - FishingSession.WEIGHT_PULL, 0.001)
	assert_float(biggest).is_equal_approx(1.0 + FishingSession.WEIGHT_PULL, 0.001)

func test_a_tell_comes_before_every_run_in_the_same_direction() -> void:
	var session := _hooked("chrome_carp")
	var runs := 0
	var was_telling := false
	var told_dir := 0
	for frame in 60 * 20:
		if session.is_over():
			break
		session.update(DT, false, false, 0.3, 0.0)
		if session.state_detail == "run" and was_telling:
			runs += 1
			assert_int(session.fish_dir).is_equal(told_dir)
		elif session.state_detail == "run":
			assert_bool(was_telling or runs > 0).override_failure_message("a run with no tell").is_true()
		if session.is_telling():
			assert_int(session.fish_dir).is_not_equal(0)
			told_dir = session.fish_dir
		was_telling = session.is_telling()
	assert_int(runs).is_greater(0)

# Steps a fish to the start of a run, then reels for a third of a second
func _tension_after_reeling_into_a_run(steer_against: bool) -> float:
	var session := _hooked("chrome_carp")
	session.tension = 0.2
	session._run()
	session.fish_dir = 1
	session._flip_at = -1.0
	var previous_tension := session.tension
	for frame in 20:
		session.update(DT, false, false, 1.0, -1.0 if steer_against else 0.0)
	return session.tension - previous_tension

func test_reeling_into_a_run_you_dont_steer_against_costs_far_more() -> void:
	var uncountered := _tension_after_reeling_into_a_run(false)
	var countered := _tension_after_reeling_into_a_run(true)
	assert_float(uncountered).is_greater(countered * 2.5)

func test_reeling_while_it_rests_tires_it_and_it_gets_its_breath_back() -> void:
	var session := _hooked("chrome_carp")
	session.stamina_left = 0.1
	session.state_detail = "rest"
	session._phase_left = 5.0
	for frame in 12:
		session.update(DT, false, false, 1.0, 0.0)
		session.tension = 0.2  # Keep the line safe; this is about stamina
	assert_bool(session.is_tired()).is_true()
	assert_int(session.fish_dir).is_equal(0)
	var distance := session.distance
	session.update(DT, false, false, 1.0, 0.0)
	assert_float(distance - session.distance).is_greater(session.reel_speed() * DT * 1.2)
	for frame in int(FishingSession.TIRED_SECONDS / DT) + 2:
		session.update(DT, false, false, 0.0, 0.0)
	assert_bool(session.is_tired()).is_false()
	assert_float(session.stamina_left).is_greater(0.0)

func test_a_jumper_takes_no_tension_in_the_air_and_jolts_the_line_landing() -> void:
	var session := _hooked("petal_ray")
	session.tension = 0.3
	session._run()
	session.fish_dir = 1
	session._jump_at = 0.0
	session._phase_left = 5.0
	session.update(DT, false, false, 0.0, 0.0)
	assert_bool(session.is_jumping()).is_true()
	var in_the_air := session.tension
	session.update(DT, false, false, 1.0, 0.0)
	assert_float(session.tension).is_equal_approx(in_the_air, 0.0001)
	for frame in int(FishingSession.JUMP_SECONDS / DT) + 2:
		session.update(DT, false, false, 0.0, 0.0)
	assert_bool(session.is_jumping()).is_false()
	assert_float(session.tension).is_greater(in_the_air + FishingSession.JUMP_LANDING - 0.7 * FishingSession.JUMP_SECONDS - 0.05)

func test_a_glitch_fish_flips_direction_mid_run() -> void:
	var session := _hooked("static_eel")
	session._run()
	session.fish_dir = 1
	session._flip_at = 0.1
	session._phase_left = 5.0
	for frame in 12:
		session.update(DT, false, false, 0.0, 0.0)
	assert_int(session.fish_dir).is_equal(-1)

func test_the_line_holds_a_moment_at_full_tension_before_it_parts() -> void:
	var session := _hooked("chrome_carp")
	session.tension = 0.99
	session._run()
	session.fish_dir = 1
	session._phase_left = 5.0
	session.update(DT, false, false, 1.0, 0.0)
	assert_int(session.state).is_equal(FishingSession.State.REELING)
	for frame in int(FishingSession.SNAP_GRACE / DT) + 2:
		session.update(DT, false, false, 1.0, 0.0)
	assert_str(session.lost_reason).is_equal("snapped")

func test_easy_reel_never_snaps() -> void:
	var session := _hooked("typhoon_snapper")
	session.easy = true
	for frame in 60 * 60:
		if session.is_over():
			break
		session.update(DT, false, false, 1.0, 0.0)
	assert_str(session.lost_reason).is_not_equal("snapped")
	assert_float(session.tension).is_less_equal(FishingSession.RED_LINE)

# --- The cast and the wait ---

# A cast at half power, just let go
func _cast(id: String, seed_value := 4) -> FishingSession:
	var session := make_session(id, 1, seed_value)
	session.update(0.4, true, true, 0.0, 0.0)
	session.update(DT, false, false, 0.0, 0.0)
	return session

func test_the_float_flies_before_it_lands_and_nothing_bites_in_the_air() -> void:
	var session := _cast("chrome_carp")
	assert_int(session.state).is_equal(FishingSession.State.FLYING)
	assert_float(session.flight_seconds).is_between(FishingSession.MIN_FLIGHT_SECONDS, FishingSession.MAX_FLIGHT_SECONDS)
	session.wait_left = 0.0
	session.update(DT, false, false, 0.0, 0.0)
	assert_int(session.state).is_equal(FishingSession.State.FLYING)
	session.update(session.flight_seconds, false, false, 0.0, 0.0)
	assert_int(session.state).is_equal(FishingSession.State.WAITING)
	assert_array(session.events).contains(["landed"])

func test_a_longer_cast_flies_longer() -> void:
	assert_float(FishingSession.flight_seconds_for(20.0)).is_greater(FishingSession.flight_seconds_for(10.0))

# Waits out a cast without touching it, counting the nibbles before the bite
func _nibbles_before_the_bite(id: String, seed_value: int) -> int:
	var session := _cast(id, seed_value)
	var nibbles := 0
	var guard := 0
	while session.state != FishingSession.State.BITE and guard < 60 * 30:
		session.update(DT, false, false, 0.0, 0.0)
		if "nibble" in session.events:
			nibbles += 1
		guard += 1
	assert_int(session.state).is_equal(FishingSession.State.BITE)
	return nibbles

func test_each_kind_nibbles_its_own_number_of_times_before_the_bite() -> void:
	for id: String in ["smog_perch", "glowfin_minnow", "chrome_carp"]:
		var span: Array = FishDb.fight(FishDb.get_fish(id)).nibbles
		for seed_value in 12:
			assert_int(_nibbles_before_the_bite(id, seed_value)).override_failure_message(id) \
				.is_between(int(span[0]), int(span[1]))
	assert_int(_nibbles_before_the_bite("smog_perch", 1)).is_equal(1)  # A sulker tries the bait once

func test_a_on_a_nibble_spooks_the_fish_without_pulling_the_line_in() -> void:
	var session := _cast("glowfin_minnow")
	var guard := 0
	while session.state_detail != "nibble" and guard < 60 * 30:
		session.update(DT, false, false, 0.0, 0.0)
		guard += 1
	assert_str(session.state_detail).is_equal("nibble")
	session.update(DT, true, true, 0.0, 0.0)
	assert_int(session.state).is_equal(FishingSession.State.WAITING)
	assert_array(session.events).contains(["spooked"])
	assert_str(session.lost_reason).is_not_equal("too_early")
	assert_float(session.wait_left).is_greater(FishingSession.SPOOK_PAUSE_SECONDS - DT)

func test_a_on_the_bite_hooks() -> void:
	var session := _cast("glowfin_minnow")
	session.update(FishingSession.MAX_FLIGHT_SECONDS, false, false, 0.0, 0.0)
	session.wait_left = 0.0
	session._nibbles.clear()
	session.update(DT, false, false, 0.0, 0.0)
	assert_int(session.state).is_equal(FishingSession.State.BITE)
	session.update(DT, true, true, 0.0, 0.0)
	assert_int(session.state).is_equal(FishingSession.State.REELING)

# --- The hook ---

# A cast waiting on its bite, the bite just begun
func _biting(id := "chrome_carp") -> FishingSession:
	var session := _cast(id)
	session.update(FishingSession.MAX_FLIGHT_SECONDS, false, false, 0.0, 0.0)
	session.wait_left = 0.0
	session._nibbles.clear()
	session.update(DT, false, false, 0.0, 0.0)
	assert_int(session.state).is_equal(FishingSession.State.BITE)
	return session

func test_hooking_says_how_quick_it_was() -> void:
	var session := _biting()
	var grades: Array = []
	session.hooked.connect(func(grade: String) -> void: grades.append(grade))
	session.update(DT, true, true, 0.0, 0.0)
	assert_array(grades).is_equal([FishingSession.HOOK_QUICK])
	assert_array(session.events).contains(["hooked"])

func test_a_quick_hook_starts_the_line_slack_and_a_late_one_doesnt() -> void:
	var quick := _biting()
	quick.update(DT, true, true, 0.0, 0.0)
	assert_float(quick.tension).is_equal(0.0)
	var late := _biting()
	late.update(late.bite_window * 0.6, false, false, 0.0, 0.0)
	var grades: Array = []
	late.hooked.connect(func(grade: String) -> void: grades.append(grade))
	late.update(DT, true, true, 0.0, 0.0)
	assert_array(grades).is_equal([FishingSession.HOOK_LATE])
	assert_float(late.tension).is_equal(0.15)

func test_a_jumper_announces_its_jump() -> void:
	var session := _hooked("petal_ray")
	var jumped := false
	for frame in 60 * 60:
		session.update(DT, false, false, 0.0, 0.0)
		if "jump" in session.events:
			jumped = true
			assert_str(session.state_detail).is_equal("jump")
			break
		if session.is_over():
			break
	assert_bool(jumped).is_true()

func test_each_run_announces_itself_as_it_starts() -> void:
	var session := _hooked("chrome_carp")
	session.state_detail = "tell"
	session._phase_left = 0.0
	session.update(DT, false, false, 0.0, 0.0)
	assert_str(session.state_detail).is_equal("run")
	assert_array(session.events).contains(["run"])
