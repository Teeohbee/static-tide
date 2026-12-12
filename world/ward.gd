class_name Ward
extends Node3D
# The game: the Saltlight Ward with your barge in it. Builds the district, owns the camera, rain and sky, and
# runs the modes: the title, roaming, fishing, talking, the shop, the fish log and the pause menu.

enum Mode { TITLE, ROAM, FISHING, CARD, DIALOGUE, MENU, LOG }

const SPOT_RADIUS := 4.0
const LOCAL_RADIUS := 7.5
const CAMERA_OFFSET := Vector3(0, 4.8, 9.5)  # Behind and above the barge, turned with it: low, to look along the canal
const FISHING_CAMERA_OFFSET := Vector3(6.5, 3.4, 1.5)  # Off the starboard side, to see the fisher and the line
const CAMERA_TURN := 1.6  # How quickly the camera swings round behind the barge

var mode := Mode.TITLE
var builder: WardBuilder
var barge: Barge
var camera: Camera3D
var environment: Environment
var sun: DirectionalLight3D
var weather: NightRainEnvironment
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
var grade: ColorRect  # The colour grade over the 3D world, under the UI; also the optional retro filter
var retro_filter := false
var _neon_signs: Array[NeonSign] = []

const SETTINGS_PATH := "user://settings.cfg"

var session: FishingSession
var fishing_spot := ""
var _waiting_shard := false
var _menu_kind := ""  # rui, hex, shop_rui, shop_hex, shop_catalogue, cabin, tank, pause, title
var _after_dialogue: Callable
var _title_time := 0.0
var _act_was_down := false
var camera_yaw := 0.0
var _last_daylight := -1.0
var _weather_day := -1  # The day whose weather is showing
var _cast_bait := Bait.DEFAULT  # The bait on the hook for this cast (the last of a pack is used up as it goes in)
var _base_fog := -1.0
var _dressed := ""  # The upgrades and tank the barge was last dressed for
var camera_hold := false  # Tools that place the camera themselves set this

func _ready() -> void:
	rng.randomize()
	_build_environment()
	builder = WardBuilder.new(self)
	builder.build()
	_tune_lights()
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
	GameState.changed.connect(_redress)
	_redress()
	_apply_time_of_day(true)
	_snap_camera()
	_open_title()

# --- Scene ---

# Sky, fog, glow, reflections, moonlight and rain come from the look-dev night rain setup. The Environment is
# copied so the day/night cycle can change it without touching the saved resource.
func _build_environment() -> void:
	weather = load("res://world/look/environment/night_rain_environment.tscn").instantiate()
	# The Deck's own screen is 800 lines tall: give it the lighter preset
	# Steam sets SteamDeck=1 on the Deck; the screen height catches it running outside Steam
	var deck := OS.get_environment("SteamDeck") == "1" or (DisplayServer.screen_get_size().y <= 800 and not OS.has_feature("editor"))
	weather.quality = NightRainEnvironment.Quality.STEAM_DECK if deck else NightRainEnvironment.Quality.HIGH
	add_child(weather)
	var world_env: WorldEnvironment = weather.get_node("WorldEnvironment")
	environment = world_env.environment.duplicate()
	world_env.environment = environment
	sun = weather.get_node("Moon")
	# The graded look: pink and cyan city glow in the clouds
	var sky: ShaderMaterial = environment.sky.sky_material.duplicate()
	environment.sky = environment.sky.duplicate()
	environment.sky.sky_material = sky
	sky.set_shader_parameter("city_glow_color", Color(0.9, 0.15, 0.5))
	sky.set_shader_parameter("city_glow_color_b", Color(0.1, 0.55, 0.75))
	environment.adjustment_saturation = 1.1
	_build_grade()

# A full-screen grade over the world, drawn under the UI: deep blacks with teal shadows. The film grain and
# vignette come from ScreenFx on top. Mode 1 adds the low-res retro filter (270 lines, ordered dither).
func _build_grade() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -1
	add_child(layer)
	grade = ColorRect.new()
	grade.set_anchors_preset(Control.PRESET_FULL_RECT)
	grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://world/look/environment/grade_post.gdshader")
	m.set_shader_parameter("pixel_height", 270.0)
	m.set_shader_parameter("levels", 12.0)
	m.set_shader_parameter("contrast", 1.08)
	m.set_shader_parameter("saturation", 1.05)
	m.set_shader_parameter("shadow_tint", Color(0.0, 0.012, 0.03))
	m.set_shader_parameter("highlight_tint", Color(1.0, 0.98, 0.97))
	m.set_shader_parameter("vignette", 0.0)  # ScreenFx's film filter already vignettes
	m.set_shader_parameter("grain", 0.0)
	grade.material = m
	layer.add_child(grade)
	var settings := ConfigFile.new()
	settings.load(SETTINGS_PATH)
	set_retro_filter(settings.get_value("display", "retro_filter", false), false)

