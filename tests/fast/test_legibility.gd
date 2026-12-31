extends GdUnitTestSuite

const PAPER := Color(0.03, 0.03, 0.05)

# Letters as plain blocks, 3 wide with 3 between
func _picture(ink: Color, tall := 14, letters := 6) -> Image:
	var picture := _blank()
	for i in letters:
		picture.fill_rect(Rect2i(20 + i * 6, 30, 3, tall), ink)
	return picture

func _blank() -> Image:
	var picture := Image.create_empty(200, 100, false, Image.FORMAT_RGB8)
	picture.fill(PAPER)
	return picture

func test_a_line_is_found_where_it_is_with_its_height() -> void:
	var lines := Legibility.lines(_picture(Color.WHITE), _blank())
	assert_int(lines.size()).is_equal(1)
	assert_that(lines[0].at).is_equal(Rect2i(20, 30, 33, 14))
	assert_float(lines[0].letters).is_equal(14.0)
	assert_bool(Legibility.is_readable(lines[0])).is_true()

func test_no_letters_means_no_lines() -> void:
	assert_array(Legibility.lines(_blank(), _blank())).is_empty()

func test_grey_on_grey_fails() -> void:
	assert_bool(Legibility.is_readable(Legibility.lines(_picture(Color(0.09, 0.09, 0.11)), _blank())[0])).is_false()

func test_tiny_letters_that_run_together_still_count() -> void:
	var whole := _blank()
	whole.fill_rect(Rect2i(20, 30, 30, 6), Color.WHITE)
	assert_float(Legibility.lines(whole, _blank())[0].letters).is_less(Legibility.SMALLEST)

func test_a_dot_by_itself_isnt_a_line() -> void:
	var whole := _blank()
	whole.fill_rect(Rect2i(20, 30, 3, 3), Color.WHITE)
	assert_array(Legibility.lines(whole, _blank())).is_empty()

func test_large_letters_need_less_contrast() -> void:
	var grey := Color(0.42, 0.42, 0.42)
	assert_bool(Legibility.is_readable(Legibility.lines(_picture(grey, 10), _blank())[0])).is_false()
	assert_bool(Legibility.is_readable(Legibility.lines(_picture(grey, 20), _blank())[0])).is_true()

func test_one_letter_lost_over_a_bright_sign_fails_the_line() -> void:
	var bare := _blank()
	bare.fill_rect(Rect2i(30, 20, 10, 40), Color(0.9, 0.9, 0.8))
	var whole := bare.duplicate() as Image
	for i in 6:
		whole.fill_rect(Rect2i(20 + i * 6, 30, 3, 14), Color.WHITE)
	var lines := Legibility.lines(whole, bare)
	assert_int(lines.size()).is_equal(1)
	assert_float(lines[0].contrast).is_less(1.5)

func test_a_far_off_word_is_a_line_of_its_own() -> void:
	var whole := _picture(Color.WHITE)
	whole.fill_rect(Rect2i(150, 30, 3, 14), Color.WHITE)
	whole.fill_rect(Rect2i(20, 60, 3, 14), Color.WHITE)
	assert_int(Legibility.lines(whole, _blank()).size()).is_equal(3)

func test_contrast_is_the_web_standards() -> void:
	assert_float(Legibility.contrast(Color.WHITE, Color.BLACK)).is_equal_approx(21.0, 0.01)
	assert_float(Legibility.contrast(Color8(119, 119, 119), Color.WHITE)).is_equal_approx(4.48, 0.01)

func test_a_trail_too_faint_to_see_isnt_a_letter() -> void:
	var whole := _picture(Color.WHITE)
	whole.fill_rect(Rect2i(26, 18, 3, 12), PAPER + Color8(2, 2, 2, 0))
	var lines := Legibility.lines(whole, _blank())
	assert_int(lines.size()).is_equal(1)
	assert_that(lines[0].at).is_equal(Rect2i(20, 30, 33, 14))

func test_letters_just_strong_enough_to_show_are_still_found_faint() -> void:
	var lines := Legibility.lines(_picture(PAPER + Color8(4, 4, 4, 0)), _blank())
	assert_int(lines.size()).is_equal(1)
	assert_bool(Legibility.is_readable(lines[0])).is_false()
