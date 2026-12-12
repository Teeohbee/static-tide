extends GameSuite
# Bait, quality and records, angler rank, friendship and Rui's orders.

func test_bait_is_bought_switched_and_used_up() -> void:
	GameState.credits = 100
	assert_bool(GameState.buy_bait("shrimp")).is_true()
	assert_int(GameState.credits).is_equal(70)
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

func test_landing_a_catch_gives_xp_records_and_stars() -> void:
	var first := GameState.land_catch("chrome_carp", 2.0)
	assert_bool(first.is_new).is_true()
	assert_bool(first.record).is_false()
	assert_int(first.xp).is_greater(20)
	var bigger := GameState.land_catch("chrome_carp", 4.5)
	assert_bool(bigger.record).is_true()
	assert_int(bigger.stars).is_equal(3)
	var smaller := GameState.land_catch("chrome_carp", 1.6)
	assert_bool(smaller.record).is_false()
	assert_int(GameState.xp).is_equal(first.xp + bigger.xp + smaller.xp)

func test_ranks_climb_with_xp_and_bring_perks() -> void:
	assert_str(Angler.rank_name(0)).is_equal("Deckhand")
	assert_float(Angler.bite_window(0)).is_equal(FishingSession.BITE_WINDOW)
	assert_float(Angler.bite_window(60)).is_greater(FishingSession.BITE_WINDOW)
	assert_float(Angler.tension_scale(160)).is_less(1.0)
	GameState.record_catch("chrome_carp", 1.5)
	var before := GameState.cooler_value()
	GameState.xp = 320
	assert_int(GameState.cooler_value()).is_greater(before)
	var gained := false
	GameState.xp = 55
	gained = GameState.land_catch("static_eel", 1.0).rank_up
	assert_bool(gained).is_true()

func test_a_ranked_angler_lands_a_tough_fish_with_less_tension() -> void:
	var fish := FishDb.get_fish("thunder_gar")
	var peak := []
	for scale in [1.0, Angler.tension_scale(900)]:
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

func test_orders_go_up_get_filled_and_lapse() -> void:
	GameState.day = 2
	assert_bool(GameState.refresh_order()).is_true()
	var order := GameState.order.duplicate()
	assert_bool(GameState.refresh_order()).is_false()
	assert_dict(GameState.order).is_equal(order)
	assert_bool(GameState.can_fill_order()).is_false()
	var fish := FishDb.get_fish(order.fish)
	GameState.record_catch(order.fish, fish.weight[1])
	assert_bool(GameState.can_fill_order()).is_true()
	var result := GameState.fill_order()
	assert_int(result.reward).is_equal(int(order.reward))
	assert_int(GameState.credits).is_equal(int(order.reward))
	assert_int(GameState.friendship.rui).is_equal(Orders.FRIENDSHIP)
	assert_dict(GameState.order).is_empty()
	# Nothing new until tomorrow, then a new order; an unfilled one lapses after its due day
	assert_bool(GameState.refresh_order()).is_false()
	GameState.day = 3
	assert_bool(GameState.refresh_order()).is_true()
	GameState.day = int(GameState.order.due) + 1
	GameState.refresh_order()
	assert_int(int(GameState.order.due)).is_equal(GameState.day + Orders.DAYS_TO_FILL)

func test_orders_only_ask_for_fish_you_can_catch() -> void:
	for day in range(1, 60):
		var order := Orders.make(day, 1)
		var fish := FishDb.get_fish(order.fish)
		assert_bool(fish.get("heavy", false)).is_false()
		assert_int(int(fish.value)).is_greater(0)
		if fish.has("seasons"):
			assert_array(fish.seasons).contains([Calendar.season(day)])

func test_an_order_wanting_quality_turns_down_a_small_one() -> void:
	var order := {"fish": "chrome_carp", "min_stars": 1, "due": 5, "reward": 80}
	assert_int(Orders.match_in([{"id": "chrome_carp", "weight": 1.6}], order)).is_equal(-1)
	assert_int(Orders.match_in([{"id": "chrome_carp", "weight": 1.6}, {"id": "chrome_carp", "weight": 3.5}], order)).is_equal(1)

func test_the_new_systems_survive_a_save() -> void:
	GameState.credits = 200
	GameState.buy_bait("roe")
	GameState.current_bait = "roe"
	GameState.xp = 123
	GameState.add_friendship("rui", 150)
	GameState.gifted_day["rui"] = 1
	GameState.day = 4
	GameState.refresh_order()
	GameState.save()
	var saved := GameState.to_dict()
	GameState.reset()
	GameState.load_from_disk()
	assert_dict(GameState.to_dict()).is_equal(saved)
	assert_str(GameState.current_bait).is_equal("roe")
