extends GdUnitTestSuite
# The instruments beside the float while fishing from the bow: drawn from a FishingSession and the screen points
# FishMode hands over, with no 3D of their own.

func _overlay_on(state: FishingSession.State) -> FishingHud:
	var overlay: FishingHud = auto_free(FishingHud.new())
	add_child(overlay)
	var rng := RandomNumberGenerator.new()
	overlay.session = FishingSession.new(FishDb.get_fish("chrome_carp"), 1, rng)
	overlay.session.state = state
	overlay.session.power = 0.5
	overlay.session.tension = 0.85
	overlay.session.distance = 12.0
	overlay.session.fish_dir = 1
	overlay.float_at = Vector2(500, 400)
	overlay.float_on_screen = true
	overlay.aim_at = Vector2(700, 300)
	overlay.visible = true
	return overlay

func test_every_beat_draws() -> void:
	for state: FishingSession.State in [FishingSession.State.CHARGING, FishingSession.State.WAITING, FishingSession.State.BITE,
			FishingSession.State.REELING, FishingSession.State.CAUGHT]:
		var overlay := _overlay_on(state)
		overlay.queue_redraw()
		await await_idle_frame()
		assert_bool(overlay.visible).is_true()

func test_the_tension_reads_teal_then_amber_then_red() -> void:
	assert_object(FishingHud.tension_colour(0.2)).is_equal(UiKit.TEAL)
	assert_object(FishingHud.tension_colour(0.6)).is_equal(UiKit.AMBER)
	assert_object(FishingHud.tension_colour(FishingHud.RED_LINE)).is_equal(UiKit.RED)

func test_the_bait_chip_counts_what_runs_out() -> void:
	assert_str(FishingHud.bait_text("shrimp", 8)).is_equal("SHRIMP  x8")
	assert_str(FishingHud.bait_text("worm", -1)).is_equal("WORMS")

func test_type_is_never_under_18_px() -> void:
	assert_int(FishingHud.LABEL_SIZE).is_greater_equal(18)
	assert_int(FishingHud.NUMBER_SIZE).is_greater_equal(18)
