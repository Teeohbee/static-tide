class_name RelayScripts
extends RefCounted
# Everything said over the relay: calls and text exchanges, loaded from data/relay/ for RelayRunner (step format
# documented there). Ported from Deadcast's scenes/relay/RelayScripts.gd, where the scripts were GDScript
# dictionaries; here they are data, and this class keeps only the vocabulary the rules depend on.
#
# Each script has:
#   id        unique, stored in the save once played
#   contact   who it's from (a key of the data file's "contacts")
#   channel   CHANNEL_CALL rings and takes the screen; CHANNEL_TEXT lands in the RELAY thread
#   trigger   when RelayDirector offers it: {"moment": TRIGGER_*, plus the conditions RelayDirector reads}
#   forced    optional; a forced call can't be let ring or backed out of, and replays on Continue until it has
#             been heard to the end
#   steps     the lines

# The game plays Static Tide's own lines (data/relay/static_tide_scripts.json). Deadcast's lines stay as data
# for the relay rules' tests: they're another game's cast, so they never play in this one.
const GAME_DATA_PATH := "res://data/relay/static_tide_scripts.json"
const DEADCAST_DATA_PATH := "res://data/relay/deadcast_scripts.json"

const CHANNEL_CALL := "call"
const CHANNEL_TEXT := "text"
const CHANNELS: Array[String] = [CHANNEL_CALL, CHANNEL_TEXT]

const TRIGGER_NEW_GAME := "new_game"
const TRIGGER_HUB_ARRIVAL := "hub_arrival"
const TRIGGER_TAB_OPENED := "tab_opened"
const TRIGGERS: Array[String] = [TRIGGER_NEW_GAME, TRIGGER_HUB_ARRIVAL, TRIGGER_TAB_OPENED]

# Game effects a "do" step may ask for, applied by whoever runs the script.
#   open_job   {"do": "open_job", "job": job_id}: the job opens in the job book (Marta's calls bring work)
const ACTION_OPEN_JOB := "open_job"
const ACTIONS: Array[String] = [ACTION_OPEN_JOB]

# Flags a step may test with "only_if".
const FLAG_LAST_DIVE_SNAPPED := "last_dive_snapped"
const FLAGS: Array[String] = [FLAG_LAST_DIVE_SNAPPED]

static var data_path := GAME_DATA_PATH
static var _loaded := false
static var _scripts: Array[Dictionary] = []
static var _contacts: Dictionary = {}

# Every script, in the data file's order. RelayDirector offers scripts in this order.
static func all_scripts() -> Array[Dictionary]:
	_load_once()
	return _scripts

# Every contact the relay knows, in the data file's order.
static func contact_ids() -> Array[String]:
	_load_once()
	var ids: Array[String] = []
	for contact_id: String in _contacts:
		ids.append(contact_id)
	return ids

# How a contact appears on the relay: caller_id, speaker, route, and color (a colour name for the terminal's own
# palette, so the data stays free of UI code). Empty for an unknown contact.
static func contact_display(contact_id: String) -> Dictionary:
	_load_once()
	return _contacts.get(contact_id, {})

static func find(script_id: String) -> Dictionary:
	for relay_script in all_scripts():
		if relay_script.id == script_id:
			return relay_script
	return {}

static func is_forced(relay_script: Dictionary) -> bool:
	return relay_script.get("forced", false)

# Switches to another script file (tests use Deadcast's or a fixture), loaded on next use
static func use_file(path: String) -> void:
	data_path = path
	_loaded = false
	_scripts = []
	_contacts = {}

static func _load_once() -> void:
	if _loaded:
		return
	_loaded = true
	var text := FileAccess.get_file_as_string(data_path)
	var parsed: Variant = JSON.parse_string(text)
	if not parsed is Dictionary:
		push_error("RelayScripts: %s isn't a JSON object" % data_path)
		return
	var data: Dictionary = parsed
	_contacts = data.get("contacts", {})
	for relay_script: Dictionary in data.get("scripts", []):
		_scripts.append(relay_script)
