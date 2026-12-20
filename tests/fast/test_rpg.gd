extends GameSuite
# Bait, quality and records, the reel, rod and cooler perks, and friendship.

func test_bait_is_bought_switched_and_used_up() -> void:
	GameState.credits = 100
	assert_bool(GameState.buy_bait("shrimp")).is_true()
	assert_int(GameState.credits).is_equal(85)
	assert_int(GameState.bait.shrimp).is_equal(10)
	assert_array(GameState.owned_baits()).is_equal(["worm", "shrimp"])
	assert_str(GameState.cycle_bait(1)).is_equal("shrimp")
	for i in 9:
		GameState.use_bait()
	assert_str(GameState.current_bait).is_equal("shrimp")
	GameState.use_bait()
	assert_str(GameState.current_bait).is_equal("worm")
	assert_bool(GameState.has_bait("shrimp")).is_false()

func test_worms_and_lures_never_run_out_and_a_lure_is_bought_once() -> void:
	GameState.credits = 500
	assert_bool(GameState.buy_bait("worm")).is_false()
	assert_bool(GameState.buy_bait("spark")).is_true()
	assert_bool(GameState.buy_bait("spark")).is_false()
	GameState.current_bait = "spark"
	for i in 20:
		GameState.use_bait()
	assert_str(GameState.current_bait).is_equal("spark")

func test_landing_a_catch_gives_records_and_stars() -> void:
	var first := GameState.land_catch("chrome_carp", 2.0)
	assert_bool(first.is_new).is_true()
	assert_bool(first.record).is_false()
	var bigger := GameState.land_catch("chrome_carp", 4.5)
	assert_bool(bigger.record).is_true()
	assert_int(bigger.stars).is_equal(3)
	var smaller := GameState.land_catch("chrome_carp", 1.6)
	assert_bool(smaller.record).is_false()

# The old rank perks are upgrades now (plan Q6): the rod gives the longer hook window, the reel a calmer line, and
# a colder cooler keeps the catch fresh so Rui pays more

func test_a_better_reel_calms_the_line() -> void:
	assert_float(Upgrades.tension_scale({})).is_equal(1.0)
	assert_float(Upgrades.tension_scale({"reel": 1})).is_less(1.0)
	assert_float(Upgrades.tension_scale({"reel": 2})).is_less(Upgrades.tension_scale({"reel": 1}))

func test_a_colder_cooler_makes_rui_pay_more() -> void:
	GameState.record_catch("chrome_carp", 1.5)
	var previous_value := GameState.cooler_value()
	GameState.upgrades["cooler"] = 1
	var chest := GameState.cooler_value()
	assert_int(chest).is_greater(previous_value)
	GameState.upgrades["cooler"] = 2
	assert_int(GameState.cooler_value()).is_greater(chest)

func test_a_better_rod_gives_longer_to_hook() -> void:
	assert_float(Upgrades.bite_window({"rod": 1})).is_greater(Upgrades.bite_window({}))

func test_a_calmer_line_lands_a_tough_fish_with_less_tension() -> void:
	var fish := FishDb.get_fish("thunder_gar")
	var peak := []
	for scale: float in [1.0, Upgrades.tension_scale({"reel": 2})]:
		var rng := RandomNumberGenerator.new()
		rng.seed = 11
		var s := FishingSession.new(fish, 1, rng)
		s.tension_scale = scale
		s.power = 0.5
		s.cast()
		s.state = FishingSession.State.BITE
		s.update(1.0 / 60.0, true, true, 0, 0)
		for i in 30:
			s.update(1.0 / 60.0, false, false, 1.0, 0)
		peak.append(s.tension)
	assert_float(peak[1]).is_less(peak[0])

func test_lantern_night_pays_more() -> void:
	GameState.record_catch("chrome_carp", 1.5)
	var usual := GameState.cooler_value()
	GameState.day = 7
	assert_int(GameState.cooler_value()).is_greater(usual)

func test_one_gift_a_day_and_loved_gifts_count_most() -> void:
	GameState.record_catch("chrome_carp", 1.5)
	GameState.record_catch("glowfin_minnow", 0.2)
	var result := GameState.give_gift("rui", 0)
	assert_str(result.taste).is_equal("love")
	assert_int(GameState.friendship.rui).is_equal(Locals.LOVE)
	assert_int(GameState.cooler.size()).is_equal(1)
	assert_dict(GameState.give_gift("rui", 0)).is_empty()
	GameState.day += 1
	assert_str(GameState.give_gift("rui", 0).taste).is_equal("neutral")
	assert_int(GameState.friendship.rui).is_equal(Locals.LOVE + Locals.NEUTRAL)

func test_hearts_hand_over_their_rewards_once() -> void:
	var rewards := GameState.add_friendship("hex", 200)
	assert_int(GameState.hearts("hex")).is_equal(2)
	assert_int(rewards.size()).is_equal(1)
	assert_bool(GameState.has_bait("spark")).is_true()
	assert_array(GameState.add_friendship("hex", 10)).is_empty()
	GameState.add_friendship("hex", 10000)
	assert_int(GameState.hearts("hex")).is_equal(Locals.MAX_HEARTS)
	assert_int(GameState.credits).is_equal(300)

func test_a_friend_of_rui_gets_the_family_price() -> void:
	var full := GameState.bait_price("shrimp")
	GameState.add_friendship("rui", 100)
	assert_int(GameState.bait_price("shrimp")).is_less(full)

func test_the_new_systems_survive_a_save() -> void:
	GameState.credits = 200
	GameState.buy_bait("roe")
	GameState.current_bait = "roe"
	GameState.add_friendship("rui", 150)
	GameState.gifted_day["rui"] = 1
	GameState.day = 4
	GameState.save()
	var saved := GameState.to_dict()
	GameState.reset()
	GameState.load_from_disk()
	assert_dict(GameState.to_dict()).is_equal(saved)
	assert_str(GameState.current_bait).is_equal("roe")