func set_retro_filter(on: bool, remember := true) -> void:
	retro_filter = on
	(grade.material as ShaderMaterial).set_shader_parameter("mode", 1 if on else 0)
	if remember:
		var settings := ConfigFile.new()
		settings.load(SETTINGS_PATH)
		settings.set_value("display", "retro_filter", on)
		settings.save(SETTINGS_PATH)

func _build_rain() -> void:
	# The rain follows the camera on its own; the weather node also wets every material it finds. The game camera
	# rides closer to the drops than the look-dev shots did, so thin the near streaks out and dim them a little.
	var streaks: GPUParticles3D = weather.get_node("Rain/Streaks")
	var drop := streaks.draw_pass_1.duplicate() as QuadMesh
	drop.material = drop.material.duplicate()
	drop.material.set_shader_parameter("rain_color", Color(0.62, 0.72, 0.88, 0.22))
	drop.material.set_shader_parameter("near_fade", 4.0)
	streaks.draw_pass_1 = drop
	weather.refresh_materials()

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

# Lights far from the camera fade out, so only the street around the barge pays for its lamps and shop lights.
# The Deck preset also drops the lamps' shadows.
func _tune_lights() -> void:
	var deck := weather.quality == NightRainEnvironment.Quality.STEAM_DECK
	for l in builder.sign_lights:
		l.distance_fade_enabled = true
		l.distance_fade_begin = 35.0
		l.distance_fade_length = 10.0
		if deck:
			l.shadow_enabled = false
	for n in find_children("*", "Node3D", true, false):
		if n is NeonSign:
			_neon_signs.append(n)

# --- Time of day ---

func _apply_time_of_day(instant := false) -> void:
	# 0 at deep night, 1 at midday, eased through dawn and dusk
	var h := GameState.hour
	var daylight := clampf(smoothstep(5.0, 8.0, h) - smoothstep(17.5, 20.0, h), 0.0, 1.0)
	var dusk := clampf(1.0 - absf(h - 18.5) / 1.5, 0.0, 1.0) + clampf(1.0 - absf(h - 6.5) / 1.5, 0.0, 1.0)
	environment.ambient_light_color = Color(0.16, 0.14, 0.26).lerp(Color(0.55, 0.6, 0.66), daylight).lerp(Color(0.4, 0.2, 0.3), dusk * 0.3)
	environment.ambient_light_energy = lerpf(0.7, 1.4, daylight)
	environment.ambient_light_sky_contribution = lerpf(0.4, 0.2, daylight)
	environment.fog_light_color = Color(0.13, 0.1, 0.2).lerp(Color(0.45, 0.5, 0.55), daylight)
	environment.volumetric_fog_emission = Color(0.012, 0.008, 0.02).lerp(Color(0.12, 0.13, 0.15), daylight)
	environment.tonemap_exposure = lerpf(1.3, 1.0, daylight)  # A touch brighter than the look-dev at night, so the canal reads from the barge camera
	sun.light_energy = lerpf(0.22, 1.1, daylight)
	sun.light_color = Color(0.55, 0.62, 0.95).lerp(Color(0.85, 0.88, 0.95), daylight)
	if instant or absf(daylight - _last_daylight) > 0.01:
		_last_daylight = daylight
		# The sky itself: a grey overcast day, a pink-tinted dusk, the neon-lit cloud deck at night
		var sky := environment.sky.sky_material as ShaderMaterial
		sky.set_shader_parameter("zenith_color", Color(0.006, 0.008, 0.02).lerp(Color(0.34, 0.39, 0.46), daylight))
		sky.set_shader_parameter("horizon_color", Color(0.09, 0.04, 0.12).lerp(Color(0.55, 0.57, 0.6), daylight).lerp(Color(0.5, 0.25, 0.35), dusk * 0.4))
		sky.set_shader_parameter("city_glow_energy", lerpf(0.7, 0.12, daylight))
		environment.volumetric_fog_albedo = Color(0.75, 0.78, 0.9).lerp(Color(0.85, 0.87, 0.9), daylight)
		# Signs, windows and glowing bits read as lit at night, and turn down in daylight
		var lit := lerpf(1.0, 0.3, daylight)
		for sign in _neon_signs:
			sign.dim = lerpf(1.0, 0.45, daylight)
		for m: ShaderMaterial in KenneyKit._mats.values():
			m.set_shader_parameter("window_energy", 1.2 * lit)
		var kit := builder.kit
		(kit.concrete_far as ShaderMaterial).set_shader_parameter("window_energy", 1.4 * lit)
		kit.glass.set_shader_parameter("energy", lit)
		kit.shop.set_shader_parameter("energy", 0.9 * lerpf(1.0, 0.6, daylight))
		kit.glow.set_shader_parameter("energy", 4.0 * lerpf(1.0, 0.5, daylight))
		for l in builder.sign_lights:
			if not l.has_meta("night_energy"):
				l.set_meta("night_energy", l.light_energy)
			l.light_energy = l.get_meta("night_energy") * lerpf(1.0, 0.25, daylight)
	builder.koi_lights.visible = GameState.flag("koi_released") and GameState.is_night()
	if instant or _weather_day != GameState.day:
		_apply_weather()

