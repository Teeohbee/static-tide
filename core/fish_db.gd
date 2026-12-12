class_name FishDb
extends RefCounted
# Every fish and data catch, from data/fish.json, and the rules for which one bites where and when.

const DATA_PATH := "res://data/fish.json"
const SPOTS := ["canal", "market", "drain", "arcade", "floodgate", "estuary"]
const SPOT_NAMES := {"canal": "Neon Canal", "market": "Market Dock", "drain": "Storm Drain",
	"arcade": "Sunken Arcade", "floodgate": "The Floodgate", "estuary": "Estuary Light"}
# Casts at a spot without its data shard before the shard is sure to bite, so the story never stalls
const SHARD_PITY := 4

static var _all: Array = []
static var _by_id: Dictionary = {}

static func all() -> Array:
	if _all.is_empty():
		var text := FileAccess.get_file_as_string(DATA_PATH)
		_all = JSON.parse_string(text)
		for entry in _all:
			_by_id[entry.id] = entry
	return _all

# Every data shard's id, in the order the story finds them
static func shard_ids() -> Array:
	return all().filter(func(f): return f.kind == "data").map(func(f): return f.id)

static func get_fish(id: String) -> Dictionary:
	all()
	return _by_id.get(id, {})

static func is_night(hour: float) -> bool:
	return hour >= 19.0 or hour < 6.0

# What can bite at this spot right now, given what's been caught and the story flags
static func candidates(spot: String, hour: float, caught: Dictionary, flags: Dictionary) -> Array:
	var result := []
	var night := is_night(hour)
	for fish in all():
		if not fish.spots.has(spot):
			continue
		if fish.time == "night" and not night:
			continue
		if fish.time == "day" and night:
			continue
		if fish.has("requires_flag") and not flags.get(fish.requires_flag, false):
			continue
		if fish.has("requires_catch") and not caught.has(fish.requires_catch):
			continue
		# Each data shard is caught once
		if fish.kind == "data" and caught.has(fish.id):
			continue
		result.append(fish)
	return result

# Picks what bites: weighted by rarity, but a waiting shard is certain after SHARD_PITY empty casts
static func pick(spot: String, hour: float, caught: Dictionary, flags: Dictionary, casts_without_shard: int,
		rng: RandomNumberGenerator) -> Dictionary:
	var options := candidates(spot, hour, caught, flags)
	if options.is_empty():
		return {}
	if casts_without_shard >= SHARD_PITY:
		for fish in options:
			if fish.kind == "data":
				return fish
	var total := 0.0
	for fish in options:
		total += fish.rarity
	var roll := rng.randf() * total
	for fish in options:
		roll -= fish.rarity
		if roll <= 0.0:
			return fish
	return options[-1]

static func roll_weight(fish: Dictionary, rng: RandomNumberGenerator) -> float:
	var t := pow(rng.randf(), 1.6)  # Big ones are rarer
	return snappedf(lerpf(fish.weight[0], fish.weight[1], t), 0.01)

# A fish's sale price: its base value at the smallest size, up to double at the biggest
static func price(fish: Dictionary, weight: float) -> int:
	var low: float = fish.weight[0]
	var high: float = fish.weight[1]
	var t := 0.0 if is_equal_approx(low, high) else clampf((weight - low) / (high - low), 0.0, 1.0)
	return roundi(fish.value * (1.0 + t))

static func spot_has_waiting_shard(spot: String, hour: float, caught: Dictionary, flags: Dictionary) -> bool:
	for fish in candidates(spot, hour, caught, flags):
		if fish.kind == "data":
			return true
	return false
