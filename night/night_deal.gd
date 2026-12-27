class_name NightDeal
extends RefCounted
# What lies out there tonight, in order from nearest Home: two treasures still to be found, and salvage for the rest

const TREASURES := 2

static func deal(rng: RandomNumberGenerator, count: int, found: Dictionary, is_first: bool) -> Array[Dictionary]:
	var treasures := _shuffled(Treasures.unfound(found), rng)
	if is_first:
		treasures.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.kind == Treasures.ITEM and b.kind != Treasures.ITEM)
	treasures = treasures.slice(0, TREASURES)
	var tonight: Array[Dictionary] = []
	tonight.assign(_shuffled(SalvageThing.records(), rng).slice(0, count - treasures.size()))
	for i in treasures.size():
		tonight.insert(0 if is_first and i == treasures.size() - 1 else rng.randi_range(0, tonight.size()), treasures[treasures.size() - 1 - i])
	return tonight

static func _shuffled(all: Array, rng: RandomNumberGenerator) -> Array:
	var order := all.duplicate()
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var held: Variant = order[i]
		order[i] = order[j]
		order[j] = held
	return order