# Today's weather: how hard it rains, and how thick the fog sits on the canal
func _apply_weather() -> void:
	_weather_day = GameState.day
	var w := GameState.weather()
	weather.rain = Calendar.RAIN[w]
	if _base_fog < 0.0:
		_base_fog = environment.volumetric_fog_density
	environment.volumetric_fog_density = _base_fog * {"fog": 2.6, "storm": 1.3, "downpour": 1.15}.get(w, 1.0)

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
	if camera_hold:
		return
	camera_yaw = lerp_angle(camera_yaw, barge.heading, clampf(delta * CAMERA_TURN, 0.0, 1.0))
	var target := _camera_target()
	var w := clampf(delta * 3.0, 0.0, 1.0)
	camera.global_transform = camera.global_transform.interpolate_with(target, w)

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
	prompts.append(["X", "Cabin"])
	prompts.append(["Y", "Fish log"])
	hud.set_prompts(prompts)
	# Name the place as you arrive
	var place := local if local != "" else spot
	if place != _last_place and place != "":
		var names := {"rui": "Auntie Rui's", "hex": "Hex // Repair"}
		hud.show_place(place, names.get(place, FishDb.SPOT_NAMES.get(place, "")))
		if spot != "" and local == "" and Upgrades.sonar(GameState.upgrades) >= 2:
			hud.toast(sonar_report(spot), 5.0)
	_last_place = place
	if act_pressed:
		if local != "":
			talk_to(local)
		elif spot != "":
			start_fishing(spot)
	elif Input.is_action_just_pressed("rest"):
		Ambience.ui_select()
		_open_cabin()
	elif Input.is_action_just_pressed("fish_log"):
		Ambience.ui_select()
		fish_log.open()
		_set_mode(Mode.LOG)
	elif Input.is_action_just_pressed("pause"):
		_open_pause()

# Sleep in the cabin: the screen shutters closed, the day turns over, and a card names the new hour
func rest() -> void:
	var to: Dictionary = GameState.rest_target()
	var when := ""
	await fx.cut(func():
		when = GameState.rest()
		GameState.save()
		_apply_time_of_day(true)
	, "DAY %02d" % to.day, "%s  //  %02d:00  //  %s" % [Calendar.date_text(to.day).to_upper(), to.hour, Calendar.WEATHER_NAMES[Calendar.weather(to.day)].to_upper()], 1.0)
	hud.toast(_wake_line(when))

func _wake_line(when: String) -> String:
	var line := "You nap in the cabin until the %s. %s today." % [when, Calendar.WEATHER_NAMES[GameState.weather()]]
	if Calendar.is_festival(GameState.day):
		line = "Lantern Night! Rui pays a quarter more for fish today."
	elif Calendar.day_of_season(GameState.day) == 1 and when == "morning":
		line = "%s has come to the ward. New fish are moving in the canals." % Calendar.SEASON_NAMES[GameState.season()]
	return line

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
	session = FishingSession.new({}, GameState.reel_tier, rng)
	session.bite_window = Upgrades.bite_window(GameState.upgrades) + (Angler.bite_window(GameState.xp) - FishingSession.BITE_WINDOW)
	session.tension_scale = Angler.tension_scale(GameState.xp)
	session.wait_scale = Upgrades.wait_scale(GameState.upgrades) * Calendar.BITE_WAIT[GameState.weather()]
	overlay.session = session
	overlay.sonar = Upgrades.sonar(GameState.upgrades)
	barge.hide_line()
	_choose_fish()

