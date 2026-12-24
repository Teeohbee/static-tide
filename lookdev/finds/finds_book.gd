class_name FindsBook
extends RefCounted
# What lies where each night, what's aboard, and what the finds come to at home

const DATA := "res://lookdev/finds/finds.json"
const HOLD := 6
const PLACES := 9
const HOMES_A_NIGHT := 2

var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA))
var night := 0
var found: Array[String] = []  # Ids of everything placed by hand that's come home
var aboard: Array[Dictionary] = []
var money := 0
var told: Array[String] = []  # Things somebody has stopped for
var rng := RandomNumberGenerator.new()
var _met := {}  # Salvage -> times dealt, so it doesn't say the same thing twice running

func _init(seed_value := 5) -> void:
	rng.seed = seed_value

# Nine places out of these, each with something in it. A home's things lie near where it stood.
func deal(places: Array[Vector2]) -> Array[Dictionary]:
	night += 1
	aboard.clear()
	var free := places.duplicate()
	var dealt: Array[Dictionary] = []
	for i: int in data.homes.size():
		var home: Dictionary = data.homes[(night + i) % data.homes.size()]
		if dealt.size() >= HOMES_A_NIGHT:
			break
		var left: Array = home.things.filter(func(thing: Dictionary) -> bool: return thing.id not in found)
		if not left.is_empty():
			var find: Dictionary = _pick(left).duplicate()
			find.home_id = home.id
			var near := Vector2(home.near[0], home.near[1])
			free.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(near) < b.distance_to(near))
			dealt.append(_laid(find, free.pop_at(rng.randi_range(0, 3))))
	var tokens: Array = data.collectables.filter(func(token: Dictionary) -> bool: return token.id not in found)
	if not tokens.is_empty() and night % 2 == 1:
		var token: Dictionary = tokens[0].duplicate()
		token.merge({"kind": "collectable", "form": "case", "big": false})
		dealt.append(_laid(token, free.pop_at(rng.randi_range(0, free.size() - 1))))
	var salvage: Array = data.salvage.duplicate()
	for i in PLACES - dealt.size():
		var piece: Dictionary = salvage.pop_at(rng.randi_range(0, salvage.size() - 1)).duplicate()
		piece.kind = "salvage"
		piece.surface = piece.surfaces[_met.get(piece.name, night) % piece.surfaces.size()]
		_met[piece.name] = _met.get(piece.name, night) + 1
		dealt.append(_laid(piece, free.pop_at(rng.randi_range(0, free.size() - 1))))
	return dealt

func _laid(find: Dictionary, at: Vector2) -> Dictionary:
	find.at = at
	find.merge(FindsHaul.made_up(rng, find.big), true)
	return find

func _pick(from: Array) -> Variant:
	return from[rng.randi_range(0, from.size() - 1)]

static func slots(find: Dictionary) -> int:
	return {"salvage": int(find.get("slots", 1)), "record": 0}.get(find.kind, 1)

func used() -> int:
	return aboard.reduce(func(sum: int, find: Dictionary) -> int: return sum + slots(find), 0)

func fits(find: Dictionary) -> bool:
	return used() + slots(find) <= HOLD

# Salvage is sold; the rest is kept. Returns what the new things add up to with what was there.
func carry_in() -> Array[String]:
	var before := joined()
	for find in aboard:
		if find.kind == "salvage":
			money += int(find.worth)
		elif find.id not in found:
			found.append(find.id)
	aboard.clear()
	return joined().filter(func(line: String) -> bool: return line not in before)

func joined(home_id := "") -> Array[String]:
	var lines: Array[String] = []
	for home: Dictionary in data.homes:
		if home_id != "" and home.id != home_id:
			continue
		for join: Dictionary in home.joins:
			if join.needs.all(func(id: String) -> bool: return id in found):
				lines.append(join.says)
	return lines

# --- One thing on the rail ---

func passing() -> Dictionary:
	return data.passers[night % data.passers.size()]

func things_to_put_out() -> Array[Dictionary]:
	var things: Array[Dictionary] = []
	for home: Dictionary in data.homes:
		for thing: Dictionary in home.things:
			if thing.id in found and thing.kind == "possession" and thing.id not in told:
				things.append(thing)
	return things

# What tonight's passer says about it, or "" if they walk by
func put_out(thing: Dictionary) -> String:
	var says: String = passing().knows.get(thing.id, "")
	if says != "":
		told.append(thing.id)
	return says
