extends GdUnitTestSuite
# The perf probe's sums: frame rate from frame times, the 1% low, draw calls, VRAM and the Deck budget.

func _steady(frames: int, seconds: float) -> PerfStats:
	var stats := PerfStats.new()
	for i in frames:
		stats.add(seconds, 100, 0)
	return stats

func test_the_average_frame_rate_is_frames_over_time() -> void:
	var stats := PerfStats.new()
	stats.add(0.010, 0, 0)
	stats.add(0.030, 0, 0)
	assert_float(stats.average_fps()).is_equal_approx(50.0, 0.001)

func test_the_one_percent_low_is_the_rate_of_the_slowest_hundredth_of_frames() -> void:
	var stats := _steady(198, 1.0 / 60.0)
	stats.add(0.050, 100, 0)
	stats.add(0.100, 100, 0)
	assert_float(stats.one_percent_low_fps()).is_equal_approx(1.0 / 0.075, 0.001)

func test_a_short_run_still_has_a_one_percent_low_of_its_worst_frame() -> void:
	var stats := _steady(10, 1.0 / 60.0)
	stats.add(0.040, 100, 0)
	assert_float(stats.one_percent_low_fps()).is_equal_approx(25.0, 0.001)

func test_draw_calls_average_and_vram_peaks() -> void:
	var stats := PerfStats.new()
	stats.add(0.016, 200, 100 * 1024 * 1024)
	stats.add(0.016, 400, 300 * 1024 * 1024)
	stats.add(0.016, 300, 200 * 1024 * 1024)
	assert_float(stats.average_draw_calls()).is_equal_approx(300.0, 0.001)
	assert_float(stats.peak_vram_mb()).is_equal_approx(300.0, 0.001)

func test_triangles_average_and_peak_and_the_time_drawing_averages() -> void:
	var stats := PerfStats.new()
	stats.add(0.016, 0, 0, 100, 1.0, 4.0)
	stats.add(0.016, 0, 0, 300, 2.0, 8.0)
	assert_str(PerfStats.combined([stats]).summary_row("tour")).ends_with(",200,300,1.50,6.00")

func test_nothing_recorded_reads_as_zero() -> void:
	var stats := PerfStats.new()
	assert_float(stats.average_fps()).is_equal(0.0)
	assert_float(stats.one_percent_low_fps()).is_equal(0.0)
	assert_bool(stats.meets(PerfStats.DECK_BUDGET)).is_false()

func test_the_deck_budget_is_forty_average_and_thirty_three_low() -> void:
	assert_bool(_steady(200, 1.0 / 41.0).meets(PerfStats.DECK_BUDGET)).is_true()
	assert_bool(_steady(200, 1.0 / 39.0).meets(PerfStats.DECK_BUDGET)).is_false()
	var hitchy := _steady(198, 1.0 / 60.0)
	hitchy.add(1.0 / 20.0, 100, 0)
	hitchy.add(1.0 / 20.0, 100, 0)
	assert_bool(hitchy.meets(PerfStats.DECK_BUDGET)).is_false()

func test_the_steam_machine_budget_is_sixty_average() -> void:
	assert_bool(_steady(200, 1.0 / 61.0).meets(PerfStats.STEAM_MACHINE_BUDGET)).is_true()
	assert_bool(_steady(200, 1.0 / 55.0).meets(PerfStats.STEAM_MACHINE_BUDGET)).is_false()

func test_combined_legs_pool_every_frame() -> void:
	var sail := _steady(100, 0.010)
	var fish := _steady(100, 0.030)
	var all := PerfStats.combined([sail, fish])
	assert_int(all.frame_count()).is_equal(200)
	assert_float(all.average_fps()).is_equal_approx(50.0, 0.001)

func test_the_summary_row_reads_in_the_csv_order() -> void:
	var stats := _steady(100, 0.020)
	assert_str(stats.summary_row("sail")).is_equal("sail,100,50.0,50.0,100,0.0,0,0,0.00,0.00")

func test_a_view_drawn_once_or_never_costs_a_frame_nothing() -> void:
	var view: SubViewport = auto_free(SubViewport.new())
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	assert_bool(PerfStats.draws_every_frame(view)).is_true()
	for mode: SubViewport.UpdateMode in [SubViewport.UPDATE_ONCE, SubViewport.UPDATE_DISABLED]:
		view.render_target_update_mode = mode
		assert_bool(PerfStats.draws_every_frame(view)).is_false()
