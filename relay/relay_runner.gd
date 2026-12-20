class_name RelayRunner
extends RefCounted
# Steps through one relay script (a call or a text exchange, from RelayScripts) and hands back one event at a
# time. Pure: no scene tree, no GameState. Whatever shows the events (the RELAY terminal app) also applies any
# "do" actions itself. Ported from Deadcast's scenes/relay/RelayRunner.gd.
#
# Step kinds:
#   {"say": "text"}                       a line, spoken by the script's contact (or by "who" when the step
#                                         names one)
#   {"attach": "text"}                    a case file or similar, shown as an attachment
#   {"replies": [{"text", "then"}], "silent": [...]}
#                                         the player picks a reply; "silent" adds SAY_NOTHING as the last option
#   {"do": "action_id", ...}              a game effect, see RelayScripts.ACTIONS; any other fields go with it
#                                         (open_job names its "job")
# Any step may carry "only_if": flag_name and "is": bool, and is skipped unless flags[flag_name] == is.

const EVENT_SAY := "say"
const EVENT_ATTACH := "attach"
const EVENT_REPLIES := "replies"
const EVENT_DO := "do"
const EVENT_END := "end"

const SAY_NOTHING := "…say nothing"
const SILENCE_IN_TRANSCRIPT := "…"
const PLAYER := "you"

var script_id: String
var contact: String
# Every line said, in order: {"who", "text"}, plus "attachment": true on attachments.
var transcript: Array[Dictionary] = []
# Every "do" action reached, in order, and its whole event: {"kind": EVENT_DO, "action", plus the step's fields}.
var actions_taken: Array[String] = []
var action_events: Array[Dictionary] = []

var _flags: Dictionary
var _values: Dictionary
# Each frame is {"steps": Array, "next_index": int}. Choosing a reply pushes its branch as a new frame, and when a
# frame runs out the runner carries on from the frame below it, so a branch rejoins the script where it left.
var _frames: Array[Dictionary] = []
var _open_replies_step: Dictionary = {}
var _finished := false

func _init(relay_script: Dictionary, flags: Dictionary = {}, values: Dictionary = {}) -> void:
	script_id = relay_script.get("id", "")
	contact = relay_script.get("contact", "")
	_flags = flags
	_values = values
	_frames.append({"steps": relay_script.get("steps", []), "next_index": 0})

func is_finished() -> bool:
	return _finished

func is_waiting_for_reply() -> bool:
	return not _open_replies_step.is_empty()

func next_event() -> Dictionary:
	if is_waiting_for_reply():
		return _replies_event(_open_replies_step)
	while true:
		var step := _take_next_step()
		if step.is_empty():
			_finished = true
			return {"kind": EVENT_END}
		if not _step_applies(step):
			continue
		if step.has("say"):
			var spoken_line := {"who": step.get("who", contact), "text": _fill_values(step.say)}
			transcript.append(spoken_line)
			return {"kind": EVENT_SAY, "who": spoken_line.who, "text": spoken_line.text}
		if step.has("attach"):
			var attachment := {"who": step.get("who", contact), "text": _fill_values(step.attach), "attachment": true}
			transcript.append(attachment)
			return {"kind": EVENT_ATTACH, "who": attachment.who, "text": attachment.text}
		if step.has("replies"):
			_open_replies_step = step
			return _replies_event(step)
		if step.has("do"):
			actions_taken.append(step.do)
			var action_event := step.duplicate()
			for test_field: String in ["do", "only_if", "is"]:
				action_event.erase(test_field)
			action_event.kind = EVENT_DO
			action_event.action = step.do
			action_events.append(action_event)
			return action_event
		push_error("RelayRunner: %s has a step with no known kind: %s" % [script_id, step])
	return {"kind": EVENT_END}

# Picks a reply from the open replies; the index counts SAY_NOTHING last.
func choose(option_index: int) -> void:
	if not is_waiting_for_reply():
		push_error("RelayRunner: %s choose() with no replies open" % script_id)
		return
	var step := _open_replies_step
	var options: Array = step.replies
	var chose_an_option := option_index >= 0 and option_index < options.size()
	var chose_to_say_nothing := option_index == options.size() and step.has("silent")
	if not chose_an_option and not chose_to_say_nothing:
		# The replies stay open, so a bad index from the screen can't skip the player's answer
		push_error("RelayRunner: %s reply %d out of range" % [script_id, option_index])
		return
	_open_replies_step = {}
	if chose_an_option:
		var chosen_option: Dictionary = options[option_index]
		transcript.append({"who": PLAYER, "text": chosen_option.text})
		_frames.append({"steps": chosen_option.get("then", []), "next_index": 0})
	else:
		transcript.append({"who": PLAYER, "text": SILENCE_IN_TRANSCRIPT})
		_frames.append({"steps": step.silent, "next_index": 0})

# Plays the rest of the script as if the player never answered: every open reply takes its silent branch. Used for
# missed calls and unanswered texts.
func run_to_end_without_replies() -> void:
	while not _finished:
		var event := next_event()
		if event.kind != EVENT_REPLIES:
			continue
		if not _open_replies_step.has("silent"):
			push_error("RelayRunner: %s has replies without a silent branch, so it can't play unanswered" % script_id)
			_finished = true
			return
		var say_nothing_index: int = _open_replies_step.replies.size()
		choose(say_nothing_index)

func _take_next_step() -> Dictionary:
	while not _frames.is_empty():
		var frame: Dictionary = _frames.back()
		var frame_steps: Array = frame.steps
		var next_index: int = frame.next_index
		if next_index < frame_steps.size():
			var step: Dictionary = frame_steps[next_index]
			frame.next_index = next_index + 1
			return step
		_frames.pop_back()
	return {}

func _step_applies(step: Dictionary) -> bool:
	if not step.has("only_if"):
		return true
	return bool(_flags.get(step.only_if, false)) == bool(step.get("is", true))

func _replies_event(step: Dictionary) -> Dictionary:
	var options: Array[String] = []
	for option: Dictionary in step.replies:
		options.append(option.text)
	if step.has("silent"):
		options.append(SAY_NOTHING)
	return {"kind": EVENT_REPLIES, "options": options}

func _fill_values(text: String) -> String:
	return text.format(_values)
