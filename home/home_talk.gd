class_name HomeTalk
extends RefCounted
# What the neighbours say, from data/talk.json: a hello the first time, then their everyday lines in turn

const PATH := "res://data/talk.json"

static var _data := {}

var _heard := {}  # id -> everyday chats since the game opened

static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _data

static func name_of(id: String) -> String:
	return data().people[id].name

static func hail() -> Array:
	return _spoken("rui", data().hail)

func next(id: String) -> Array:
	var person: Dictionary = data().people[id]
	if not GameState.talked_to.get(id, false):
		GameState.talked_to[id] = true
		return _spoken(id, person.meets)
	var heard: int = _heard.get(id, 0)
	_heard[id] = heard + 1
	return _spoken(id, person.says[(GameState.day + heard) % person.says.size()])

static func _spoken(id: String, texts: Array) -> Array:
	return texts.map(func(text: String) -> Dictionary: return {"who": name_of(id), "text": text})
