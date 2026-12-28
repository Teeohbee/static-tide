extends GdUnitTestSuite
# A fault in a played game shows up as a fail

func _game(about := {}) -> Dictionary:
	var game := {"skill": "average", "seed": 1, "wandered": 0.0, "stuck": "", "everything": true, "nights": 10.0, "seconds": 6000.0, "doing": {"sail": 6000.0},
		"night_lengths": [600.0, 600.0], "longest_empty": 5.0, "quiet_nights": 0.0, "notes": [{"what": "control", "at": 30.0, "night": 0.0},
		{"what": "landed", "at": 90.0, "night": 1.0, "fetched": 40.0, "treasure": ""}]}
	for night in 9:
		game.notes.append({"what": "bought", "at": 100.0, "night": night + 1.0})
	game.merge(about, true)
	return game

func _failed(game: Dictionary, errors := 0) -> Array:
	var findings := Findings.new()
	findings.judge_the_games([game], errors)
	return findings.rows.filter(func(row: Dictionary) -> bool: return row.verdict == Findings.FAIL).map(func(row: Dictionary) -> String: return row.measure)

func test_a_game_played_as_designed_passes() -> void:
	assert_array(_failed(_game())).is_empty()

@warning_ignore("unused_parameter")
func test_each_fault_fails_its_own_measure(fault: Dictionary, measure: String, test_parameters := [
	[{"stuck": "Home at 9 s, night 0"}, "Games that got stuck"],
	[{"nights": 20.0}, "Nights to find and buy everything"],
	[{"night_lengths": [200.0, 200.0]}, "Minutes from one casting off"],
	[{"longest_empty": 90.0}, "nothing in view"],
	[{"quiet_nights": 3.0}, "nothing new"],
]) -> void:
	assert_bool(_failed(_game(fault)).any(func(failed: String) -> bool: return failed.contains(measure))).is_true()

func test_a_script_error_fails() -> void:
	assert_array(_failed(_game(), 1)).contains(["Script errors"])

func test_a_game_that_stopped_early_doesnt_pass_for_a_whole_one() -> void:
	var findings := Findings.new()
	findings.judge_the_games([_game({"everything": false})], 0)
	var row: Dictionary = findings.rows.filter(func(it: Dictionary) -> bool: return it.measure == "Nights to find and buy everything")[0]
	assert_str(row.verdict).is_equal(Findings.NOT_MEASURED)
