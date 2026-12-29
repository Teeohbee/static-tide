class_name HeldGame
extends Node
# Plays a new game a turn at a time for somebody who sees only stills: it holds, saves one, waits for presses, plays them and holds again.
#   godot --path . --fixed-fps 60 res://tools/evaluate/held_game.tscn -- --out=<folder> [--hide-hints] [--turns=150]
# Each turn it writes still-<n>.png then turn-<n>.json, and waits for press-<n>.json: {"presses": [{"hold": ["RT"], "seconds": 2}]} or {"stop": true}. If they quit the game it writes left.json.

enum { SETTLING, HELD, PLAYING, LIFTING }

const SIZE := Vector2i(1280, 800)
const SETTLES := 0.5  # Seconds with nothing on the move before each still
const SETTLES_AT_MOST := 14.0
const GIVES_UP_LIFTING := 90.0
const NOBODY_THERE := 900.0  # Real seconds without an answer
const NAP := 30  # Milliseconds
const STEPS: Array[String] = ["out", "lifted", "home", "sold", "out_again"]

var folder := "user://held_game"
var hides_hints := false
var most_turns := 150
var log := PlayLog.new()
var stage := SubViewport.new()
var pad := PadSteps.new()
var doing := SETTLING
var turn := 0
var is_over := false
var reached := {}  # Step -> the turn it was first done on
var had_lost := false  # Came home with something a neighbour lost
var told: Array[String] = []  # What a still can't show
var _hands: HaulPad  # A practised pair, for the winch
var _was: Node
var _since := 0.0
var _still_for := 0.0
var _seen: Array[String] = []  # The words up when these presses began
var _aboard := 0
var _haul := 0
var _credits := 0
var _asked_at := 0

func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	stage.size = SIZE
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	stage.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(stage)

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		match arg.get_slice("=", 0):
			"--out":
				folder = value
			"--hide-hints":
				hides_hints = true
			"--turns":
				most_turns = int(value)
	DirAccess.make_dir_recursive_absolute(folder)
	if get_tree().current_scene == self:
		GameState.save_file_path = "user://held_game_save.json"
		Zone.settings_path = "user://held_game_settings.cfg"
		GameState.reset()
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	InputGlyphs.set_mode(InputGlyphs.Mode.PAD)
	Zone.back_from_sea = Zone.Back.TITLE
	stage.add_child((load(StartScreen.MAIN_SCENE) as PackedScene).instantiate())

# Quit from one of the game's own menus. A crash never gets this far.
func _exit_tree() -> void:
	if not is_over:
		_write("left.json", {"turn": turn})

func here() -> Node:
	return stage.get_child(-1) if stage.get_child_count() > 0 else null

func _process(delta: float) -> void:
	if is_over or here() == null:
		return
	if doing == HELD:
		_wait_for_presses()
		return
	if here() != _was:
		_arrive()
	log.spend("play", delta)
	_since += delta
	_look_for_news()
	match doing:
		PLAYING:
			pad.tick(delta)
			if _line_is_taut():
				_take_the_winch()
			elif not pad.is_busy():
				_settle()
			elif _something_new_is_up():
				if pad.steps.any(func(step: Dictionary) -> bool: return not step.hold.is_empty()):
					told.append("Something new came up on the screen, so the rest of your presses weren't made.")
				_settle()
		LIFTING:
			_lift(delta)
		SETTLING:
			if _line_is_taut():
				_take_the_winch()
				return
			_still_for = _still_for + delta if _is_still() else 0.0
			if _still_for > SETTLES and _has_more_to_say():
				_hear_the_next_line()
			elif _still_for > SETTLES or _since > SETTLES_AT_MOST:
				_hold()

func _settle() -> void:
	pad.stop()
	doing = SETTLING
	_since = 0.0
	_still_for = 0.0

# --- What happens in the game ---

func _arrive() -> void:
	_was = here()
	Engine.max_fps = 0  # Each place puts the player's cap back
	here().get("focus_pause").allowed = func() -> bool: return false
	_aboard = 0
	if here() is NightOut:
		log.begin_night()
		_reach("out_again" if reached.has("home") else "out")
	elif log.night > 0 and not (GameState.haul.is_empty() and Treasures.aboard(GameState.treasures).is_empty()):
		_reach("home")
		had_lost = had_lost or not Treasures.aboard(GameState.treasures, Treasures.ITEM).is_empty()
	if doing == PLAYING:
		_settle()

func _reach(step: String) -> void:
	if not reached.has(step):
		reached[step] = turn

func _look_for_news() -> void:
	if here() is NightOut and (here() as NightOut).night != null:
		var landed := (here() as NightOut).night.results.size()
		if landed > _aboard:
			_reach("lifted")
		_aboard = landed
	if GameState.haul.size() < _haul and GameState.credits > _credits:
		_reach("sold")
	_haul = GameState.haul.size()
	_credits = GameState.credits
	if Treasures.how_many_home(GameState.treasures, Treasures.ITEM) > 0:
		_reach("returned")

# --- The winch, which needs quicker eyes than a still every few seconds ---

func _line_is_taut() -> bool:
	var out := here() as NightOut
	return out != null and out.night != null and out.night.stage == HaulNight.Stage.HAULING and out.night.current.haul.hooked

func _take_the_winch() -> void:
	pad.stop()
	doing = LIFTING
	_since = 0.0
	_hands = HaulPad.new(SteerPlayer.Skill.AVERAGE, (here() as NightOut).rng)

