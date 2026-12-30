class_name NightMusic
extends RefCounted
# Which piece of music the night has got to (Music plays it): heading out, a few notes now and then once it's dark, one
# held note through a haul, and Homeward as day breaks. Its chances are its own, so the night's deal never changes

const HEADING_OUT_LASTS := 66.0
const FRAGMENTS := 12
const FRAGMENT_LASTS := 11.0
const APART := Vector2(20.0, 60.0)  # Seconds of quiet between fragments. It runs on through a haul
const DARK := 0.6  # Of HaulNight.darkness
const BACK_AFTER := 3.0  # Seconds since a haul
const RISES := {"held": 1.5, "homeward": 2.0}  # Seconds
const FALLS := {"held": 0.5}
const FALLS_OTHERWISE := 1.5
const BEAT := 60.0 / 66.0  # Homeward's
# What the held note is at: with the line going down, just hooked, and at the surface
const LOWERING := 0.5
const HOOKED := 0.6
const APART_BY := 5.0  # Cents between its voices at the bed...
const TIGHTENS := 1.2  # ...and how much more at the top
const COMES_IN := 0.08  # Of the way home, for each of Homeward's layers
const HUSHED_DB := {"heading_out": -22.0}  # So still water's heard
const HUSHED_OTHERWISE_DB := -12.0

var piece := ""
var rng := RandomNumberGenerator.new()

var _left := HEADING_OUT_LASTS  # Seconds of what's playing
var _next_in := 0.0  # Seconds to the next fragment, once heading out is over
var _back_in := 0.0
var _last_fragment := 0

func _init(its_seed: int) -> void:
	rng.seed = its_seed
	piece = "heading_out"
	_next_in = rng.randf_range(APART.x, APART.y)

# Call it every frame the night isn't held
func step(night: HaulNight, delta: float) -> String:
	_left -= delta
	if piece != "heading_out":
		_next_in -= delta
	match night.stage:
		HaulNight.Stage.HAULING:
			piece = "held"
			_back_in = BACK_AFTER
		HaulNight.Stage.UP:
			piece = ""
			_back_in = BACK_AFTER
		HaulNight.Stage.HOME:
			piece = "homeward_end" if night.is_homeward else ""
		_:
			_back_in -= delta
			piece = "" if _back_in > 0.0 else "homeward" if night.is_homeward else _out_there(night.darkness())
	return piece

func _out_there(darkness: float) -> String:
	if _left > 0.0 and piece not in ["", "held"]:
		return piece
	if darkness < DARK or _next_in > 0.0:
		return ""
	_last_fragment = (_last_fragment + rng.randi_range(1, FRAGMENTS - 1) - 1) % FRAGMENTS + 1 if _last_fragment > 0 else rng.randi_range(1, FRAGMENTS)
	_left = FRAGMENT_LASTS
	_next_in = FRAGMENT_LASTS + rng.randf_range(APART.x, APART.y)
	return "night_%d" % _last_fragment

# How loud each of the piece's layers is, in Music.PIECES' order
func layers(night: HaulNight) -> Array[float]:
	match piece:
		"held":
			return held_layers(rise(night), night.current.haul.hooked)
		"homeward":
			return homeward_layers(night.daybreak())
	return []

func pitches(night: HaulNight) -> Array[float]:
	if piece == "held":
		return held_pitches(rise(night))
	return []

# 0 on the bed to 1 at the surface
static func rise(night: HaulNight) -> float:
	return clampf(night.current.haul.lift / SteerHaul.DEEP, 0.0, 1.0)

static func held_layers(risen: float, hooked: bool) -> Array[float]:
	var loud := lerpf(HOOKED, 1.0, risen) if hooked else LOWERING
	var dark := loud * (1.0 - risen)
	var bright := loud * risen
	return [dark, bright, dark, bright, loud * risen * risen, dark, bright]

static func held_pitches(risen: float) -> Array[float]:
	var off := APART_BY * (1.0 + TIGHTENS * risen) / 1200.0
	return [pow(2.0, -off), 1.0, pow(2.0, off)]

# Guitar, then piano from a third of the way home, then bass and strings from two
static func homeward_layers(daybreak: float) -> Array[float]:
	return [1.0, smoothstep(0.0, COMES_IN, daybreak - 1.0 / 3.0), smoothstep(0.0, COMES_IN, daybreak - 2.0 / 3.0)]

# How far the music drops back near something still to be found
func hush_db(night: HaulNight, at: Vector2) -> float:
	return HUSHED_DB.get(piece, HUSHED_OTHERWISE_DB) * StillSound.hush(night, at) if night.stage == HaulNight.Stage.SAILING else 0.0

static func falls_in(was: String) -> float:
	return FALLS.get(was, FALLS_OTHERWISE)
