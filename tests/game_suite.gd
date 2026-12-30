@abstract
class_name GameSuite
extends GdUnitTestSuite
# Base for suites that touch GameState: each test starts from a fresh game saved somewhere scratch.

var scratch_path := "user://test_save_%d.json" % OS.get_process_id()
var real_path: String
const SCRATCH_SETTINGS_PATH := "user://test_settings_zone.cfg"

func before_test() -> void:
	real_path = GameState.save_file_path
	Zone.settings_path = SCRATCH_SETTINGS_PATH  # So a test that changes a setting never touches the player's
	Zone.cold_open = false  # test_cold_open turns it back on
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SCRATCH_SETTINGS_PATH))
	GameState.save_file_path = scratch_path
	_remove_scratch_saves()
	GameState.reset()

func after_test() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SCRATCH_SETTINGS_PATH))
	Zone.settings_path = GameSettings.DEFAULT_PATH
	Zone.cold_open = true
	UiKit.text_scale = 1.0
	InputRemap.reset()
	_remove_scratch_saves()
	GameState.save_file_path = real_path
	GameState.reset()

# The save and the copies GameState keeps beside it
func _remove_scratch_saves() -> void:
	for path: String in [scratch_path, scratch_path + ".tmp", scratch_path + ".bak", scratch_path.get_basename() + "_previous.json"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

# Suites that play in a zone make sounds; leave none for the audio server to report as leaked at exit (see AudioSettle)
func after() -> void:
	await AudioSettle.silence_and_settle(get_tree())
