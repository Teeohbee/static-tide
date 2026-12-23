class_name DevErrorLog
extends Logger
# The last few engine and script errors, for a dev note to carry.

const KEEP := 20
const KINDS := ["error", "warning", "script error", "shader error"]

var _entries: Array[Dictionary] = []
var _lock := Mutex.new()  # The engine calls in from any thread

func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, script_backtraces: Array[ScriptBacktrace]) -> void:
	var entry := {
		"kind": KINDS[error_type],
		"message": rationale if rationale != "" else code,
		"at": "%s:%d %s" % [file, line, function],
		"script": _script_line(script_backtraces),
		"times": 1,
	}
	_lock.lock()
	for i in _entries.size():
		if _is_same(_entries[i], entry):
			entry.times = _entries[i].times + 1
			_entries.remove_at(i)
			break
	_entries.append(entry)
	if _entries.size() > KEEP:
		_entries.pop_front()
	_lock.unlock()

func recent() -> Array[Dictionary]:
	_lock.lock()
	var copy := _entries.duplicate(true)
	_lock.unlock()
	return copy

static func _is_same(a: Dictionary, b: Dictionary) -> bool:
	return a.message == b.message and a.at == b.at and a.script == b.script

static func _script_line(backtraces: Array[ScriptBacktrace]) -> String:
	for trace in backtraces:
		if trace.get_frame_count() > 0:
			return "%s:%d %s" % [trace.get_frame_file(0), trace.get_frame_line(0), trace.get_frame_function(0)]
	return ""
