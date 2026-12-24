class_name FindsTable
extends CanvasLayer
# Home: what tonight's finds come to. On a switch (LB): what's known of one home, putting one thing out on the rail, and the two together.

signal closed

enum Way { BOTH, ONE_HOME, RAIL }

const WAYS := {Way.BOTH: "One home, one thing out", Way.ONE_HOME: "One home at a time", Way.RAIL: "Put one thing out"}

var way := Way.BOTH
var book: FindsBook
var _new_lines: Array[String] = []
var _picked := 0
var _home := 0
var _newest := 0
var _said := ""
var _put := false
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
		var ids: Array = book.data.homes[_home].things.map(func(thing: Dictionary) -> String: return thing.id)
		_newest = ids.find(latest[-1].id)
	_said = ""
	_put = false
	_picked = 0 if way == Way.RAIL else _newest
	visible = true
	Audio.play_cue("door")
	_write()

func _index_of(home_id: String) -> int:
	for i: int in book.data.homes.size():
		if book.data.homes[i].id == home_id:
			return i
	return 0

func play() -> void:
	if Input.is_action_just_pressed("next_target"):
		way = ((way + 1) % Way.size()) as Way
		_picked = 0 if way == Way.RAIL else _newest
		_write()
	var step := int(Input.is_action_just_pressed("move_down")) - int(Input.is_action_just_pressed("move_up"))
	var across := int(Input.is_action_just_pressed("move_right")) - int(Input.is_action_just_pressed("move_left"))
	if step != 0 or across != 0:
		_picked = maxi(_picked + step, 0)
		if way != Way.RAIL:
			_home = posmod(_home + across, book.data.homes.size())
		Audio.play_cue("ui_move")
		_write()
	if Input.is_action_just_pressed("act") and way != Way.ONE_HOME and not _put:
		_put_out()
	elif Input.is_action_just_pressed("back"):
		visible = false
		closed.emit()

func _write() -> void:
	for row in _rows.get_children():
		row.free()
	_row(UiKit.mono("LB  %s        B  cast off again        sold tonight  %d" % [WAYS[way], _earned], 18, UiKit.AMBER))
	if way == Way.RAIL:
		_write_rail()
	else:
		_write_home()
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
	if way == Way.BOTH:
		_row(UiKit.label("", 4))
		_write_passer()

func _write_passer() -> void:
	var passer := book.passing()
	if _said != "":
		_row(UiKit.label(_said, 26, UiKit.TEAL))
		return
	_row(UiKit.label("%s comes by tonight, who %s." % [passer.name, passer.wonders], 24, UiKit.TEAL))
	var thing := _picked_thing()
	if not thing.is_empty():
		_row(UiKit.label("A  put it out on the rail: %s" % thing.name.to_lower(), 22, UiKit.DIM))

# The one that would go out on the rail, or nothing if it isn't found, isn't a possession or has been spoken for
func _picked_thing() -> Dictionary:
	var things := book.things_to_put_out()
	if way == Way.RAIL:
		return things[_picked] if _picked < things.size() else {}
	var here: Dictionary = book.data.homes[_home].things[_picked]
	return here if here in things else {}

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
		if i == _picked:
			_row(UiKit.label("      " + things[i].home, 24, UiKit.DIM))

func _put_out() -> void:
	var thing := _picked_thing()
	if thing.is_empty():
		return
	var says := book.put_out(thing)
	_put = true
	_said = "%s stops.\n%s" % [book.passing().name, says] if says != "" else "%s nods, and walks on. It'll keep." % book.passing().name
	Audio.play_cue("gift" if says != "" else "ui_deny")
	_write()

func _draw_view() -> void:
	_view.draw_rect(Rect2(Vector2.ZERO, _view.size), Color(UiKit.INK, 0.94))
