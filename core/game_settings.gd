class_name GameSettings
extends RefCounted
# The player's settings, kept in their own file outside the save so a new game keeps them: music, effects and
# ambience volumes, the quality preset, the retro filter, the terminal's CRT, how hard the pad rumbles and the
# assists (easy reel, simple steering, brisk walk). The ward loads them at start and applies them (Ward.apply_settings);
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

var path := DEFAULT_PATH
var music := VOLUME_STEPS
var effects := VOLUME_STEPS
var ambience := VOLUME_STEPS
var voice := VOLUME_STEPS
var quality := QUALITY_AUTO
var retro_filter := false
var crt := 1
var rumble := RUMBLE_NORMAL
var easy_reel := false  # The line never snaps, and a fish's tell shows for longer
var simple_steering := false  # The barge drifts where the stick points instead of steering like a boat
var brisk_walk := false  # On foot at the old 3.4 m/s instead of 2.2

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
	settings.crt = clampi(int(file.get_value("display", "crt", 1)), 0, CRT_SCAN_ALPHAS.size() - 1)
	settings.easy_reel = bool(file.get_value("controls", "easy_reel", false))
	settings.simple_steering = bool(file.get_value("controls", "simple_steering", false))
	settings.brisk_walk = bool(file.get_value("controls", "brisk_walk", false))
	settings.rumble = clampi(int(file.get_value("controls", "rumble", RUMBLE_NORMAL)), 0, RUMBLE_NAMES.size() - 1)
	return settings

func save() -> void:
	var file := ConfigFile.new()
	file.set_value("audio", "music", music)
	file.set_value("audio", "effects", effects)
	file.set_value("audio", "ambience", ambience)
	file.set_value("audio", "voice", voice)
	file.set_value("display", "quality", quality)
	file.set_value("display", "retro_filter", retro_filter)
	file.set_value("display", "crt", crt)
	file.set_value("controls", "rumble", rumble)
	file.set_value("controls", "easy_reel", easy_reel)
	file.set_value("controls", "simple_steering", simple_steering)
	file.set_value("controls", "brisk_walk", brisk_walk)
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

static func uses_deck_preset(chosen_quality: String, on_a_deck_screen: bool) -> bool:
	match chosen_quality:
		QUALITY_DECK:
			return true
		QUALITY_HIGH:
			return false
	return on_a_deck_screen
