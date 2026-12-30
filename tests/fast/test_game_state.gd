extends GameSuite
# Credits, the haul, the clock and the save file.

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

func test_resting_by_day_reaches_dusk() -> void:
	GameState.hour = 12.0
	assert_str(GameState.rest()).is_equal("dusk")
	assert_float(GameState.hour).is_equal(18.0)
	assert_int(GameState.day).is_equal(1)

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

func test_a_save_from_the_night_wakes_at_dusk() -> void:
	GameState.hour = 1.5
	GameState.save()
	GameState.reset()
	GameState.load_from_disk()
	assert_float(GameState.hour).is_equal(Clock.DUSK_START)
	assert_int(GameState.phase()).is_equal(Clock.Phase.DUSK)

func test_a_save_comes_back_the_same() -> void:
	GameState.credits = 1000
	GameState.buy("engine")
	GameState.buy("hammock")
	GameState.set_flag(GameState.HAS_HAULED)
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
	assert_array(GameState.haul).is_empty()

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
