class_name TerminalScreen
extends SubViewport
# The barge's terminal, drawn in its own viewport so the same picture can sit on the console in the 3D world and
# fill the screen when you're using it (TerminalView). For now it shows the home screen: the apps the terminal will
# run, each offline until its plan row lands. Focus is the terminal's own: the ward's TerminalMode hands it
# move(), pick() and nothing else, so the pad drives it exactly as it drives the ward's menus.

const SCREEN_SIZE := Vector2i(1280, 800)  # The Deck's screen, so the terminal is drawn 1:1 there
const HEADER := "BARGE_OS  //  AFT TERMINAL"
const APPS := [
	{"id": "trace", "name": "SIGNAL TRACE", "about": "Haul records off the canal floor, by night."},
	{"id": "relay", "name": "RELAY", "about": "Calls and messages from the ward."},
	{"id": "reel", "name": "REEL", "about": "Day fishing, with a camera on the float."},
]

var selected := 0
var app_rows: Array[Label] = []
var status_label: Label

func _init() -> void:
	size = SCREEN_SIZE
	transparent_bg = false
	disable_3d = true
	render_target_update_mode = SubViewport.UPDATE_ONCE
	_build_home_screen()

# Redraws every frame while the terminal is in use
func wake() -> void:
	render_target_update_mode = SubViewport.UPDATE_ALWAYS

# Holds its last picture while nobody is looking at it closely, so the console costs nothing on the Deck
func sleep() -> void:
	render_target_update_mode = SubViewport.UPDATE_ONCE

func move(step: int) -> void:
	selected = posmod(selected + step, APPS.size())
	_show_focus()
	_redraw()

func pick() -> void:
	var app: Dictionary = APPS[selected]
	status_label.text = "%s is offline. It comes online in a later update." % app.name
	_redraw()

# While asleep the picture only changes when asked to: one more frame
func _redraw() -> void:
	if render_target_update_mode != SubViewport.UPDATE_ALWAYS:
		render_target_update_mode = SubViewport.UPDATE_ONCE

func _build_home_screen() -> void:
	var background := Panel.new()
	var background_style := StyleBoxFlat.new()
	background_style.bg_color = TerminalStyle.BACKGROUND
	background.add_theme_stylebox_override("panel", background_style)
	background.size = SCREEN_SIZE
	background.theme = TerminalStyle.get_theme()
	add_child(background)
	var column := VBoxContainer.new()
	column.position = Vector2(64, 56)
	column.size = Vector2(SCREEN_SIZE.x - 128, SCREEN_SIZE.y - 112)
	column.add_theme_constant_override("separation", 16)
	background.add_child(column)
	var header := Label.new()
	header.text = HEADER
	TerminalStyle.apply_label(header, TerminalStyle.GREEN, TerminalStyle.SIZE_VALUE)
	column.add_child(header)
	for app in APPS:
		var row := Label.new()
		row.text = "%-14s %s   OFFLINE" % [app.name, app.about]
		row.custom_minimum_size = Vector2(0, 44)
		row.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		TerminalStyle.apply_label(row, TerminalStyle.DIM, TerminalStyle.SIZE_BODY)
		column.add_child(row)
		app_rows.append(row)
	status_label = Label.new()
	TerminalStyle.apply_label(status_label, TerminalStyle.AMBER, TerminalStyle.SIZE_BODY)
	column.add_child(status_label)
	_show_focus()

func _show_focus() -> void:
	for index in app_rows.size():
		var row := app_rows[index]
		var focused := index == selected
		row.add_theme_stylebox_override("normal", TerminalStyle.focus_style() if focused else TerminalStyle.panel_style())
		row.add_theme_color_override("font_color", TerminalStyle.TEXT if focused else TerminalStyle.DIM)
