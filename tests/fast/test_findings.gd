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

func _screen(about := {}) -> Dictionary:
	var screen := {"finds_faults": true, "lines": [{"screen": "title", "at": [1, 1, 50, 14], "letters": 14.0, "contrast": 9.0, "needs": 4.5}],
		"glints": [{"eyes": "grey", "away": 55.0, "plain": 4, "special": 14, "contrast": 3.4, "is_told": true}], "overflow": [], "toasts": [],
		"offered": {"pause-0": ["settings"], "sea-pause": ["settings"], "settings-home-controls": ["winch_toggle"], "settings-sea-controls": ["winch_toggle"]},
		"explained": ["A lower cap. Hold it up."], "buttons": {"A": true}}
	screen.merge(about, true)
	return screen

func _failed_on_screen(screen: Dictionary) -> Array:
	var findings := Findings.new()
	findings.judge_the_screen(screen)
	return findings.rows.filter(func(row: Dictionary) -> bool: return row.verdict == Findings.FAIL and row.kind == "firm").map(func(row: Dictionary) -> String: return row.measure)

func test_a_screen_with_nothing_wrong_passes() -> void:
	assert_array(_failed_on_screen(_screen())).is_empty()

@warning_ignore("unused_parameter")
func test_each_fault_on_screen_fails_its_own_measure(fault: Dictionary, measure: String, test_parameters := [
	[{"finds_faults": false}, "planted"],
	[{"lines": [{"screen": "title", "at": [1, 1, 50, 14], "letters": 14.0, "contrast": 2.0, "needs": 4.5}]}, "faint"],
	[{"lines": [{"screen": "title", "at": [1, 1, 50, 6], "letters": 6.0, "contrast": 9.0, "needs": 4.5}]}, "Smallest"],
	[{"overflow": ["tug: too long"]}, "fit"],
	[{"offered": {"pause-0": ["settings"], "sea-pause": []}}, "Settings"],
	[{"buttons": {"PADDLE": true}}, "picture"],
	[{"explained": ["Toggle: A starts the winch."]}, "letter"],
]) -> void:
	var failed := _failed_on_screen(_screen(fault))
	assert_int(failed.size()).is_equal(1)
	assert_str(failed[0]).contains(measure)

func test_no_pictures_is_not_measured_rather_than_passed() -> void:
	var findings := Findings.new()
	var screen := _screen()
	for told: String in ["finds_faults", "lines", "glints"]:
		screen.erase(told)
	findings.judge_the_screen(screen)
	for measure: String in ["Smallest", "faint", "glint"]:
		var row: Dictionary = findings.rows.filter(func(it: Dictionary) -> bool: return it.measure.contains(measure))[0]
		assert_str(row.verdict).is_equal(Findings.NOT_MEASURED)

func _newcomers(how_many: int, about := {}) -> Array:
	var runs := []
	for i in how_many:
		var run := {"hidden": false, "cut_short": "", "had_lost": true, "judged": {"about": true, "next": true},
			"reached": {"out": 9.0, "lifted": 20.0, "home": 40.0, "returned": 44.0, "sold": 48.0, "out_again": 52.0}}
		run.merge(about if i < 2 else {}, true)
		runs.append(run)
	return runs

func _verdicts(runs: Array) -> Dictionary:
	var findings := Findings.new()
	findings.judge_the_newcomers(runs)
	var verdicts := {}
	for row in findings.rows:
		verdicts[row.measure.get_slice(" ", 0)] = row.verdict
	return verdicts

func test_newcomers_who_all_find_their_way_pass() -> void:
	var verdicts := _verdicts(_newcomers(5))
	for measure: String in ["Went", "Gave", "Could"]:
		assert_str(verdicts[measure]).is_equal(Findings.PASS)

@warning_ignore("unused_parameter")
func test_two_of_five_going_wrong_fails(fault: Dictionary, measure: String, test_parameters := [
	[{"reached": {"out": 9.0, "returned": 9.0}}, "Went"],
	[{"reached": {"out_again": 52.0}}, "Gave"],
	[{"judged": {"about": true, "next": false}}, "Could"],
	[{"judged": {}}, "Could"],
]) -> void:
	assert_str(_verdicts(_newcomers(5, fault))[measure]).is_equal(Findings.FAIL)

func test_a_newcomer_cut_short_counts_for_nothing() -> void:
	assert_str(_verdicts(_newcomers(6, {"cut_short": "usage limit"}))["Went"]).is_equal(Findings.RECORDED)
	assert_str(_verdicts(_newcomers(2, {"cut_short": "usage limit"}))["Whether"]).is_equal(Findings.NOT_MEASURED)

@warning_ignore("unused_parameter")
func test_a_winch_is_worth_it_if_its_quicker_or_kinder(seconds: float, knocks: float, is_worth_it: bool, test_parameters := [
	[90.0, 1.0, true],
	[95.0, 0.75, true],
	[95.0, 0.8, false],
	[100.0, 1.0, false],
]) -> void:
	assert_bool(Findings.is_a_better_winch(100.0, seconds, 1.0, knocks)).is_equal(is_worth_it)
