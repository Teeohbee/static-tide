extends GameSuite

func test_arcade_offers_fishing_by_day_and_mooring_at_dusk() -> void:
	var ward := auto_free(load("res://world/ward.tscn").instantiate()) as Ward
	add_child(ward)
	ward._start_game(true)
	ward.barge.position = WardPlaces.SPOTS.arcade
	var roam := ward.mode_controllers[Ward.Mode.ROAM] as RoamMode
	var idle := WardInput.for_frame(false, false)

	GameState.hour = 13.0
	roam.process(0.0, idle)
	assert_array(ward.hud.prompt_bar.prompts).contains([["A", "Fish at Sunken Arcade"]])

	GameState.hour = Clock.DUSK_START
	GameState.upgrades["engine"] = 2
	roam.process(0.0, idle)
	assert_array(ward.hud.prompt_bar.prompts).contains([["A", "Spend the night at Sunken Arcade"]])
