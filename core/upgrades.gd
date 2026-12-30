class_name Upgrades
extends RefCounted
# Tug and cabin upgrades, from data/upgrades.json, and the rules for buying them and what they do.
# Nodeless, so tests can play it: every function takes the levels (id -> how many tiers are bought) it works on.
#
#   barge  the engine, hold, winch and lamp, from Hex's workshop
#   decor  cabin things from the catalogue
#
# A barge entry starts at its "base" (level 0) and steps up a tier at a time. A decor entry is owned at level 1.
# Stats come from the highest tier bought, else the base. A save may hold levels of things no longer sold.

const DATA_PATH := "res://data/upgrades.json"
const SHOPS := ["hex", "catalogue"]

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
	return int(tier.get("cost", 0))

static func can_buy(levels: Dictionary, id: String, credits: int) -> bool:
	return not is_maxed(levels, id) and credits >= cost(levels, id)

# --- Shops ---

# The rows a shop's menu shows, ready for ChoiceMenu: one per entry that still has a tier to buy, plus a row for
# each maxed barge entry so you can see what you've got. id is "buy:<entry id>".
static func offers(levels: Dictionary, shop: String, credits: int) -> Array:
	var rows := []
	for entry: Dictionary in all():
		if entry.shop != shop:
			continue
		var tier := next_tier(levels, entry.id)
		if tier.is_empty():
			if entry.kind == "decor":
				continue
			rows.append({"id": "owned:" + entry.id, "text": current(levels, entry.id).name, "value": "OWNED",
				"enabled": false, "desc": current(levels, entry.id).desc, "why": "You have the best there is."})
			continue
		var short := price(tier) - credits
		var label: String = tier.name
		if entry.kind != "decor":
			label += " " + roman(level(levels, entry.id) + 2)
		var desc: String = tier.desc
		var row := {"id": "buy:" + entry.id, "text": label, "value": "%d CR" % price(tier), "enabled": short <= 0, "desc": desc}
		if short > 0:
			row["why"] = "%d CR short. %s" % [short, desc]
		rows.append(row)
	return rows

static func roman(n: int) -> String:
	return ["", "I", "II", "III", "IV", "V"][clampi(n, 0, 5)]
