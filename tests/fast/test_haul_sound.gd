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
	for cues: Array in [HaulSound.GROWLS, HaulSound.CLICKS] + HaulSound.CRACKS.values() + [HaulSound.SURFACES, HaulSound.STOWS, HaulSound.TUNES.values(), HaulSound.LIGHTS_UP.values()]:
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

func test_the_brake_ticks_as_it_holds_and_stops_ticking_when_it_slips() -> void:
	var haul := _hooked()
	var sound := HaulSound.new(OLD)
	_play(haul, sound, true, 4.0)
	var ticks := _play(haul, sound, false, SteerHaul.HOLDS_FOR).count("brake_tick")
	assert_int(ticks).is_between(6, 8)
	assert_array(_play(haul, sound, false, 1.0)).not_contains(["brake_tick"])

func test_the_brake_whirrs_faster_the_faster_the_load_sinks() -> void:
	var haul := _hooked()
	var sound := HaulSound.new(OLD)
	_play(haul, sound, true, 6.0)
	_play(haul, sound, false, SteerHaul.HOLDS_FOR - 0.1)
	assert_bool(HaulSound.loops(haul, OLD).has("brake_whirr")).is_false()
	_play(haul, sound, false, 0.4)
	var slow := HaulSound.loops(haul, OLD)["brake_whirr"]
	_play(haul, sound, false, 1.2)
	var fast := HaulSound.loops(haul, OLD)["brake_whirr"]
	assert_float(fast.x).is_greater(slow.x)
	assert_float(fast.y).is_greater(slow.y)

func test_lifting_again_catches_the_brake_softly_if_it_was_holding_and_hard_if_it_slipped() -> void:
	for waits: Array in [[0.4, "brake_catch_soft"], [1.5, "brake_catch"]]:
		var haul := _hooked()
		var sound := HaulSound.new(OLD)
		assert_array(_play(haul, sound, true, 5.0)).not_contains(["brake_catch", "brake_catch_soft"])
		_play(haul, sound, false, waits[0])
		assert_array(_play(haul, sound, true, 0.2)).contains([waits[1]])

func _knocked(thing_name: String, credits: float) -> Array[String]:
	var haul := _hooked(thing_name)
	haul.cost = credits / haul.thing.worth
	return HaulSound.answer(&"bumped", haul)

func test_a_bump_cracks_for_longer_the_more_credits_it_took() -> void:
	for lost: Array in [[1.0, "crack_metal_1"], [5.0, "crack_metal_2"], [9.0, "crack_metal_3"]]:
		assert_array(_knocked("Delivery moped", lost[0])).is_equal(["bump", lost[1]])

func test_wood_and_glass_crack_like_wood_and_glass() -> void:
	assert_array(_knocked("Double bass", 9.0)).contains(["crack_wood_3"])
	assert_array(_knocked("Advert screen", 9.0)).contains(["crack_glass_3"])

func test_everything_said_to_be_wood_or_glass_is_a_find() -> void:
	var names := SalvageThing.records().map(func(record: Dictionary) -> String: return record.name)
	for thing: String in HaulSound.MADE_OF:
		assert_array(names).contains([thing])
		assert_bool(HaulSound.CRACKS.has(HaulSound.MADE_OF[thing])).is_true()

func test_a_bump_that_costs_nothing_rings_and_never_cracks() -> void:
	var haul := _hooked("Arcade cabinet")
	assert_array(HaulSound.answer(&"bumped", haul)).is_equal(["bump_soft", "bump_safe"])

func test_a_bump_quietens_the_winch_for_a_moment_and_a_scrape_doesnt() -> void:
	var haul := _hooked()
	haul.motor = 1.0
	haul.hurt = 0.5
	assert_float(HaulSound.loops(haul, OLD)["winch_growl_old"].x).is_equal(1.0)
	haul.hurt = 1.0
	assert_float(HaulSound.loops(haul, OLD)["winch_growl_old"].x).is_equal(HaulSound.DUCKED)

func test_the_water_rises_so_that_it_peaks_as_the_load_comes_up() -> void:
	var haul := _hooked()
	var sound := HaulSound.new(OLD)
	var due: Array[String] = []
	var since := -1.0
	while not haul.landed:
		haul.step(STEP, true, 0.0)
		due = sound.step(haul, STEP)
		if "surface_rise" in due:
			assert_float(since).override_failure_message("twice").is_equal(-1.0)
			since = haul.seconds
	assert_float(haul.seconds - since).is_equal_approx(HaulSound.RISE_TAKES, 0.05)

func test_the_rising_water_stops_if_you_let_go_and_comes_again_when_you_lift() -> void:
	var haul := _hooked()
	var sound := HaulSound.new(OLD)
	while not sound.is_surfacing:
		_play(haul, sound, true, STEP)
	_play(haul, sound, false, 1.5)
	assert_bool(sound.is_surfacing).is_false()
	assert_array(_play(haul, sound, true, 3.0)).contains(["surface_rise"])

func test_heavier_things_shed_more_water_and_land_harder() -> void:
	var heard := []
	for thing: String in ["Rain meter", "Drinks machine", "Battery stack"]:
		heard.append([HaulSound.answer(&"landed", _hooked(thing))[0], HaulSound.stowed(SalvageThing.named(thing))])
	assert_array(heard).is_equal([["surface_light", "stow_light"], ["surface_mid", "stow_mid"], ["surface_heavy", "stow_heavy"]])

func test_everything_lost_and_every_sign_has_a_tune_of_its_own() -> void:
	var tunes := {}
	for record: Dictionary in Treasures.all():
		tunes[HaulSound.found(SalvageThing.new(record))] = record.name
	assert_int(tunes.size()).is_equal(Treasures.all().size())
	assert_array(tunes.keys()).not_contains(["found_salvage"])
	assert_str(HaulSound.found(SalvageThing.named("Accordion in its case"))).is_equal("found_bo")
	assert_str(HaulSound.found(SalvageThing.named("Star globe"))).is_equal("found_ines")
	assert_str(HaulSound.found(SalvageThing.named("Tin trunk"))).is_equal("found_salvage")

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
