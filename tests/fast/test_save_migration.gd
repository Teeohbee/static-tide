extends GameSuite
# Older saves are brought up to SAVE_VERSION one step at a time; one with no way up stays the old save it was.

func after_test() -> void:
	SaveMigration.steps = {}
	super()

func _add(field: String) -> Callable:
	return func(data: Dictionary) -> Dictionary:
		data[field] = true
		return data

func write_save(data: Dictionary) -> void:
	var file := FileAccess.open(GameState.save_file_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()

func test_each_step_runs_in_order_and_the_save_comes_out_at_the_new_version() -> void:
	var order: Array[int] = []
	var steps := {
		3: func(data: Dictionary) -> Dictionary: order.append(3); return data,
		4: func(data: Dictionary) -> Dictionary: order.append(4); return data,
	}
	var migrated := SaveMigration.migrate({"version": 3, "credits": 9}, 5, steps)
	assert_array(order).is_equal([3, 4])
	assert_int(int(migrated.version)).is_equal(5)
	assert_int(int(migrated.credits)).is_equal(9)

func test_a_missing_step_means_it_cannot_come_up() -> void:
	assert_dict(SaveMigration.migrate({"version": 3}, 5, {3: _add("a")})).is_empty()
	assert_dict(SaveMigration.migrate({"version": 2}, 3, {})).is_empty()

func test_the_save_read_from_disk_is_not_changed_in_place() -> void:
	var data := {"version": 3, "flags": {}}
	SaveMigration.migrate(data, 4, {3: func(d: Dictionary) -> Dictionary: d.flags["new"] = true; return d})
	assert_dict(data).is_equal({"version": 3, "flags": {}})

func test_the_game_loads_an_older_save_through_its_steps() -> void:
	SaveMigration.steps = {GameState.SAVE_VERSION - 1: func(data: Dictionary) -> Dictionary:
		data.credits = int(data.credits) * 2
		return data}
	write_save({"version": GameState.SAVE_VERSION - 1, "credits": 21})
	GameState.load_from_disk()
	assert_bool(GameState.old_save_found).is_false()
	assert_bool(GameState.can_continue()).is_true()
	assert_int(GameState.credits).is_equal(42)

func _fixture(file: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/" + file))

func test_a_save_from_the_fishing_game_starts_fresh_and_is_kept() -> void:
	var fixture := _fixture("save_v3.json")
	write_save(fixture)
	GameState.load_from_disk()
	assert_bool(GameState.can_continue()).is_false()
	assert_bool(GameState.old_save_found).is_true()
	assert_int(GameState.credits).is_equal(0)
	var kept := GameState.keep_old_save()
	assert_dict(JSON.parse_string(FileAccess.get_file_as_string(kept))).is_equal(fixture)
	DirAccess.remove_absolute(kept)

func test_a_save_from_v0_9_0_loads_with_everything_home_uses_intact() -> void:
	var fixture := _fixture("save_v0_9_0.json")
	write_save(fixture)
	GameState.load_from_disk()
	assert_bool(GameState.can_continue()).is_true()
	assert_int(GameState.credits).is_equal(412)
	assert_int(GameState.haul_value()).is_equal(17)
	var loaded: Dictionary = JSON.parse_string(JSON.stringify(GameState.to_dict()))
	for field: String in loaded:
		assert_that(loaded[field]).override_failure_message("%s: %s" % [field, loaded[field]]).is_equal(fixture[field])
