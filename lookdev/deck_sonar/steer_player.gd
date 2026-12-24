class_name SteerPlayer
extends RefCounted
# Plays SteerHaul with a person's delays and shaky aim, to check it and to film it

enum Skill { PRACTISED, AVERAGE, FIRST_TIMER, ALWAYS_LEVEL, HOLDS_ON }

# Seconds behind, metres of misjudgement, how well they wait, and whether they know to hook it off balance
const HABITS := {
	Skill.PRACTISED: {"react": 0.24, "blur": 0.06, "patience": 1.0, "wise": true},
	Skill.AVERAGE: {"react": 0.32, "blur": 0.14, "patience": 0.8, "wise": true},
	Skill.FIRST_TIMER: {"react": 0.42, "blur": 0.22, "patience": 0.45, "wise": false},
	Skill.ALWAYS_LEVEL: {"react": 0.32, "blur": 0.14, "patience": 0.8, "wise": false, "stubborn": true},
	Skill.HOLDS_ON: {"react": 0.3, "blur": 0.1, "patience": 0.0, "wise": true, "still": true},
}
const CHANGES_EVERY := 0.15  # Seconds between presses at the quickest

var hold := false
var move := 0.0
var _haul: SteerHaul
var _rng: RandomNumberGenerator
var _habits: Dictionary
var _wise := false
var _aim := 0.0
var _thinks := 1.3
var _since := 0.0
var _giving_up := false
var _view := SonarView.new()
var _seen: Array[Dictionary] = []

func _init(haul: SteerHaul, skill: Skill, rng: RandomNumberGenerator) -> void:
	_haul = haul
	_rng = rng
	_habits = HABITS[skill]
	_wise = _habits.wise
	_aim = _choose()

# How wide it would hang, hooked at x
static func width_at(thing: SalvageThing, x: float) -> float:
	var trial := SteerHaul.new(thing, RandomNumberGenerator.new())
	trial.hook = x
	trial.tilt = trial.hangs_at()
	var wide := SteerHaul.span(trial.outline())
	return wide.y - wide.x

func _choose() -> float:
	var thing := _haul.thing
	if not _wise:
		return _within(thing.balance.x + _rng.randfn(0.0, 0.15))
	var room := SteerHaul.GAPS[0] - 0.6
	for i in 80:
		for side: float in [1.0, -1.0]:
			var x := thing.balance.x + side * i * 0.05
			if x > thing.left + 0.05 and x < thing.right - 0.05 and width_at(thing, x) < room:
				return _within(x + _rng.randfn(0.0, 0.1))
	return thing.left + 0.1

func _within(x: float) -> float:
	return clampf(x, _haul.thing.left + 0.05, _haul.thing.right - 0.05)

# Decides hold and move for the next step
func think(delta: float) -> void:
	move = 0.0
	_view.follow(_haul, delta)
	if not _haul.hooked:
		_find_a_hold(delta)
		return
	if _haul.too_wide and not _habits.has("stubborn") and not _giving_up:
		_giving_up = true
		_wise = true
		_aim = _choose()
	if _giving_up:
		hold = false
		return
	_steer(delta)

func _find_a_hold(delta: float) -> void:
	if _giving_up:
		_giving_up = false
		_thinks = 0.8
	hold = false
	_seen.clear()
	_thinks -= delta
	if _thinks > 0.0:
		return
	var off := _aim - _haul.hook
	if absf(off) > 0.04:
		move = signf(off)
	else:
		hold = true

func _steer(delta: float) -> void:
	var points := _haul.outline()
	var wide := SteerHaul.span(points)
	var low := INF
	var high := -INF
	for point in points:
		low = minf(low, point.y)
		high = maxf(high, point.y)
	_seen.append({"middle": (wide.x + wide.y) * 0.5, "half": (wide.y - wide.x) * 0.5, "speed": _haul.across_speed, "low": low, "high": high})
	var then := _seen[maxi(0, _seen.size() - roundi(float(_habits.react) / delta))]
	_since += delta
	var wants := true
	for storey in _haul.storeys:
		if storey.top <= then.low - 0.1 or _habits.has("still"):
			continue
		var off: float = (storey.left + storey.right) * 0.5 - then.middle - then.speed * 0.3 + _rng.randfn(0.0, float(_habits.blur) * 0.4)
		var room: float = (storey.right - storey.left) * 0.5 - then.half
		move = 0.0 if absf(off) < 0.1 else clampf(off * 1.6, -1.0, 1.0)
		# Off the top there's only the mark for where the next gap is, not how far
		wants = not _view.shows(storey) or storey.bottom - then.high > 1.3 or absf(off) < maxf(0.12, room * 0.75) or _rng.randf() < (1.0 - float(_habits.patience)) * 0.02
		break
	if wants != hold and _since > CHANGES_EVERY:
		hold = wants
		_since = 0.0

# One lift from start to finish, giving up at 90 seconds
static func play(thing: SalvageThing, skill: Skill, rng: RandomNumberGenerator) -> SteerHaul:
	const STEP := 1.0 / 60.0
	var haul := SteerHaul.new(thing, rng)
	var player := SteerPlayer.new(haul, skill, rng)
	while not haul.landed and haul.seconds < 90.0:
		player.think(STEP)
		haul.step(STEP, player.hold, player.move)
	return haul
