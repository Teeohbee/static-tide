extends GameSuite
# The ending, staged (Phase H7): Rui's last words over the shrine and its koi, the music dropping away, then the
# credits once.

var runner: GdUnitSceneRunner
var ward: Ward

func before_test() -> void:
	super()
	runner = scene_runner("res://world/ward.tscn")
	ward = runner.scene()
	ward._start_game(true)
	GameState.talked_to["rui"] = true
	GameState.set_flag(Story.JOB_7_TOLD)
	GameState.set_flag("koi_released")
	GameState.record_catch("ghost_koi", 2.0)
	ward.barge.position = WardPlaces.local("rui") + Vector3(0, 0, 5)

func after_test() -> void:
	Ambience.hush(false, 0.0)
	super()

func _press(action: String) -> void:
	runner.simulate_action_press(action)
	await runner.simulate_frames(2)
	runner.simulate_action_release(action)
	await runner.simulate_frames(2)

func _advance() -> void:
	ward.dialogue.text_label.visible_characters = -1
	ward.dialogue.advance()
	await runner.simulate_frames(1)

func _through_rui() -> void:
	ward.talk_to("rui")
	await runner.simulate_frames(1)
	while ward.mode == Ward.Mode.DIALOGUE:
		await _advance()

func _wait_for_blink() -> void:
	for frame in 60:
		if not ward.fx.is_busy() and ward.mode != Ward.Mode.CREDITS:
			return
		await runner.simulate_frames(1)

func test_rui_ends_it_over_the_shrine_with_the_koi_and_the_ending_music() -> void:
	ward.talk_to("rui")
	await runner.simulate_frames(1)
	assert_str(ward.story_music).is_equal("ending")
	await _advance()
	assert_str(ward.story_shot).is_equal("shrine")
	assert_vector(ward.camera.global_position).is_equal_approx(StoryStaging.shrine_shot().origin, Vector3.ONE * 0.01)
	assert_bool(ward.barge.visible).is_false()
	assert_bool(ward.builder.koi_lights.visible).is_true()
	assert_bool(ward.builder.koi_lights.has_node("Fish0")).is_true()
	var koi: Node3D = ward.builder.koi_lights.get_node("Fish0")
	var nose := koi.global_basis.x
	var was_at := koi.global_position
	await runner.simulate_frames(5)
	assert_float((koi.global_position - was_at).normalized().dot(nose)).is_greater(0.9)  # Swimming forwards
	assert_bool(ward.dusk_wave_running()).is_true()
	await _advance()
	assert_bool(Ambience.hushed).is_false()
	await _advance()
	assert_bool(Ambience.hushed).is_true()  # Silence under the last line
	assert_str(ward.story_music).is_equal("ending")

func test_the_credits_roll_after_her_last_line_and_name_everyone() -> void:
	await _through_rui()
	assert_int(ward.mode).is_equal(Ward.Mode.CREDITS)
	assert_bool(ward.credits.visible).is_true()
	assert_bool(Ambience.hushed).is_false()
	for credit: String in ["Toby Clarke", "SIL Open Font License", "Kenney", "CC0", "Godot"]:
		assert_str(ward.credits.text()).contains(credit)
	await runner.simulate_frames(int(CreditsRoll.SECONDS * 60) + 2)
	await _wait_for_blink()
	assert_int(ward.mode).is_equal(Ward.Mode.ROAM)
	assert_bool(ward.camera_rig.hold).is_false()
	assert_str(ward.story_music).is_equal("")

func test_the_credits_skip_and_never_roll_again() -> void:
	await _through_rui()
	assert_int(ward.mode).is_equal(Ward.Mode.CREDITS)
	await runner.simulate_frames(30)
	await _press("act")
	await _wait_for_blink()
	assert_int(ward.mode).is_equal(Ward.Mode.ROAM)
	assert_bool(GameState.flag("ending_seen")).is_true()
	await _through_rui()
	assert_int(ward.mode).is_not_equal(Ward.Mode.CREDITS)
