class_name Treasures
extends RefCounted
# The finds that are never sold, from data/treasures.json: what the neighbours lost, and neon signs for Hex to mend. Works on the save's record of them (id -> ABOARD or HOME).

const PATH := "res://data/treasures.json"
const ITEM := "item"
const SIGN := "sign"
const ABOARD := "aboard"  # On the tug, not yet handed over
const HOME := "home"

static var _all: Array = []

static func all() -> Array:
	if _all.is_empty():
		_all = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _all

static func record(id: String) -> Dictionary:
	for it: Dictionary in all():
		if it.id == id:
			return it
	return {}

static func ids(kind: String) -> Array[String]:
	var found: Array[String] = []
	for it: Dictionary in all():
		if it.kind == kind:
			found.append(it.id)
	return found

static func unfound(found: Dictionary) -> Array:
	return all().filter(func(it: Dictionary) -> bool: return not found.has(it.id))

static func aboard(found: Dictionary, kind := "") -> Array:
	return all().filter(func(it: Dictionary) -> bool: return found.get(it.id, "") == ABOARD and kind in ["", it.kind])

static func how_many_home(found: Dictionary, kind: String) -> int:
	return ids(kind).filter(func(id: String) -> bool: return is_home(found, id)).size()

static func is_home(found: Dictionary, id: String) -> bool:
	return found.get(id, "") == HOME

# What this neighbour lost
static func item_of(owner: String) -> String:
	for it: Dictionary in all():
		if it.get("owner", "") == owner:
			return it.id
	return ""
