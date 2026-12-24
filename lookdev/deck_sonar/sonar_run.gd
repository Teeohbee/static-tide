class_name SonarRun
extends RefCounted
# Six things brought up one after another, then what they fetched

enum Stage { HAUL, UP, TALLY }

const THINGS := 6

var stage := Stage.HAUL
var haul: SteerHaul
var results: Array[Dictionary] = []  # name, worth, fetched, condition, seconds
var _rng: RandomNumberGenerator
var _order: Array = []
var _runs := 0

func _init(rng: RandomNumberGenerator) -> void:
	_rng = rng
	restart()

# The first run goes from easy to hard; later ones are shuffled, with the two it left out
func restart() -> void:
	var known := range(THINGS)
	if _runs > 0:
		_shuffle(known)
		known = known.slice(0, THINGS * 2 - SalvageThing.records().size()) + range(THINGS, SalvageThing.records().size())
		_shuffle(known)
	_order = known
	_runs += 1
	results.clear()
	_lower_to_the_next()

func number() -> int:
	return mini(results.size() + (1 if stage == Stage.HAUL else 0), THINGS)

func land() -> void:
	results.append({"name": haul.thing.name, "worth": haul.thing.worth, "fetched": roundi(haul.thing.worth * haul.condition), "condition": haul.condition, "seconds": haul.seconds})
	stage = Stage.UP

func go_on() -> void:
	if stage == Stage.TALLY:
		restart()
	elif results.size() == THINGS:
		stage = Stage.TALLY
	else:
		_lower_to_the_next()

func total() -> int:
	return results.reduce(func(sum: int, result: Dictionary) -> int: return sum + int(result.fetched), 0)

func _lower_to_the_next() -> void:
	stage = Stage.HAUL
	haul = SteerHaul.new(SalvageThing.new(SalvageThing.records()[_order[results.size()]], _rng.randf() < 0.5), _rng)

func _shuffle(list: Array) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var held: Variant = list[i]
		list[i] = list[j]
		list[j] = held
