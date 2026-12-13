extends GameSuite
# Credits, the cooler, the shop, the clock and the save file.

func test_catches_go_in_the_log_and_the_cooler() -> void:
	assert_bool(GameState.record_catch("chrome_carp", 2.0)).is_true()
	assert_bool(GameState.record_catch("chrome_carp", 3.0)).is_false()
	assert_int(GameState.caught.chrome_carp.count).is_equal(2)
	assert_float(GameState.caught.chrome_carp.best).is_equal(3.0)
	assert_int(GameState.cooler.size()).is_equal(2)

func test_data_and_the_ghost_koi_are_not_for_sale() -> void:
	GameState.record_catch("shard_1", 0.3)
	GameState.record_catch("ghost_koi", 4.0)
	assert_int(GameState.cooler.size()).is_equal(0)
	assert_int(GameState.species_caught()).is_equal(1)

func test_selling_empties_the_cooler_into_credits() -> void:
	GameState.record_catch("chrome_carp", 1.5)
	GameState.record_catch("glowfin_minnow", 0.1)
	assert_int(GameState.sell_cooler()).is_equal(33)
	assert_int(GameState.credits).is_equal(33)
	assert_array(GameState.cooler).is_empty()

func test_the_reel_upgrade_costs_credits_and_stops_at_the_top_tier() -> void:
	var cost := Upgrades.cost(GameState.upgrades, "reel")
	GameState.credits = cost - 1
	assert_bool(GameState.buy_reel_upgrade()).is_false()
	GameState.credits = cost + 10
	assert_bool(GameState.buy_reel_upgrade()).is_true()
	assert_int(GameState.reel_tier).is_equal(2)
	assert_int(GameState.credits).is_equal(10)
	GameState.credits = 100000
	assert_bool(GameState.buy_reel_upgrade()).is_true()
	assert_int(GameState.reel_tier).is_equal(3)
	assert_bool(GameState.buy_reel_upgrade()).is_false()

func test_an_old_save_keeps_its_reel() -> void:
	var file := FileAccess.open(GameState.save_file_path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": 1, "credits": 5, "reel_tier": 2}))
	file.close()
	GameState.load_from_disk()
	assert_int(GameState.reel_tier).is_equal(2)
	assert_int(GameState.credits).is_equal(5)

func test_a_full_cooler_lets_the_catch_go() -> void:
	for i in GameState.cooler_slots():
		GameState.record_catch("glowfin_minnow", 0.2)
	assert_bool(GameState.cooler_full()).is_true()
	GameState.record_catch("chrome_carp", 2.0)
	assert_bool(GameState.released_last).is_true()
	assert_int(GameState.cooler.size()).is_equal(10)
	assert_bool(GameState.caught.has("chrome_carp")).is_true()  # Still goes in the fish log
	GameState.credits = 1000
	GameState.buy("cooler")
	assert_bool(GameState.cooler_full()).is_false()

func test_tank_fish_earn_tips_while_you_are_out() -> void:
	GameState.record_catch("static_eel", 2.2)
	assert_bool(GameState.stock_tank(0)).is_false()  # No tank yet
	GameState.credits = 300
	assert_bool(GameState.buy("tank")).is_true()
	assert_bool(GameState.stock_tank(0)).is_true()
	assert_array(GameState.cooler).is_empty()
	var tips := Upgrades.tank_tips(GameState.tank)
	assert_int(tips).is_equal(26)  # A top-weight eel sells for 104 with its three stars; a day in the tank earns a quarter
	GameState.hour = 21.0
	GameState.rest()  # Sleeping earns nothing, so resting over and over can't fill the jar
	assert_int(GameState.tips_waiting()).is_equal(0)
	GameState.advance_time(GameState.SECONDS_PER_HOUR * 12)
	assert_int(GameState.tips_waiting()).is_equal(tips / 2)
	GameState.advance_time(GameState.SECONDS_PER_HOUR * 12.01)
	assert_int(GameState.empty_tip_jar()).is_equal(tips)
	assert_int(GameState.credits).is_equal(tips)
	assert_int(GameState.tips_waiting()).is_equal(0)
	assert_bool(GameState.release_from_tank(0)).is_true()
	assert_array(GameState.tank).is_empty()

func test_the_clock_rolls_over_into_a_new_day() -> void:
	GameState.hour = 23.5
	GameState.advance_time(GameState.SECONDS_PER_HOUR)
	assert_int(GameState.day).is_equal(2)
	assert_float(GameState.hour).is_equal_approx(0.5, 0.001)

func test_resting_skips_to_morning_or_evening() -> void:
	GameState.hour = 21.0
	assert_str(GameState.rest()).is_equal("morning")
	assert_float(GameState.hour).is_equal(7.0)
	assert_int(GameState.day).is_equal(2)
	assert_str(GameState.rest()).is_equal("evening")
	assert_float(GameState.hour).is_equal(19.0)
	assert_int(GameState.day).is_equal(2)

func test_resting_at_the_start_of_a_new_game_reaches_the_morning() -> void:
	GameState.hour = 18.0
	assert_str(GameState.rest()).is_equal("morning")
	assert_float(GameState.hour).is_equal(7.0)
	assert_int(GameState.day).is_equal(2)
	GameState.hour = 3.0
	assert_str(GameState.rest()).is_equal("morning")
	assert_int(GameState.day).is_equal(2)

func test_a_save_comes_back_the_same() -> void:
	GameState.record_catch("static_eel", 1.2)
	GameState.record_catch("shard_1", 0.3)
	GameState.decode("shard_1")
	GameState.credits = 77
	GameState.reel_tier = 2
	GameState.credits = 1000
	GameState.buy("tank")
	GameState.buy("hammock")
	GameState.stock_tank(0)
	GameState.tip_jar = 12.5
	GameState.set_flag("koi_released")
	GameState.hour = 3.25
	GameState.save()
	var saved := GameState.to_dict()
	GameState.reset()
	GameState.load_from_disk()
	assert_dict(GameState.to_dict()).is_equal(saved)

func test_a_broken_save_starts_fresh() -> void:
	var file := FileAccess.open(GameState.save_file_path, FileAccess.WRITE)
	file.store_string("{not json")
	file.close()
	GameState.load_from_disk()
	assert_int(GameState.credits).is_equal(0)
	assert_dict(GameState.caught).is_empty()

# --- Story effects ---

func test_story_effects_meet_set_flags_and_decode() -> void:
	GameState.apply_story_effects([
		StoryEffect.meet("rui"),
		StoryEffect.set_flag("koi_released"),
		StoryEffect.decode("shard_1"),
	])
	assert_bool(GameState.talked_to.get("rui", false)).is_true()
	assert_bool(GameState.flag("koi_released")).is_true()
	assert_array(GameState.decoded).is_equal(["shard_1"])

func test_an_empty_list_of_story_effects_changes_nothing() -> void:
	GameState.apply_story_effects([])
	assert_dict(GameState.talked_to).is_empty()
	assert_dict(GameState.flags).is_empty()
	assert_array(GameState.decoded).is_empty()
