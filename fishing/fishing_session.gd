class_name FishingSession
extends RefCounted
# One cast, from charging the throw to landing (or losing) the fish. Pure rules with no nodes, so tests can
# play it frame by frame. The overlay draws it and the ward feeds it input.
#
#   CHARGING  hold act: power swings up and down; let go to cast
#   FLYING    the float is in the air, for about half a second by distance; nothing bites yet
#   WAITING   the float sits. A fish with a fight block nibbles a few times first (state_detail "nibble"), and
#             pressing act then spooks it: it swims off, and another comes after a pause (event "spooked"; whoever
#             picks fish picks a new one). For a fish without one, pressing act pulls the line in empty.
#   BITE      the float dips; press act within BITE_WINDOW to hook. Hooking in the first QUICK_HOOK of the window
#             is a quick hook and starts a fight fish's line slack; later starts it at LATE_HOOK_TENSION
#             (signal hooked, with HOOK_QUICK or HOOK_LATE)
#   REELING   hold reel to wind in. Reeling raises line tension, faster while the fish surges.
#             Steering against the fish's run eases the tension. Let go to let the tension fall.
#   CAUGHT / LOST
#
# A fish with a "fight" block (FishDb.fight) has a personality. Its weight is rolled at the hook and its pull
# scales with it. It rests and runs in turns, and each run is announced by a tell: fish_dir is set, but the run
# hasn't started (state_detail "tell"). A run's first half-second pulls harder (its burst), and reeling into a run
# you don't steer against costs far more than one you do. Reeling while it rests wears down its stamina; at zero it
# tires: no runs, and the reel winds faster, until it gets its breath back. The line holds at full tension for a
# quarter of a second before it parts, so a late let-go survives and a held reel doesn't. Patterns add their own moves: a jumper
# leaves the water (reeling through a jump is free, but the line jolts when it lands) and a glitch fish flips
# direction mid-run. A fish without one fights exactly as it always did.

enum State { CHARGING, FLYING, WAITING, BITE, REELING, CAUGHT, LOST }

const BITE_WINDOW := 1.1
const MIN_FLIGHT_SECONDS := 0.4
const MAX_FLIGHT_SECONDS := 0.6
const NIBBLE_SECONDS := 0.3
const SPOOK_PAUSE_SECONDS := 1.5  # After a spooked fish swims off, before another comes
const SLACK_ESCAPE := 12.0  # Metres past the cast before a fish slips the hook
const TENSION_EASE := 0.7  # Per second while not reeling
const RED_LINE := 0.8  # Easy reel holds the tension here instead of snapping
const QUICK_HOOK := 0.4  # The share of the bite window that counts as a quick hook
const LATE_HOOK_TENSION := 0.15
const HOOK_QUICK := "quick"
const HOOK_LATE := "late"

signal hooked(grade: String)
const UNCOUNTERED := 2.2  # How much harder a run pulls when you don't steer against it
const FIGHT_BASE := 0.12  # Tension a second from reeling at all
const SNAP_GRACE := 0.25  # Seconds the line holds at full tension before it parts
const REST_PULL := 0.15  # How hard a resting fish pulls, against a run's 1
const COUNTERED := 0.5  # ... and when you steer fully against it
const BURST_SECONDS := 0.5
const TIRED_SECONDS := 3.0
const TIRED_REEL := 1.5  # Reel speed while the fish is tired
const RECOVERED_STAMINA := 0.6  # A share of its stamina back after tiring
const WEIGHT_PULL := 0.25  # The biggest of a kind pulls this much harder than average, the smallest this much less
const JUMP_SECONDS := 0.6
const JUMP_LANDING := 0.15  # Tension added when a jumper lands back in the water
const EASY_TELL := 1.6  # Easy reel shows the tell this much longer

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
var flight_seconds := 0.0  # How long this cast is in the air
var flight_left := 0.0
var events: Array[String] = []  # What happened this update: landed, nibble, spooked, bite, hooked, run, jump
var fish_dir := 0  # -1 runs left, 1 runs right, 0 resting. Set during a tell, before the run starts.
var _dir_left := 0.0
var lost_reason := ""  # too_early, missed, snapped, slipped
var time_reeling := 0.0
# Set after construction by the ward from the upgrades and the weather
var tension_scale := 1.0  # Multiplies how quickly tension builds while reeling
var size_bias := 0.0  # From the bait: pushes the weight rolled at the hook toward the big end
var easy := false  # The Easy reel setting: the line never snaps and tells last longer

