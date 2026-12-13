extends Node
# A flushed-per-line breadcrumb trail in user://lifecycle.log: start (with the game version), a heartbeat
# with the current scene, frame stalls, and every step of shutdown. After a hang the last lines show how
# far shutdown got: no "close request" (or "quit from ...", for the game's own Quit) means the game never got
# the quit; "exit_tree" but no "predelete" means it stuck while freeing the other autoloads (Lifecycle is the
# first autoload, so it starts first and is freed last); and so on. Appends across runs, and starts afresh
# once the log grows past MAX_LOG_BYTES. Ported from Deadcast, where it chased a hang on quit from the Steam
# menu.

const HEARTBEAT_SECONDS := 30.0
const STALL_SECONDS := 1.0
const MAX_LOG_BYTES := 200_000

var log_path := "user://lifecycle.log"
var log_file: FileAccess
var seconds_since_heartbeat := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	open_log_file()
	write("---- start pid=%d version=%s godot=%s renderer=%s" % [
		OS.get_process_id(),
		ProjectSettings.get_setting("application/config/version", "?"),
		Engine.get_version_info().string,
		RenderingServer.get_video_adapter_name(),
	])

func _process(delta: float) -> void:
	if delta > STALL_SECONDS:
		write("stall %.1fs scene=%s" % [delta, current_scene_name()])
	seconds_since_heartbeat += delta
	if seconds_since_heartbeat >= HEARTBEAT_SECONDS:
		seconds_since_heartbeat = 0.0
		write("alive scene=%s" % current_scene_name())

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST:
			write("close request scene=%s" % current_scene_name())
		NOTIFICATION_WM_GO_BACK_REQUEST:
			write("go back request")
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			write("focus out")
		NOTIFICATION_APPLICATION_FOCUS_IN:
			write("focus in")
		NOTIFICATION_PREDELETE:
			write("predelete (autoloads freed, engine shutting down)")

func _exit_tree() -> void:
	write("exit_tree (scene tree leaving)")

func current_scene_name() -> String:
	if not is_inside_tree():
		return "-"
	var current_scene := get_tree().current_scene
	if current_scene == null:
		return "-"
	return current_scene.name

# One timestamped line, flushed at once so it survives a hang or a kill.
func write(message: String) -> void:
	if log_file == null:
		return
	var seconds_since_start := Time.get_ticks_msec() / 1000.0
	log_file.store_line("%s  t=%.2f  %s" % [Time.get_datetime_string_from_system(), seconds_since_start, message])
	log_file.flush()

func open_log_file() -> void:
	if FileAccess.file_exists(log_path) and log_file_is_too_big():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(log_path))
	if FileAccess.file_exists(log_path):
		log_file = FileAccess.open(log_path, FileAccess.READ_WRITE)
	else:
		log_file = FileAccess.open(log_path, FileAccess.WRITE)
	if log_file != null:
		log_file.seek_end()

func log_file_is_too_big() -> bool:
	var existing_log := FileAccess.open(log_path, FileAccess.READ)
	if existing_log == null:
		return false
	var too_big := existing_log.get_length() > MAX_LOG_BYTES
	existing_log.close()
	return too_big