# What bites depends on the bait on the hook, so it's picked again if the bait changes while charging
func _choose_fish() -> void:
	var conditions := GameState.conditions()
	_cast_bait = GameState.current_bait
	session.fish = FishDb.pick(fishing_spot, GameState.hour, GameState.caught, GameState.flags,
		GameState.casts_without_shard.get(fishing_spot, 0), rng, conditions, _cast_bait)
	_waiting_shard = FishDb.spot_has_waiting_shard(fishing_spot, GameState.hour, GameState.caught, GameState.flags, conditions)

func _fish(delta: float, act_down: bool, act_pressed: bool) -> void:
	if session.state == FishingSession.State.CHARGING:
		if Input.is_action_just_pressed("back"):
			Ambience.ui_move()
			stop_fishing()
			return
		var step := int(Input.is_action_just_pressed("move_right")) - int(Input.is_action_just_pressed("move_left"))
		if step != 0 and GameState.owned_baits().size() > 1:
			GameState.cycle_bait(step)
			Ambience.ui_move()
	var before := session.state
	var reel := Input.get_action_strength("reel")
	var steer := Input.get_axis("move_left", "move_right")
	session.update(delta, act_down, act_pressed, reel, steer)
	if before == FishingSession.State.CHARGING and session.state == FishingSession.State.WAITING:
		if GameState.current_bait != _cast_bait:
			_choose_fish()
		GameState.use_bait()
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
		land(session.fish, _cast_bait)
	else:
		Ambience.lose()
		var heavy: bool = session.fish.get("heavy", false) and GameState.reel_tier < 2
		hud.toast(FishingSession.lost_message(session.lost_reason, heavy), 4.0)
		_new_cast()

# Lands a catch: records it, saves, and shows its card
func land(fish: Dictionary, bait := Bait.DEFAULT) -> void:
	var weight := FishDb.roll_weight(fish, rng, Bait.size_bias(bait))
	var result := GameState.land_catch(fish.id, weight)
	GameState.save()
	if fish.kind == "data":
		Ambience.data_catch()
		fx.glitch(0.8)
	else:
		Ambience.catch_fish()
	card.show_catch(fish, weight, result.is_new, result)
	if result.rank_up:
		hud.toast("Angler rank up: %s. %s" % [Angler.rank_name(GameState.xp), Angler.RANKS[Angler.rank(GameState.xp)].perk], 6.0)
	_set_mode(Mode.CARD)
	if GameState.released_last:
		hud.toast("The cooler's full, so it goes back in the canal. Sell to Rui, or buy a bigger cooler.", 4.5)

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
		if GameState.talked_to.get("rui", false) and GameState.refresh_order() and lines.is_empty():
			lines = [{"who": Story.RUI, "text": "New order on the board. " + GameState.order.note}]
		GameState.save()
		if lines.is_empty():
			_open_rui_menu()
		else:
			_play(lines, _open_rui_menu)
	else:
		var lines := Story.hex_visit()
		GameState.save()
		_play(lines, _open_hex_menu)

func _play(lines: Array, then: Callable) -> void:
	_after_dialogue = then
	menu.close()  # Rui's stall menu reopens after she's done talking; it shouldn't sit under the dialogue box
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
	options.append({"id": "gear", "text": "Tackle and gear", "value": _shop_value("rui"),
		"desc": "Reels, rods and coolers. Rui's late wife Mei kept the best of them."})
	if not GameState.order.is_empty():
		var due := int(GameState.order.due) - GameState.day
		options.append({"id": "order", "text": "Fill the order", "value": "+%d CR" % int(GameState.order.reward),
			"enabled": GameState.can_fill_order(),
			"desc": "%s  Wants: %s. %s" % [GameState.order.note, Orders.describe(GameState.order),
				"Due today." if due <= 0 else "%d days left." % due]})
	options.append({"id": "bait", "text": "Bait", "value": Bait.info(GameState.current_bait).short,
		"desc": "Neon shrimp, ghost roe and a lure. Different bait, different bites."})
	options.append(_gift_option("rui"))
	options.append({"id": "chat", "text": "Chat", "value": Locals.heart_text(GameState.friendship.get("rui", 0)),
		"desc": "Rui always has something to say."})
	options.append({"id": "leave", "text": "Leave"})
	menu.open("Bait & Noodles", options, UiKit.AMBER, "AUNTIE RUI'S STALL  //  YOU HAVE %d CR" % GameState.credits)
	_set_mode(Mode.MENU)

