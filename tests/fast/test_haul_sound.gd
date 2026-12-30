extends GdUnitTestSuite
# What a haul asks to be played, without playing it

const STEP := 1.0 / 60.0
const OLD := 0
const TRAM := 2

func _hooked(thing_name := "Tin trunk") -> SteerHaul:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var haul := SteerHaul.new(SalvageThing.named(thing_name), rng)
	for storey: SteerHaul.Storey in haul.storeys:
		storey.left = -20.0
		storey.right = 20.0
	haul.step(STEP, true, 0.0)
	return haul

# Plays on for some seconds, and gives back every cue that was due
func _play(haul: SteerHaul, sound: HaulSound, hold: bool, seconds: float) -> Array[String]:
	var due: Array[String] = []
	for i in roundi(seconds / STEP):
		haul.step(STEP, hold, 0.0)
		due.append_array(sound.step(haul, STEP))
	return due

func test_every_cue_it_names_exists() -> void:
	for cues: Array in [HaulSound.GROWLS, HaulSound.CLICKS]:
		for cue: String in cues:
			assert_bool(Audio.CUES.has(cue)).override_failure_message(cue).is_true()

func test_the_winch_clicks_once_for_each_length_of_line_it_winds_in() -> void:
	var haul := _hooked()
	var sound := HaulSound.new(OLD)
	_play(haul, sound, true, 1.0)
	var from := haul.lift
	var clicks := _play(haul, sound, true, 4.0).count("winch_click_old")
	assert_float(clicks * HaulSound.CLICK_EVERY).is_equal_approx(haul.lift - from, HaulSound.CLICK_EVERY)

func test_the_winch_never_clicks_as_the_load_sinks_or_sticks() -> void:
	var stuck := _hooked("Battery stack")
	assert_array(_play(stuck, HaulSound.new(OLD), true, 0.5)).is_empty()
	var haul := _hooked()
	var sound := HaulSound.new(OLD)
	_play(haul, sound, true, 4.0)
	_play(haul, sound, false, 1.0)
	assert_array(_play(haul, sound, false, 1.0)).not_contains(["winch_click_old"])

func test_the_growl_follows_the_motor() -> void:
	var haul := _hooked()
	haul.stuck = 0.0
	var growls: Array[Vector2] = []
	for motor: float in [0.0, 0.4, 1.0]:
		haul.motor = motor
		growls.append(HaulSound.loops(haul, OLD)["winch_growl_old"])
	assert_float(growls[0].x).is_equal(0.0)
	assert_float(growls[1].x).is_less(growls[2].x)
	assert_float(growls[1].y).is_less(growls[2].y)

func test_each_winch_you_buy_has_its_own_growl_and_click() -> void:
	var haul := _hooked()
	var sound := HaulSound.new(TRAM)
	assert_array(_play(haul, sound, true, 2.0)).contains(["winch_click_tram"]).not_contains(["winch_click_old"])
	assert_array(HaulSound.loops(haul, TRAM).keys()).contains(["winch_growl_tram"]).not_contains(["winch_growl_old"])

func test_the_cable_creaks_once_the_load_is_on_it() -> void:
	var haul := _hooked()
	haul.tension = 0.35
	assert_float(HaulSound.loops(haul, OLD)["cable_strain"].x).is_equal(0.0)
	haul.tension = 0.8
	assert_float(HaulSound.loops(haul, OLD)["cable_strain"].x).is_greater(0.5)

func test_a_bump_makes_a_slack_cable_creak() -> void:
	var haul := _hooked()
	haul.tension = 0.0
	haul.hurt = 1.0
	assert_float(HaulSound.loops(haul, OLD)["cable_strain"].x).is_between(0.2, 0.4)

func test_the_silt_holds_on_only_while_its_stuck_and_tightens_as_it_gives() -> void:
	var haul := _hooked("Battery stack")
	haul.motor = 1.0
	haul.stuck = 0.6
	var early := HaulSound.loops(haul, OLD)["silt_strain"]
	haul.stuck = 0.1
	assert_float(HaulSound.loops(haul, OLD)["silt_strain"].y).is_greater(early.y)
	haul.stuck = 0.0
	assert_bool(HaulSound.loops(haul, OLD).has("silt_strain")).is_false()

func test_nothing_loops_while_nothing_is_hooked() -> void:
	var haul := _hooked()
	haul.hooked = false
	assert_dict(HaulSound.loops(haul, OLD)).is_empty()
