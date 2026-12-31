extends GdUnitTestSuite
# What the browser version measured, played here by the same simulated people

const MEASURED := 8  # The things the browser version had
const EACH_WAY := 6  # Lifts of each thing, each way round
const SPREAD := 12  # Seeds each thing is lifted with

# Mean condition, seconds and share landed over every thing
func _mean(skill: SteerPlayer.Skill) -> Vector3:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var total := Vector3.ZERO
	var things: Array[SalvageThing] = []
	for record: Dictionary in SalvageThing.records().slice(0, MEASURED):
		things.append(SalvageThing.new(record))
		things.append(SalvageThing.new(record, true))
	for thing in things:
		for i in EACH_WAY:
			var haul := SteerPlayer.play(thing, skill, rng)
			total += Vector3(haul.condition, haul.seconds, 1.0 if haul.landed else 0.0)
	return total / (things.size() * (EACH_WAY))

func test_an_average_player_brings_things_up_nearly_whole() -> void:
	var mean := _mean(SteerPlayer.Skill.AVERAGE)
	assert_float(mean.x).is_equal_approx(0.93, 0.04)
	assert_float(mean.y).is_equal_approx(15.0, 1.5)
	assert_float(mean.z).is_equal(1.0)

func test_a_first_timer_takes_longer_and_dents_them() -> void:
	var mean := _mean(SteerPlayer.Skill.FIRST_TIMER)
	assert_float(mean.x).is_equal_approx(0.77, 0.06)
	assert_float(mean.y).is_equal_approx(22.0, 4.0)
	assert_float(mean.z).is_greater(0.9)

func test_only_holding_the_button_lands_everything_for_under_half_its_value() -> void:
	var mean := _mean(SteerPlayer.Skill.HOLDS_ON)
	assert_float(mean.x).is_between(SteerHaul.WORST, 0.5)
	assert_float(mean.z).is_equal(1.0)

func test_nobody_who_steers_is_left_winching_for_ever() -> void:
	for skill: SteerPlayer.Skill in [SteerPlayer.Skill.PRACTISED, SteerPlayer.Skill.AVERAGE, SteerPlayer.Skill.FIRST_TIMER]:
		for record: Dictionary in SalvageThing.records() + Treasures.all():
			for i in SPREAD:
				var rng := RandomNumberGenerator.new()
				rng.seed = i
				var haul := SteerPlayer.play(SalvageThing.new(record, i % 2 == 0), skill, rng)
				assert_bool(haul.landed).override_failure_message("%s, seed %d, %s" % [record.name, i, SteerPlayer.Skill.keys()[skill]]).is_true()

func test_a_long_thing_hooked_level_can_always_be_let_down_and_hooked_again() -> void:
	const STEP := 1.0 / 60.0
	for i in SPREAD:
		var rng := RandomNumberGenerator.new()
		rng.seed = i
		var lamp: Dictionary = SalvageThing.records().filter(func(it: Dictionary) -> bool: return it.name == "Street lamp")[0]
		var haul := SteerHaul.new(SalvageThing.new(lamp), rng)
		var player := SteerPlayer.new(haul, SteerPlayer.Skill.ALWAYS_LEVEL, rng)
		while not haul.landed and haul.seconds < 200.0:
			player.think(STEP)
			haul.step(STEP, player.hold, player.move)
		assert_bool(haul.landed).override_failure_message("seed %d" % i).is_true()

func test_it_finds_a_hold_at_thirty_frames_with_the_pad_a_frame_behind() -> void:
	const SLOW := 1.0 / 30.0
	for i in 40:
		var rng := RandomNumberGenerator.new()
		rng.seed = i
		var haul := SteerHaul.new(SalvageThing.named("Fuse box"), rng)
		var player := SteerPlayer.new(haul, SteerPlayer.Skill.AVERAGE, rng)
		while not haul.landed and haul.seconds < 90.0:
			var hold := player.hold
			var move := player.move
			player.think(SLOW)
			haul.step(SLOW, hold, move)
		assert_bool(haul.landed).override_failure_message("Seed %d" % i).is_true()
