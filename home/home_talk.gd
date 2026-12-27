class_name HomeTalk
extends RefCounted
# What the neighbours say, from data/talk.json: a hello the first time, thanks for what they lost, and their everyday lines in turn

const PATH := "res://data/talk.json"

static var _data := {}

var _heard := {}  # id -> everyday chats since the game opened

static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _data

static func name_of(id: String) -> String:
	return data().people[id].name

# What Hex says over each sign
static func mending(sign_id: String) -> Array:
	return _spoken("hex", data().mends[sign_id])

static func hail() -> Array:
	return _spoken("rui", data().hail)

# Hands over what they lost, if it's on the tug
func next(id: String) -> Array:
	var person: Dictionary = data().people[id]
	var said := []
	if not GameState.talked_to.get(id, false):
		GameState.talked_to[id] = true
		said = person.meets
	var lost := Treasures.item_of(id)
	if GameState.treasures.get(lost, "") == Treasures.ABOARD:
		GameState.hand_over(lost)
		return _spoken(id, said + person.thanks)
	if not said.is_empty():
		return _spoken(id, said)
	var heard: int = _heard.get(id, 0)
	_heard[id] = heard + 1
	var chats := everyday(id, GameState.day, Treasures.is_home(GameState.treasures, lost))
	return _spoken(id, chats[heard % chats.size()])

# A day's chats in order. The one about what they lost is the first or the second.
static func everyday(id: String, day: int, has_it_back: bool) -> Array:
	var person: Dictionary = data().people[id]
	var chats := []
	for i: int in person.says.size():
		chats.append(person.says[(day + i) % person.says.size()])
	chats.insert(0 if day % 2 == 1 else 1, person.after if has_it_back else person.misses)
	return chats

static func _spoken(id: String, texts: Array) -> Array:
	return texts.map(func(text: String) -> Dictionary: return {"who": name_of(id), "text": text})
