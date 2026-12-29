class_name Fleeting
extends RefCounted
# Text that goes away by itself: how long it stays, against how long it takes to read. No nodes.

const WORDS_A_SECOND := 2.5  # 150 a minute
const WIDE := 1280.0
const WELCOME_STAYS := 7.0  # Zone._start_game and after_cold_open
const TOAST_STAYS := 3.5
const FADES := 0.7  # Seconds a title card spends coming and going

static func seconds_to_read(text: String) -> float:
	return Array(text.split(" ", false)).filter(func(word: String) -> bool: return RegEx.create_from_string("\\w").search(word) != null).size() / WORDS_A_SECOND

# {text, stays, needs} for each that goes before it's read
static func too_quick(shown: Array[Dictionary]) -> Array[Dictionary]:
	return shown.filter(func(it: Dictionary) -> bool: return it.stays < it.needs)

static func all() -> Array[Dictionary]:
	var shown: Array[Dictionary] = []
	for text in said_at_sea():
		shown.append(_shown(text, NightHud.stays_for(text)))
	shown.append(_shown(Home.WELCOME, Hud.toast_seconds(Home.WELCOME, WELCOME_STAYS, Hud.toast_text_width(WIDE))))
	return shown

static func of_toast(text: String) -> Dictionary:
	return _shown(text, Hud.toast_seconds(text, TOAST_STAYS, Hud.toast_text_width(WIDE)))

static func _shown(text: String, stays: float) -> Dictionary:
	return {"text": text, "stays": stays, "needs": seconds_to_read(text)}

# Every string the night says over its hint
static func said_at_sea() -> Array[String]:
	return said_in(FileAccess.get_file_as_string("res://night/night_out.gd"))

static func said_in(source: String) -> Array[String]:
	var said: Array[String] = []
	for line in RegEx.create_from_string("hud\\.say\\((.*)\\)").search_all(source):
		for text in RegEx.create_from_string("\"([^\"]*)\"").search_all(line.get_string(1)):
			if text.get_string(1) != "":
				said.append(text.get_string(1).replace("%d", "3"))
	return said
