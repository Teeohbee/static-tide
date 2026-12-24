class_name DevNotes
extends CanvasLayer
# F1 in a game run from source: holds the game, takes its picture and asks what's wrong. Left out of every export
# (export_presets.cfg); the ward loads it by path.

const OVER_THE_FILM := 110
const CLOSING_ACTIONS: Array[String] = ["act", "pause", "back"]  # Enter, Escape and Backspace play the game too

var ward: Ward
var folder := ProjectSettings.globalize_path(DevNote.FOLDER)
var grab_frame: Callable = _finished_frame
var errors := DevErrorLog.new()
var is_open := false  # From F1 until the game has its hands back
var writing := false  # The window is up
var words: TextEdit
var _window: Control
var _thumbnail: TextureRect
var _where: Label
var _screenshot: Image
var _context := {}
var _mouse_mode := Input.MOUSE_MODE_VISIBLE

func _init(in_ward: Ward) -> void:
	name = "DevNotes"
	ward = in_ward
	layer = OVER_THE_FILM
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_window()

func _enter_tree() -> void:
	OS.add_logger(errors)

func _exit_tree() -> void:
	OS.remove_logger(errors)

func _input(event: InputEvent) -> void:
	var press := event as InputEventKey
	if press == null or not press.pressed:
		return
	if press.keycode == KEY_F1 or press.physical_keycode == KEY_F1:
		get_viewport().set_input_as_handled()
		if not press.echo and not get_tree().paused:
			_open()
	elif writing and press.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_close()
	elif writing and press.keycode in [KEY_ENTER, KEY_KP_ENTER] and not press.shift_pressed:
		get_viewport().set_input_as_handled()
		if not press.echo:
			_send()

func _process(_delta: float) -> void:
	if is_open and not writing and _screenshot == null and not CLOSING_ACTIONS.any(Input.is_action_pressed):
		is_open = false
		get_tree().paused = false

func _open() -> void:
	is_open = true
	get_tree().paused = true
	_context = _describe_the_moment()
	_screenshot = Image.new()  # Being taken
	_screenshot = await grab_frame.call()
	_thumbnail.texture = ImageTexture.create_from_image(_screenshot)
	_where.text = "%s   DAY %d   %02d:%02d" % [_context.mode, GameState.day, int(GameState.hour), int(fmod(GameState.hour, 1.0) * 60.0)]
	_where.modulate = Color.WHITE
	words.text = ""
	_window.visible = true
	writing = true
	_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	words.grab_focus()

func _finished_frame() -> Image:
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()

func _send() -> void:
	var note := words.text.strip_edges()
	if note == "":
		return
	if DevNote.save(folder, note, _screenshot, _context) == "":
		_where.text = "COULDN'T SAVE TO " + folder
		_where.modulate = UiKit.RED
		return
	_close()

func _close() -> void:
	writing = false
	_window.visible = false
	words.release_focus()
	_screenshot = null
	_thumbnail.texture = null
	Input.mouse_mode = _mouse_mode

func _describe_the_moment() -> Dictionary:
	var ashore := ward.shore.is_ashore()
	var player: Node3D = ward.walker if ashore else ward.barge
	return {
		"scene": ward.scene_file_path,
		"mode": Ward.Mode.keys()[ward.mode],
		"player": "in Rui's shop" if ward.shore.inside else ("ashore" if ashore else "on the barge"),
		"player_position": _numbers(player.global_position),
		"player_heading_degrees": snappedf(rad_to_deg(ward.walker.heading if ashore else ward.barge.heading), 0.1),
		"camera_position": _numbers(ward.camera.global_position),
		"camera_rotation_degrees": _numbers(ward.camera.global_rotation_degrees),
		"camera_fov": ward.camera.fov,
		"day": GameState.day,
		"hour": snappedf(GameState.hour, 0.01),
		"weather": GameState.weather(),
		"errors": errors.recent(),
	}

static func _numbers(v: Vector3) -> Array[float]:
	return [snappedf(v.x, 0.01), snappedf(v.y, 0.01), snappedf(v.z, 0.01)]

func _build_window() -> void:
	_window = Control.new()
	_window.set_anchors_preset(Control.PRESET_FULL_RECT)
	_window.theme = UiKit.theme()
	_window.visible = false
	add_child(_window)
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.0, 0.0, 0.03, 0.55)
	_window.add_child(shade)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	_window.add_child(centre)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.panel_style(UiKit.AMBER, 0.95))
	centre.add_child(panel)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 24)
	panel.add_child(columns)
	_thumbnail = TextureRect.new()
	_thumbnail.custom_minimum_size = Vector2(320, 200)
	_thumbnail.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_thumbnail.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	columns.add_child(_thumbnail)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 12)
	columns.add_child(rows)
	rows.add_child(UiKit.display("DEV NOTE", 28))
	_where = UiKit.mono("", 18)
	rows.add_child(_where)
	words = TextEdit.new()
	words.custom_minimum_size = Vector2(460, 110)
	words.placeholder_text = "What's wrong here?"
	words.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	words.add_theme_font_size_override("font_size", 24)
	words.add_theme_color_override("font_color", UiKit.BONE)
	for state: String in ["normal", "focus"]:
		words.add_theme_stylebox_override(state, _box(UiKit.INK, UiKit.FAINT))
	rows.add_child(words)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 16)
	rows.add_child(foot)
	var keys := UiKit.mono("ENTER send   ESC cancel", 18)
	keys.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(keys)
	var send := Button.new()
	send.text = "Send"
	send.focus_mode = Control.FOCUS_NONE
	send.add_theme_font_size_override("font_size", 24)
	send.add_theme_color_override("font_color", UiKit.AMBER)
	for state: String in ["normal", "hover", "pressed"]:
		send.add_theme_stylebox_override(state, _box(UiKit.INK, UiKit.AMBER if state == "normal" else UiKit.BONE))
	send.pressed.connect(_send)
	foot.add_child(send)

static func _box(fill: Color, edge: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(1)
	box.set_content_margin_all(10)
	return box
