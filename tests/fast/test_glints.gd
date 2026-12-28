extends GdUnitTestSuite

const WATER := Color(0.02, 0.05, 0.07)
const PLAIN := Color(1.0, 0.92, 0.68)
const PINK := Color(1.0, 0.3, 0.74)

func _water_with(colour: Color, tall: int) -> Image:
	var picture := Image.create_empty(60, 60, false, Image.FORMAT_RGB8)
	picture.fill(WATER)
	for i in 3:
		picture.fill_rect(Rect2i(8 + i * 16, 20, 3, tall), colour)
	return picture

func test_a_different_colour_alone_isnt_enough_in_grey() -> void:
	var told := Glints.told_apart([_water_with(PLAIN, 4)], [_water_with(PINK, 4)])
	assert_array(told.filter(func(it: Dictionary) -> bool: return it.eyes == "grey" and it.is_told)).is_empty()

func test_a_bigger_shape_is_told_apart_by_everyone() -> void:
	var told := Glints.told_apart([_water_with(PLAIN, 4)], [_water_with(PINK, 14)])
	assert_int(told.size()).is_equal(Glints.EYES.size())
	assert_bool(told.all(func(it: Dictionary) -> bool: return it.is_told)).is_true()

func test_a_shape_too_dim_to_see_doesnt_count() -> void:
	var told := Glints.told_apart([_water_with(PLAIN, 4)], [_water_with(WATER.lightened(0.05), 14)])
	assert_bool(told.any(func(it: Dictionary) -> bool: return it.is_told)).is_false()

func test_a_faint_shape_says_how_faint() -> void:
	var told := Glints.told_apart([_water_with(PLAIN, 4)], [_water_with(PINK, 14)])
	assert_float(told[-1].contrast).is_equal_approx(Legibility.contrast(PINK, WATER), 0.1)

func test_its_the_worst_moment_that_counts() -> void:
	var told := Glints.told_apart([_water_with(PLAIN, 4), _water_with(PLAIN, 13)], [_water_with(PINK, 14), _water_with(PINK, 14)])
	assert_bool(told.any(func(it: Dictionary) -> bool: return it.is_told)).is_false()

func test_grey_eyes_see_no_colour_and_white_stays_white() -> void:
	var grey := Glints.seen(PINK, "grey")
	assert_float(grey.r).is_equal_approx(grey.b, 0.001)
	for eyes: String in Glints.EYES:
		assert_float(Glints.seen(Color.WHITE, eyes).g).override_failure_message(eyes).is_equal_approx(1.0, 0.01)

func test_whats_in_both_pictures_isnt_a_glint() -> void:
	var plain := _water_with(PLAIN, 4)
	var special := _water_with(PINK, 14)
	for picture: Image in [plain, special]:
		picture.fill_rect(Rect2i(55, 0, 3, 60), PLAIN)
	assert_bool(Glints.told_apart([plain], [special]).all(func(it: Dictionary) -> bool: return it.is_told)).is_true()
