class_name Upgrades
extends RefCounted
# Gear, barge and cabin upgrades, from data/upgrades.json, and the rules for buying them and what they do.
# Nodeless, so tests can play it: every function takes the levels (id -> how many tiers are bought) it works on.
#
#   gear   the reel and rod, from Auntie Rui's stall
#   barge  the cooler (Rui), and the engine, sonar, winch, antenna and aquarium tank (Hex's workshop). The engine
#          decides which sites the barge can hold a night at, the winch how deep a record it can bring up, and the
#          antenna which relay calls reach it (docs/spec.md, "Home and money")
#   decor  cabin things from the catalogue on the cabin terminal; each adds comfort, and a cosy barge means you
#          go out rested, so bites come a little sooner
#
# A gear or barge entry starts at its "base" (level 0) and steps up a tier at a time. A decor entry is owned at
# level 1. Stats come from the highest tier bought, else the base.

const DATA_PATH := "res://data/upgrades.json"
const SHOPS := ["rui", "hex", "catalogue"]
const COMFORT_STEP := 0.025  # Bites come this much sooner per point of comfort...
const COMFORT_FLOOR := 0.78  # ...down to this share of the usual wait

static var _all: Array = []
static var _by_id: Dictionary = {}

static func all() -> Array:
	if _all.is_empty():
		_all = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
		for entry: Dictionary in _all:
			_by_id[entry.id] = entry
	return _all

static func get_entry(id: String) -> Dictionary:
	all()
	return _by_id.get(id, {})

static func level(levels: Dictionary, id: String) -> int:
	return int(levels.get(id, 0))

static func max_level(id: String) -> int:
	return get_entry(id).get("tiers", []).size()

static func is_maxed(levels: Dictionary, id: String) -> bool:
	return level(levels, id) >= max_level(id)

# The tier the next purchase buys, or {} when there's nothing left to buy
static func next_tier(levels: Dictionary, id: String) -> Dictionary:
	var tiers: Array = get_entry(id).get("tiers", [])
	var n := level(levels, id)
	return tiers[n] if n < tiers.size() else {}

# The tier you have now: the base for level 0
static func current(levels: Dictionary, id: String) -> Dictionary:
	var entry := get_entry(id)
	var n := level(levels, id)
	return entry.tiers[n - 1] if n > 0 else entry.get("base", {})

static func stat(levels: Dictionary, id: String, key: String, fallback := 0.0) -> float:
	return float(current(levels, id).get(key, get_entry(id).get("base", {}).get(key, fallback)))

static func cost(levels: Dictionary, id: String) -> int:
	return price(next_tier(levels, id))

static func price(tier: Dictionary) -> int:
	return int(tier.get("cost_at_home" if Parked.is_on and tier.has("cost_at_home") else "cost", 0))

static func can_buy(levels: Dictionary, id: String, credits: int) -> bool:
	return not is_maxed(levels, id) and credits >= cost(levels, id)

# --- What the upgrades do ---

static func cooler_slots(levels: Dictionary) -> int:
	return int(stat(levels, "cooler", "slots", 10))

static func tank_slots(levels: Dictionary) -> int:
	return int(stat(levels, "tank", "slots", 0))

static func sonar(levels: Dictionary) -> int:
	return int(stat(levels, "sonar", "reveal", 0))

# Whether the engine can hold the barge at a site all night. Any engine reaches a site no tier names.
static func can_moor_at(levels: Dictionary, site: String) -> bool:
	if engine_needed_for(site) == "":
		return true
	return site in current(levels, "engine").get("sites", [])

# The name of the first engine that can hold a night at a site, or "" when the rusty outboard already can (or no
# engine names the site)
static func engine_needed_for(site: String) -> String:
	var engine := get_entry("engine")
	if site in engine.base.get("sites", []):
		return ""
	for tier: Dictionary in engine.tiers:
		if site in tier.get("sites", []):
			return tier.name
	return ""

# How deep a record the winch brings up: 1 is the hand winch
static func winch_depth(levels: Dictionary) -> int:
	return int(stat(levels, "winch", "depth", 1))

