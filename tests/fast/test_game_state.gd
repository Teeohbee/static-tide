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

func test_the_reel_upgrade_costs_credits_and_is_bought_once() -> void:
	GameState.credits = GameState.REEL_UPGRADE_COST - 1
	assert_bool(GameState.buy_reel_upgrade()).is_false()
	GameState.credits = GameState.REEL_UPGRADE_COST + 10
	assert_bool(GameState.buy_reel_upgrade()).is_true()
	assert_int(GameState.reel_tier).is_equal(2)
	assert_int(GameState.credits).is_equal(10)
	GameState.credits = 1000
	assert_bool(GameState.buy_reel_upgrade()).is_false()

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
