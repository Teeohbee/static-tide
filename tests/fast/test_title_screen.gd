extends GdUnitTestSuite

func after_test() -> void:
	InputRemap.reset()
	InputGlyphs.set_mode(InputGlyphs.Mode.KEY)

func test_press_to_begin_shows_the_pad_button_act_is_on() -> void:
	InputGlyphs.set_mode(InputGlyphs.Mode.PAD)
	assert_object(TitleScreen.act_glyph().icon).is_same(InputGlyphs.pad_icon("A"))
	InputRemap.bind_pad("act", JOY_BUTTON_LEFT_SHOULDER)
	assert_str(TitleScreen.act_glyph().kind).is_equal("pad_icon")
	InputRemap.reset()
	InputRemap.bind_pad("act", JOY_BUTTON_X)
	assert_str(TitleScreen.act_glyph().kind).is_equal("pad_icon")

func test_press_to_begin_names_a_pad_button_with_no_icon_rather_than_a_key() -> void:
	InputGlyphs.set_mode(InputGlyphs.Mode.PAD)
	for button: int in [JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_LEFT_STICK, JOY_BUTTON_BACK]:
		InputRemap.bind_pad("act", button)
		assert_dict(TitleScreen.act_glyph()).is_equal({"kind": "pad_label", "text": InputRemap.pad_name(button)})
		InputRemap.reset()

func test_press_to_begin_shows_the_key_on_a_keyboard_wherever_the_pad_has_act() -> void:
	InputRemap.bind_pad("act", JOY_BUTTON_RIGHT_SHOULDER)
	assert_dict(TitleScreen.act_glyph()).is_equal({"kind": "keycap", "text": "SPACE"})
