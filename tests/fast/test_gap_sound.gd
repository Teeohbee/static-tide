extends HeardSuite
# Being told where the next gap is, by ear and on the sonar

const EVERY_CUE: Array[String] = ["gap_tick_left", "gap_tick_right", "gap_lined_up"]

var haul: SteerHaul

# On its way up under a floor, its top this far below it, with this much of one end that would catch
func _coming_up(below: float, off: float, side := -1.0) -> SteerHaul:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	haul = SteerHaul.new(SalvageThing.named("Tin trunk"), rng)
	haul.hook = haul.thing.balance.x
	haul.step(STEP, true, 0.0)
	haul.stuck = 0.0
	haul.lift = 3.0
	haul.tilt = haul.hangs_at()
	haul.speed = 2.0
	_put_a_gap(below, off, side)
	return haul

func _put_a_gap(below: float, off: float, side: float) -> void:
	var box := SteerHaul.bounds(haul.outline())
	var floor_up := haul.storeys[0]
	floor_up.bottom = box.end.y + below
	floor_up.top = floor_up.bottom + SteerHaul.THICK
	floor_up.left = box.position.x + off if side < 0.0 else box.position.x - 5.0
	floor_up.right = box.end.x + 5.0 if side < 0.0 else box.end.x - off

# Every cue over some seconds of staying just there
func _listen_to(gaps: GapSound, seconds: float) -> Array[String]:
	var due: Array[String] = []
	for i in roundi(seconds / STEP):
		var cue := gaps.step(haul, haul.ahead(), STEP)
		if cue != "":
			due.append(cue)
	return due

func test_it_ticks_from_four_metres_under_a_floor_and_no_further() -> void:
	_coming_up(4.1, 1.0)
	assert_array(_listen_to(GapSound.new(), 1.0)).is_empty()
	_coming_up(3.9, 1.0)
	assert_array(_listen_to(GapSound.new(), 1.0)).contains(["gap_tick_left"])

func test_it_ticks_quicker_the_worse_it_is() -> void:
	var counts: Array[int] = []
	for off: float in [0.1, 0.8, 1.6]:
		_coming_up(3.0, off)
		counts.append(_listen_to(GapSound.new(), 2.0).size())
	assert_int(counts[0]).is_between(4, 6)
	assert_int(counts[1]).is_greater(counts[0])
	assert_int(counts[2]).is_greater(counts[1])

func test_lined_up_it_stops_at_once_and_plays_one_note() -> void:
	_coming_up(3.0, 1.0)
	var gaps := GapSound.new()
	_listen_to(gaps, 1.0)
	_put_a_gap(3.0, -0.5, -1.0)
	assert_array(_listen_to(gaps, 3.0)).is_equal(["gap_lined_up"])

func test_swinging_through_the_gap_gets_no_note() -> void:
	_coming_up(3.0, -0.2)
	haul.across_speed = SteerHaul.ACROSS
	assert_array(_listen_to(GapSound.new(), 1.0)).is_empty()

func test_a_second_note_takes_going_well_off_again() -> void:
	_coming_up(3.0, -0.5)
	var gaps := GapSound.new()
	_listen_to(gaps, 0.5)
	_put_a_gap(3.0, 0.1, -1.0)
	_listen_to(gaps, 0.5)
	_put_a_gap(3.0, -0.5, -1.0)
	assert_array(_listen_to(gaps, 0.5)).is_empty()
	_put_a_gap(3.0, 0.5, -1.0)
	_listen_to(gaps, 0.5)
	_put_a_gap(3.0, -0.5, -1.0)
	assert_array(_listen_to(gaps, 0.5)).is_equal(["gap_lined_up"])

func test_set_down_and_lifted_again_it_gets_its_note_again() -> void:
	_coming_up(3.0, -0.5)
	var gaps := GapSound.new()
	assert_array(_listen_to(gaps, 0.5)).is_equal(["gap_lined_up"])
	haul.hooked = false
	assert_array(_listen_to(gaps, 0.5)).is_empty()
	haul.hooked = true
	assert_array(_listen_to(gaps, 0.5)).is_equal(["gap_lined_up"])

func test_in_and_out_of_line_never_ticks_faster_than_the_quickest() -> void:
	_coming_up(3.0, 1.6)
	var gaps := GapSound.new()
	var ticks := 0
	for i in 60:
		_put_a_gap(3.0, 1.6 if i % 2 == 0 else -0.01, -1.0)
		haul.across_speed = 1.0
		ticks += int(gaps.step(haul, haul.ahead(), STEP) == "gap_tick_left")
	assert_int(ticks).is_less_equal(ceili(1.0 / GapSound.QUICKEST))

