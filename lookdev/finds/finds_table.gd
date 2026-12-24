class_name FindsTable
extends CanvasLayer
# Home: what tonight's finds come to. Three ideas on a switch (LB): what's known of one home, washing a find, and putting one thing out on the rail.

signal closed

enum Way { ONE_HOME, WASH, RAIL }

const WAYS := {Way.ONE_HOME: "One home at a time", Way.WASH: "Wash it", Way.RAIL: "Put one thing out"}
const CLOTH := 70.0
const WIPES := 620.0  # Pixels a second
const MUD := Vector2i(44, 20)
const MUD_AT := Rect2(170, 300, 940, 330)

var way := Way.ONE_HOME
var book: FindsBook
var _new_lines: Array[String] = []
var _picked := 0
var _home := 0
var _said := ""
var _put := false
var _mud := PackedByteArray()
var _wiping := Vector2.ZERO
var _view := Control.new()
var _rows := VBoxContainer.new()
var _earned := 0

func _ready() -> void:
	layer = 5
	visible = false
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.draw.connect(_draw_view)
	add_child(_view)
	_rows.position = Vector2(110, 70)
	_rows.add_theme_constant_override("separation", 7)
	add_child(_rows)

func open(with: FindsBook) -> void:
	book = with
	var latest := book.aboard.filter(func(find: Dictionary) -> bool: return find.has("home_id"))
	var had := book.money
	_new_lines = book.carry_in()
	_earned = book.money - had
	if not latest.is_empty():
		_home = _index_of(latest[-1].home_id)
	_said = ""
	_put = false
	_picked = 0
	visible = true
	Audio.play_cue("door")
	_start_washing()
	_write()

func _index_of(home_id: String) -> int:
	for i: int in book.data.homes.size():
		if book.data.homes[i].id == home_id:
			return i
	return 0

func play(delta: float) -> void:
	if Input.is_action_just_pressed("next_target"):
		way = ((way + 1) % Way.size()) as Way
		_picked = 0
		_write()
	if way == Way.WASH:
		_wash(delta)
	var step := int(Input.is_action_just_pressed("move_down")) - int(Input.is_action_just_pressed("move_up"))
	var across := int(Input.is_action_just_pressed("move_right")) - int(Input.is_action_just_pressed("move_left"))
	if way != Way.WASH and (step != 0 or across != 0):
		_picked = maxi(_picked + step, 0)
		if way == Way.ONE_HOME:
			_home = posmod(_home + across, book.data.homes.size())
		Audio.play_cue("ui_move")
		_write()
	if Input.is_action_just_pressed("act") and way == Way.RAIL and not _put:
		_put_out()
	elif Input.is_action_just_pressed("back"):
		visible = false
		closed.emit()

func _write() -> void:
	for row in _rows.get_children():
		row.free()
	_row(UiKit.mono("LB  %s        B  cast off again        sold tonight  %d" % [WAYS[way], _earned], 18, UiKit.AMBER))
	match way:
		Way.ONE_HOME:
			_write_home()
		Way.WASH:
			_row(UiKit.display("Wash it", 34))
			_row(UiKit.label("Stick: wipe" if _latest() != "" else "Nothing from a home yet.", 24))
		Way.RAIL:
			_write_rail()
	_view.queue_redraw()

func _row(label: Label) -> Label:
	label.custom_minimum_size.x = 1060
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rows.add_child(label)
	return label

func _write_home() -> void:
	var home: Dictionary = book.data.homes[_home]
	_row(UiKit.display(home.name, 34))
	_row(UiKit.label(home.where, 22, UiKit.DIM))
	_picked = mini(_picked, home.things.size() - 1)
	for i: int in home.things.size():
		var thing: Dictionary = home.things[i]
		var known: bool = thing.id in book.found
		_row(UiKit.bold(("> " if i == _picked else "   ") + (thing.name if known else ". . ."), 26, UiKit.BONE if known else UiKit.FAINT))
		if i == _picked and known:
			_row(UiKit.label("      " + thing.home, 24, UiKit.TEAL))
	_row(UiKit.label("", 8))
	for line in book.joined(home.id):
		_row(UiKit.label(("New:  " if line in _new_lines else "") + line, 25, UiKit.AMBER if line in _new_lines else UiKit.BONE))

