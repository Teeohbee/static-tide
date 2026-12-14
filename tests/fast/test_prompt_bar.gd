extends GdUnitTestSuite
# PromptBar keeps its callers' button labels ("A", "RT", "D-PAD") and draws them for the device in hand:
# Steam Deck icons on a pad, keycaps from the input map on a keyboard. Uses the InputGlyphs autoload, and puts
# it back on the keyboard after each test.

var prompt_bar: PromptBar

func before_test() -> void:
	prompt_bar = auto_free(PromptBar.new())
	add_child(prompt_bar)

func after_test() -> void:
	InputGlyphs.set_mode(InputGlyphs.Mode.KEY)

func test_on_a_pad_a_face_button_draws_its_steam_deck_icon() -> void:
	InputGlyphs.set_mode(InputGlyphs.Mode.PAD)
	var glyph: Dictionary = prompt_bar.glyph_for_button("A")
	assert_str(glyph.kind).is_equal("pad_icon")
	assert_object(glyph.icon).is_same(InputGlyphs.pad_icon("A"))

# Every label the game uses has an icon (test_input_glyphs); one that doesn't still shows, as its label
func test_on_a_pad_a_button_without_an_icon_draws_its_label() -> void:
	InputGlyphs.set_mode(InputGlyphs.Mode.PAD)
	var glyph: Dictionary = prompt_bar.glyph_for_button("L4")
	assert_str(glyph.kind).is_equal("pad_label")
	assert_str(glyph.text).is_equal("L4")

func test_on_a_keyboard_a_button_draws_the_keycap_of_its_action() -> void:
	var glyph: Dictionary = prompt_bar.glyph_for_button("A")
	assert_str(glyph.kind).is_equal("keycap")
	assert_str(glyph.text).is_equal("SPACE")

func test_on_a_keyboard_an_unknown_label_draws_as_written() -> void:
	var glyph: Dictionary = prompt_bar.glyph_for_button("HOLD")
	assert_str(glyph.kind).is_equal("keycap")
	assert_str(glyph.text).is_equal("HOLD")

func test_every_glyph_kind_has_a_width() -> void:
	prompt_bar.set_prompts([["A", "Choose"], ["RT", "Reel"], ["D-PAD", "Browse"]])
	var keyboard_width := prompt_bar.total_width()
	InputGlyphs.set_mode(InputGlyphs.Mode.PAD)
	var pad_width := prompt_bar.total_width()
	assert_float(keyboard_width).is_greater(0.0)
	assert_float(pad_width).is_greater(0.0)
	assert_float(keyboard_width).is_not_equal(pad_width)

func test_a_prompt_bar_that_leaves_and_comes_back_still_follows_the_device() -> void:
	var bar: PromptBar = auto_free(PromptBar.new())
	add_child(bar)
	remove_child(bar)
	add_child(bar)
	assert_bool(InputGlyphs.device_changed.is_connected(bar._on_device_changed)).is_true()
