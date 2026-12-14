class_name RelayDirector
extends RefCounted
# Decides which relay scripts are due at a moment in the game. It reads the game only through a RelayState and
# never changes it: whoever plays a script marks it played. Ported from Deadcast's scenes/relay/RelayDirector.gd,
# which read the GameState autoload directly.
#
# Moments, raised by the screens:
#   TRIGGER_NEW_GAME     the start of a new game
#   TRIGGER_HUB_ARRIVAL  the player is back home (after a dive, or on Continue)
#   TRIGGER_TAB_OPENED   a screen is opened, with its id
#
# A new-game script that hasn't played yet is also due at hub arrival, so a game quit mid-call replays the forced
# first call on Continue.

var _state: RelayState
var _scripts: Array[Dictionary]

# relay_scripts is usually RelayScripts.all_scripts(); tests can pass their own. Their order is the order the
# director offers them in.
func _init(relay_state: RelayState, relay_scripts: Array[Dictionary]) -> void:
	_state = relay_state
	_scripts = relay_scripts

# The one call to play now, or {} when none is due. Forced calls come first, then the scripts' order. One call per
# moment at most.
func due_call(moment: String, tab_id: String = "") -> Dictionary:
	var due := _due_scripts(moment, tab_id, RelayScripts.CHANNEL_CALL)
	for relay_script in due:
		if RelayScripts.is_forced(relay_script):
			return relay_script
	if due.is_empty():
		return {}
	return due[0]

# Every text due now, in the scripts' order.
func due_texts(moment: String, tab_id: String = "") -> Array[Dictionary]:
	return _due_scripts(moment, tab_id, RelayScripts.CHANNEL_TEXT)

func _due_scripts(moment: String, tab_id: String, channel: String) -> Array[Dictionary]:
	var due: Array[Dictionary] = []
	for relay_script in _scripts:
		if relay_script.channel != channel:
			continue
		if _state.has_played(relay_script.id):
			continue
		if _trigger_matches(relay_script.trigger, moment, tab_id):
			due.append(relay_script)
	return due

func _trigger_matches(trigger: Dictionary, moment: String, tab_id: String) -> bool:
	match trigger.moment:
		RelayScripts.TRIGGER_NEW_GAME:
			return moment == RelayScripts.TRIGGER_NEW_GAME or moment == RelayScripts.TRIGGER_HUB_ARRIVAL
		RelayScripts.TRIGGER_HUB_ARRIVAL:
			return moment == RelayScripts.TRIGGER_HUB_ARRIVAL and _hub_conditions_met(trigger)
		RelayScripts.TRIGGER_TAB_OPENED:
			return moment == RelayScripts.TRIGGER_TAB_OPENED and tab_id == trigger.get("tab", "")
	return false

# Every condition a hub-arrival trigger names must hold; a condition it leaves out always holds. Numbers from JSON
# arrive as floats, so they are turned into ints before comparing.
func _hub_conditions_met(trigger: Dictionary) -> bool:
	var from_run := int(trigger.get("from_run", 0))
	if _state.run_count() < from_run:
		return false
	var min_pressure := int(trigger.get("min_pressure", 0))
	if _state.pressure_level() < min_pressure:
		return false
	var requires_victory := bool(trigger.get("requires_victory", false))
	if requires_victory and not _state.has_won():
		return false
	if trigger.has("after_flag") and not _state.has_flag(trigger.after_flag):
		return false
	for flag_name: String in trigger.get("after_flags", []):
		if not _state.has_flag(flag_name):
			return false
	if trigger.has("after_fishing_zone") and not _state.has_fished_zone(trigger.after_fishing_zone):
		return false
	if trigger.has("after_script"):
		if not _state.has_played(trigger.after_script):
			return false
		var days_after := int(trigger.get("days_after_script", 0))
		if _state.today() - _state.day_played(trigger.after_script) < days_after:
			return false
	var min_antenna := int(trigger.get("min_antenna", 0))
	if _state.antenna_level() < min_antenna:
		return false
	return true
