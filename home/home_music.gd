class_name HomeMusic
extends RefCounted
# Which piece of music Home has got to (Music plays it): the title, the opening, which can be cut short, and then the groove,
# three times round between rests. HomeMix says what is in it

enum Place { TITLE, OPENING, CARD, HOME, AWAY }  # AWAY while she's setting off or coming in

const BEAT := 60.0 / 78.0  # The groove's
const ROUND := 64.0 * BEAT  # Once through it
const ROUNDS := 3
const RESTS := Vector2(45.0, 90.0)  # Seconds of quiet after them
const TWO_BARS := 8.0 * BEAT  # Of piano by itself, before the groove on the first morning back
const DUSK_TAKES := 16.0 * BEAT  # For the day's music to give way to the evening's
const RISES := {"opening_end": 0.03}  # Seconds
const FALLS := {"title": 1.0, "opening": 0.3, "home": 4.0 * BEAT}
const FALLS_OTHERWISE := 1.5

var piece := ""
var returned: Array[String] = []  # What's back with its owner
var lit: Array[String] = []  # The signs that are on
var is_everything_home := false  # For the visit it came true in
var is_evening := false
var is_first_morning := false  # Until its two bars begin
var rng := RandomNumberGenerator.new()

var _parts: Array[String] = []  # What was back when the groove last came round
var _has_the_tune := false
var _evening := 0.0
var _played := 0.0  # Seconds since the groove began
var _rests_for := 0.0
var _alone_for := 0.0  # Seconds of the two bars left

# Call it every frame. is_sounding is whether any music still is, so nothing cuts in on something ringing out
func step(place: Place, delta: float, is_sounding: bool) -> String:
	match place:
		Place.TITLE:
			piece = "title"
			_rests_for = 0.0
		Place.OPENING:
			piece = "opening"
		Place.CARD:
			piece = "opening_end"
		Place.HOME:
			_at_home(delta, is_sounding)
		Place.AWAY:
			piece = ""
	return piece

func _at_home(delta: float, is_sounding: bool) -> void:
	if piece == "home" and is_sounding:
		var came_round := floori((_played + delta) / ROUND) > floori(_played / ROUND)
		_played += delta
		if came_round:
			_take_the_parts()
		_evening = move_toward(_evening, float(is_evening), delta / DUSK_TAKES)
		if _played >= ROUNDS * ROUND - FALLS.home:
			piece = ""
			_rests_for = rng.randf_range(RESTS.x, RESTS.y)
		return
	if piece == "morning" and is_sounding:
		_alone_for -= delta
		if _alone_for <= 0.0:
			_begin()
		return
	if piece == "title":
		piece = ""
	if is_sounding:
		return
	piece = ""
	_rests_for -= delta
	if _rests_for > 0.0:
		return
	if is_first_morning:
		is_first_morning = false
		piece = "morning"
		_alone_for = TWO_BARS
	else:
		_begin()

func _begin() -> void:
	piece = "home"
	_played = 0.0
	_take_the_parts()
	_evening = float(is_evening)

func _take_the_parts() -> void:
	_parts = returned
	_has_the_tune = is_everything_home

# How loud each of the piece's layers is, in Music.PIECES' order
func layers() -> Array[float]:
	if piece in ["home", "morning"]:
		return HomeMix.layers(_parts, lit, _evening, _has_the_tune)
	return []

static func falls_in(was: String, now: String) -> float:
	if was == "home" and now != "":
		return FALLS_OTHERWISE
	return FALLS.get(was, FALLS_OTHERWISE)
