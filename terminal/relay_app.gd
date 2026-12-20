class_name RelayApp
extends RefCounted
# The terminal's RELAY app: calls and texts from the ward. Opening it is the moment the relay checks in (Deadcast's
# hub arrival, plus the app's own tab): every call then text due is queued and played in turn, one line per act
# press, with replies picked by moving and act. A finished script is reported through played, so whoever owns the
# save marks it. Rules only, no nodes: RelayView draws it and TerminalMode feeds it the pad.
#
# A forced call can't be left. Leaving any other script plays the rest of it unanswered (RelayRunner's missed call),
# so it isn't offered again.

signal played(script_id: String)
signal job_offered(job_id: String)  # A call's open_job step was reached, heard or missed

enum Screen { READING, REPLYING, NOTHING_NEW }

const TAB_ID := "relay"

var queue: Array[Dictionary] = []  # Scripts still to play this visit, the current one first
var runner: RelayRunner
var lines: Array[Dictionary] = []  # The current script's lines so far: {who, text}
var options: Array[String] = []  # Replies on offer while REPLYING
var selected := 0
var screen := Screen.NOTHING_NEW

var flags: Dictionary  # For steps that ask "only_if" (RelayScripts.FLAGS)
var _actions_handed_out := 0  # How many of the runner's action events have gone out

# Queues what's due; nothing plays until start(), so whoever listens to played can connect first
func _init(relay_state: RelayState, relay_scripts: Array[Dictionary], relay_flags: Dictionary = {}) -> void:
	flags = relay_flags
	var director := RelayDirector.new(relay_state, relay_scripts)
	for moment: String in [RelayScripts.TRIGGER_HUB_ARRIVAL, RelayScripts.TRIGGER_TAB_OPENED]:
		var incoming_call := director.due_call(moment, TAB_ID)
		if not incoming_call.is_empty() and not incoming_call in queue:
			queue.append(incoming_call)
	for moment: String in [RelayScripts.TRIGGER_HUB_ARRIVAL, RelayScripts.TRIGGER_TAB_OPENED]:
		for text in director.due_texts(moment, TAB_ID):
			if not text in queue:
				queue.append(text)

func start() -> void:
	_start_next()

func current_script_id() -> String:
	return queue[0].id if not queue.is_empty() else ""

func contact_display() -> Dictionary:
	return RelayScripts.contact_display(queue[0].contact) if not queue.is_empty() else {}

func can_leave() -> bool:
	return queue.is_empty() or not RelayScripts.is_forced(queue[0])

func move(step: int) -> void:
	if screen == Screen.REPLYING:
		selected = clampi(selected + step, 0, options.size() - 1)

func press_act() -> void:
	match screen:
		Screen.READING:
			_show_next_event()
		Screen.REPLYING:
			runner.choose(selected)
			_sync_lines()
			_show_next_event()

# Leaving mid-script: whatever's left plays unanswered, so it counts as heard
func leave() -> void:
	if not can_leave() or queue.is_empty():
		return
	runner.run_to_end_without_replies()
	_hand_out_actions()
	played.emit(current_script_id())
	queue.clear()
	screen = Screen.NOTHING_NEW

func _start_next() -> void:
	lines = []
	options = []
	if queue.is_empty():
		screen = Screen.NOTHING_NEW
		return
	runner = RelayRunner.new(queue[0], flags)
	_actions_handed_out = 0
	screen = Screen.READING
	_show_next_event()

func _show_next_event() -> void:
	var event := runner.next_event()
	while event.kind == RelayRunner.EVENT_DO:
		event = runner.next_event()
	_hand_out_actions()
	_sync_lines()
	match event.kind:
		RelayRunner.EVENT_REPLIES:
			options.assign(event.options)
			selected = 0
			screen = Screen.REPLYING
		RelayRunner.EVENT_END:
			played.emit(current_script_id())
			queue.pop_front()
			_start_next()
		_:
			screen = Screen.READING

func _hand_out_actions() -> void:
	while _actions_handed_out < runner.action_events.size():
		var action_event: Dictionary = runner.action_events[_actions_handed_out]
		_actions_handed_out += 1
		if action_event.action == RelayScripts.ACTION_OPEN_JOB:
			job_offered.emit(action_event.get("job", ""))

func _sync_lines() -> void:
	lines = runner.transcript.duplicate()