func test_it_never_ticks_when_steering_cant_help() -> void:
	_coming_up(3.0, 1.0)
	haul.storeys[0].right = haul.storeys[0].left + 0.5
	assert_array(_listen_to(GapSound.new(), 1.0)).override_failure_message("too wide").is_empty()
	_coming_up(3.0, 1.0)
	haul.speed = -2.0
	assert_array(_listen_to(GapSound.new(), 1.0)).override_failure_message("sinking").is_empty()
	_coming_up(3.0, 1.0)
	haul.stuck = 0.5
	assert_array(_listen_to(GapSound.new(), 1.0)).override_failure_message("stuck").is_empty()

# --- On the sonar ---

func _arrows() -> Array[Dictionary]:
	var face: SonarFace = auto_free(SonarFace.new())
	face.haul = haul
	face.ahead = haul.ahead()
	return face.arrows()

func test_arrows_point_the_way_to_steer_and_more_of_them_the_further_it_is() -> void:
	for side: float in [-1.0, 1.0]:
		var counts: Array[int] = []
		for off: float in [0.1, 0.6, 1.3]:
			_coming_up(3.0, off, side)
			var arrows := _arrows()
			counts.append(arrows.size())
			for arrow in arrows:
				assert_vector(arrow.way).is_equal(Vector2(-side, 0))
		assert_array(counts).is_equal([1, 2, 3])

func test_lined_up_the_arrows_point_up() -> void:
	_coming_up(3.0, -0.5)
	var arrows := _arrows()
	assert_int(arrows.size()).is_equal(2)
	for arrow in arrows:
		assert_vector(arrow.way).is_equal(Vector2.UP)

func test_there_are_no_arrows_till_a_floor_is_close_or_if_it_will_never_fit_or_on_the_way_down() -> void:
	_coming_up(3.0, 1.0)
	haul.speed = -2.0
	assert_array(_arrows()).is_empty()
	_coming_up(4.1, 1.0)
	assert_array(_arrows()).is_empty()
	_coming_up(3.0, 1.0)
	haul.storeys[0].right = haul.storeys[0].left + 0.5
	assert_array(_arrows()).is_empty()

# --- At the console ---

# Lifts it to where the first floor's close and its gap is well off to one side
func _lift_under_a_gap(side: float) -> void:
	haul = await _lift(1.0)
	_put_a_gap(3.9, 1.6, side)
	heard.clear()

func test_at_the_console_the_ticks_come_from_the_end_that_would_catch() -> void:
	for side: float in [-1.0, 1.0]:
		await _lift_under_a_gap(side)
		await _wait(0.15)
		assert_array(heard).contains(["gap_tick_left" if side < 0.0 else "gap_tick_right"]).not_contains(["gap_tick_right" if side < 0.0 else "gap_tick_left"])
		Input.action_release("act")
		out._leave_the_console()
		out.cast_off("clear")

func test_at_the_console_lining_up_ends_the_ticks_with_a_note() -> void:
	await _lift_under_a_gap(1.0)
	await _wait(0.15)
	_put_a_gap(3.0, -0.8, 1.0)
	haul.across_speed = 0.0
	heard.clear()
	await _wait(0.4)
	assert_array(heard).contains(["gap_lined_up"]).not_contains(["gap_tick_right"])

func test_a_pause_giving_up_or_the_game_going_away_ends_the_ticks() -> void:
	await _lift_under_a_gap(-1.0)
	await _wait(0.15)
	out.open_menu(out.pause_menu())
	heard.clear()
	await _wait(1.0)
	assert_array(heard).not_contains(EVERY_CUE)
	out.menu.close()
	out.focus_pause.hold()
	heard.clear()
	await _wait(1.0)
	assert_array(heard).not_contains(EVERY_CUE)
	get_tree().paused = false
	out.queue_free()
	await _wait(0.1)
	heard.clear()
	await _wait(1.0)
	assert_array(heard).is_empty()

func test_the_next_haul_starts_with_nothing_said_of_the_last() -> void:
	await _lift_under_a_gap(-1.0)
	await _wait(0.15)
	Input.action_release("act")
	out._leave_the_console()
	assert_object(out.deck.face.ahead).is_null()
	out.night.stage = HaulNight.Stage.SAILING
	_to_the_console(SalvageThing.named("Battery stack"))
	await _wait(1.0)
	assert_object(out.deck.face.ahead).is_null()
	assert_array(heard).not_contains(EVERY_CUE)