func _gift_option(local: String) -> Dictionary:
	var can := GameState.can_gift(local) and not GameState.cooler.is_empty()
	var desc := "Give a fish from your cooler. One gift a day."
	if not GameState.can_gift(local):
		desc = "You've already given %s something today." % Locals.NAMES[local]
	elif GameState.cooler.is_empty():
		desc = "Your cooler is empty. Catch something first."
	return {"id": "gift", "text": "Give a gift", "value": Locals.heart_text(GameState.friendship.get(local, 0)),
		"enabled": can, "desc": desc}

func _open_hex_menu() -> void:
	_menu_kind = "hex"
	menu.open("Hex // Repair", [
		{"id": "work", "text": "Barge work", "value": _shop_value("hex"),
			"desc": "Engines, sonar and tanks. Hex fixes anything with a wire in it, for a price."},
		_gift_option("hex"),
		{"id": "chat", "text": "Chat", "value": Locals.heart_text(GameState.friendship.get("hex", 0)), "desc": "If she's in the mood."},
		{"id": "leave", "text": "Leave"},
	], UiKit.TEAL, "HEX'S WORKSHOP  //  YOU HAVE %d CR" % GameState.credits)
	_set_mode(Mode.MENU)

# The cooler as a list of gifts, the ones they'll like most first
func _open_gift_menu(local: String) -> void:
	_menu_kind = "gift_" + local
	var rank := {"love": 0, "like": 1, "neutral": 2}
	var items := []
	for i in GameState.cooler.size():
		items.append(i)
	items.sort_custom(func(a, b):
		var ta: int = rank[Locals.taste(local, GameState.cooler[a].id)]
		var tb: int = rank[Locals.taste(local, GameState.cooler[b].id)]
		return ta < tb or (ta == tb and GameState.cooler[a].weight > GameState.cooler[b].weight))
	var options := []
	var seen := {}
	for i in items:
		var item: Dictionary = GameState.cooler[i]
		var key := "%s_%d" % [item.id, FishDb.stars(FishDb.get_fish(item.id), item.weight)]
		if seen.has(key) or options.size() >= 6:
			continue
		seen[key] = true
		var fish := FishDb.get_fish(item.id)
		var known: bool = GameState.flag("taste_%s_%s" % [local, item.id])
		options.append({"id": "give_%d" % i, "text": fish.name, "value": "%.1f KG %s" % [item.weight, FishDb.star_text(FishDb.stars(fish, item.weight))],
			"desc": ("%s %s" % [Locals.NAMES[local], {"love": "loves these.", "like": "likes these.", "neutral": "is polite about these."}[Locals.taste(local, item.id)]]) if known else "You don't know yet how %s feels about these." % Locals.NAMES[local]})
	options.append({"id": "back", "text": "Never mind"})
	menu.open("Give a gift", options, UiKit.RED, "%s  //  %s" % [Locals.NAMES[local].to_upper(), Locals.heart_text(GameState.friendship.get(local, 0))])
	_set_mode(Mode.MENU)

func _give_gift(local: String, index: int) -> void:
	var fish := FishDb.get_fish(GameState.cooler[index].id)
	var result := GameState.give_gift(local, index)
	if result.is_empty():
		return
	GameState.set_flag("taste_%s_%s" % [local, fish.id])
	GameState.save()
	Ambience.catch_fish()
	var who: String = Locals.NAMES[local]
	var lines := [{"who": who, "text": Locals.GIFT_LINES[local][result.taste]}]
	for r in result.rewards:
		lines.append({"who": who, "text": r.text})
	_play(lines, _open_rui_menu if local == "rui" else _open_hex_menu)
	hud.toast("%s  %s" % [who, Locals.heart_text(GameState.friendship.get(local, 0))], 3.0)

