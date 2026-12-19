extends GdUnitTestSuite
# Every character the game writes can be drawn in every UI font, so nothing shows as an empty box. Only Dela
# Gothic One has Japanese; the others fall back to it. A font missing a character leans on the system's fonts,
# which a SteamOS build can't count on.

const SOURCE_FOLDERS := ["res://core", "res://deduce", "res://dive", "res://fishing", "res://relay", "res://story",
	"res://terminal", "res://ui", "res://world"]
const DATA_FOLDER := "res://data"

func _covers(font: Font, character: int) -> bool:
	if font.has_char(character):
		return true
	for fallback: Font in font.fallbacks:
		if _covers(fallback, character):
			return true
	return false

func _files(folder: String, extension: String) -> Array[String]:
	var found: Array[String] = []
	for file_name in DirAccess.get_files_at(folder):
		if file_name.get_extension() == extension:
			found.append(folder.path_join(file_name))
	for sub_folder in DirAccess.get_directories_at(folder):
		found.append_array(_files(folder.path_join(sub_folder), extension))
	return found

# Characters past ASCII in the game's string literals and data, comments left out
func _characters_the_game_writes() -> String:
	var quoted := RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"")
	var lines: Array[String] = []
	for folder: String in SOURCE_FOLDERS:
		for path in _files(folder, "gd"):
			for line in FileAccess.get_file_as_string(path).split("\n"):
				lines.append(line.get_slice("#", 0))
	for path in _files(DATA_FOLDER, "json"):
		lines.append_array(Array(FileAccess.get_file_as_string(path).split("\n")))
	var characters := ""
	for line in lines:
		for found in quoted.search_all(line):
			for character in found.get_string(1):
				if character.unicode_at(0) > 127 and not characters.contains(character):
					characters += character
	return characters

func test_the_game_writes_japanese_so_this_test_is_looking() -> void:
	assert_str(_characters_the_game_writes()).contains("塩光区")

func test_every_ui_font_can_draw_every_character_the_game_writes() -> void:
	var characters := _characters_the_game_writes()
	for font: Font in [UiKit.DISPLAY_FONT, UiKit.BODY_FONT, UiKit.BOLD_FONT, UiKit.MONO_FONT]:
		var missing := ""
		for character in characters:
			if not _covers(font, character.unicode_at(0)):
				missing += character
		assert_str(missing).override_failure_message("%s can't draw: %s" % [font.resource_path.get_file(), missing]).is_empty()
