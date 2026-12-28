class_name Wanderer
extends RefCounted
# Presses anything, to find ways of getting stuck. It won't quit or start again, as those only end the test.

const ACTIONS: Array[String] = ["act", "act", "act", "back", "pause", "next_target", "first_person", "move_up", "move_down", "move_left", "move_right"]
const HELD: Array[String] = ["throttle", "astern", "reel", "act"]
const LEAVES_ALONE: Array[String] = ["quit", "title", "start_over"]

var pad := Pad.new()
var _rng := RandomNumberGenerator.new()
var _changes_in := 0.0

func _init(from: int) -> void:
	_rng.seed = from

func let_go() -> void:
	pad.let_go()

func play(here: Node, delta: float) -> void:
	pad.tick(delta)
	_changes_in -= delta
	var picked := _picked(here)
	if picked != "":
		_let_go_of_the_sticks()
	elif _changes_in <= 0.0:
		_changes_in = _rng.randf_range(0.2, 2.5)
		pad.push(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0))
		for action in HELD:
			pad.hold(action, float(_rng.randf() < 0.35))
	if _rng.randf() < 0.1:
		pad.tap("move_down" if picked in LEAVES_ALONE else ACTIONS[_rng.randi_range(0, ACTIONS.size() - 1)])

# In a menu, one thing at a time: a held A as the stick moves on could pick anything
func _let_go_of_the_sticks() -> void:
	_changes_in = 0.0
	pad.push(0.0, 0.0)
	for action in HELD:
		pad.hold(action, 0.0)

static func _picked(here: Node) -> String:
	var menu: ChoiceMenu = here.get("menu")
	if here is Home and (here as Home).mode == Zone.Mode.TITLE:
		var title := (here as Home).title
		return title.options[title.selected].id if title.pressed_start else ""
	return menu.options[menu.selected].id if menu != null and menu.is_open() else ""
