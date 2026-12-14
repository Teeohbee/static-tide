class_name FishingSession
extends RefCounted
# One cast, from charging the throw to landing (or losing) the fish. Pure rules with no nodes, so tests can
# play it frame by frame. The overlay draws it and the ward feeds it input.
#
#   CHARGING  hold act: power swings up and down; let go to cast
#   WAITING   the float sits; pressing act now pulls the line in empty
#   BITE      the float dips; press act within BITE_WINDOW to hook
#   REELING   hold reel to wind in. Reeling raises line tension, faster while the fish surges.
#             Steering against the fish's run eases the tension. Let go to let the tension fall.
#   CAUGHT / LOST

enum State { CHARGING, WAITING, BITE, REELING, CAUGHT, LOST }

const BITE_WINDOW := 1.1
const SLACK_ESCAPE := 12.0  # Metres past the cast before a fish slips the hook
const TENSION_EASE := 0.7  # Per second while not reeling

var state := State.CHARGING
var fish: Dictionary
var reel_tier := 1
var bite_window := BITE_WINDOW  # Seconds to hook a bite: a better rod gives you longer
var wait_scale := 1.0  # Multiplies how long the float sits: a better rod, a cosy cabin and the weather
var rng: RandomNumberGenerator

var power := 0.0
var _power_dir := 1.0
var wait_left := 0.0
var bite_left := 0.0
var tension := 0.0
var distance := 0.0
var cast_distance := 0.0
var fish_dir := 0  # -1 runs left, 1 runs right, 0 resting
var _dir_left := 0.0
var lost_reason := ""  # too_early, missed, snapped, slipped
var time_reeling := 0.0
# Set after construction by the ward from the upgrades and the weather
var tension_scale := 1.0  # Multiplies how quickly tension builds while reeling

func _init(p_fish: Dictionary, p_reel_tier: int, p_rng: RandomNumberGenerator) -> void:
	fish = p_fish
	reel_tier = p_reel_tier
	rng = p_rng

func line_strength() -> float:
	return Upgrades.reel_line(reel_tier)

func reel_speed() -> float:
	return Upgrades.reel_speed(reel_tier)

# How hard this fish is on this reel. A heavy fish on the starter reel is too much for the line.
func effective_strength() -> float:
	var s: float = fish.strength
	if fish.get("heavy", false) and reel_tier < 2:
		s *= 2.0
	return s / line_strength()

func is_surging() -> bool:
	return fish_dir != 0

# act_down: act is held this frame. act_pressed: act went down this frame.
# reel: 0..1 how hard to reel. steer: -1..1 the stick's left and right.
func update(delta: float, act_down: bool, act_pressed: bool, reel: float, steer: float) -> void:
	match state:
		State.CHARGING:
			if act_down:
				power += _power_dir * delta * 1.25
				if power >= 1.0:
					power = 1.0
					_power_dir = -1.0
				elif power <= 0.0:
					power = 0.0
					_power_dir = 1.0
			elif power > 0.0:
				cast()
		State.WAITING:
			if act_pressed:
				_lose("too_early")
				return
			wait_left -= delta
			if wait_left <= 0.0:
				state = State.BITE
				bite_left = bite_window
		State.BITE:
			if act_pressed:
				_hook()
				return
			bite_left -= delta
			if bite_left <= 0.0:
				_lose("missed")
		State.REELING:
			_reel(delta, maxf(reel, 1.0 if act_down else 0.0), steer)

# How far a cast at this power goes, in metres
static func cast_distance_for(cast_power: float) -> float:
	return 10.0 + cast_power * 10.0

func cast() -> void:
	cast_distance = cast_distance_for(power)
	distance = cast_distance
	# A strong cast lands further out, where things bite sooner
	wait_left = rng.randf_range(1.5, 4.5) * (1.15 - power * 0.3)
	wait_left *= wait_scale
	state = State.WAITING

func _hook() -> void:
	state = State.REELING
	tension = 0.15
	_dir_left = rng.randf_range(0.6, 1.2)

func _reel(delta: float, reel: float, steer: float) -> void:
	time_reeling += delta
	_dir_left -= delta
	if _dir_left <= 0.0:
		_pick_run()
	var surge := 1.0 if is_surging() else 0.3
	var counter := 0.0
	if is_surging():
		counter = clampf(-steer * fish_dir, 0.0, 1.0)
	var strength := effective_strength() * (1.0 - 0.5 * counter)
	if reel > 0.05:
		tension += (0.25 + 0.9 * strength * surge) * reel * delta * tension_scale
		distance -= reel_speed() * (1.0 - 0.5 * surge * minf(strength, 1.0)) * reel * delta
	else:
		tension -= TENSION_EASE * delta
		distance += strength * surge * 1.5 * delta
	tension = maxf(tension, 0.0)
	if tension >= 1.0:
		tension = 1.0
		_lose("snapped")
	elif distance >= cast_distance + SLACK_ESCAPE:
		_lose("slipped")
	elif distance <= 0.0:
		distance = 0.0
		state = State.CAUGHT

func _pick_run() -> void:
	var glitch: bool = fish.get("glitch", false)
	if fish_dir != 0 and rng.randf() < 0.6:
		fish_dir = 0  # Rest between runs
	else:
		fish_dir = [-1, 1][rng.randi() % 2]
	if glitch:
		_dir_left = rng.randf_range(0.35, 0.8)
	else:
		_dir_left = rng.randf_range(0.8, 1.8) if fish_dir != 0 else rng.randf_range(0.7, 1.4)

func _lose(reason: String) -> void:
	lost_reason = reason
	state = State.LOST

func is_over() -> bool:
	return state == State.CAUGHT or state == State.LOST

static func lost_message(reason: String, heavy_on_starter: bool) -> String:
	match reason:
		"too_early":
			return "You pulled in too soon. Wait for the float to dip."
		"missed":
			return "It nibbled and swam off. Press when the float dips!"
		"snapped":
			if heavy_on_starter:
				return "Snap! Too heavy for the starter reel. Auntie Rui sells a stronger one."
			return "Snap! The line broke. Ease off when the tension glows red."
		"slipped":
			return "It slipped the hook. Keep reeling between its runs."
	return "It got away."
