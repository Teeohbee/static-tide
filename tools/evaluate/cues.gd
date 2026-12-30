class_name Cues
extends RefCounted
# What a player with the sound and rumble off sees for each cue the slice plays. No nodes.

# Interface clicks and footsteps tell you nothing the picture doesn't, so only news is listed
const NOT_NEWS: Array[String] = ["ui_move", "ui_select", "menu_open", "menu_close", "voice", "footstep", "footstep_dry", "swell", "sonar_ping", "door"]
# Where it's played, then what shows it. "" for nothing.
const SHOWN := {
	"core/ambience.gd": {"thunder": "a flash"},
	"core/audio.gd": {"hull_bump": "a splash, and the tug stops"},
	"home/home.gd": {"gift": "their thanks", "returned": "their thanks"},
	"home/home_delivery_mode.gd": {"drone_drops": "what you ordered, in place of the parcel"},
	"home/home_signs_mode.gd": {"sign_lights": "the sign"},
	"home/home_stall_menu.gd": {"sell": "the credits"},
	"night/gap_sound.gd": {"gap_tick_left": "arrows under the gap on the sonar", "gap_tick_right": "arrows under the gap on the sonar", "gap_lined_up": "arrows up through the gap on the sonar"},
	"night/night_out.gd": {
		"lower_swing": "the arm", "lower_ratchet": "the drum and the line", "lower_cable": "the drum and the line", "lower_plip": "the hook goes in", "lower_bed": "the sonar",
		"still_hum": "what's said", "still_ready": "the prompt to lower the line",
		"hook": "the sonar", "strain": "the LOAD dial", "load_free": "the tug rocks, and the sonar",
		"gap_groan": "what's said, and crosses on the sonar",
		"load_bump": "what's said", "load_scrape": "what's said",
		"buoy_bell": "the buoy's flash, and a mark at the screen's edge on the way home",
		"haul_land": "the catch", "surface_drips": "the catch"},
	"night/haul_sound.gd": {
		"winch_growl_old": "the lift lever", "winch_growl_rebuilt": "the lift lever", "winch_growl_tram": "the lift lever",
		"winch_click_old": "the drum", "winch_click_rebuilt": "the drum", "winch_click_tram": "the drum",
		"brake_tick": "the lift lever", "brake_whirr": "the drum, and the sonar", "brake_catch": "the lift lever", "brake_catch_soft": "the lift lever",
		"hook_bite": "the sonar", "silt_free": "the tug rocks, and the sonar", "set_down": "what's said",
		"bump": "what's said", "bump_soft": "what's said", "bump_safe": "the INTACT dial", "scrape": "what's said",
		"crack_metal_1": "the INTACT dial", "crack_metal_2": "the INTACT dial", "crack_metal_3": "the INTACT dial", "crack_wood_1": "the INTACT dial", "crack_wood_2": "the INTACT dial", "crack_wood_3": "the INTACT dial", "crack_glass_1": "the INTACT dial", "crack_glass_2": "the INTACT dial", "crack_glass_3": "the INTACT dial",
		"surface_rise": "the sonar", "surface_light": "the catch", "surface_mid": "the catch", "surface_heavy": "the catch",
		"found_salvage": "the card", "found_rui": "the card", "found_hex": "the card", "found_pell": "the card", "found_bo": "the card", "found_yuki": "the card", "found_ines": "the card",
		"found_moon": "the card", "found_bath": "the card", "found_open": "the card", "found_cat": "the card", "found_peach": "the card", "found_swallow": "the card",
		"stow_light": "it on the foredeck", "stow_mid": "it on the foredeck", "stow_heavy": "it on the foredeck",
		"cable_strain": "the LOAD dial", "silt_strain": "the LOAD dial"},
	"ui/choice_menu.gd": {"ui_deny": "the row's grey, and why is under the list"},
	"world/menus/remap_menu.gd": {"ui_deny": "what's said"},
	"world/menus/shop_menu.gd": {"buy": "the credits"},
	"world/zone.gd": {"neon_buzz": "the lamps", "hull_bump": "a splash, and the tug stops"},
}

static func all_silent() -> Array[String]:
	var silent: Array[String] = []
	for folder: String in ["home", "night", "ui", "world/menus", "world/modes"]:
		for file in DirAccess.get_files_at("res://" + folder):
			if file.ends_with(".gd"):
				silent.append_array(silent_in("%s/%s" % [folder, file]))
	for file: String in ["core/ambience.gd", "core/audio.gd", "world/zone.gd", "world/menu_host.gd"]:
		silent.append_array(silent_in(file))
	for file: String in ["night/haul_sound.gd", "night/gap_sound.gd"]:
		silent.append_array(silent_among(named_in(FileAccess.get_file_as_string("res://" + file)), file))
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
	for played in RegEx.create_from_string("(?m)^(?!func).*?(?:play_cue|hold_cue|Haptics\\.play|Haptics\\.hold)\\((.*)$").search_all(source):
		for cue in named_in(played.get_string(1)):
			if cue not in cues:
				cues.append(cue)
	return cues

static func named_in(source: String) -> Array[String]:
	var cues: Array[String] = []
	for cue in RegEx.create_from_string("\"([a-z_0-9]+)\"").search_all(source):
		if (Audio.CUES.has(cue.get_string(1)) or Haptics.CUES.has(cue.get_string(1))) and cue.get_string(1) not in cues:
			cues.append(cue.get_string(1))
	return cues
