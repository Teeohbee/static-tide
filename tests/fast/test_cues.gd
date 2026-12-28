extends GameSuite

func test_everything_the_slice_plays_shows_on_the_screen_too() -> void:
	assert_array(Cues.all_silent()).is_empty()

func test_a_cue_nobody_has_accounted_for_is_caught() -> void:
	var played := Cues.played_in("\tAudio.play_cue(\"ui_move\")\n\tHaptics.play(\"snap\", 0.5)")
	assert_array(played).is_equal(["ui_move", "snap"])
	assert_array(Cues.silent_among(played, "night/night_out.gd")).is_equal(["snap in night/night_out.gd"])

func test_a_scrape_and_a_bump_are_said_as_well_as_heard() -> void:
	var out: NightOut = auto_free((load(NightOut.SCENE) as PackedScene).instantiate())
	add_child(out)
	var at := out.night.lying[0].at
	out.barge.position = Vector3(at.x, 0, at.y)
	out._go_to_the_console()
	for event: StringName in [&"bumped", &"scraped", &"down"]:
		out.hud.advice.text = ""
		out._answer(event, out.night.current.haul)
		assert_str(out.hud.advice.text).override_failure_message(event).is_not_empty()
