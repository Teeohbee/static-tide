extends GdUnitTestSuite

func _run() -> SonarRun:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	return SonarRun.new(rng)

func _bring_up(run: SonarRun, condition := 1.0) -> void:
	run.haul.condition = condition
	run.haul.seconds = 10.0
	run.land()

func test_a_thing_fetches_its_worth_less_its_damage() -> void:
	var run := _run()
	var worth := run.haul.thing.worth
	_bring_up(run, 0.5)
	assert_int(run.stage).is_equal(SonarRun.Stage.UP)
	assert_int(run.results[0].fetched).is_equal(roundi(worth * 0.5))

func test_six_things_then_the_tally() -> void:
	var run := _run()
	var total := 0
	for i in SonarRun.THINGS:
		assert_int(run.stage).is_equal(SonarRun.Stage.HAUL)
		assert_int(run.number()).is_equal(i + 1)
		_bring_up(run)
		total += run.haul.thing.worth
		run.go_on()
	assert_int(run.stage).is_equal(SonarRun.Stage.TALLY)
	assert_int(run.total()).is_equal(total)

func test_going_again_brings_the_two_that_were_not_seen_and_starts_the_count_over() -> void:
	var run := _run()
	var first: Array[String] = []
	var second: Array[String] = []
	for i in SonarRun.THINGS:
		first.append(run.haul.thing.name)
		_bring_up(run)
		run.go_on()
	run.go_on()
	assert_int(run.results.size()).is_equal(0)
	for i in SonarRun.THINGS:
		second.append(run.haul.thing.name)
		_bring_up(run)
		run.go_on()
	assert_int(second.filter(func(thing_name: String) -> bool: return thing_name not in first).size()).is_equal(2)

func test_restarting_mid_lift_puts_a_fresh_thing_on_the_bed() -> void:
	var run := _run()
	_bring_up(run)
	run.go_on()
	run.restart()
	assert_int(run.number()).is_equal(1)
	assert_int(run.results.size()).is_equal(0)
	assert_bool(run.haul.hooked).is_false()
