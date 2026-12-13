class_name TerminalScreen
extends SubViewport
# The barge's terminal, drawn in its own viewport so the same picture can sit on the console in the 3D world and
# fill the screen when you're using it (TerminalView). It opens on the home screen: the apps the terminal runs.
# Picking SIGNAL TRACE on a night moored at a site opens tonight's dive
# (TraceApp, drawn by TraceView); RELAY plays the calls and texts due (RelayApp, drawn by RelayView); BOARD is the
# open job's deduce board (BoardApp, drawn by BoardView); REEL is day fishing at the spot the barge is at (ReelApp,
# drawn by ReelView). Focus is the terminal's own: the ward's TerminalMode hands
# it move(), move_sideways(), pick(), tick_app() and close_app(), so the pad drives it exactly as it drives the
# ward's menus.

const SCREEN_SIZE := Vector2i(1280, 800)  # The Deck's screen, so the terminal is drawn 1:1 there
const HEADER := "BARGE_OS  //  AFT TERMINAL"
const APPS := [
	{"id": "trace", "name": "SIGNAL TRACE", "about": "Haul records off the canal floor, by night."},
	{"id": "relay", "name": "RELAY", "about": "Calls and messages from the ward."},
	{"id": "board", "name": "BOARD", "about": "Piece together what the records say."},
	{"id": "reel", "name": "REEL", "about": "Day fishing at the spot the barge is at."},
]

var selected := 0
var app_rows: Array[Label] = []
var status_label: Label
var home_screen: Control
var trace_view: TraceView
var trace_app: TraceApp  # Tonight's dive while the app is open, or null
var relay_view: RelayView
var relay_app: RelayApp  # The relay while its app is open, or null
var board_view: BoardView
var board_app: BoardApp  # The job's board while its app is open, or null
var reel_view: ReelView
var reel_app: ReelApp  # Day fishing while its app is open, or null
var spot_here := ""  # The fishing spot the barge is at, set by whoever opens the terminal
var reel_rng := RandomNumberGenerator.new()

func _init() -> void:
	size = SCREEN_SIZE
	transparent_bg = false
	disable_3d = true
	render_target_update_mode = SubViewport.UPDATE_ONCE
	_build_home_screen()

# The home rows follow the game, so the RELAY row shows a waiting call on the sleeping console too
func _ready() -> void:
	GameState.changed.connect(_on_game_changed)
	refresh_home_rows()

func _on_game_changed() -> void:
	refresh_home_rows()
	_redraw()

# Redraws every frame while the terminal is in use
func wake() -> void:
	refresh_home_rows()
	render_target_update_mode = SubViewport.UPDATE_ALWAYS

# The RELAY row says how many calls and texts are waiting, so a call isn't missed
static func relay_row_status(waiting: int) -> String:
	return "READY" if waiting == 0 else "%d NEW" % waiting

func _home_row_text(app: Dictionary, relay_waiting: int) -> String:
	var status := "READY"
	if app.id == "relay":
		status = relay_row_status(relay_waiting)
	return "%-14s %s   %s" % [app.name, app.about, status]

func refresh_home_rows() -> void:
	var relay_waiting := RelayApp.new(GameRelayState.new(), RelayScripts.all_scripts(), GameState.relay_flags()).queue.size()
	for index in APPS.size():
		app_rows[index].text = _home_row_text(APPS[index], relay_waiting)

# Holds its last picture while nobody is looking at it closely, so the console costs nothing on the Deck
func sleep() -> void:
	render_target_update_mode = SubViewport.UPDATE_ONCE

func move(step: int) -> void:
	if relay_app != null:
		relay_app.move(step)
		relay_view.queue_redraw()
		_redraw()
		return
	if board_app != null:
		board_app.move(step)
		board_view.queue_redraw()
		_redraw()
		return
	if trace_app != null or reel_app != null:
		return
	selected = posmod(selected + step, APPS.size())
	_show_focus()
	_redraw()

# Left and right: the board changes a blank's word, REEL changes bait while charging. True if anything changed,
# so the click only plays then (on REEL, left and right also steer against a fish's run).
func move_sideways(step: int) -> bool:
	if reel_app != null:
		return reel_app.move_sideways(step)
	if board_app == null:
		return false
	board_app.change_word(step)
	board_view.queue_redraw()
	_redraw()
	return true

# Opens an app by id, as if it had been picked on the home screen
func open_app(app_id: String) -> void:
	var index := APPS.find_custom(func(app: Dictionary) -> bool: return app.id == app_id)
	if index == -1:
		return
	selected = index
	_show_focus()
	pick()

