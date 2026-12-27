extends GdUnitTestSuite
# What the browser version measured, played here by the same simulated people

const MEASURED := 8  # The things the browser version had
const EACH_WAY := 6  # Lifts of each thing, each way round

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

func test_an_average_player_can_land_every_kind_and_every_treasure() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 40
	for record: Dictionary in SalvageThing.records() + Treasures.all():
		for i in 4:
			assert_bool(SteerPlayer.play(SalvageThing.new(record, i % 2 == 0), SteerPlayer.Skill.AVERAGE, rng).landed).override_failure_message(record.name).is_true()
