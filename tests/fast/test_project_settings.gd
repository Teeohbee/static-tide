extends GdUnitTestSuite
# Project settings the rest of the game and the shipping layer rely on.

func test_the_build_carries_a_semantic_version_string() -> void:
	var version_string: String = ProjectSettings.get_setting("application/config/version", "")
	var semantic_version_pattern := RegEx.create_from_string("^\\d+\\.\\d+\\.\\d+$")
	assert_object(semantic_version_pattern.search(version_string)) \
		.override_failure_message("application/config/version is '%s', expected MAJOR.MINOR.PATCH" % version_string) \
		.is_not_null()

func test_the_game_opens_at_home() -> void:
	assert_str(str(ProjectSettings.get_setting("application/run/main_scene"))).is_equal(Home.SCENE)

# Godot 4.7.2 drops packed arrays from .tres files when the export converts them to binary
func test_the_export_keeps_text_resources_as_text() -> void:
	assert_bool(ProjectSettings.get_setting("editor/export/convert_text_resources_to_binary", true)).is_false()

func test_the_move_actions_keep_a_firm_deadzone_for_menus_and_the_reel() -> void:
	for action: String in ["move_left", "move_right", "move_up", "move_down"]:
		assert_float(InputMap.action_get_deadzone(action)).override_failure_message(action).is_equal_approx(0.3, 0.0001)

func test_the_dev_notes_are_left_out_of_every_build() -> void:
	var presets := ConfigFile.new()
	assert_int(presets.load("res://export_presets.cfg")).is_equal(OK)
	for section in presets.get_sections():
		if section.ends_with(".options"):
			continue
		assert_str(str(presets.get_value(section, "exclude_filter"))).override_failure_message(section).contains("tools/dev_notes/*")

func test_every_build_ships_the_same_files() -> void:
	var presets := ConfigFile.new()
	assert_int(presets.load("res://export_presets.cfg")).is_equal(OK)
	assert_str(str(presets.get_value("preset.0", "platform"))).is_equal("Linux")
	assert_str(str(presets.get_value("preset.1", "platform", ""))).is_equal("Windows Desktop")
	assert_str(str(presets.get_value("preset.2", "platform", ""))).is_equal("macOS")
	for preset: String in ["preset.1", "preset.2"]:
		for key: String in ["export_filter", "include_filter", "exclude_filter"]:
			assert_str(str(presets.get_value(preset, key))).override_failure_message("%s %s" % [preset, key]).is_equal(str(presets.get_value("preset.0", key)))
