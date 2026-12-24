extends GdUnitTestSuite

func test_the_catch_hangs_from_the_end_of_the_line_however_it_tilts() -> void:
	var end := Vector3(3.0, 2.0, 1.0)
	for tilt: float in [-0.9, 0.0, 0.7]:
		var strop_top := DeckMachine.hung_from(end, tilt) * Vector3(0, SteerHaul.STROP * SalvageModel.SMALLER, 0)
		assert_vector(strop_top).is_equal_approx(end, Vector3.ONE * 0.001)
