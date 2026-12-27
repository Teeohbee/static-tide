extends GameSuite
# Credits, the cooler, the shop, the clock and the save file.

func test_catches_go_in_the_log_and_the_cooler() -> void:
	assert_bool(GameState.record_catch("chrome_carp", 2.0)).is_true()
	assert_bool(GameState.record_catch("chrome_carp", 3.0)).is_false()
	assert_int(GameState.caught.chrome_carp.count).is_equal(2)
	assert_float(GameState.caught.chrome_carp.best).is_equal(3.0)
	assert_int(GameState.cooler.size()).is_equal(2)

func test_the_ghost_koi_is_not_for_sale() -> void:
	GameState.record_catch("ghost_koi", 4.0)
	assert_int(GameState.cooler.size()).is_equal(0)
	assert_int(GameState.species_caught()).is_equal(1)

func test_selling_empties_the_cooler_into_credits() -> void:
	GameState.record_catch("chrome_carp", 1.5)
	GameState.record_catch("glowfin_minnow", 0.1)
	assert_int(GameState.sell_cooler()).is_equal(17)
	assert_int(GameState.credits).is_equal(17)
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

func write_save(data: Dictionary) -> void:
	var file := FileAccess.open(GameState.save_file_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()

func test_an_older_save_isnt_loaded() -> void:
	for old_version: int in [1, 2, 3]:
		write_save({"version": old_version, "credits": 5, "day": 9})
		GameState.load_from_disk()
		assert_bool(GameState.old_save_found).is_true()
		assert_bool(GameState.can_continue()).is_false()
		assert_int(GameState.credits).is_equal(0)
		assert_int(GameState.day).is_equal(1)

func test_a_save_with_no_version_counts_as_old() -> void:
	write_save({"credits": 5})
	GameState.load_from_disk()
	assert_bool(GameState.old_save_found).is_true()

func test_a_landed_record_puts_its_words_in_the_bank() -> void:
	GameState.record_landing({"record_id": "drain_crew_chat", "kind": "lore", "outcome": HaulSim.MESSY,
		"words": ["NIGHT VALVE"], "redacted": ["OVERTIME"], "credits": 0, "lost": false})
	assert_array(GameState.word_bank).is_equal([{"word": "NIGHT VALVE", "kind": "thing", "source": "drain_crew_chat"}])

func test_a_save_keeps_the_night_jobs_and_words() -> void:
	GameState.credits = 70
	GameState.dive_found = {"drain": {"drain_crew_chat": ["OVERTIME"]}}
	GameState.dives_done = 2
	GameState.last_dive_snapped = true
	GameState.relay_played = ["harbour_hello"]
	GameState.word_bank = [{"word": "MIRA", "kind": "name", "source": "letter"}]
	GameState.jobs = {"job_1": {"state": "live"}}
	GameState.save()
	assert_int(int(JSON.parse_string(FileAccess.get_file_as_string(GameState.save_file_path)).version)).is_equal(GameState.SAVE_VERSION)
	GameState.reset()
	GameState.load_from_disk()
	assert_bool(GameState.old_save_found).is_false()
	assert_bool(GameState.can_continue()).is_true()
	assert_int(GameState.credits).is_equal(70)
	assert_dict(GameState.dive_found).is_equal({"drain": {"drain_crew_chat": ["OVERTIME"]}})
	assert_int(GameState.dives_done).is_equal(2)
	assert_bool(GameState.last_dive_snapped).is_true()
	assert_array(GameState.relay_played).is_equal(["harbour_hello"])
	assert_array(GameState.word_bank).is_equal([{"word": "MIRA", "kind": "name", "source": "letter"}])
	assert_dict(GameState.jobs).is_equal({"job_1": {"state": "live"}})

func test_starting_again_over_an_old_save_keeps_a_copy_of_it() -> void:
	write_save({"version": 2, "credits": 5})
	GameState.load_from_disk()
	var backup := GameState.keep_old_save()
	assert_str(backup).is_equal(GameState.old_save_path())
	assert_int(int(JSON.parse_string(FileAccess.get_file_as_string(backup)).credits)).is_equal(5)
	assert_bool(GameState.old_save_found).is_false()
	DirAccess.remove_absolute(backup)

func test_with_no_old_save_nothing_is_copied() -> void:
	GameState.save()
	GameState.load_from_disk()
	assert_str(GameState.keep_old_save()).is_empty()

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

func test_the_tank_holds_fish_from_the_cooler_and_lets_them_go() -> void:
	GameState.record_catch("static_eel", 2.2)
	assert_bool(GameState.stock_tank(0)).is_false()  # No tank yet
	GameState.credits = 300
	assert_bool(GameState.buy("tank")).is_true()
	assert_bool(GameState.stock_tank(0)).is_true()
	assert_array(GameState.cooler).is_empty()
	GameState.advance_time(GameState.SECONDS_PER_HOUR * 6)
	assert_int(GameState.credits).is_equal(300 - Upgrades.cost({}, "tank"))  # A tank earns nothing: income is fish and jobs
	assert_bool(GameState.release_from_tank(0)).is_true()
	assert_array(GameState.tank).is_empty()

func test_the_day_clock_runs_until_dusk_and_waits() -> void:
	GameState.hour = 17.0
	GameState.advance_time(GameState.SECONDS_PER_HOUR * 3)
	assert_float(GameState.hour).is_equal(Clock.DUSK_START)
	assert_int(GameState.phase()).is_equal(Clock.Phase.DUSK)

func test_starting_the_night_moors_at_the_site_and_sets_the_clock() -> void:
	GameState.hour = 18.0
	GameState.start_night("drain")
	assert_str(GameState.night_site).is_equal("drain")
	assert_int(GameState.phase()).is_equal(Clock.Phase.NIGHT)
	assert_float(GameState.hour).is_equal(Clock.NIGHT_START)

func test_the_night_runs_past_midnight_on_the_same_day() -> void:
	GameState.start_night("canal")
	GameState.hour = 23.5
	GameState.advance_time(GameState.SECONDS_PER_HOUR)
	assert_float(GameState.hour).is_equal_approx(0.5, 0.001)
	assert_int(GameState.day).is_equal(1)

func test_resting_by_day_reaches_dusk() -> void:
	GameState.hour = 12.0
	assert_str(GameState.rest()).is_equal("dusk")
	assert_float(GameState.hour).is_equal(18.0)
	assert_int(GameState.day).is_equal(1)

func test_resting_after_the_night_ends_it_and_reaches_the_next_morning() -> void:
	GameState.start_night("canal")
	GameState.hour = 2.0
	assert_str(GameState.rest()).is_equal("morning")
	assert_float(GameState.hour).is_equal(7.0)
	assert_int(GameState.day).is_equal(2)
	assert_str(GameState.night_site).is_empty()

func test_resting_at_dusk_skips_the_night() -> void:
	GameState.hour = 18.0  # The start of a new game
	assert_str(GameState.rest()).is_equal("morning")
	assert_float(GameState.hour).is_equal(7.0)
	assert_int(GameState.day).is_equal(2)

func _find(fetched: int) -> Dictionary:
	return {"name": "Trunk", "worth": 200, "fetched": fetched, "condition": 0.5}

func test_coming_home_from_hauling_keeps_the_finds_and_wakes_the_next_morning() -> void:
	GameState.credits = 30
	GameState.hour = Clock.DUSK_START
	assert_bool(GameState.come_home_with([_find(140)])).is_true()
	GameState.reset()
	GameState.load_from_disk()
	assert_int(GameState.credits).is_equal(30)
	assert_int(GameState.haul_value()).is_equal(140)
	assert_int(GameState.day).is_equal(2)
	assert_int(GameState.phase()).is_equal(Clock.Phase.DAY)

func test_a_night_out_hauling_counts_only_once() -> void:
	GameState.hour = Clock.DUSK_START
	GameState.come_home_with([_find(140)])
	assert_bool(GameState.come_home_with([_find(140)])).is_false()
	assert_int(GameState.haul_value()).is_equal(140)
	assert_int(GameState.day).is_equal(2)

func test_a_second_night_adds_to_what_is_unsold() -> void:
	for fetched: int in [140, 60]:
		GameState.hour = Clock.DUSK_START
		GameState.come_home_with([_find(fetched)])
	assert_int(GameState.haul.size()).is_equal(2)
	assert_int(GameState.haul_value()).is_equal(200)

func test_an_empty_hold_still_uses_up_the_night() -> void:
	GameState.hour = Clock.DUSK_START
	assert_bool(GameState.come_home_with([])).is_true()
	assert_array(GameState.haul).is_empty()
	assert_int(GameState.day).is_equal(2)

func test_unsold_finds_survive_a_save() -> void:
	GameState.haul = [{"name": "Trunk", "worth": 20, "fetched": 17, "condition": 0.85}]
	GameState.save()
	GameState.reset()
	assert_array(GameState.haul).is_empty()
	GameState.load_from_disk()
	assert_array(GameState.haul).is_equal([{"name": "Trunk", "worth": 20, "fetched": 17, "condition": 0.85}])

func test_a_save_from_before_finds_came_home_has_none() -> void:
	var older := GameState.to_dict()
	older.erase("haul")
	older.credits = 55
	FileAccess.open(GameState.save_file_path, FileAccess.WRITE).store_string(JSON.stringify(older))
	GameState.haul = [{"name": "Trunk", "worth": 20, "fetched": 17, "condition": 0.85}]
	GameState.load_from_disk()
	assert_int(GameState.credits).is_equal(55)
	assert_array(GameState.haul).is_empty()

func test_a_haul_is_paid_for_once() -> void:
	GameState.credits = 30
	GameState.haul = [{"name": "Trunk", "worth": 20, "fetched": 17, "condition": 0.85}, {"name": "Safe", "worth": 60, "fetched": 60, "condition": 1.0}]
	assert_int(GameState.sell_haul()).is_equal(77)
	assert_int(GameState.sell_haul()).is_equal(0)
	assert_int(GameState.credits).is_equal(107)

func test_a_save_from_the_night_wakes_at_dusk_to_choose_again() -> void:
	GameState.start_night("canal")
	GameState.hour = 1.5
	GameState.save()
	GameState.reset()
	GameState.load_from_disk()
	assert_float(GameState.hour).is_equal(Clock.DUSK_START)
	assert_int(GameState.phase()).is_equal(Clock.Phase.DUSK)

func test_a_save_comes_back_the_same() -> void:
	GameState.record_catch("static_eel", 1.2)
	GameState.apply_story_effects([StoryEffect.open_job("job_1")])
	GameState.credits = 77
	GameState.reel_tier = 2
	GameState.credits = 1000
	GameState.buy("tank")
	GameState.buy("hammock")
	GameState.stock_tank(0)
	GameState.set_flag("koi_released")
	GameState.hour = 13.25
	GameState.save()
	var saved := GameState.to_dict()
	GameState.reset()
	GameState.load_from_disk()
	assert_dict(GameState.to_dict()).is_equal(saved)

func test_a_broken_save_with_no_backup_starts_fresh() -> void:
	var file := FileAccess.open(GameState.save_file_path, FileAccess.WRITE)
	file.store_string("{not json")
	file.close()
	GameState.load_from_disk()
	assert_int(GameState.credits).is_equal(0)
	assert_dict(GameState.caught).is_empty()

# --- Saving safely: a power cut mid-write loses the last action, not the save ---

func test_a_save_leaves_no_half_written_file_behind() -> void:
	GameState.credits = 12
	GameState.save()
	assert_bool(FileAccess.file_exists(GameState.save_file_path + ".tmp")).is_false()
	assert_int(int(JSON.parse_string(FileAccess.get_file_as_string(GameState.save_file_path)).credits)).is_equal(12)

func test_saving_keeps_the_save_before_as_a_backup() -> void:
	GameState.credits = 5
	GameState.save()
	GameState.credits = 9
	GameState.save()
	var backup: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GameState.backup_path()))
	assert_int(int(backup.credits)).is_equal(5)

