extends GameSuite

const SYMBOLS := ["☆", "★", "♥", "♡"]

func _scripts_under(dir: String) -> Array:
	var found := []
	for file in DirAccess.get_files_at(dir):
		if file.ends_with(".gd"):
			found.append(dir.path_join(file))
	for sub in DirAccess.get_directories_at(dir):
		found.append_array(_scripts_under(dir.path_join(sub)))
	return found

func test_no_menu_or_hud_string_spells_stars_or_hearts_as_characters() -> void:
	for dir: String in ["res://ui", "res://world", "res://core", "res://home", "res://night"]:
		for path: String in _scripts_under(dir):
			var text := FileAccess.get_file_as_string(path)
			for symbol: String in SYMBOLS:
				assert_bool(text.contains(symbol)).override_failure_message("%s has %s" % [path, symbol]).is_false()