func _write_rail() -> void:
	_row(UiKit.display("Put one thing out on the rail", 34))
	var passer := book.passing()
	_row(UiKit.label("Coming by tonight: %s, who %s." % [passer.name.to_lower(), passer.wonders], 25, UiKit.TEAL))
	var things := book.things_to_put_out()
	_picked = clampi(_picked, 0, maxi(things.size() - 1, 0))
	if _said != "":
		_row(UiKit.label(_said, 28, UiKit.AMBER))
		return
	if things.is_empty():
		_row(UiKit.label("Nothing of anybody's to put out yet.", 24))
	for i in things.size():
		_row(UiKit.bold(("> " if i == _picked else "   ") + things[i].name, 26))
	if not things.is_empty():
		_row(UiKit.label("      " + things[_picked].home, 24, UiKit.DIM))

func _put_out() -> void:
	var things := book.things_to_put_out()
	if things.is_empty():
		return
	var says := book.put_out(things[_picked])
	_put = true
	_said = "%s stops.\n%s" % [book.passing().name, says] if says != "" else "%s nods, and walks on. It'll keep." % book.passing().name
	Audio.play_cue("gift" if says != "" else "ui_deny")
	_write()

# --- Washing ---

func _latest() -> String:
	for i in range(book.found.size() - 1, -1, -1):
		for home: Dictionary in book.data.homes:
			for thing: Dictionary in home.things:
				if thing.id == book.found[i]:
					return "%s\n%s" % [thing.name, thing.home]
	return ""

func _start_washing() -> void:
	_mud.resize(MUD.x * MUD.y)
	_mud.fill(1)
	_wiping = MUD_AT.get_center()

func _wash(delta: float) -> void:
	var push := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if push == Vector2.ZERO or _latest() == "":
		return
	_wiping = (_wiping + push * WIPES * delta).clamp(MUD_AT.position, MUD_AT.end)
	for x in MUD.x:
		for y in MUD.y:
			if _cell(x, y).get_center().distance_to(_wiping) < CLOTH:
				_mud[y * MUD.x + x] = 0
	_view.queue_redraw()

func _cell(x: int, y: int) -> Rect2:
	var size := MUD_AT.size / Vector2(MUD)
	return Rect2(MUD_AT.position + Vector2(x, y) * size, size + Vector2.ONE)

func _draw_view() -> void:
	_view.draw_rect(Rect2(Vector2.ZERO, _view.size), Color(UiKit.INK, 0.94))
	if way != Way.WASH or book == null or _latest() == "":
		return
	_view.draw_rect(MUD_AT, UiKit.BONE)
	var lines := _latest().split("\n")
	_view.draw_multiline_string(UiKit.DISPLAY_FONT, MUD_AT.position + Vector2(30, 80), lines[0], HORIZONTAL_ALIGNMENT_LEFT, MUD_AT.size.x - 60, 34, 2, UiKit.INK)
	_view.draw_multiline_string(UiKit.BODY_FONT, MUD_AT.position + Vector2(30, 170), lines[1], HORIZONTAL_ALIGNMENT_LEFT, MUD_AT.size.x - 60, 30, 4, UiKit.INK)
	for x in MUD.x:
		for y in MUD.y:
			if _mud[y * MUD.x + x] == 1:
				_view.draw_rect(_cell(x, y), Color(0.27, 0.22, 0.16).darkened(0.06 * ((x * 7 + y * 13) % 4)))
	_view.draw_arc(_wiping, CLOTH, 0, TAU, 32, UiKit.AMBER, 3.0)
