class_name FishDb
extends RefCounted
# Every fish, from data/fish.json, and the rules for which one bites where and when.

const DATA_PATH := "res://data/fish.json"
const SPOTS := ["canal", "market", "drain", "arcade", "floodgate", "estuary"]
const SPOT_NAMES := {"canal": "Neon Canal", "market": "Market Dock", "drain": "Storm Drain",
	"arcade": "Sunken Arcade", "floodgate": "The Floodgate", "estuary": "Estuary Light"}

static var _all: Array = []
static var _by_id: Dictionary = {}

static func all() -> Array:
	if _all.is_empty():
		var text := FileAccess.get_file_as_string(DATA_PATH)
		_all = JSON.parse_string(text)
		for entry: Dictionary in _all:
			_by_id[entry.id] = entry
	return _all

static func get_fish(id: String) -> Dictionary:
	all()
	return _by_id.get(id, {})

static func is_night(hour: float) -> bool:
	return hour >= 19.0 or hour < 6.0

# What can bite at this spot right now, given what's been caught, the story flags, and the season and weather
# (conditions, from Calendar.conditions). A fish with "seasons" or "weather" only bites when they match; with no
# conditions given, those fish stay away.
static func candidates(spot: String, hour: float, caught: Dictionary, flags: Dictionary,
		conditions: Dictionary = {}) -> Array:
	var result := []
	var night := is_night(hour)
	for fish: Dictionary in all():
		if not fish.spots.has(spot):
			continue
		if fish.time == "night" and not night:
			continue
		if fish.time == "day" and night:
			continue
		if fish.has("seasons") and not fish.seasons.has(conditions.get("season", "")):
			continue
		if fish.has("weather") and not fish.weather.has(conditions.get("weather", "")):
			continue
		if fish.has("requires_flag") and not flags.get(fish.requires_flag, false):
			continue
		if fish.has("requires_catch") and not caught.has(fish.requires_catch):
			continue
		result.append(fish)
	return result

# A fish the story let into the water is biting here and hasn't been caught yet
static func story_fish_waiting(spot: String, hour: float, caught: Dictionary, flags: Dictionary,
		conditions: Dictionary = {}) -> bool:
	return candidates(spot, hour, caught, flags, conditions).any(func(fish: Dictionary) -> bool:
		return fish.has("requires_flag") and not caught.has(fish.id))

# Picks what bites, weighted by rarity and the bait
static func pick(spot: String, hour: float, caught: Dictionary, flags: Dictionary,
		rng: RandomNumberGenerator, conditions: Dictionary = {}, bait: String = Bait.DEFAULT) -> Dictionary:
	var options := candidates(spot, hour, caught, flags, conditions)
	if options.is_empty():
		return {}
	var total := 0.0
	for fish: Dictionary in options:
		total += fish.rarity * Bait.favour(bait, fish)
	var roll := rng.randf() * total
	for fish: Dictionary in options:
		roll -= fish.rarity * Bait.favour(bait, fish)
		if roll <= 0.0:
			return fish
	return options[-1]

const RARE_AT := 25  # A rarity this low or lower is a rare fish

static func is_rare(fish: Dictionary) -> bool:
	return fish.get("kind") == "fish" and fish.rarity <= RARE_AT

# How it takes the bait, which shows before the hook is set (BiteSwirl): light, heavy or rare. A fish the story let
# in counts as rare. Heavy comes first, so the starter reel gets its warning.
static func bite_kind(fish: Dictionary) -> String:
	if fish.get("heavy", false):
		return "heavy"
	return "rare" if fish.has("requires_flag") or is_rare(fish) else "light"

# --- How each fish fights (FishingSession) ---

