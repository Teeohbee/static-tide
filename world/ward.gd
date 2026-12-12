class_name Ward
extends Node3D
# The game: the Saltlight Ward with your barge in it. Builds the district, owns the camera, rain and sky, and
# runs the modes: the title, roaming, fishing, talking, the shop, the fish log and the pause menu.

enum Mode { TITLE, ROAM, FISHING, CARD, DIALOGUE, MENU, LOG }

const SPOT_RADIUS := 4.0
const LOCAL_RADIUS := 7.5
const CAMERA_OFFSET := Vector3(0, 6.5, 10.5)  # Behind and above the barge, turned with it
const FISHING_CAMERA_OFFSET := Vector3(6.0, 3.6, 4.0)  # Off the starboard side, to see the fisher and the line
const CAMERA_TURN := 1.6  # How quickly the camera swings round behind the barge

var mode := Mode.TITLE
var builder: WardBuilder
var barge: Barge
var camera: Camera3D
var environment: Environment
var sun: DirectionalLight3D
var rain: GPUParticles3D
var rng := RandomNumberGenerator.new()

var ui: CanvasLayer
var hud: Hud
var dialogue: DialogueBox
var menu: ChoiceMenu
var fish_log: FishLog
var card: CatchCard
var overlay: FishingOverlay
var title: TitleScreen
var fx: ScreenFx
var dim: ColorRect
var _last_place := ""

var session: FishingSession
var fishing_spot := ""
var _waiting_shard := false
var _menu_kind := ""  # rui, pause, title
var _after_dialogue: Callable
var _title_time := 0.0
var _act_was_down := false
var camera_yaw := 0.0

func _ready() -> void:
	rng.randomize()
	_build_environment()
	builder = WardBuilder.new(self)
	builder.build()
	barge = Barge.new()
	barge.name = "Barge"
	barge.position = WardBuilder.BARGE_START
	add_child(barge)
	camera = Camera3D.new()
	camera.fov = 55
	camera.far = 400
	add_child(camera)
	_build_rain()
	_build_ui()
	_apply_time_of_day(true)
	_snap_camera()
	_open_title()

# --- Scene ---

func _build_environment() -> void:
	environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.03, 0.02, 0.06)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.25, 0.2, 0.4)
	environment.ambient_light_energy = 0.5
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.9
	environment.glow_bloom = 0.08
	environment.glow_hdr_threshold = 0.9
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	environment.set_glow_level(3, 1.0)
	environment.set_glow_level(5, 0.6)
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.2, 0.15, 0.3)
	environment.fog_density = 0.012
	environment.fog_aerial_perspective = 0.3
	environment.ssr_enabled = true
	environment.ssr_max_steps = 48
	environment.ssr_fade_in = 0.1
	environment.ssr_fade_out = 2.0
	environment.adjustment_enabled = true
	environment.adjustment_saturation = 1.15
	environment.adjustment_contrast = 1.05
	var world_env := WorldEnvironment.new()
	world_env.environment = environment
	add_child(world_env)
	sun = DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.5, 0)
	sun.shadow_enabled = false
	add_child(sun)

func _build_rain() -> void:
	rain = GPUParticles3D.new()
	rain.amount = 6000
	rain.lifetime = 1.1
	rain.visibility_aabb = AABB(Vector3(-30, -25, -30), Vector3(60, 40, 60))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(28, 1, 28)
	process.direction = Vector3(0.08, -1, 0.04)
	process.spread = 2.0
	process.initial_velocity_min = 22.0
	process.initial_velocity_max = 28.0
	process.gravity = Vector3(0, -9.8, 0)
	rain.process_material = process
	var drop := QuadMesh.new()
	drop.size = Vector2(0.025, 0.7)
	var drop_material := ShaderMaterial.new()
	drop_material.shader = load("res://world/shaders/rain.gdshader")
	drop.material = drop_material
	rain.draw_pass_1 = drop
	rain.position = Vector3(0, 18, 0)
	rain.local_coords = false
	add_child(rain)