func _lift(delta: float) -> void:
	var out := here() as NightOut
	var is_up := out.night.stage != HaulNight.Stage.HAULING
	if not is_up and _since < GIVES_UP_LIFTING:
		_hands.play(out, delta)
		return
	_hands.let_go()
	if not is_up and out.night.current.haul.hooked and _since < GIVES_UP_LIFTING * 2.0:
		return
	told.append("Once you had hold of it, a friend worked the winch for you" + (", and it's up." if is_up else ", but couldn't get it up and set it down again."))
	_settle()

# --- Talk, passed on line by line: a still for each would use up most of them ---

func _has_more_to_say() -> bool:
	var home := here() as Home
	return home != null and home.dialogue.visible and home.dialogue.index < home.dialogue.lines.size() - 1

func _hear_the_next_line() -> void:
	var box := (here() as Home).dialogue
	var line: Dictionary = box.lines[box.index]
	told.append("%s: \"%s\"" % [line.who, line.text])
	box.advance()
	_since = 0.0
	_still_for = 0.0

# --- Stills ---

func _is_still() -> bool:
	if here().get("fx").is_busy():
		return false
	if here() is Home:
		var home := here() as Home
		return not (home.mode in [Zone.Mode.OPEN, Zone.Mode.SIGNS, Zone.Mode.PASSAGE, Zone.Mode.DELIVERY] or home.is_resting() or home.dialogue.visible and home.dialogue.is_typing())
	var out := here() as NightOut
	if out.night.stage == HaulNight.Stage.HAULING and not out.drop.is_down():
		return false
	return not out.leaving and (out.night.stage != HaulNight.Stage.UP or out.hud.card.visible)

# The words that call for attention. With the hints hidden they can't.
func _words() -> Array[String]:
	var up: Array[String] = []
	var menu: ChoiceMenu = here().get("menu")
	if menu.is_open():
		up.append(menu.title_label.text)
	var prompts: PromptBar
	if here() is Home:
		var home := here() as Home
		prompts = home.hud.prompt_bar
		if home.dialogue.visible:
			up.append(home.dialogue.text_label.text)
		if home.title.visible:
			up.append_array(home.title.options.map(func(row: Dictionary) -> String: return row.text if home.title.pressed_start else ""))
		if home.hud.toast_showing() and not hides_hints:
			up.append(home.hud.toast_text)
	else:
		var out := here() as NightOut
		prompts = out.hud.prompts
		up.append("stage %d" % out.night.stage)
		if out.hud.card.visible:
			up.append("card")
		if out.hud.advice.text != out.hud._hint and not hides_hints:
			up.append(out.hud.advice.text)
	if prompts.visible and not hides_hints:
		up.append_array(prompts.prompts.map(func(prompt: Array) -> String: return prompt[1]))
	return up

func _something_new_is_up() -> bool:
	return _words().any(func(words: String) -> bool: return words not in _seen)

# The buoy is dark two seconds in three, and most stills would miss it
func _catch_the_flash(out: NightOut) -> void:
	if not NightOut.is_flashing(out.look.time):
		out.look.time = ceilf(out.look.time / NightOut.FLASH.x) * NightOut.FLASH.x + NightOut.FLASH.y * 0.5
	out.look._process(0.0)
	out._buoy_lamp.visible = true

func _hold() -> void:
	doing = HELD
	turn += 1
	get_tree().paused = true
	_hide_the_hints()
	if here() is NightOut:
		_catch_the_flash(here() as NightOut)
	for i in 3:
		await get_tree().process_frame
	if DisplayServer.get_name() != "headless":
		RenderingServer.force_draw(false)
		stage.get_texture().get_image().save_png(folder.path_join("still-%d.png" % turn))
	is_over = reached.has("out_again") or turn > most_turns
	_write("turn-%d.json" % turn, {"turn": turn, "told": told, "reached": reached, "had_lost": had_lost, "night": log.night, "seconds": log.now, "tug": _where_the_tug_is(), "over": is_over})
	told.clear()
	_asked_at = Time.get_ticks_msec()
	if is_over:
		_finish()

# For whoever reads the run afterwards. The newcomer isn't told.
func _where_the_tug_is() -> Array:
	var out := here() as NightOut
	return [] if out == null else [snappedf(out.barge.at().x, 0.1), snappedf(out.barge.at().y, 0.1), snappedf(rad_to_deg(out.barge.heading), 0.1)]

func _hide_the_hints() -> void:
	if not hides_hints:
		return
	var hints := stage.find_children("*", "PromptBar", true, false)
	hints.append(here().get("hud")._overlay if here() is Home else here().get("hud").advice)
	for hint: CanvasItem in hints:
		hint.modulate.a = 0.0

# Under another name first, so it's never read half written
func _write(called: String, what: Dictionary) -> void:
	var path := folder.path_join(called)
	var file := FileAccess.open(path + ".part", FileAccess.WRITE)
	file.store_string(JSON.stringify(what))
	file.close()
	DirAccess.rename_absolute(path + ".part", path)

func _wait_for_presses() -> void:
	var path := folder.path_join("press-%d.json" % turn)
	if not FileAccess.file_exists(path):
		if Time.get_ticks_msec() - _asked_at > NOBODY_THERE * 1000.0:
			_finish()
		OS.delay_msec(NAP)
		return
	var answer: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if answer is Dictionary and answer.get("stop", false):
		_finish()
		return
	pad.ask(answer.get("presses") if answer is Dictionary else null)
	if not pad.refused.is_empty():
		told.append("There's no such thing on the pad as: %s." % ", ".join(pad.refused))
	get_tree().paused = false
	_seen = _words()
	doing = PLAYING

func _finish() -> void:
	is_over = true
	pad.stop()
	get_tree().paused = false
	if get_tree().current_scene != self:
		return
	await AudioSettle.silence_and_settle(get_tree())
	get_tree().quit()
