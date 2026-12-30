extends GameSuite
# Nights dealt from a spread of seeds, played from casting off to tying up

const SEEDS: Array[int] = [7, 8, 39, 47, 101, 102]
const GIVE_UP := 600.0  # Seconds of play

@warning_ignore("unused_parameter")  # gdUnit reads it
func test_the_player_always_gets_home(timeout := 3600000) -> void:
	for its_seed in SEEDS:
		GameState.reset()
		var out: NightOut = (load(NightOut.SCENE) as PackedScene).instantiate()
		out.focus_pause.allowed = func() -> bool: return false
		out.rng.seed = its_seed
		add_child(out)
		var pad := HaulPad.new(SteerPlayer.Skill.AVERAGE, out.rng)
		var played := 0.0
		while out.night.stage != HaulNight.Stage.HOME and played < GIVE_UP:
			await get_tree().process_frame
			if not out.fx.is_busy():
				var delta := get_process_delta_time()
				played += delta
				pad.play(out, delta)
		pad.let_go()
		assert_int(out.night.stage).override_failure_message("Seed %d never got home from %s" % [its_seed, out.barge.at()]).is_equal(HaulNight.Stage.HOME)
		assert_int(out.night.results.size()).is_equal(HaulNight.HOLD)
		out.queue_free()
		await get_tree().process_frame