# The fight (fish with a fight block only)
var weight := 0.0  # Rolled at the hook; 0 before then
var state_detail := ""  # While reeling: rest, tell, run, jump or tired
var stamina_left := 0.0
var _fight: Dictionary = {}
var _phase_left := 0.0
var _burst_left := 0.0
var _flip_at := -1.0  # Seconds into a glitch run when it flips direction
var _jump_at := -1.0  # Seconds into a jumper's run when it jumps
var _run_time := 0.0
var _jump_ends := 0.0
var _overload := 0.0  # Seconds the line has been at full tension
var _weight_rng := RandomNumberGenerator.new()
var _nibbles: Array[float] = []  # The wait_left at which each nibble comes, soonest first
var _nibble_left := 0.0

func _init(p_fish: Dictionary, p_reel_tier: int, p_rng: RandomNumberGenerator) -> void:
	fish = p_fish
	reel_tier = p_reel_tier
	rng = p_rng
	# The weight has its own dice, so rolling it doesn't change how the fight plays
	_weight_rng.seed = rng.state ^ 0x5EED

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

# How much harder than average this one pulls for its size (1 for a fish without a fight block)
func weight_pull() -> float:
	if _fight.is_empty() or weight <= 0.0:
		return 1.0
	return 1.0 + WEIGHT_PULL * (FishDb.size_t(fish, weight) * 2.0 - 1.0)

func has_fight() -> bool:
	return not _fight.is_empty()

func is_surging() -> bool:
	if has_fight():
		return state_detail == "run" or state_detail == "jump"
	return fish_dir != 0

func is_telling() -> bool:
	return state_detail == "tell"

func is_tired() -> bool:
	return state_detail == "tired"

func is_jumping() -> bool:
	return state_detail == "jump"

func in_burst() -> bool:
	return _burst_left > 0.0

# How far a cast at this power goes, in metres
static func cast_distance_for(cast_power: float) -> float:
	return 10.0 + cast_power * 10.0

# How long a cast this far is in the air
static func flight_seconds_for(metres: float) -> float:
	return lerpf(MIN_FLIGHT_SECONDS, MAX_FLIGHT_SECONDS, clampf((metres - 10.0) / 10.0, 0.0, 1.0))

# act_down: act is held this frame. act_pressed: act went down this frame.
# reel: 0..1 how hard to reel. steer: -1..1 the stick's left and right.
func update(delta: float, act_down: bool, act_pressed: bool, reel: float, steer: float) -> void:
	events.clear()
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
		State.FLYING:
			flight_left -= delta
			if flight_left <= 0.0:
				state = State.WAITING
				events.append("landed")
				schedule_nibbles()
		State.WAITING:
			if act_pressed:
				if FishDb.fight(fish).is_empty():
					_lose("too_early")
				else:
					_spook()
				return
			wait_left -= delta
			_nibble(delta)
			if wait_left <= 0.0:
				state = State.BITE
				state_detail = ""
				bite_left = bite_window
				events.append("bite")
		State.BITE:
			if act_pressed:
				_hook()
				return
			bite_left -= delta
			if bite_left <= 0.0:
				_lose("missed")
		State.REELING:
			var effort := maxf(reel, 1.0 if act_down else 0.0)
			if has_fight():
				_reel_fight(delta, effort, steer)
			else:
				_reel(delta, effort, steer)

func cast() -> void:
	cast_distance = cast_distance_for(power)
	distance = cast_distance
	# A strong cast lands further out, where things bite sooner
	wait_left = rng.randf_range(1.5, 4.5) * (1.15 - power * 0.3)
	wait_left *= wait_scale
	flight_seconds = flight_seconds_for(cast_distance)
	flight_left = flight_seconds
	state = State.FLYING

# The nibbles before the bite, for the fish on the line now: none for a fish without a fight block
func schedule_nibbles() -> void:
	_nibbles.clear()
	_nibble_left = 0.0
	state_detail = ""
	var fight := FishDb.fight(fish)
	if fight.is_empty():
		return
	var span: Array = fight.nibbles
	for i in rng.randi_range(int(span[0]), int(span[1])):
		_nibbles.append(rng.randf_range(0.15, 0.85) * wait_left)
	_nibbles.sort()
	_nibbles.reverse()  # wait_left counts down: the biggest comes first

func _nibble(delta: float) -> void:
	if _nibble_left > 0.0:
		_nibble_left -= delta
		if _nibble_left <= 0.0:
			state_detail = ""
	if not _nibbles.is_empty() and wait_left <= _nibbles[0]:
		_nibbles.pop_front()
		state_detail = "nibble"
		_nibble_left = NIBBLE_SECONDS
		events.append("nibble")

# Yanking the line while a fish is at the bait: it swims off, and another comes along after a pause. The ward
# picks the new fish (it knows the spot and the bait) and calls schedule_nibbles again.
func _spook() -> void:
	events.append("spooked")
	wait_left = SPOOK_PAUSE_SECONDS + rng.randf_range(1.5, 4.5) * wait_scale
	schedule_nibbles()

