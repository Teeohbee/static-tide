extends GdUnitTestSuite
# The 3D is drawn at no more than 1440 lines and scaled up, so a 4K TV doesn't cost eight times the Deck's pixels

func test_screens_up_to_1440_lines_draw_3d_at_full_resolution() -> void:
	assert_float(DisplayScaling.render_scale_3d_for_window_height(800)).is_equal(1.0)  # Steam Deck
	assert_float(DisplayScaling.render_scale_3d_for_window_height(1080)).is_equal(1.0)
	assert_float(DisplayScaling.render_scale_3d_for_window_height(1440)).is_equal(1.0)

func test_a_4k_screen_draws_3d_at_1440_lines() -> void:
	assert_float(DisplayScaling.render_scale_3d_for_window_height(2160)).is_equal_approx(1440.0 / 2160.0, 0.0001)

func test_a_tiny_window_never_scales_up_past_full_resolution() -> void:
	assert_float(DisplayScaling.render_scale_3d_for_window_height(0)).is_equal(1.0)

func test_fsr_is_used_only_when_scaling_up() -> void:
	assert_int(DisplayScaling.scaling_mode_for_render_scale(1440.0 / 2160.0)).is_equal(Viewport.SCALING_3D_MODE_FSR)
	# At full resolution FSR would still sharpen; bilinear at 1.0 leaves the Deck's image alone
	assert_int(DisplayScaling.scaling_mode_for_render_scale(1.0)).is_equal(Viewport.SCALING_3D_MODE_BILINEAR)

func test_the_root_viewport_draws_3d_at_the_scale_for_its_window() -> void:
	var root_viewport := get_tree().root
	var expected_scale := DisplayScaling.render_scale_3d_for_window_height(DisplayServer.window_get_size().y)
	assert_float(root_viewport.scaling_3d_scale).is_equal_approx(expected_scale, 0.0001)
	assert_int(root_viewport.scaling_3d_mode).is_equal(DisplayScaling.scaling_mode_for_render_scale(expected_scale))
