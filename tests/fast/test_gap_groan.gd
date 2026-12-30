extends HeardSuite
# Being told a load will never fit the next gap as it hangs, before it hits

const TOO_WIDE := "Too wide for that gap. Let it down and hook it nearer one end."

# Hooks a street lamp by its middle, where it hangs level and too wide, or by one end
func _hook(share: float) -> SteerHaul:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var haul := SteerHaul.new(SalvageThing.named("Street lamp"), rng)
	haul.hook = lerpf(haul.thing.balance.x, haul.thing.right - 0.1, share)
	haul.step(STEP, true, 0.0)
	return haul

# How far under a floor it was each time it groaned, up to its first bump
func _groans(haul: SteerHaul, sound: HaulSound) -> Array[float]:
	var at: Array[float] = []
	while not haul.landed:
		if haul.step(STEP, true, 0.0) == &"bumped":
			break
		if sound.groans(haul, haul.ahead()):
			at.append(haul.ahead().below)
	return at

func test_hung_level_it_groans_once_well_before_it_hits() -> void:
	var at := _groans(_hook(0.0), HaulSound.new(0))
	assert_int(at.size()).is_equal(1)
	assert_float(at[0]).is_greater(2.0)

func test_hung_by_one_end_it_never_groans() -> void:
	assert_array(_groans(_hook(1.0), HaulSound.new(0))).is_empty()

func test_it_doesnt_groan_again_at_a_floor_until_its_been_set_down() -> void:
	var haul := _hook(0.0)
	var sound := HaulSound.new(0)
	_groans(haul, sound)
	assert_array(_groans(haul, sound)).is_empty()
	while haul.step(STEP, false, 0.0) != &"down":
		pass
	assert_bool(sound.groans(haul, haul.ahead())).is_false()
	haul.step(STEP, true, 0.0)
	assert_int(_groans(haul, sound).size()).is_equal(1)

# --- On the sonar ---

func _face(is_calm: bool) -> SonarFace:
	var face: SonarFace = auto_free(SonarFace.new())
	face.haul = _hook(0.0)
	while face.haul.ahead() == null:
		face.haul.step(STEP, true, 0.0)
	face.ahead = face.haul.ahead()
	face.is_calm = is_calm
	return face

# How many times the edges light up in some seconds
func _flashes(face: SonarFace, seconds: float) -> int:
	var count := 0
	var was_lit := false
	for i in roundi(seconds / STEP):
		face.time += STEP
		var is_lit := not face.narrow_edges().is_empty()
		count += int(is_lit and not was_lit)
		was_lit = is_lit
	return count

func test_both_edges_of_the_gap_flash_slowly_enough_to_be_safe() -> void:
	var face := _face(false)
	assert_int(face.narrow_edges().size()).is_equal(2)
	assert_int(_flashes(face, 10.0)).is_between(5, 30)

func test_with_screen_effects_turned_down_the_edges_stay_lit() -> void:
	assert_int(_flashes(_face(true), 10.0)).is_equal(1)

func test_a_gap_it_fits_never_lights_up() -> void:
	var face := _face(true)
	face.ahead.is_too_wide = false
	assert_array(face.narrow_edges()).is_empty()

func test_the_sonar_is_calm_when_screen_effects_are_reduced_or_off() -> void:
	for effects: int in [GameSettings.EFFECTS_FULL, GameSettings.EFFECTS_REDUCED, GameSettings.EFFECTS_OFF]:
		out.settings.screen_effects = effects
		out.apply_settings()
		assert_bool(out.deck.face.is_calm).is_equal(effects != GameSettings.EFFECTS_FULL)
	out.settings.screen_effects = GameSettings.EFFECTS_FULL
	out.apply_settings()

# --- At the console ---

func test_at_the_console_it_groans_and_says_what_to_do_and_never_ticks() -> void:
	_to_the_console(SalvageThing.named("Street lamp"))
	out.drop.skip()
	await _wait(0.1)
	var haul := out.night.current.haul
	haul.hook = haul.thing.balance.x
	Input.action_press("act")
	for frame in 300:
		if "gap_groan" in heard:
			break
		await _wait(STEP)
	assert_float(haul.hurt).is_equal(0.0)
	assert_str(out.hud.advice.text).is_equal(TOO_WIDE)
	out.deck.face.is_calm = true
	assert_int(out.deck.face.narrow_edges().size()).is_equal(2)
	await _wait(0.2)
	assert_array(heard).contains(["gap_groan"]).not_contains(["gap_tick_left", "gap_tick_right", "gap_lined_up"])