# A site's records the winch can reach. A record with no depth lies at 1, in reach of the hand winch.
static func records_in_reach(pool: Array, levels: Dictionary) -> Array:
	var deepest := winch_depth(levels)
	return pool.filter(func(record: Dictionary) -> bool: return int(record.get("depth", 1)) <= deepest)

# The name of the first winch that reaches the shallowest of these records
static func winch_needed_for(records: Array) -> String:
	var shallowest: int = records.map(func(record: Dictionary) -> int: return int(record.get("depth", 1))).min()
	for tier: Dictionary in get_entry("winch").tiers:
		if int(tier.depth) >= shallowest:
			return tier.name
	return ""

# How far the relay hears: 0 without an antenna. Relay calls with "min_antenna" wait for it.
static func antenna_range(levels: Dictionary) -> int:
	return int(stat(levels, "antenna", "range", 0))

static func comfort(levels: Dictionary) -> int:
	var total := 0
	for entry: Dictionary in all():
		if entry.kind == "decor" and level(levels, entry.id) > 0:
			total += int(entry.tiers[0].get("comfort", 0))
	return total

static func comfort_total() -> int:
	var total := 0
	for entry: Dictionary in all():
		if entry.kind == "decor":
			total += int(entry.tiers[0].get("comfort", 0))
	return total

# How long the float sits before a bite, as a share of the usual: the rod and the cabin's comfort together
static func wait_scale(levels: Dictionary) -> float:
	var cosy := maxf(COMFORT_FLOOR, 1.0 - COMFORT_STEP * comfort(levels))
	return stat(levels, "rod", "wait", 1.0) * cosy

static func bite_window(levels: Dictionary) -> float:
	return stat(levels, "rod", "bite_window", 1.1)

# How fast the line takes tension, as a share of the usual: the reel's drag
static func tension_scale(levels: Dictionary) -> float:
	return stat(levels, "reel", "tension", 1.0)

# What Rui pays, as a share of the usual: a colder cooler keeps the catch fresh
static func price_scale(levels: Dictionary) -> float:
	return stat(levels, "cooler", "price", 1.0)

# The reel's line strength and wind speed for a reel tier (1 is the starter)
static func reel_line(tier: int) -> float:
	return float(_reel_tier(tier).get("line", 1.0))

static func reel_speed(tier: int) -> float:
	return float(_reel_tier(tier).get("reel_speed", 3.0))

static func _reel_tier(tier: int) -> Dictionary:
	return current({"reel": clampi(tier - 1, 0, max_level("reel"))}, "reel")

# --- Shops ---

# The rows a shop's menu shows, ready for ChoiceMenu: one per entry that still has a tier to buy, plus a row for
# each maxed gear or barge entry so you can see what you've got. id is "buy:<entry id>".
static func offers(levels: Dictionary, shop: String, credits: int) -> Array:
	var rows := []
	for entry: Dictionary in all():
		if entry.shop != shop or not Parked.sells(entry.id):
			continue
		var tier := next_tier(levels, entry.id)
		if tier.is_empty():
			if entry.kind == "decor":
				continue
			rows.append({"id": "owned:" + entry.id, "text": current(levels, entry.id).name, "value": "OWNED",
				"enabled": false, "desc": _desc(current(levels, entry.id)), "why": "You have the best there is."})
			continue
		var short := price(tier) - credits
		var label: String = tier.name
		if entry.kind != "decor":
			# Tiers count from the base, unless the base is having none at all
			label += " " + roman(level(levels, entry.id) + (1 if entry.base.get("none", false) else 2))
		var desc: String = _desc(tier)
		if entry.kind == "decor" and not Parked.is_on:
			desc += " +%d comfort." % int(tier.get("comfort", 0))
		var row := {"id": "buy:" + entry.id, "text": label, "value": "%d CR" % price(tier), "enabled": short <= 0, "desc": desc}
		if short > 0:
			row["why"] = "%d CR short. %s" % [short, desc]
		rows.append(row)
	return rows

static func _desc(tier: Dictionary) -> String:
	return tier.get("desc_at_home" if Parked.is_on and tier.has("desc_at_home") else "desc", "")

static func roman(n: int) -> String:
	return ["", "I", "II", "III", "IV", "V"][clampi(n, 0, 5)]