func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	hud = Hud.new()
	dim = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.0, 0.0, 0.03, 0.55)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.visible = false
	ui.add_child(hud)
	overlay = FishingOverlay.new()
	ui.add_child(overlay)
	ui.add_child(dim)
	dialogue = DialogueBox.new()
	dialogue.finished.connect(_on_dialogue_finished)
	ui.add_child(dialogue)
	menu = ChoiceMenu.new()
	menu.chosen.connect(_on_menu_chosen)
	ui.add_child(menu)
	fish_log = FishLog.new()
	ui.add_child(fish_log)
	card = CatchCard.new()
	ui.add_child(card)
	title = TitleScreen.new()
	title.chosen.connect(_on_title_chosen)
	ui.add_child(title)
	fx = ScreenFx.new()
	add_child(fx)

# --- Time of day ---

func _apply_time_of_day(instant := false) -> void:
	# 0 at deep night, 1 at midday, eased through dawn and dusk
	var h := GameState.hour
	var daylight := clampf(smoothstep(5.0, 8.0, h) - smoothstep(17.5, 20.0, h), 0.0, 1.0)
	var night_sky := Color(0.03, 0.02, 0.06)
	var day_sky := Color(0.32, 0.38, 0.44)
	var dusk := clampf(1.0 - absf(h - 18.5) / 1.5, 0.0, 1.0) + clampf(1.0 - absf(h - 6.5) / 1.5, 0.0, 1.0)
	var sky := night_sky.lerp(day_sky, daylight).lerp(Color(0.25, 0.1, 0.2), dusk * 0.5)
	environment.background_color = sky
	environment.fog_light_color = sky.lerp(Color(0.25, 0.2, 0.35), 0.4)
	environment.fog_density = lerpf(0.012, 0.008, daylight)
	environment.ambient_light_color = Color(0.25, 0.2, 0.4).lerp(Color(0.6, 0.65, 0.7), daylight)
	environment.ambient_light_energy = lerpf(0.45, 0.9, daylight)
	sun.light_energy = lerpf(0.05, 0.6, daylight)
	sun.light_color = Color(0.5, 0.55, 0.9).lerp(Color(0.9, 0.92, 1.0), daylight)
	for m in builder.window_materials:
		m.set_shader_parameter("window_light", lerpf(1.0, 0.35, daylight))
	for l in builder.sign_lights:
		l.light_energy = lerpf(2.5, 0.8, daylight)
	builder.koi_lights.visible = GameState.flag("koi_released") and GameState.is_night()

# --- Camera ---

func _camera_target() -> Transform3D:
	if mode == Mode.TITLE:
		# A slow drift along the canal, looking west toward the market lights
		var t := _title_time * 0.06
		var eye := Vector3(14.0 + sin(t) * 6.0, 3.5 + sin(t * 0.7) * 0.8, 1.0 + cos(t) * 2.0)
		return Transform3D(Basis.looking_at(Vector3(-30, 6.5, -2) - eye), eye)
	var turn := Basis(Vector3.UP, camera_yaw)
	var offset := turn * CAMERA_OFFSET
	var focus := barge.position + turn * Vector3(0, 1.2, -6.0)
	if mode == Mode.FISHING:
		# Watch from whichever side of the barge has open water, so the quay and its clutter stay out of shot
		offset = barge.basis * FISHING_CAMERA_OFFSET
		var other := barge.basis * (FISHING_CAMERA_OFFSET * Vector3(-1, 1, 1))
		if not WardBuilder.in_water(barge.position + offset, 0.5) and WardBuilder.in_water(barge.position + other, 0.5):
			offset = other
		focus = barge.cast_point(6.0) + Vector3(0, 0.5, 0)
	var eye := barge.position + offset
	return Transform3D(Basis.looking_at(focus - eye), eye)

