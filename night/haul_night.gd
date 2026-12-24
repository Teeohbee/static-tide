class_name HaulNight
extends RefCounted
# One night's rules: what lies where, what's aboard, when day breaks and when home counts. Metres, with home at the origin.

enum Stage { SAILING, HAULING, UP, HOME }

const THINGS := 8
const HOLD := 4
const WITHIN := 9.0  # Of a thing, to lower the hook
const SLOW := 1.4
const HOME_WITHIN := 24.0
const HAS_LEFT := 45.0  # Home doesn't count until she's been this far
const FAR_ENOUGH := 120.0  # Nor does turning back...
const TURNED_BACK := 0.5  # ...until she's come this share of the way home
const DARK_BY := 260.0
const DARKENS := 0.34  # For each thing aboard, so a night close to home still gets dark

class Lying:
	var at: Vector2
	var thing: SalvageThing
	var haul: SteerHaul  # Kept, so a bumped thing stays bumped if it's left and come back to

var stage := Stage.SAILING
var lying: Array[Lying] = []
var results: Array[Dictionary] = []  # name, worth, fetched, condition, seconds
var current: Lying
var is_homeward := false
var _rng: RandomNumberGenerator
var _furthest := 0.0
var _turned_from := 0.0
var _daybreak := 0.0

func _init(rng: RandomNumberGenerator, places: Array[Vector2]) -> void:
	_rng = rng
	var order := range(THINGS)
	for i in range(THINGS - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var held: int = order[i]
		order[i] = order[j]
		order[j] = held
	for i in THINGS:
		var it := Lying.new()
		it.at = places[i]
		it.thing = SalvageThing.new(SalvageThing.records()[order[i]], rng.randf() < 0.5)
		lying.append(it)

func is_full() -> bool:
	return results.size() >= HOLD

func total() -> int:
	return results.reduce(func(sum: int, result: Dictionary) -> int: return sum + int(result.fetched), 0)

# Called as she moves
func sail_to(at: Vector2) -> void:
	var away := at.length()
	_furthest = maxf(_furthest, away)
	if not is_homeward and _furthest > FAR_ENOUGH and away < _furthest * TURNED_BACK:
		_turn_home(away)
	if is_homeward:
		_turned_from = maxf(_turned_from, away)
		_daybreak = maxf(_daybreak, 1.0 - maxf(away - HOME_WITHIN, 0.0) / maxf(_turned_from - HOME_WITHIN, 1.0))

func _turn_home(away: float) -> void:
	is_homeward = true
	_turned_from = away

# 0 at dusk to 1 in the dead of night
func darkness() -> float:
	return clampf(maxf(_furthest / DARK_BY, results.size() * DARKENS), 0.0, 1.0)

# 0 where she turned for home to 1 at the pontoon. It never goes back.
func daybreak() -> float:
	return _daybreak

func nearest(at: Vector2) -> Lying:
	var found: Lying = null
	var best := WITHIN
	for it in lying:
		if it.at.distance_to(at) < best:
			best = it.at.distance_to(at)
			found = it
	return found

func can_hook(at: Vector2, speed: float) -> bool:
	return stage == Stage.SAILING and not is_full() and speed <= SLOW and nearest(at) != null

func begin(at: Vector2) -> void:
	current = nearest(at)
	if current.haul == null:
		current.haul = SteerHaul.new(current.thing, _rng)
	stage = Stage.HAULING

func can_leave() -> bool:
	return stage == Stage.HAULING and not current.haul.hooked

func leave() -> void:
	if can_leave():
		current = null
		stage = Stage.SAILING

func land() -> void:
	stage = Stage.UP

func what_it_fetched() -> Dictionary:
	var haul := current.haul
	return {"name": haul.thing.name, "worth": haul.thing.worth, "fetched": roundi(haul.thing.worth * haul.condition), "condition": haul.condition, "seconds": haul.seconds}

func stow(at: Vector2) -> void:
	results.append(what_it_fetched())
	lying.erase(current)
	current = null
	stage = Stage.SAILING
	if is_full() and not is_homeward:
		_turn_home(at.length())

func is_by_home(at: Vector2) -> bool:
	return stage == Stage.SAILING and _furthest > HAS_LEFT and at.length() < HOME_WITHIN

func can_tie_up(at: Vector2, speed: float) -> bool:
	return is_by_home(at) and speed <= SLOW

func tie_up() -> void:
	stage = Stage.HOME
