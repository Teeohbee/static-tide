extends GdUnitTestSuite

func test_the_average_and_the_slowest_hundredth_are_told_apart() -> void:
	var frames := HaulFrames.new()
	for i in 99:
		frames.add("sailing", 10.1)
	frames.add("sailing", 50.1)
	assert_float(frames.average_fps("sailing")).is_equal_approx(95.3, 0.5)
	assert_float(frames.low_fps("sailing")).is_equal_approx(20.0, 0.2)

func test_time_asleep_is_not_a_slow_frame() -> void:
	var frames := HaulFrames.new()
	frames.add("sailing", 10.0)
	frames.add("sailing", 60000.0)
	assert_int(frames.frames("sailing")).is_equal(1)

func test_each_part_is_saved_on_its_own_line() -> void:
	var frames := HaulFrames.new()
	frames.path = "user://test_frames/night.csv"
	frames.add("sailing", 20.1)
	frames.add("full sonar", 25.1)
	frames.save()
	var lines := FileAccess.get_file_as_string(frames.path).strip_edges().split("\n")
	assert_int(lines.size()).is_equal(3)
	assert_str(lines[1]).starts_with("sailing,1,")
	assert_str(lines[2]).starts_with("full sonar,1,")