func _open_bait_menu() -> void:
	_menu_kind = "bait"
	var options := []
	for id in Bait.ORDER:
		if id == Bait.DEFAULT:
			continue
		var info := Bait.info(id)
		var owned: int = GameState.bait.get(id, 0)
		var price := GameState.bait_price(id)
		var have_lure: bool = info.lure and owned > 0
		var label: String = info.name if info.lure else "%s x%d" % [info.name, info.pack]
		options.append({"id": "buy_" + id, "text": label, "value": "OWNED" if have_lure else "%d CR" % price,
			"enabled": not have_lure and GameState.credits >= price,
			"desc": "%s  (You have %s.)" % [info.desc, "it" if have_lure else str(owned)]})
	options.append({"id": "back", "text": "Back"})
	menu.open("Bait", options, UiKit.AMBER, "SWITCH BAIT WITH ◀ ▶ BEFORE YOU CAST  //  %d CR" % GameState.credits)
	_set_mode(Mode.MENU)

# How many things a shop has left that you can afford, for its row in a menu
func _shop_value(shop: String) -> String:
	var left := 0
	for row in Upgrades.offers(GameState.upgrades, shop, GameState.credits):
		if row.id.begins_with("buy:"):
			left += 1
	return "%d LEFT" % left if left > 0 else "ALL BOUGHT"

const SHOP_TITLES := {"rui": ["Tackle and gear", "AUNTIE RUI'S STALL"], "hex": ["Barge work", "HEX'S WORKSHOP"],
	"catalogue": ["Junk and Joy", "CABIN TERMINAL  //  DRONE DELIVERY"]}

func _open_shop(shop: String, keep := 0) -> void:
	_menu_kind = "shop_" + shop
	var options := Upgrades.offers(GameState.upgrades, shop, GameState.credits)
	options.append({"id": "back", "text": "Back"})
	var accent := UiKit.TEAL if shop == "hex" else (UiKit.PINK if shop == "catalogue" else UiKit.AMBER)
	var t: Array = SHOP_TITLES[shop]
	var sub := "%s  //  YOU HAVE %d CR" % [t[1], GameState.credits]
	if shop == "catalogue":
		sub = "JUNK AND JOY DRONES  //  COMFORT %d/%d  //  %d CR" % [Upgrades.comfort(GameState.upgrades), Upgrades.comfort_total(), GameState.credits]
	menu.open(t[0], options, accent, sub)
	if keep > 0:
		menu.select(keep)
	_set_mode(Mode.MENU)

func _buy(shop: String, id: String) -> void:
	var tier := Upgrades.next_tier(GameState.upgrades, id)
	var at := menu.selected
	if not GameState.buy(id):
		return
	GameState.save()
	Ambience.catch_fish()
	var who: String = {"rui": Story.RUI, "hex": Story.HEX}.get(shop, "")
	if who != "" and tier.has("says"):
		_play([{"who": who, "text": tier.says}], _open_shop.bind(shop, at))
	else:
		hud.toast("%s delivered by drone. It's on the barge." % tier.name, 3.5)
		_open_shop(shop, at)

# The cabin: rest, empty the tip jar, look after the tank and order things for the barge
func _open_cabin(keep := 0) -> void:
	_menu_kind = "cabin"
	var to := GameState.rest_target()
	var options := [
		{"id": "rest", "text": "Rest until " + ("morning" if to.hour == 7 else "evening"), "value": "%02d:00" % to.hour,
			"desc": "Nap in the cabin. Different hours, different fish." + _cosy_note()},
	]
	if GameState.owns("tank"):
		options.append({"id": "tips", "text": "Empty the tip jar", "value": "+%d CR" % GameState.tips_waiting(), "enabled": GameState.tips_waiting() > 0,
			"desc": "People on the quay stop to look at your tank and leave coins while you're out on the water."})
		options.append({"id": "tank", "text": "Aquarium", "value": "%d/%d" % [GameState.tank.size(), GameState.tank_slots()],
			"desc": "Move fish from the cooler into the tank, or let them go. The more they'd sell for, the bigger the tips."})
	options.append({"id": "catalogue", "text": "Order for the barge", "value": _shop_value("catalogue"),
		"desc": "Junk and Joy delivers anything to anywhere, even a barge. Decor makes the cabin cosy."})
	options.append({"id": "close", "text": "Back outside"})
	menu.open("Cabin", options, UiKit.AMBER, "YOUR BARGE  //  %d CR  //  COMFORT %d" % [GameState.credits, Upgrades.comfort(GameState.upgrades)])
	if keep > 0:
		menu.select(keep)
	_set_mode(Mode.MENU)

