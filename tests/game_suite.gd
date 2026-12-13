@abstract
class_name GameSuite
extends GdUnitTestSuite
# Base for suites that touch GameState: each test starts from a fresh game saved somewhere scratch.

var scratch_path := "user://test_save_%d.json" % OS.get_process_id()
var real_path: String
const SCRATCH_SETTINGS_PATH := "user://test_settings_ward.cfg"

func before_test() -> void:
	real_path = GameState.save_file_path
	Ward.settings_path = SCRATCH_SETTINGS_PATH  # So a test that changes a setting never touches the player's
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SCRATCH_SETTINGS_PATH))
	GameState.save_file_path = scratch_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path(scratch_path))
	GameState.reset()

func after_test() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SCRATCH_SETTINGS_PATH))
	Ward.settings_path = GameSettings.DEFAULT_PATH
	DirAccess.remove_absolute(ProjectSettings.globalize_path(scratch_path))
	GameState.save_file_path = real_path
	GameState.reset()

# Ward suites play sounds; leave none for the audio server to report as leaked at exit (see AudioSettle)
func after() -> void:
	await AudioSettle.silence_and_settle(get_tree())
