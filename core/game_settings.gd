class_name GameSettings
extends RefCounted
# The player's settings, kept in their own file outside the save so a new game keeps them: music, effects and
# ambience volumes, the quality preset, the retro filter, the terminal's CRT, how hard the pad rumbles and the
# assists (easy reel, brisk walk, spot outlines). The ward loads them at start and applies them (Ward.apply_settings);
# SettingsMenu steps them and saves.

const DEFAULT_PATH := "user://settings.cfg"
const VOLUME_STEPS := 5  # 0 (off) to 5 (as mixed)
const SILENT_DB := -80.0
const QUALITY_AUTO := "auto"  # The Deck preset on an 800-line screen or under SteamDeck=1, otherwise high
const QUALITY_DECK := "deck"
const QUALITY_HIGH := "high"
const QUALITIES: Array[String] = [QUALITY_AUTO, QUALITY_DECK, QUALITY_HIGH]
const CRT_SCAN_ALPHAS: Array[float] = [0.0, 0.05, 0.1, 0.16]  # Off, low (Deadcast's), medium, high
const CRT_NAMES: Array[String] = ["OFF", "LOW", "MEDIUM", "HIGH"]
const RUMBLE_NAMES: Array[String] = ["OFF", "LOW", "NORMAL", "STRONG"]  # Haptics.STRENGTH_SCALES
const RUMBLE_NORMAL := 2
const TEXT_SCALES: Array[float] = [1.0, 1.15, 1.3]
const TEXT_SIZE_NAMES: Array[String] = ["100%", "115%", "130%"]
const EFFECTS_FULL := 0
const EFFECTS_REDUCED := 1  # No glitch on cuts, no colour fringe, no grain
const EFFECTS_OFF := 2  # And the cuts are a plain fade and the title ticker stands still
const EFFECT_NAMES: Array[String] = ["FULL", "REDUCED", "OFF"]
const TEXT_SPEEDS: Array[float] = [30.0, 52.0, 110.0, INF]  # Characters a second
const TEXT_SPEED_NAMES: Array[String] = ["SLOW", "NORMAL", "FAST", "INSTANT"]
const TEXT_SPEED_NORMAL := 1
const TEXT_SPEED_INSTANT := 3
const FRAME_CAPS: Array[int] = [30, 40, 60, 0]  # 0 is uncapped
const FRAME_CAP_AUTO := -1  # No cap: vsync, or the Deck's own frame limiter, sets the pace

var path := DEFAULT_PATH
var music := VOLUME_STEPS
var effects := VOLUME_STEPS
var ambience := VOLUME_STEPS
var voice := VOLUME_STEPS
var quality := QUALITY_AUTO
var retro_filter := false
var arcade_look := true  # The old world's, kept so its key survives
var ink_on_people := false
var crt := 1
var rumble := RUMBLE_NORMAL
var easy_reel := false  # The line never snaps, and a fish's tell shows for longer
var brisk_walk := false  # On foot at the old 3.4 m/s instead of 2.2
var spot_outlines := false  # A ring of light round each fishing spot, as well as its landmark
var text_size := 0
var screen_effects := EFFECTS_FULL
var text_speed := TEXT_SPEED_NORMAL
var invert_y := false  # Right stick up looks down
var reel_toggle := false  # A starts and stops reeling instead of being held
var winch_toggle := false  # The same for the winch out hauling
var frame_cap := FRAME_CAP_AUTO
var bindings := {}  # InputRemap.changes(): only what differs from project.godot

