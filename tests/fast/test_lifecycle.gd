extends GdUnitTestSuite
# The Lifecycle breadcrumb log: a start line with the version, flushed writes, appending across runs,
# the size cap, stalls and the heartbeat. Each test writes to its own scratch log, never the real one.

const LIFECYCLE_SCRIPT_PATH := "res://core/lifecycle.gd"

var scratch_log_path := "user://test_lifecycle_%d.log" % OS.get_process_id()

func before_test() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(scratch_log_path))

func after_test() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(scratch_log_path))

func start_a_fresh_lifecycle() -> Node:
	var lifecycle: Node = auto_free(load(LIFECYCLE_SCRIPT_PATH).new())
	lifecycle.log_path = scratch_log_path
	add_child(lifecycle)
	return lifecycle

func read_scratch_log() -> String:
	return FileAccess.get_file_as_string(scratch_log_path)

func test_it_logs_a_start_line_and_flushes_each_write() -> void:
	var lifecycle := start_a_fresh_lifecycle()
	lifecycle.write("hello")
	var log_text := read_scratch_log()
	assert_str(log_text).contains("---- start")
	assert_str(log_text).contains("hello")

func test_the_start_line_carries_the_game_version() -> void:
	start_a_fresh_lifecycle()
	var version_string: String = ProjectSettings.get_setting("application/config/version")
	assert_str(read_scratch_log()).contains("version=%s" % version_string)

func test_it_appends_across_runs() -> void:
	start_a_fresh_lifecycle().write("first run")
	start_a_fresh_lifecycle().write("second run")
	var log_text := read_scratch_log()
	assert_str(log_text).contains("first run")
	assert_str(log_text).contains("second run")

func test_an_oversized_log_is_dropped_at_start() -> void:
	var oversized_log := FileAccess.open(scratch_log_path, FileAccess.WRITE)
	oversized_log.store_string("x".repeat(250_000))
	oversized_log.close()
	start_a_fresh_lifecycle()
	assert_int(read_scratch_log().length()).is_less(10_000)

func test_a_long_frame_is_logged_as_a_stall() -> void:
	var lifecycle := start_a_fresh_lifecycle()
	lifecycle._process(2.5)
	assert_str(read_scratch_log()).contains("stall 2.5s")

func test_a_heartbeat_is_logged_every_thirty_seconds() -> void:
	var lifecycle := start_a_fresh_lifecycle()
	for frame in 29:
		lifecycle._process(1.0)
	assert_str(read_scratch_log()).not_contains("alive")
	lifecycle._process(1.0)
	assert_str(read_scratch_log()).contains("alive")

func test_the_game_runs_lifecycle_as_an_autoload() -> void:
	var autoloaded_lifecycle := get_tree().root.get_node_or_null("Lifecycle")
	assert_object(autoloaded_lifecycle).is_not_null()
	assert_str(autoloaded_lifecycle.get_script().resource_path).is_equal(LIFECYCLE_SCRIPT_PATH)

# First in, last out: it starts before the other autoloads and is freed after them, so it can log a hang in any
func test_lifecycle_is_the_first_autoload() -> void:
	assert_str(get_tree().root.get_child(0).name).is_equal("Lifecycle")
