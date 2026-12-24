extends GameSuite
# One night on the pad from the cabin at dusk to waking in the ward: a full hold, paid once

const STEP := 1.0 / 60.0  # Seconds a frame, however fast the machine is
const GIVE_UP := 1200.0  # Seconds of play

func after_test() -> void:
	Engine.time_scale = 1.0
	Ward.back_from_sea = Ward.Back.TITLE
	super()

@warning_ignore("unused_parameter")  # gdUnit reads it
func test_a_full_night_from_dusk_to_waking_up(timeout := 3600000) -> void:
	var place: Node = auto_free(Node.new())
	add_child(place)
	var ward: Ward = (load(StartScreen.MAIN_SCENE) as PackedScene).instantiate()
	place.add_child(ward)
	ward._start_game(true)
	var day := GameState.day
	var credits := GameState.credits
	ward.open_menu(CabinMenu.new(ward))
	ward.current_menu.choose("haul")
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var pad := HaulPad.new(SteerPlayer.Skill.AVERAGE, rng)
	var made := 0
	var played := 0.0
	while played < GIVE_UP:
		await get_tree().process_frame
		var delta := get_process_delta_time()
		played += delta
		Engine.time_scale = clampf(Engine.time_scale * STEP / maxf(delta, 0.0001), 0.5, 40.0)
		var here := place.get_child(place.get_child_count() - 1)
		if here is NightOut and not (here as NightOut).fx.is_busy():
			var out := here as NightOut
			pad.play(out, delta)
			made = out.night.total()
		elif here is Ward and here != ward:
			break
	pad.let_go()
	var home := place.get_child(place.get_child_count() - 1) as Ward
	assert_object(home).is_not_null()
	assert_int(made).is_greater(HaulNight.HOLD * 10)
	assert_int(GameState.credits).is_equal(credits + made)
	assert_int(GameState.day).is_equal(day + 1)
	assert_int(GameState.phase()).is_equal(Clock.Phase.DAY)
	assert_int(home.mode).is_not_equal(Ward.Mode.TITLE)