func _snap_camera() -> void:
	camera_yaw = barge.heading
	camera.global_transform = _camera_target()

func _update_camera(delta: float) -> void:
	camera_yaw = lerp_angle(camera_yaw, barge.heading, clampf(delta * CAMERA_TURN, 0.0, 1.0))
	var target := _camera_target()
	var w := clampf(delta * 3.0, 0.0, 1.0)
	camera.global_transform = camera.global_transform.interpolate_with(target, w)
	rain.global_position = camera.global_position + Vector3(0, 14, -10)

# --- Loop ---

func _process(delta: float) -> void:
	var act_down := Input.is_action_pressed("act")
	var act_pressed := act_down and not _act_was_down
	_act_was_down = act_down
	if fx.is_busy():
		# Mid-cut: the world keeps moving, but nobody's hands are on anything
		act_pressed = false
		_apply_time_of_day()
		_update_camera(delta)
		_animate_world(delta)
		if mode == Mode.TITLE:
			_title_time += delta
		return
	match mode:
		Mode.TITLE:
			_title_time += delta
			if Input.is_action_just_pressed("move_up"):
				title.move(-1)
			elif Input.is_action_just_pressed("move_down"):
				title.move(1)
			elif act_pressed:
				title.press()
		Mode.ROAM:
			GameState.advance_time(delta)
			_roam(delta, act_pressed)
		Mode.FISHING:
			GameState.advance_time(delta)
			_fish(delta, act_down, act_pressed)
		Mode.CARD:
			if (act_pressed or Input.is_action_just_pressed("back")) and card._time > 0.4:
				card.visible = false
				Ambience.ui_select()
				_resume_fishing()
		Mode.DIALOGUE:
			if act_pressed:
				dialogue.advance()
		Mode.MENU:
			if Input.is_action_just_pressed("move_up"):
				menu.move(-1)
			elif Input.is_action_just_pressed("move_down"):
				menu.move(1)
			elif act_pressed:
				menu.pick()
			elif Input.is_action_just_pressed("back") or Input.is_action_just_pressed("pause"):
				_close_menu()
		Mode.LOG:
			var step := 0
			if Input.is_action_just_pressed("move_left"):
				step = -1
			elif Input.is_action_just_pressed("move_right"):
				step = 1
			elif Input.is_action_just_pressed("move_up"):
				step = -fish_log.grid.columns
			elif Input.is_action_just_pressed("move_down"):
				step = fish_log.grid.columns
			if step != 0:
				fish_log.move(step)
			if Input.is_action_just_pressed("back") or Input.is_action_just_pressed("fish_log") or Input.is_action_just_pressed("pause"):
				fish_log.visible = false
				Ambience.ui_move()
				_set_mode(Mode.ROAM)
	if mode != Mode.ROAM:
		barge.drive(Vector2.ZERO, delta)
	_apply_time_of_day()
	_update_camera(delta)
	_animate_world(delta)

func _set_mode(new_mode: Mode) -> void:
	mode = new_mode
	hud.visible = mode in [Mode.ROAM, Mode.FISHING, Mode.CARD, Mode.DIALOGUE, Mode.MENU] and _menu_kind != "title"
	title.visible = mode == Mode.TITLE
	overlay.visible = mode == Mode.FISHING
	dim.visible = mode in [Mode.MENU, Mode.LOG, Mode.CARD]
	if mode != Mode.ROAM:
		hud.set_prompt("")

