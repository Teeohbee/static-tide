class_name Cues
extends RefCounted
# What a player with the sound and rumble off sees for each cue the slice plays. No nodes.

# Interface clicks and footsteps tell you nothing the picture doesn't, so only news is listed
const NOT_NEWS: Array[String] = ["ui_move", "ui_select", "menu_open", "menu_close", "voice", "footstep", "footstep_dry", "swell", "sonar_ping", "fish_flop", "door", "line_zing"]
# Where it's played, then what shows it. "" for nothing.
const SHOWN := {
	"core/ambience.gd": {"thunder": "a flash"},
	"core/audio.gd": {"hull_bump": "a splash, and the tug stops"},
	"home/home.gd": {"gift": "their thanks", "returned": "their thanks"},
	"home/home_delivery_mode.gd": {"drone_drops": "what you ordered, in place of the parcel"},
	"home/home_signs_mode.gd": {"sign_lights": "the sign"},
	"home/home_stall_menu.gd": {"sell": "the credits"},
	"night/night_out.gd": {
		"cast_plop": "the hook goes in", "hook_thunk": "the sonar", "hook": "the sonar", "strain": "the LOAD dial", "load_free": "the tug rocks, and the sonar",
		"hull_bump": "the tug rocks, or what's said", "line_hit": "what's said", "load_bump": "what's said", "load_scrape": "what's said",
		"land_splash": "the catch", "haul_land": "the catch", "sell": "the card", "gift": "the card"},
	"ui/choice_menu.gd": {"ui_deny": "the row's grey, and why is under the list"},
	"world/menus/remap_menu.gd": {"ui_deny": "what's said"},
	"world/menus/shop_menu.gd": {"buy": "the credits"},
	"world/zone.gd": {"neon_buzz": "the lamps", "hull_bump": "a splash, and the tug stops"},
}
# Only the old game plays these
const OLD_GAME: Array[String] = ["roam", "fish", "dock", "terminal", "log", "cold_open", "gift", "bait", "tank", "rui", "hex", "ship_log", "log_page", "catch_card", "fishing_hud", "credits"]

static func all_silent() -> Array[String]:
	var silent: Array[String] = []
	for folder: String in ["home", "night", "ui", "world/menus", "world/modes"]:
		for file in DirAccess.get_files_at("res://" + folder):
			if file.ends_with(".gd") and not OLD_GAME.any(func(old: String) -> bool: return file.begins_with(old)):
				silent.append_array(silent_in("%s/%s" % [folder, file]))
	for file: String in ["core/ambience.gd", "core/audio.gd", "world/zone.gd", "world/menu_host.gd"]:
		silent.append_array(silent_in(file))
	return silent

static func silent_in(file: String) -> Array[String]:
	return silent_among(played_in(FileAccess.get_file_as_string("res://" + file)), file)

# News nothing on the screen shows, or that nobody has said how it's shown
static func silent_among(cues: Array[String], file: String) -> Array[String]:
	var silent: Array[String] = []
	for cue in cues:
		if cue not in NOT_NEWS and SHOWN.get(file, {}).get(cue, "") == "":
			silent.append("%s in %s" % [cue, file])
	return silent

static func played_in(source: String) -> Array[String]:
	var cues: Array[String] = []
	for played in RegEx.create_from_string("(?m)^(?!func).*?(?:play_cue|Haptics\\.play|Haptics\\.hold)\\((.*)$").search_all(source):
		for cue in RegEx.create_from_string("\"([a-z_0-9]+)\"").search_all(played.get_string(1)):
			if (Audio.CUES.has(cue.get_string(1)) or Haptics.CUES.has(cue.get_string(1))) and cue.get_string(1) not in cues:
				cues.append(cue.get_string(1))
	return cues
