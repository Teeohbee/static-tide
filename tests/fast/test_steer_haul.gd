extends GdUnitTestSuite

const STEP := 1.0 / 60.0

func _haul(thing_name: String, dice := 1) -> SteerHaul:
	var rng := RandomNumberGenerator.new()
	rng.seed = dice
	return SteerHaul.new(SalvageThing.named(thing_name), rng)

# Steps until the event comes, and says whether it did
func _until(haul: SteerHaul, event: StringName, hold: bool, move := 0.0, seconds := 60.0) -> bool:
	for i in int(seconds / STEP):
		if haul.step(STEP, hold, move) == event:
			return true
	return false

func _hook_at(haul: SteerHaul, x: float) -> void:
	haul.hook = x
	assert_str(haul.step(STEP, true, 0.0)).is_equal("hooked")

func _open_the_way(haul: SteerHaul) -> void:
	for storey: SteerHaul.Storey in haul.storeys:
		storey.left = -20.0
		storey.right = 20.0

func test_hooked_over_its_weight_it_hangs_level_and_by_one_end_it_hangs_steep() -> void:
	var leans: Array[float] = []
	for share: float in [0.0, 1.0]:
		var haul := _haul("Street lamp")
		_open_the_way(haul)
		_hook_at(haul, lerpf(haul.thing.balance.x, haul.thing.right - 0.1, share))
		_until(haul, &"never", true, 0.0, 4.0)
		leans.append(absf(haul.tilt))
	assert_float(leans[0]).is_less(0.05)
	assert_float(leans[1]).is_greater(0.8)

func test_a_level_lamp_does_not_fit_the_first_gap() -> void:
	var haul := _haul("Street lamp")
	_hook_at(haul, haul.thing.balance.x)
	assert_bool(_until(haul, &"bumped", true)).is_true()
	assert_bool(haul.too_wide).is_true()

func test_a_bump_costs_value_and_knocks_it_back_but_never_loses_it() -> void:
	var haul := _haul("Street lamp")
	_hook_at(haul, haul.thing.balance.x)
	_until(haul, &"bumped", true)
	var height := haul.lift
	assert_float(haul.condition).is_less(1.0)
	_until(haul, &"never", true, 0.0, 0.3)
	assert_float(haul.lift).is_less(height)
	assert_bool(haul.hooked).is_true()
	for i in 40:
		_until(haul, &"bumped", true)
	assert_float(haul.condition).is_equal_approx(SteerHaul.WORST, 0.001)
	assert_bool(haul.hooked).is_true()

func test_it_says_what_each_bump_cost_and_that_the_rest_cost_nothing() -> void:
	var haul := _haul("Street lamp")
	_hook_at(haul, haul.thing.balance.x)
	_until(haul, &"bumped", true)
	assert_float(haul.cost).is_equal_approx(1.0 - haul.condition, 0.0001)
	for i in 40:
		_until(haul, &"bumped", true)
	assert_float(haul.condition).is_equal(SteerHaul.WORST)
	assert_float(haul.cost).is_equal(0.0)

func test_letting_go_slows_it_then_sinks_it_back_to_the_bed() -> void:
	var haul := _haul("Tin trunk")
	_open_the_way(haul)
	_hook_at(haul, 0.0)
	_until(haul, &"never", true, 0.0, 3.0)
	var climbing := haul.speed
	_until(haul, &"never", false, 0.0, 0.5)
	assert_float(haul.speed).is_less(climbing * 0.3)
	assert_bool(_until(haul, &"down", false)).is_true()
	assert_bool(haul.hooked).is_false()

func test_the_brake_holds_for_a_moment_then_slips_and_comes_off_when_you_lift() -> void:
	var haul := _haul("Tin trunk")
	_open_the_way(haul)
	assert_int(haul.brake()).is_equal(SteerHaul.Brake.OFF)
	_hook_at(haul, 0.0)
	_until(haul, &"never", true, 0.0, 3.0)
	assert_int(haul.brake()).is_equal(SteerHaul.Brake.OFF)
	_until(haul, &"never", false, 0.0, SteerHaul.HOLDS_FOR - 0.1)
	assert_int(haul.brake()).is_equal(SteerHaul.Brake.HOLDING)
	_until(haul, &"never", false, 0.0, 0.2)
	assert_int(haul.brake()).is_equal(SteerHaul.Brake.SLIPPING)
	haul.step(STEP, true, 0.0)
	assert_int(haul.brake()).is_equal(SteerHaul.Brake.OFF)
	_until(haul, &"down", false)
	assert_int(haul.brake()).is_equal(SteerHaul.Brake.OFF)

func test_steering_moves_the_load_across_and_the_load_swings_behind() -> void:
	var haul := _haul("Tin trunk")
	_open_the_way(haul)
	_hook_at(haul, 0.0)
	_until(haul, &"never", true, 0.0, 2.0)
	_until(haul, &"never", true, 1.0, 0.3)
	assert_float(haul.across).is_greater(0.2)
	assert_float(absf(haul.swing)).is_greater(0.02)
	_until(haul, &"never", false, 1.0, 1.4)
	assert_float(haul.across).is_less_equal(SteerHaul.WALL)

func test_sinking_past_a_floor_never_costs_anything() -> void:
	var haul := _haul("Tin trunk")
	_open_the_way(haul)
	_hook_at(haul, 0.0)
	while haul.lift < haul.storeys[0].bottom + 3.0:
		haul.step(STEP, true, 0.0)
	_until(haul, &"never", false, 0.0, 1.0)
	haul.storeys[0].left = 2.0
	haul.storeys[0].right = 5.0
	assert_bool(_until(haul, &"down", false)).is_true()
	assert_float(haul.condition).is_equal(1.0)

func test_holding_on_without_steering_still_lands_but_not_whole() -> void:
	for dice in 8:
		var haul := _haul("Street lamp", dice)
		_hook_at(haul, haul.thing.balance.x + 1.2)
		assert_bool(_until(haul, &"landed", true, 0.0, 90.0)).override_failure_message("dice %d" % dice).is_true()
		assert_float(haul.condition).is_between(SteerHaul.WORST, 0.95)

func test_each_gap_is_within_reach_of_the_last() -> void:
	for dice in 30:
		var was := 0.0
		for storey: SteerHaul.Storey in _haul("Tin trunk", dice).storeys:
			var middle := (storey.left + storey.right) * 0.5
			assert_float(absf(middle - was)).is_between(0.9, 2.23)
			was = middle

func test_knocks_never_mark_a_treasure() -> void:
	var haul := _haul("Arcade cabinet")
	for storey: SteerHaul.Storey in haul.storeys:
		storey.right = storey.left + 0.4
	_hook_at(haul, haul.thing.balance.x)
	assert_bool(_until(haul, &"bumped", true)).is_true()
	assert_float(haul.condition).is_equal(1.0)
	assert_float(haul.cost).is_equal(0.0)