func _roam(delta: float, act_pressed: bool) -> void:
	# The stick steers relative to the camera, which follows the barge: up goes forward, left turns left
	var move := Input.get_vector("move_left", "move_right", "move_up", "move_down").rotated(-camera_yaw)
	barge.drive(move, delta)
	var spot := nearest_spot()
	var local := nearest_local()
	var prompts := []
	if local != "":
		prompts.append(["A", "Talk to " + ("Auntie Rui" if local == "rui" else "Hex")])
	elif spot != "":
		prompts.append(["A", "Fish here"])
	prompts.append(["X", "Rest"])
	prompts.append(["Y", "Fish log"])
	hud.set_prompts(prompts)
	# Name the place as you arrive
	var place := local if local != "" else spot
	if place != _last_place and place != "":
		var names := {"rui": "Auntie Rui's", "hex": "Hex // Repair"}
		hud.show_place(place, names.get(place, FishDb.SPOT_NAMES.get(place, "")))
	_last_place = place
	if act_pressed:
		if local != "":
			talk_to(local)
		elif spot != "":
			start_fishing(spot)
	elif Input.is_action_just_pressed("rest"):
		rest()
	elif Input.is_action_just_pressed("fish_log"):
		Ambience.ui_select()
		fish_log.open()
		_set_mode(Mode.LOG)
	elif Input.is_action_just_pressed("pause"):
		_open_pause()

# Sleep in the cabin: the screen shutters closed, the day turns over, and a card names the new hour
func rest() -> void:
	var when := ""
	await fx.cut(func():
		when = GameState.rest()
		GameState.save()
		_apply_time_of_day(true)
	, "DAY %02d" % GameState.day if GameState.hour < 19.0 else "DAY %02d" % (GameState.day + 1),
	"%s  //  %s" % ["07:00" if (GameState.hour >= 19.0 or GameState.hour < 7.0) else "19:00",
		"MORNING" if (GameState.hour >= 19.0 or GameState.hour < 7.0) else "EVENING"], 1.0)
	hud.toast("You nap in the cabin until the %s." % when)

func nearest_spot() -> String:
	for spot in WardBuilder.SPOTS:
		var p: Vector3 = WardBuilder.SPOTS[spot]
		if Vector2(p.x, p.z).distance_to(Vector2(barge.position.x, barge.position.z)) < SPOT_RADIUS:
			return spot
	return ""

func nearest_local() -> String:
	for local in WardBuilder.LOCALS:
		var p: Vector3 = WardBuilder.LOCALS[local]
		if Vector2(p.x, p.z).distance_to(Vector2(barge.position.x, barge.position.z)) < LOCAL_RADIUS:
			return local
	return ""

