extends GdUnitTestSuite
# The barge's terminal: a screen drawn in its own viewport, in the green terminal look, with its own focus

var screen: TerminalScreen

func before_test() -> void:
	screen = auto_free(TerminalScreen.new())
	add_child(screen)

func test_the_screen_is_drawn_at_the_decks_resolution() -> void:
	assert_that(screen.size).is_equal(TerminalScreen.SCREEN_SIZE)

func test_the_screen_uses_the_terminal_typeface() -> void:
	var font: Font = TerminalStyle.get_theme().get_font("font", "Label")
	assert_str(font.resource_path).is_equal(TerminalStyle.FONT_PATH)

func test_focus_moves_through_the_apps_and_wraps() -> void:
	assert_int(screen.selected).is_equal(0)
	screen.move(1)
	assert_int(screen.selected).is_equal(1)
	screen.move(-2)
	assert_int(screen.selected).is_equal(TerminalScreen.APPS.size() - 1)

func test_an_app_that_isnt_installed_yet_says_so() -> void:
	var first_offline := TerminalScreen.APPS.find_custom(func(app: Dictionary) -> bool: return not app.get("online", false))
	screen.move(first_offline)  # REEL, until K2 moves the reel onto the terminal
	screen.pick()
	assert_str(screen.status_label.text).contains("offline")

func test_the_screen_only_redraws_every_frame_while_in_use() -> void:
	screen.sleep()
	assert_int(screen.render_target_update_mode).is_not_equal(SubViewport.UPDATE_ALWAYS)
	screen.wake()
	assert_int(screen.render_target_update_mode).is_equal(SubViewport.UPDATE_ALWAYS)
