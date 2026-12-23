extends GameSuite
# The story's big conversations are shot and scored (Phase H6): the finale's telling, Rui hearing it, and job 8's
# operator payoff.

var runner: GdUnitSceneRunner
var ward: Ward

func before_test() -> void:
	super()
	runner = scene_runner("res://world/ward.tscn")
	ward = runner.scene()
	ward._start_game(true)

func after_test() -> void:
	Ambience.hush(false, 0.0)
	super()

func _advance() -> void:
	ward.dialogue.text_label.visible_characters = -1
	ward.dialogue.advance()
	await runner.simulate_frames(1)

func _telling(job_id: String) -> Array:
	return JobBook.load_job(job_id).telling

func test_staging_carries_on_until_a_line_changes_it() -> void:
	var staged := StoryStaging.resolve([
		{"who": "a", "text": "1", "shot": "seawall", "music": "finale"},
		{"who": "a", "text": "2", "music": "hush"},
		{"who": "a", "text": "3"},
	])
	assert_array(staged).is_equal([
		{"shot": "seawall", "music": "finale"},
		{"shot": "seawall", "music": "hush"},
		{"shot": "seawall", "music": "hush"},
	])
	assert_bool(StoryStaging.is_staged([{"who": "a", "text": "plain"}])).is_false()

func test_every_staged_line_names_a_known_shot_and_music() -> void:
	var lines: Array = _telling("job_7") + _telling("job_8")
	GameState.talked_to["rui"] = true
	GameState.set_flag(Story.JOB_7_TOLD)
	lines.append_array(Story.rui_greeting().lines)
	for line: Dictionary in lines:
		if line.has("shot"):
			assert_array(StoryStaging.SHOTS).contains([line.shot])
		if line.has("music"):
			assert_array(StoryStaging.MUSIC).contains([line.music])

func test_the_finale_holds_on_the_seawall_scores_it_and_goes_quiet_for_the_count() -> void:
	ward.play_dialogue(_telling("job_7"), ward._resume_free)
	await runner.simulate_frames(2)
	assert_str(ward.story_music).is_equal("finale")
	assert_bool(ward.camera_rig.hold).is_true()
	assert_vector(ward.camera.global_position).is_equal_approx(StoryStaging.seawall_shot().origin, Vector3.ONE * 0.01)
	await _advance()
	assert_str(ward.dialogue.text_label.text).contains("Zero")
	assert_bool(Ambience.hushed).is_true()
	await _advance()
	assert_bool(Ambience.hushed).is_false()
	await _advance()
	assert_int(ward.mode).is_equal(Ward.Mode.ROAM)
	assert_bool(ward.camera_rig.hold).is_false()
	assert_str(ward.story_music).is_equal("")

func test_rui_hearing_it_pushes_in_on_her() -> void:
	GameState.talked_to["rui"] = true
	GameState.set_flag(Story.JOB_7_TOLD)
	ward.barge.position = WardPlaces.local("rui") + Vector3(0, 0, 5)
	ward.talk_to("rui")
	await runner.simulate_frames(1)
	assert_str(ward.story_shot).is_equal("speaker")
	var rui: Vector3 = ward.builder.locals.rui.global_position + Vector3(0, 1.55, 0)
	await runner.simulate_frames(30)
	var early := ward.camera.global_position.distance_to(rui)
	await runner.simulate_frames(180)
	assert_float(ward.camera.global_position.distance_to(rui)).is_less(early)
	assert_str(ward.story_music).is_equal("finale")

func test_the_operator_payoff_opens_in_silence_on_the_seawall() -> void:
	ward.play_dialogue(_telling("job_8"), ward._resume_free)
	await runner.simulate_frames(2)
	assert_bool(Ambience.hushed).is_true()
	assert_vector(ward.camera.global_position).is_equal_approx(StoryStaging.seawall_shot().origin, Vector3.ONE * 0.01)
	await _advance()
	assert_bool(Ambience.hushed).is_false()
	assert_str(ward.story_shot).is_equal("speaker")