func _animate_world(delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for spot in builder.spot_markers:
		var marker: Node3D = builder.spot_markers[spot]
		marker.visible = mode != Mode.FISHING or spot != fishing_spot
		marker.scale = Vector3.ONE * (1.0 + sin(t * 2.0) * 0.06)
	if builder.koi_lights.visible:
		builder.koi_lights.rotation.y += delta * 0.4
	# The float bobs, dips hard on a bite and darts about with the fish while reeling
	if session and barge.line_out:
		var base := barge.bobber_target
		var y := sin(t * 2.5) * 0.04
		match session.state:
			FishingSession.State.BITE:
				y = -0.25 + sin(t * 30.0) * 0.08
			FishingSession.State.REELING:
				var side := barge.basis.x * float(session.fish_dir) * 1.2
				var pull := clampf(session.distance / maxf(session.cast_distance, 1.0), 0.0, 1.2)
				base = barge.global_position.lerp(barge.bobber_target, pull) + side
				y = -0.1 + sin(t * 14.0) * 0.05 * session.tension
		var current := barge.bobber.global_position
		barge.bobber.global_position = current.lerp(Vector3(base.x, y, base.z), clampf(delta * 6.0, 0, 1))

# --- Fishing ---

func start_fishing(spot: String) -> void:
	fishing_spot = spot
	_set_mode(Mode.FISHING)
	_new_cast()

func _new_cast() -> void:
	var fish := FishDb.pick(fishing_spot, GameState.hour, GameState.caught, GameState.flags,
		GameState.casts_without_shard.get(fishing_spot, 0), rng)
	_waiting_shard = FishDb.spot_has_waiting_shard(fishing_spot, GameState.hour, GameState.caught, GameState.flags)
	session = FishingSession.new(fish, GameState.reel_tier, rng)
	overlay.session = session
	barge.hide_line()

func _fish(delta: float, act_down: bool, act_pressed: bool) -> void:
	if session.state == FishingSession.State.CHARGING and Input.is_action_just_pressed("back"):
		Ambience.ui_move()
		stop_fishing()
		return
	var before := session.state
	var reel := Input.get_action_strength("reel")
	var steer := Input.get_axis("move_left", "move_right")
	session.update(delta, act_down, act_pressed, reel, steer)
	if before == FishingSession.State.CHARGING and session.state == FishingSession.State.WAITING:
		barge.show_line(barge.cast_point(session.cast_distance))
		Ambience.blip()
	if before == FishingSession.State.WAITING and session.state == FishingSession.State.BITE:
		Ambience.bite()
		fx.glitch(0.25)
		Input.start_joy_vibration(0, 0.3, 0.6, 0.25)
	if session.state == FishingSession.State.REELING and session.is_surging():
		Input.start_joy_vibration(0, 0.0, 0.15 + session.tension * 0.3, 0.05)
	if session.is_over():
		_finish_cast()

func _finish_cast() -> void:
	var got_shard: bool = session.state == FishingSession.State.CAUGHT and session.fish.kind == "data"
	GameState.note_cast(fishing_spot, _waiting_shard, got_shard)
	barge.hide_line()
	if session.state == FishingSession.State.CAUGHT:
		land(session.fish)
	else:
		Ambience.lose()
		var heavy: bool = session.fish.get("heavy", false) and GameState.reel_tier < 2
		hud.toast(FishingSession.lost_message(session.lost_reason, heavy), 4.0)
		_new_cast()

# Lands a catch: records it, saves, and shows its card
func land(fish: Dictionary) -> void:
	var weight := FishDb.roll_weight(fish, rng)
	var is_new := GameState.record_catch(fish.id, weight)
	GameState.save()
	if fish.kind == "data":
		Ambience.data_catch()
		fx.glitch(0.8)
	else:
		Ambience.catch_fish()
	card.show_catch(fish, weight, is_new)
	_set_mode(Mode.CARD)

func _resume_fishing() -> void:
	_set_mode(Mode.FISHING)
	_new_cast()

func stop_fishing() -> void:
	barge.hide_line()
	session = null
	overlay.session = null
	fishing_spot = ""
	_set_mode(Mode.ROAM)

# --- Locals ---

func talk_to(local: String) -> void:
	if local == "rui":
		var lines := Story.rui_greeting()
		GameState.save()
		if lines.is_empty():
			_open_rui_menu()
		else:
			_play(lines, _open_rui_menu)
	else:
		var lines := Story.hex_visit()
		GameState.save()
		_play(lines, func(): _set_mode(Mode.ROAM))

func _play(lines: Array, then: Callable) -> void:
	_after_dialogue = then
	_set_mode(Mode.DIALOGUE)
	dialogue.play(lines)

func _on_dialogue_finished() -> void:
	if _after_dialogue.is_valid():
		var then := _after_dialogue
		_after_dialogue = Callable()
		then.call()
	else:
		_set_mode(Mode.ROAM)

func _open_rui_menu() -> void:
	_menu_kind = "rui"
	var value := GameState.cooler_value()
	var count := GameState.cooler.size()
	var options := [
		{"id": "sell", "text": "Sell the cooler", "value": "+%d CR" % value, "enabled": value > 0,
			"desc": ("%d fish in the cooler. Rui pays by the kilo, and pays more for big ones." % count) if count > 0 else "Nothing in the cooler. Go and catch something."},
	]
	if GameState.reel_tier < 2:
		var short := GameState.REEL_UPGRADE_COST - GameState.credits
		options.append({"id": "reel", "text": "Carbon-weave reel", "value": "%d CR" % GameState.REEL_UPGRADE_COST,
			"enabled": short <= 0,
			"desc": "A stronger line and a faster wind. Lands the heavy fish that snap the starter reel." + ("" if short <= 0 else "  (%d CR short)" % short)})
	options.append({"id": "chat", "text": "Chat", "desc": "Rui always has something to say."})
	options.append({"id": "leave", "text": "Leave"})
	menu.open("Bait & Noodles", options, UiKit.AMBER, "AUNTIE RUI'S STALL  //  YOU HAVE %d CR" % GameState.credits)
	_set_mode(Mode.MENU)

func _open_pause() -> void:
	_menu_kind = "pause"
	menu.open("Paused", [
		{"id": "resume", "text": "Back to the water"},
		{"id": "log", "text": "Fish log", "value": "%d/%d" % [GameState.species_caught(), GameState.species_total()]},
		{"id": "title", "text": "Save and go to title"},
		{"id": "quit", "text": "Save and quit"},
	], UiKit.TEAL, "%s  //  %d CR" % [GameState.clock_text().to_upper(), GameState.credits])
	_set_mode(Mode.MENU)

func _open_title() -> void:
	_menu_kind = "title"
	var options := []
	if GameState.has_save():
		options.append({"id": "continue", "text": "Continue"})
	options.append({"id": "new", "text": "New game"})
	options.append({"id": "quit", "text": "Quit"})
	title.open(options)
	_set_mode(Mode.TITLE)

func _on_title_chosen(id: String) -> void:
	match id:
		"continue":
			fx.cut(_start_game.bind(false), "DAY %02d" % GameState.day, "SALTLIGHT WARD  //  %s" % GameState.clock_text().right(5), 0.8)
		"new":
			fx.cut(_start_game.bind(true), "SALTLIGHT WARD", "塩光区  //  DAY 01  //  18:00", 1.4)
		"quit":
			get_tree().quit()

func _close_menu() -> void:
	if _menu_kind == "title":
		return
	menu.close()
	_menu_kind = ""
	_set_mode(Mode.ROAM)

func _on_menu_chosen(id: String) -> void:
	match [_menu_kind, id]:
		["title", "continue"]:
			_start_game(false)
		["title", "new"]:
			_start_game(true)
		[_, "quit"]:
			if _menu_kind != "title":
				GameState.save()
			get_tree().quit()
		["rui", "sell"]:
			var total := GameState.sell_cooler()
			GameState.save()
			Ambience.catch_fish()
			_play([{"who": Story.RUI, "text": "%d credits. Don't spend it all on noodles. Well. Do, actually." % total}], _open_rui_menu)
		["rui", "reel"]:
			if GameState.buy_reel_upgrade():
				GameState.save()
				Ambience.catch_fish()
				_play([{"who": Story.RUI, "text": "Carbon-weave. Mei's old reel, actually. It held a catfish the size of a scooter once."}], _open_rui_menu)
		["rui", "chat"]:
			_play(Story.rui_chat(), _open_rui_menu)
		["rui", "leave"]:
			_close_menu()
		["pause", "resume"]:
			_close_menu()
		["pause", "log"]:
			menu.close()
			_menu_kind = ""
			fish_log.open()
			_set_mode(Mode.LOG)
		["pause", "title"]:
			GameState.save()
			menu.close()
			fx.cut(func():
				barge.position = WardBuilder.BARGE_START
				barge.velocity = Vector3.ZERO
				_open_title())

func _start_game(fresh: bool) -> void:
	if fresh:
		GameState.reset()
		GameState.save()
	else:
		GameState.load_from_disk()
	menu.close()
	title.visible = false
	_menu_kind = ""
	barge.position = WardBuilder.BARGE_START
	barge.heading = 0.0
	_set_mode(Mode.ROAM)
	if fresh:
		hud.toast("The Saltlight Ward. Rain again. Auntie Rui's stall is at the west end.", 6.0)
