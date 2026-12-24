class_name StartScreen
extends Control
# What the game opens on when steam-tools' launch.sh offers prototypes: the main game, or one of them. The launcher
# runs the one written to NEXT_FILE once the game has quit. With none to offer it goes straight to the main game.

const MAIN_SCENE := "res://world/ward.tscn"
const LIST_FILE := "list"  # A line each: tag, title, updated and build id, separated by tabs
const NEXT_FILE := "next"

var folder := OS.get_environment("PROTOTYPES_FOLDER")
var open_main_game := func() -> void: get_tree().change_scene_to_file(MAIN_SCENE)
var quit_to_launcher := func() -> void: get_tree().quit()
var chosen := 0  # 0 is the main game, then the prototypes in order

var _prototypes: Array[Dictionary] = []
var _rows: Array[Label] = []
var _done := false

func _ready() -> void:
	_prototypes = read_prototypes(folder)
	if _prototypes.is_empty():
		_done = true
		open_main_game.call_deferred()
		return
	_build()
	_show_chosen()

func _process(_delta: float) -> void:
	if _done:
		return
	var step := int(Input.is_action_just_pressed("move_down")) - int(Input.is_action_just_pressed("move_up"))
	if step != 0:
		chosen = posmod(chosen + step, _rows.size())
		_show_chosen()
	elif Input.is_action_just_pressed("act"):
		_play_chosen()

static func read_prototypes(from_folder: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if from_folder.is_empty():
		return found
	for line in FileAccess.get_file_as_string(from_folder.path_join(LIST_FILE)).split("\n", false):
		var fields := line.split("\t")
		if fields.size() >= 3:
			found.append({"tag": fields[0], "title": fields[1].trim_prefix("Static Tide - "), "updated": fields[2]})
	return found

func _play_chosen() -> void:
	if chosen == 0:
		_done = true
		open_main_game.call()
		return
	var next := FileAccess.open(folder.path_join(NEXT_FILE), FileAccess.WRITE)
	if next == null:
		push_error("Can't write %s: %s" % [NEXT_FILE, error_string(FileAccess.get_open_error())])
		return
	next.store_line(str(_prototypes[chosen - 1].tag))
	next.close()
	_done = true
	quit_to_launcher.call()

func _build() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.color = UiKit.INK
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 14)
	centre.add_child(list)
	_add_row(list, "Main game")
	for prototype in _prototypes:
		_add_row(list, "%s   %s" % [prototype.title, str(prototype.updated).left(10)])

func _add_row(list: VBoxContainer, words: String) -> void:
	var row := UiKit.label(words, 36)
	list.add_child(row)
	_rows.append(row)

func _show_chosen() -> void:
	for i in _rows.size():
		_rows[i].modulate.a = 1.0 if i == chosen else 0.4