static func load_from(settings_path: String) -> GameSettings:
	var settings := GameSettings.new()
	settings.path = settings_path
	var file := ConfigFile.new()
	if file.load(settings_path) != OK:
		return settings
	settings.music = int(file.get_value("audio", "music", VOLUME_STEPS))
	settings.effects = int(file.get_value("audio", "effects", VOLUME_STEPS))
	settings.ambience = int(file.get_value("audio", "ambience", VOLUME_STEPS))
	settings.voice = int(file.get_value("audio", "voice", VOLUME_STEPS))
	settings.quality = str(file.get_value("display", "quality", QUALITY_AUTO))
	if not settings.quality in QUALITIES:
		settings.quality = QUALITY_AUTO
	settings.retro_filter = bool(file.get_value("display", "retro_filter", false))  # The key from before this menu
	settings.arcade_look = bool(file.get_value("display", "arcade_trial", not settings.retro_filter))  # Its key from the trial
	settings.ink_on_people = bool(file.get_value("display", "ink_on_people", false))
	settings.crt = clampi(int(file.get_value("display", "crt", 1)), 0, CRT_SCAN_ALPHAS.size() - 1)
	settings.easy_reel = bool(file.get_value("controls", "easy_reel", false))
	settings.brisk_walk = bool(file.get_value("controls", "brisk_walk", false))
	settings.rumble = clampi(int(file.get_value("controls", "rumble", RUMBLE_NORMAL)), 0, RUMBLE_NAMES.size() - 1)
	settings.invert_y = bool(file.get_value("controls", "invert_y", false))
	settings.reel_toggle = bool(file.get_value("controls", "reel_toggle", false))
	settings.winch_toggle = bool(file.get_value("controls", "winch_toggle", false))
	settings.text_size = clampi(int(file.get_value("display", "text_size", 0)), 0, TEXT_SCALES.size() - 1)
	settings.spot_outlines = bool(file.get_value("display", "spot_outlines", false))
	settings.screen_effects = clampi(int(file.get_value("display", "screen_effects", EFFECTS_FULL)), 0, EFFECT_NAMES.size() - 1)
	settings.text_speed = clampi(int(file.get_value("display", "text_speed", TEXT_SPEED_NORMAL)), 0, TEXT_SPEEDS.size() - 1)
	settings.frame_cap = clampi(int(file.get_value("display", "frame_cap", FRAME_CAP_AUTO)), FRAME_CAP_AUTO, FRAME_CAPS.size() - 1)
	var saved_bindings: Variant = file.get_value("controls", "bindings", {})
	settings.bindings = saved_bindings if saved_bindings is Dictionary else {}
	return settings

func save() -> void:
	var file := ConfigFile.new()
	file.set_value("audio", "music", music)
	file.set_value("audio", "effects", effects)
	file.set_value("audio", "ambience", ambience)
	file.set_value("audio", "voice", voice)
	file.set_value("display", "quality", quality)
	file.set_value("display", "retro_filter", retro_filter)
	file.set_value("display", "arcade_trial", arcade_look)
	file.set_value("display", "ink_on_people", ink_on_people)
	file.set_value("display", "crt", crt)
	file.set_value("controls", "rumble", rumble)
	file.set_value("controls", "easy_reel", easy_reel)
	file.set_value("controls", "brisk_walk", brisk_walk)
	file.set_value("controls", "invert_y", invert_y)
	file.set_value("controls", "reel_toggle", reel_toggle)
	file.set_value("controls", "winch_toggle", winch_toggle)
	file.set_value("controls", "bindings", bindings)
	file.set_value("display", "text_size", text_size)
	file.set_value("display", "spot_outlines", spot_outlines)
	file.set_value("display", "screen_effects", screen_effects)
	file.set_value("display", "text_speed", text_speed)
	file.set_value("display", "frame_cap", frame_cap)
	var error := file.save(path)
	if error != OK:
		push_warning("GameSettings: couldn't save %s (error %d)" % [path, error])

# How far below the mix a volume step puts its bus: none at full, silence at zero
static func volume_offset_db(level: int) -> float:
	if level <= 0:
		return SILENT_DB
	return linear_to_db(float(level) / float(VOLUME_STEPS))

static func next_volume(level: int) -> int:
	return (level + 1) % (VOLUME_STEPS + 1)

static func next_quality(current: String) -> String:
	return QUALITIES[(QUALITIES.find(current) + 1) % QUALITIES.size()]

static func next_crt(level: int) -> int:
	return (level + 1) % CRT_SCAN_ALPHAS.size()

static func next_rumble(level: int) -> int:
	return (level + 1) % RUMBLE_NAMES.size()

# Steps a setting with count values round to its next one; the frame cap's first value is FRAME_CAP_AUTO
static func next_step(value: int, count: int, first := 0) -> int:
	return first + posmod(value - first + 1, count - first)

static func frame_cap_fps(cap: int) -> int:
	return 0 if cap == FRAME_CAP_AUTO else FRAME_CAPS[cap]

static func on_a_deck_screen() -> bool:
	return OS.get_environment("SteamDeck") == "1" or (DisplayServer.screen_get_size().y <= 800 and not OS.has_feature("editor"))

static func uses_deck_preset(chosen_quality: String, is_deck_screen: bool) -> bool:
	match chosen_quality:
		QUALITY_DECK:
			return true
		QUALITY_HIGH:
			return false
	return is_deck_screen