func _open_tank(keep := 0) -> void:
	_menu_kind = "tank"
	var options := []
	var room := GameState.tank.size() < GameState.tank_slots()
	for i in GameState.cooler.size():
		var item: Dictionary = GameState.cooler[i]
		var fish := FishDb.get_fish(item.id)
		options.append({"id": "stock:%d" % i, "text": "Add " + fish.name, "value": "%.1f KG" % item.weight, "enabled": room,
			"desc": "Earns about %d CR a day in the tank." % Upgrades.tank_tips([item]) if room else "The tank is full. Let something go first."})
	for i in GameState.tank.size():
		var item: Dictionary = GameState.tank[i]
		options.append({"id": "free:%d" % i, "text": "Let go: " + FishDb.get_fish(item.id).name, "value": "%.1f KG" % item.weight,
			"desc": "Back into the canal it goes."})
	if options.is_empty():
		options.append({"id": "none", "text": "Nothing in the cooler", "enabled": false, "desc": "Catch something to put in the tank."})
	options.append({"id": "back", "text": "Back"})
	menu.open("Aquarium", options, UiKit.TEAL, "%d/%d FISH  //  ABOUT %d CR A DAY" % [GameState.tank.size(), GameState.tank_slots(), Upgrades.tank_tips(GameState.tank)])
	if keep > 0:
		menu.select(keep)
	_set_mode(Mode.MENU)

func _cosy_note() -> String:
	var sooner := roundi((1.0 - maxf(Upgrades.COMFORT_FLOOR, 1.0 - Upgrades.COMFORT_STEP * Upgrades.comfort(GameState.upgrades))) * 100)
	return "  Your cosy cabin means bites come %d%% sooner." % sooner if sooner > 0 else ""

# Deep sonar: what's biting at a spot right now
func sonar_report(spot: String) -> String:
	var known := []
	var unknown := 0
	for fish in FishDb.candidates(spot, GameState.hour, GameState.caught, GameState.flags):
		if fish.kind != "fish":
			continue
		if GameState.caught.has(fish.id):
			known.append(fish.name)
		else:
			unknown += 1
	var text := "SONAR: " + (", ".join(known) if not known.is_empty() else "nothing you know")
	if unknown > 0:
		text += ", and %d you don't" % unknown
	return text + "."

func _redress() -> void:
	var key := str(GameState.upgrades) + str(GameState.tank)
	if key == _dressed:
		return
	_dressed = key
	barge.dress(GameState.upgrades, GameState.tank)

func _open_pause() -> void:
	_menu_kind = "pause"
	menu.open("Paused", [
		{"id": "resume", "text": "Back to the water"},
		{"id": "log", "text": "Fish log", "value": "%d/%d" % [GameState.species_caught(), GameState.species_total()]},
		_angler_row(),
		{"id": "retro", "text": "Retro filter", "value": "ON" if retro_filter else "OFF"},
		{"id": "title", "text": "Save and go to title"},
		{"id": "quit", "text": "Save and quit"},
	], UiKit.TEAL, "%s  //  %d CR" % [GameState.clock_text().to_upper(), GameState.credits])
	_set_mode(Mode.MENU)

# Your angler card in the pause menu: rank, XP to the next, friendships and Rui's order
func _angler_row() -> Dictionary:
	var p := Angler.progress(GameState.xp)
	var next := "Top rank." if Angler.is_max(GameState.xp) else "%d XP to %s." % [p.y - p.x, Angler.RANKS[Angler.rank(GameState.xp) + 1].name]
	var desc := "%s  Rui %s  Hex %s." % [next, Locals.heart_text(GameState.friendship.get("rui", 0)), Locals.heart_text(GameState.friendship.get("hex", 0))]
	if not GameState.order.is_empty():
		desc += "  Rui's order: %s by day %d." % [Orders.describe(GameState.order), int(GameState.order.due)]
	return {"id": "angler", "text": Angler.rank_name(GameState.xp), "value": "%d XP" % GameState.xp, "desc": desc}

