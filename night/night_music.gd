class_name NightMusic
extends RefCounted
# Which piece of music the night has got to (Music plays it): heading out, then a few notes now and then once it's dark. Its chances are its own, so the night's deal never changes

const HEADING_OUT_LASTS := 66.0
const FRAGMENTS := 12
const FRAGMENT_LASTS := 11.0
const APART := Vector2(20.0, 60.0)  # Seconds of quiet between fragments. It runs on through a haul
const DARK := 0.6  # Of HaulNight.darkness
const BACK_AFTER := 3.0  # Seconds since a haul
const FALLS_OTHERWISE := 1.5  # Seconds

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
		HaulNight.Stage.HAULING, HaulNight.Stage.UP:
			piece = ""
			_back_in = BACK_AFTER
		HaulNight.Stage.HOME:
			piece = ""
		_:
			_back_in -= delta
			piece = "" if _back_in > 0.0 or night.is_homeward else _out_there(night.darkness())
	return piece

func _out_there(darkness: float) -> String:
	if _left > 0.0 and piece != "":
		return piece
	if darkness < DARK or _next_in > 0.0:
		return ""
	_last_fragment = (_last_fragment + rng.randi_range(1, FRAGMENTS - 1) - 1) % FRAGMENTS + 1 if _last_fragment > 0 else rng.randi_range(1, FRAGMENTS)
	_left = FRAGMENT_LASTS
	_next_in = FRAGMENT_LASTS + rng.randf_range(APART.x, APART.y)
	return "night_%d" % _last_fragment
