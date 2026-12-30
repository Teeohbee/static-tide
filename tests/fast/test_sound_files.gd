extends GdUnitTestSuite
# The finished sounds in audio/ (ADR 0020)

const FOLDER := "res://audio/"

func _files(ending: String) -> Array[String]:
	var found: Array[String] = []
	for file in DirAccess.get_files_at(FOLDER):
		if file.ends_with(ending):
			found.append(file)
	return found

func test_the_credits_and_licences_are_in_every_export() -> void:
	var notices := _files(".md")
	assert_array(notices).contains(["CREDITS.md", "MuseScore_General-LICENSE.md"])
	var presets := ConfigFile.new()
	presets.load("res://export_presets.cfg")
	for section in presets.get_sections():
		if not presets.has_section_key(section, "include_filter"):
			continue
		var included: PackedStringArray = presets.get_value(section, "include_filter").replace(" ", "").split(",")
		for notice in notices:
			assert_bool(Array(included).any(func(filter: String) -> bool: return ("audio/" + notice).match(filter))).override_failure_message(notice).is_true()

func test_every_sound_is_credited() -> void:
	var filters := RegEx.create_from_string("`([^`]+\\.ogg)`")
	var credited := filters.search_all(FileAccess.get_file_as_string(FOLDER + "CREDITS.md"))
	for file in _files(".ogg"):
		assert_bool(credited.any(func(filter: RegExMatch) -> bool: return file.match(filter.get_string(1)))).override_failure_message(file).is_true()