func test_a_broken_save_falls_back_to_the_backup() -> void:
	GameState.credits = 40
	GameState.save()
	GameState.save()  # The backup is now a good copy too
	var file := FileAccess.open(GameState.save_file_path, FileAccess.WRITE)
	file.store_string("{not js")  # Cut off mid-write
	file.close()
	GameState.load_from_disk()
	assert_int(GameState.credits).is_equal(40)

func test_starting_over_keeps_the_save_it_replaces() -> void:
	GameState.credits = 33
	GameState.save()
	var kept := GameState.keep_previous_save()
	assert_str(kept).is_equal(GameState.previous_save_path())
	assert_int(int(JSON.parse_string(FileAccess.get_file_as_string(kept)).credits)).is_equal(33)

func test_with_no_save_there_is_nothing_to_keep() -> void:
	assert_str(GameState.keep_previous_save()).is_empty()

# --- Story effects ---

func test_story_effects_meet_set_flags_and_open_jobs() -> void:
	GameState.apply_story_effects([
		StoryEffect.meet("rui"),
		StoryEffect.set_flag("koi_released"),
		StoryEffect.open_job("job_7"),
	])
	assert_bool(GameState.talked_to.get("rui", false)).is_true()
	assert_bool(GameState.flag("koi_released")).is_true()
	assert_str(JobBook.state(GameState.jobs, "job_7")).is_equal(JobBook.OPEN)