const PATTERNS := ["calm", "darter", "sulker", "jumper", "glitch", "heavy"]
# What a pattern means when a fish's fight block leaves something out: run and rest in seconds (min, max), burst
# (how much harder a run pulls for its first half-second), stamina (seconds of reeling while it rests before it
# tires), tell (seconds of warning before a run), pull (strength multiplier), nibbles (how many times it tries the
# bait before the bite, min and max)
const PATTERN_DEFAULTS := {
	"calm": {"run": [0.9, 1.6], "rest": [0.9, 1.5], "burst": 1.1, "stamina": 5.0, "tell": 0.45, "pull": 1.0, "nibbles": [1, 2]},
	"darter": {"run": [0.4, 0.8], "rest": [0.5, 0.9], "burst": 1.35, "stamina": 4.0, "tell": 0.3, "pull": 1.0, "nibbles": [2, 3]},
	"sulker": {"run": [1.6, 2.6], "rest": [1.8, 3.0], "burst": 1.15, "stamina": 7.0, "tell": 0.6, "pull": 1.25, "nibbles": [1, 1]},
	"jumper": {"run": [0.9, 1.5], "rest": [0.8, 1.3], "burst": 1.1, "stamina": 5.0, "tell": 0.4, "pull": 1.0, "nibbles": [0, 2]},
	"glitch": {"run": [0.45, 0.9], "rest": [0.6, 1.1], "burst": 1.2, "stamina": 5.0, "tell": 0.3, "pull": 1.0, "nibbles": [1, 3]},
	"heavy": {"run": [1.2, 2.0], "rest": [1.0, 1.8], "burst": 1.3, "stamina": 3.0, "tell": 0.55, "pull": 2.2, "nibbles": [0, 1]},
}

# The fish's fight with its pattern's defaults filled in, or {} for a fish without one (it fights as it always has)
static func fight(fish: Dictionary) -> Dictionary:
	var block: Dictionary = fish.get("fight", {})
	if block.is_empty():
		return {}
	var pattern: String = block.get("pattern", "calm")
	var full: Dictionary = PATTERN_DEFAULTS.get(pattern, PATTERN_DEFAULTS.calm).duplicate(true)
	full.merge(block, true)
	full.pattern = pattern
	return full

# What's wrong with a fish's fight block, if anything
static func fight_errors(fish: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	var block: Dictionary = fish.get("fight", {})
	if block.is_empty():
		return errors
	if not block.get("pattern", "") in PATTERNS:
		errors.append("%s: pattern '%s' isn't one of %s" % [fish.id, block.get("pattern", ""), PATTERNS])
	var full := fight(fish)
	for key: String in ["run", "rest"]:
		var span: Variant = full.get(key)
		if not span is Array or span.size() != 2 or float(span[0]) <= 0.0 or float(span[0]) > float(span[1]):
			errors.append("%s: %s should be [min, max] seconds" % [fish.id, key])
	for key: String in ["burst", "stamina", "tell", "pull"]:
		if float(full.get(key, 0.0)) <= 0.0:
			errors.append("%s: %s should be above zero" % [fish.id, key])
	return errors

# size_bias 0..1 (from the bait) pushes the roll toward the big end
static func roll_weight(fish: Dictionary, rng: RandomNumberGenerator, size_bias := 0.0) -> float:
	var t := pow(rng.randf(), lerpf(1.6, 0.8, size_bias))  # Big ones are rarer
	return snappedf(lerpf(fish.weight[0], fish.weight[1], t), 0.01)

# Where a weight sits in its kind's range, 0 at the smallest and 1 at the biggest
static func size_t(fish: Dictionary, weight: float) -> float:
	var low: float = fish.weight[0]
	var high: float = fish.weight[1]
	return 0.0 if is_equal_approx(low, high) else clampf((weight - low) / (high - low), 0.0, 1.0)

# Quality stars from size: none for an ordinary one, up to three for a trophy at the top of the range
const STAR_AT := [0.5, 0.75, 0.92]
const STAR_NAMES := ["", "SILVER", "GOLD", "TROPHY"]

static func stars(fish: Dictionary, weight: float) -> int:
	if fish.get("kind") != "fish":
		return 0
	var t := size_t(fish, weight)
	var n := 0
	for at: float in STAR_AT:
		if t >= at - 0.0001:
			n += 1
	return n

static func star_text(n: int) -> String:
	return "%d/3" % n

# A fish's sale price: its base value at the smallest size, up to double at the biggest, and a tenth more per star
static func price(fish: Dictionary, weight: float) -> int:
	var t := size_t(fish, weight)
	return roundi(fish.value * (1.0 + t) * (1.0 + 0.1 * stars(fish, weight)))