func pick() -> void:
	var app: Dictionary = APPS[selected]
	if app.id == "relay":
		_open_relay()
	elif app.id == "board":
		_open_board()
	elif app.id == "reel":
		if GameState.night_dive != null:
			status_label.text = "No fishing during a dive. REEL is for the day."
		else:
			_open_reel()
	elif GameState.night_dive == null:
		status_label.text = "No dive tonight. Moor at a fishing spot at dusk to dive it."
	else:
		_open_trace(GameState.night_dive)
	_redraw()

func app_open() -> bool:
	return trace_app != null or relay_app != null or board_app != null or reel_app != null

# Feeds the open app the act button, and REEL the trigger and the stick too
func tick_app(delta: float, act_down: bool, act_pressed: bool, reel := 0.0, steer := 0.0) -> void:
	if reel_app != null:
		reel_app.tick(delta, act_down, act_pressed, reel, steer)
		reel_view.advance(delta)
	elif trace_app != null:
		trace_app.tick(delta, act_down, act_pressed)
		trace_view.advance(delta)
	elif relay_app != null and act_pressed:
		relay_app.press_act()
		relay_view.queue_redraw()
		_redraw()
	elif board_app != null and act_pressed:
		board_app.press_act()
		board_view.queue_redraw()
		_redraw()

# Back to the home screen, if the app can be left now
func close_app() -> bool:
	if trace_app != null and not trace_app.can_leave():
		return false
	if reel_app != null and not reel_app.can_leave():
		return false
	if relay_app != null:
		if not relay_app.can_leave():
			return false
		relay_app.leave()
	trace_app = null
	trace_view.app = null
	trace_view.visible = false
	relay_app = null
	relay_view.app = null
	relay_view.visible = false
	board_app = null
	board_view.app = null
	board_view.visible = false
	reel_app = null
	reel_view.app = null
	reel_view.visible = false
	home_screen.visible = true
	status_label.text = ""
	refresh_home_rows()
	_redraw()
	return true

func _open_relay() -> void:
	relay_app = RelayApp.new(GameRelayState.new(), RelayScripts.all_scripts(), GameState.relay_flags())
	relay_app.played.connect(GameState.mark_relay_played)
	relay_app.job_offered.connect(offer_job)
	relay_app.start()
	relay_view.app = relay_app
	relay_view.visible = true
	relay_view.queue_redraw()
	home_screen.visible = false

# A job offered over the relay opens in the job book (GameState checks the id and saves)
func offer_job(job_id: String) -> void:
	GameState.offer_job(job_id)

func _open_board() -> void:
	board_app = BoardApp.new(GameState.jobs, GameState.word_bank)
	board_app.kept.connect(GameState.save)
	board_view.app = board_app
	board_view.visible = true
	board_view.queue_redraw()
	home_screen.visible = false

func _open_reel() -> void:
	reel_rng.randomize()
	reel_app = ReelApp.new(spot_here, reel_rng)
	reel_app.landed.connect(GameState.save)
	reel_view.app = reel_app
	reel_view.visible = true
	reel_view.queue_redraw()
	home_screen.visible = false

func _open_trace(tonight: DiveSession) -> void:
	trace_app = TraceApp.new(tonight)
	trace_app.landed.connect(GameState.record_landing)
	trace_view.app = trace_app
	trace_view.visible = true
	trace_view.queue_redraw()
	home_screen.visible = false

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
	home_screen = background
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
		row.text = _home_row_text(app, 0)
		row.custom_minimum_size = Vector2(0, 44)
		row.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		TerminalStyle.apply_label(row, TerminalStyle.DIM, TerminalStyle.SIZE_BODY)
		column.add_child(row)
		app_rows.append(row)
	status_label = Label.new()
	TerminalStyle.apply_label(status_label, TerminalStyle.AMBER, TerminalStyle.SIZE_BODY)
	column.add_child(status_label)
	_show_focus()
	trace_view = TraceView.new()
	trace_view.visible = false
	add_child(trace_view)
	relay_view = RelayView.new()
	relay_view.visible = false
	add_child(relay_view)
	board_view = BoardView.new()
	board_view.visible = false
	add_child(board_view)
	reel_view = ReelView.new()
	reel_view.visible = false
	add_child(reel_view)

func _show_focus() -> void:
	for index in app_rows.size():
		var row := app_rows[index]
		var focused := index == selected
		row.add_theme_stylebox_override("normal", TerminalStyle.focus_style() if focused else TerminalStyle.panel_style())
		row.add_theme_color_override("font_color", TerminalStyle.TEXT if focused else TerminalStyle.DIM)