# Chatting: once a local likes you, now and then they say something only a friend hears
func _friend_chat(local: String, usual: Array) -> Array:
	var h := GameState.hearts(local)
	var lines: Dictionary = Locals.FRIEND_CHATS[local]
	var best := 0
	for level in lines:
		if h >= level and level > best:
			best = level
	if best > 0 and (GameState.day + GameState.species_caught()) % 2 == 0:
		return [{"who": Locals.NAMES[local], "text": lines[best]}]
	return usual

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
	if _menu_kind in ["bait", "gift_rui"]:
		_open_rui_menu()
		return
	if _menu_kind == "gift_hex":
		_open_hex_menu()
		return
	if _menu_kind.begins_with("shop_") or _menu_kind == "tank":
		_on_menu_chosen("back")  # Back out of a shop or the tank to the menu it came from
		return
	menu.close()
	_menu_kind = ""
	_set_mode(Mode.ROAM)

func _on_menu_chosen(id: String) -> void:
	if _menu_kind == "bait" and id.begins_with("buy_"):
		var bait := id.trim_prefix("buy_")
		if GameState.buy_bait(bait):
			GameState.current_bait = bait
			GameState.save()
			Ambience.catch_fish()
			hud.toast("%s on the hook." % Bait.info(bait).name)
		_open_bait_menu()
		return
	if _menu_kind.begins_with("gift_") and id.begins_with("give_"):
		_give_gift(_menu_kind.trim_prefix("gift_"), int(id.trim_prefix("give_")))
		return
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
		["rui", "gear"]:
			_open_shop("rui")
		["hex", "work"]:
			_open_shop("hex")
		["cabin", "close"]:
			_close_menu()
		["shop_rui", "back"]:
			_open_rui_menu()
			menu.select(1)
		["shop_hex", "back"]:
			_open_hex_menu()
		["shop_catalogue", "back"]:
			_open_cabin(2 if GameState.owns("tank") else 0)
		[var shop_kind, var buy_id] when shop_kind.begins_with("shop_") and buy_id.begins_with("buy:"):
			_buy(shop_kind.trim_prefix("shop_"), buy_id.trim_prefix("buy:"))
		["cabin", "rest"]:
			_close_menu()
			rest()
		["cabin", "tips"]:
			var tips := GameState.empty_tip_jar()
			GameState.save()
			Ambience.catch_fish()
			hud.toast("%d credits in the tip jar. Somebody left a button, too." % tips)
			_open_cabin(1)
		["cabin", "tank"]:
			_open_tank()
		["cabin", "catalogue"]:
			_open_shop("catalogue")
		["tank", "back"]:
			_open_cabin(2)
		["tank", var tank_id] when tank_id.begins_with("stock:") or tank_id.begins_with("free:"):
			var at := menu.selected
			var i := int(tank_id.get_slice(":", 1))
			if tank_id.begins_with("stock:"):
				GameState.stock_tank(i)
			else:
				GameState.release_from_tank(i)
			GameState.save()
			Ambience.ui_select()
			_open_tank(at)
		["rui", "chat"]:
			_play(_friend_chat("rui", Story.rui_chat()), _open_rui_menu)
		["rui", "order"]:
			var result := GameState.fill_order()
			if not result.is_empty():
				GameState.save()
				Ambience.catch_fish()
				var lines := [{"who": Story.RUI, "text": "Perfect. That's the one. %d credits, and my thanks." % result.reward}]
				for r in result.rewards:
					lines.append({"who": Story.RUI, "text": r.text})
				_play(lines, _open_rui_menu)
		["rui", "bait"]:
			_open_bait_menu()
		["rui", "gift"]:
			_open_gift_menu("rui")
		["hex", "gift"]:
			_open_gift_menu("hex")
		["hex", "chat"]:
			_play(_friend_chat("hex", [{"who": Story.HEX, "text": "I'm busy. I'm always busy. What."}]), _open_hex_menu)
		["hex", "leave"]:
			_close_menu()
		["bait", "back"]:
			_open_rui_menu()
		["gift_rui", "back"]:
			_open_rui_menu()
		["gift_hex", "back"]:
			_open_hex_menu()
		["rui", "leave"]:
			_close_menu()
		["pause", "resume"]:
			_close_menu()
		["pause", "angler"]:
			_open_pause()
		["pause", "log"]:
			menu.close()
			_menu_kind = ""
			fish_log.open()
			_set_mode(Mode.LOG)
		["pause", "retro"]:
			set_retro_filter(not retro_filter)
			_open_pause()
			menu.move(3)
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