func test_an_empty_list_of_story_effects_changes_nothing() -> void:
	GameState.apply_story_effects([])
	assert_dict(GameState.talked_to).is_empty()
	assert_dict(GameState.flags).is_empty()
	assert_dict(GameState.jobs).is_empty()


func test_the_day_a_relay_call_was_heard_survives_a_save() -> void:
	GameState.day = 6
	GameState.mark_relay_played("marta_hello")
	GameState.save()
	GameState.load_from_disk()
	assert_int(GameState.relay_played_days.get("marta_hello", 0)).is_equal(6)

func test_a_save_on_a_clear_day_loads_into_the_same_clear_day() -> void:
	var day := 2
	while Calendar.weather(day) != "clear":
		day += 1
	GameState.day = day
	GameState.save()
	GameState.reset()
	GameState.load_from_disk()
	assert_int(GameState.day).is_equal(day)
	assert_str(GameState.weather()).is_equal("clear")

func test_kinds_brought_home_are_remembered_once_and_treasures_arent_kinds() -> void:
	for night in 2:
		GameState.hour = 21.0
		GameState.come_home_with([{"name": "Tin trunk", "treasure": "", "worth": 20, "fetched": 20, "condition": 1.0},
			{"name": "Star globe", "treasure": "star_globe", "worth": 0, "fetched": 0, "condition": 1.0}])
	GameState.load_from_disk()
	assert_array(GameState.kinds).is_equal(["Tin trunk"])