func _hook() -> void:
	state = State.REELING
	tension = LATE_HOOK_TENSION
	var grade := HOOK_QUICK if bite_left >= bite_window * (1.0 - QUICK_HOOK) else HOOK_LATE
	_dir_left = rng.randf_range(0.6, 1.2)
	_fight = FishDb.fight(fish)
	if not fish.is_empty() and fish.has("weight"):
		weight = FishDb.roll_weight(fish, _weight_rng, size_bias)
	if has_fight():
		stamina_left = float(_fight.stamina)
		_rest()
		# Only a fight fish feels how quick you were; one without keeps the old reel exactly
		if grade == HOOK_QUICK:
			tension = 0.0
	events.append("hooked")
	hooked.emit(grade)

# --- A fish without a fight block: the reel as it always was ---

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
	_settle()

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

# --- A fish with a personality ---

func _reel_fight(delta: float, reel: float, steer: float) -> void:
	time_reeling += delta
	var reeling := reel > 0.05
	_advance_phase(delta, reeling)
	var surging := is_surging()
	var surge := 1.0 if surging else REST_PULL
	var run_pull := 1.0
	if surging:
		run_pull = lerpf(UNCOUNTERED, COUNTERED, clampf(-steer * fish_dir, 0.0, 1.0))
	if in_burst():
		run_pull *= float(_fight.burst)
	var strength := effective_strength() * weight_pull() * float(_fight.get("pull", 1.0))
	if is_tired():
		surge = 0.0
	if reeling:
		if not is_jumping():
			tension += (FIGHT_BASE + 0.9 * strength * surge * run_pull) * reel * delta * tension_scale
		var speed := reel_speed() * (TIRED_REEL if is_tired() else 1.0)
		distance -= speed * (1.0 - 0.5 * surge * minf(strength, 1.0)) * reel * delta
	else:
		tension -= TENSION_EASE * delta
		distance += strength * surge * 1.5 * delta
	# The line holds at full tension for a moment before it parts
	if tension >= 1.0 and not easy:
		tension = 1.0
		_overload += delta
		if _overload < SNAP_GRACE:
			tension = 0.999
	else:
		_overload = 0.0
	_settle()

# Steps the fish through rest, tell, run (and a jump or a flip), and tiring when worn down
func _advance_phase(delta: float, reeling: bool) -> void:
	_burst_left = maxf(_burst_left - delta, 0.0)
	_phase_left -= delta
	match state_detail:
		"rest":
			if reeling:
				stamina_left -= delta
				if stamina_left <= 0.0:
					state_detail = "tired"
					fish_dir = 0
					_phase_left = TIRED_SECONDS
					return
			if _phase_left <= 0.0:
				state_detail = "tell"
				fish_dir = [-1, 1][rng.randi() % 2]
				_phase_left = float(_fight.tell) * (EASY_TELL if easy else 1.0)
		"tell":
			if _phase_left <= 0.0:
				_run()
		"run", "jump":
			_run_time += delta
			if _flip_at >= 0.0 and _run_time >= _flip_at:
				fish_dir = -fish_dir
				_flip_at = -1.0
			if state_detail == "run" and _jump_at >= 0.0 and _run_time >= _jump_at:
				state_detail = "jump"
				events.append("jump")
				_jump_at = -1.0
				_phase_left = maxf(_phase_left, JUMP_SECONDS)
				_jump_ends = _run_time + JUMP_SECONDS
			elif state_detail == "jump" and _run_time >= _jump_ends:
				state_detail = "run"
				tension += JUMP_LANDING
			if _phase_left <= 0.0:
				_rest()
		"tired":
			if _phase_left <= 0.0:
				stamina_left = float(_fight.stamina) * RECOVERED_STAMINA
				_rest()

func _rest() -> void:
	state_detail = "rest"
	fish_dir = 0
	_phase_left = _roll(_fight.rest)

func _run() -> void:
	state_detail = "run"
	events.append("run")
	_run_time = 0.0
	_burst_left = BURST_SECONDS
	_phase_left = _roll(_fight.run)
	_flip_at = -1.0
	_jump_at = -1.0
	match _fight.pattern:
		"glitch":
			_flip_at = rng.randf_range(0.25, 0.75) * _phase_left
		"jumper":
			if rng.randf() < float(_fight.get("jump_chance", 0.6)):
				_jump_at = rng.randf_range(0.2, 0.5) * _phase_left

func _roll(range_seconds: Array) -> float:
	return rng.randf_range(float(range_seconds[0]), float(range_seconds[1]))

# --- Both ---

func _settle() -> void:
	tension = maxf(tension, 0.0)
	if easy:
		tension = minf(tension, RED_LINE)
	if tension >= 1.0:
		tension = 1.0
		_lose("snapped")
	elif distance >= cast_distance + SLACK_ESCAPE:
		_lose("slipped")
	elif distance <= 0.0:
		distance = 0.0
		state = State.CAUGHT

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
