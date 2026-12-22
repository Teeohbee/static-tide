class_name Ward
extends Node3D
# The game: the Saltlight Ward with your barge in it. Builds the district, owns the camera (CameraRig), rain and sky, and
# runs the modes: the title, roaming on the barge, fishing from the bow, walking ashore, the terminal, talking, the
# shop, the ship log and the pause menu.

enum Mode { TITLE, ROAM, DIALOGUE, MENU, LOG, WALK, TERMINAL, FISH, HINT, DOCK, OPEN, CREDITS }

const SPOT_RADIUS := 4.0
const LOCAL_RADIUS := 7.5
const DART_REACH := 2.5  # Metres a running fish drags the float off to its side
const WATER_MOTION_ON_DECK := true  # K4's flecks, flotsam and grain on the canal; the probe found them free

var terminal_app_to_open := ""  # The app the next open_terminal() asked for, read by TerminalMode
var mode := Mode.TITLE
var mode_controllers: Dictionary = {}  # Ward.Mode -> WardMode (see world/modes/)
var walking: WalkMode  # The walking mode, which knows who and what is in reach ashore
var docking: DockMode  # Easing into a mooring and down the gangplank, or back up it
var builder: WardBuilder
var barge: Barge
var camera: Camera3D
var environment: Environment
var sun: DirectionalLight3D
var weather: NightRainEnvironment
var rng := RandomNumberGenerator.new()

var ui: CanvasLayer
var hud: Hud
var fishing_hud: FishingHud  # The instruments beside the float while fishing from the bow
var catch_card: CatchCard  # The reveal once a catch is on deck
var dialogue: DialogueBox
var hint_card: HintCard
var menu: ChoiceMenu
var ship_log: ShipLogView
var title: TitleScreen
var terminal: TerminalScreen  # The barge's terminal, drawn in its own viewport
var terminal_view: TerminalView  # The terminal filling the screen while it's in use
var feed: SubViewport  # CAM 02, the night rig's camera, rendering only while the Signal trace is open
var feed_camera: Camera3D
var fx: ScreenFx
var cold_open_log: ColdOpenLog
var credits: CreditsRoll
var remap_capture: RemapCapture
var focus_pause: FocusPause
var dim: ColorRect
var grade: ColorRect  # The colour grade over the 3D world, under the UI; also the optional retro filter
var retro_filter := false
const ARCADE_LOOK := preload("res://world/look/environment/arcade_look.gd")
var _arcade_environment: Environment
var _neon_signs: Array[NeonSign] = []

static var settings_path := GameSettings.DEFAULT_PATH  # Tests point it at a scratch file
static var cold_open := true  # A new game opens on ColdOpen; tests and tools turn it off
var settings: GameSettings
var on_a_deck_screen := false

var current_menu: WardMenu  # The menu that's open (see world/menus/), or null
var _after_dialogue: Callable
var _act_was_down := false
var _rest_shot := 0.0  # Seconds of sailing the rest shot has left: INF while falling asleep
const REST_FADE_SECONDS := 1.6
const REST_WAKE_SECONDS := 1.5
var _buffered: Array[String] = []
const BUFFERED_ACTIONS: Array[String] = ["back", "pause", "fish_log", "rest"]
var camera_rig: CameraRig  # Where the camera looks from, for each kind of shot
var _last_daylight := -1.0
var _probe_clock := ProbeClock.new()
var _last_hour := -1.0
const FLASH_FRAMES := 2
const FLASH_ENERGY := 6.0
var _rain_drop: ShaderMaterial
var _rain_motion: ParticleProcessMaterial
var _flash_boost := 0.0
var _sky_energy := 1.0
var _flash_frames := 0
var _emitters_by_day: Variant = null
var _storm := false
var story_music := ""  # "finale" or "ending" while the story plays its own music
var story_shot := ""  # The staged conversation's shot (StoryStaging), or ""
var _staging: Array = []
var _story_shot_time := 0.0
var _story_speaker := ""
var _koi_on_show := false  # The ending is showing the koi, whatever the hour
var _dusk_time := -1.0  # Seconds into the dusk wave, or below zero when none is running
var _dusk_delays: Array = []
var _daylight := 0.0
var _sky: Dictionary = WeatherLook.OVERCAST
var _probe_queue: Array[ReflectionProbe] = []
var _weather_day := -1  # The day whose weather is showing
var _night_density := 0.006
var _base_fog := -1.0
var _dressed := ""  # The upgrades and tank the barge was last dressed for

var shore: Ashore  # Tied up at a mooring, the fisher on the quay or in Rui's shop
var walker: Walker

func _ready() -> void:
	rng.randomize()
	settings = GameSettings.load_from(settings_path)
	_build_environment()
	builder = WardBuilder.new(self)
	builder.build()
	_tune_lights()
	barge = Barge.new()
	barge.name = "Barge"
	barge.position = WardBuilder.BARGE_START
	barge.bumped.connect(_on_barge_bumped)
	Ambience.lightning.connect(flash)
	add_child(barge)
	shore = Ashore.new(self)
	walker = shore.walker
	camera = Camera3D.new()
	camera.fov = 55
	camera.far = 700  # Upper Halcyon stands across the estuary, 300 to 400 m east of the ward
	add_child(camera)
	camera_rig = CameraRig.new(camera, barge, walker, builder.walk_map)
	_build_rain()
	_build_ui()
	apply_settings()
	_build_mode_controllers()
	GameState.changed.connect(_redress)
	_redress()
	_apply_time_of_day(true)
	snap_camera()
	_open_title()

# --- Scene ---

# Sky, fog, glow, reflections, moonlight and rain come from the look-dev night rain setup. The Environment is
# copied so the day/night cycle can change it without touching the saved resource.
func _build_environment() -> void:
	weather = load("res://world/look/environment/night_rain_environment.tscn").instantiate()
	# The Deck's own screen is 800 lines tall: give it the lighter preset
	# Steam sets SteamDeck=1 on the Deck; the screen height catches it running outside Steam
	on_a_deck_screen = OS.get_environment("SteamDeck") == "1" or (DisplayServer.screen_get_size().y <= 800 and not OS.has_feature("editor"))
	weather.quality = _chosen_quality()
	add_child(weather)
	var world_env: WorldEnvironment = weather.get_node("WorldEnvironment")
	environment = world_env.environment.duplicate()
	world_env.environment = environment
	sun = weather.get_node("Moon")
	# The graded look: pink and cyan city glow in the clouds
	var sky: ShaderMaterial = environment.sky.sky_material.duplicate()
	environment.sky = environment.sky.duplicate()
	environment.sky.sky_material = sky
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
	m.set_shader_parameter("highlight_tint", Color(1.0, 0.98, 0.97))
	m.set_shader_parameter("vignette", 0.0)  # ScreenFx's film filter already vignettes
	m.set_shader_parameter("grain", 0.0)
	grade.material = m
	layer.add_child(grade)
	set_retro_filter(settings.retro_filter, false)

func set_retro_filter(on: bool, remember := true) -> void:
	retro_filter = on
	settings.retro_filter = on
	_apply_retro_grade()
	if remember:
		settings.save()

func _apply_retro_grade() -> void:
	var arcade_active := camera != null and camera.environment != null
	(grade.material as ShaderMaterial).set_shader_parameter("mode", 1 if retro_filter and not arcade_active else 0)

func _update_arcade_look() -> void:
	var weight := 0.0
	if settings.arcade_look:
		var player_position := walker.position if shore.is_ashore() else barge.position
		weight = lerpf(0.45, 1.0, ARCADE_LOOK.strength(player_position))
	if weight <= 0.0:
		if camera.environment != null:
			camera.environment = null
			builder.outer.arcade_sign_light.light_color = OuterWard.ARCADE_SIGN_COLOR
			_apply_retro_grade()
		return
	if _arcade_environment == null:
		_arcade_environment = environment.duplicate()
	ARCADE_LOOK.apply(_arcade_environment, environment, weight, _daylight)
	builder.outer.arcade_sign_light.light_color = OuterWard.ARCADE_SIGN_COLOR.lerp(Color("#3df0e6"), weight)
	if camera.environment != _arcade_environment:
		camera.environment = _arcade_environment
		_apply_retro_grade()

func _chosen_quality() -> NightRainEnvironment.Quality:
	if GameSettings.uses_deck_preset(settings.quality, on_a_deck_screen):
		return NightRainEnvironment.Quality.STEAM_DECK
	return NightRainEnvironment.Quality.HIGH

# Puts the settings into effect: volumes, quality (live), the retro filter, the CRT, rumble, text, screen effects, the
# frame cap and the assists
func apply_settings() -> void:
	Ambience.music_volume_db = Ambience.MUSIC_DB + GameSettings.volume_offset_db(settings.music)
	_set_bus_volume(Audio.SFX_BUS, GameSettings.volume_offset_db(settings.effects))
	_set_bus_volume(Audio.STINGS_BUS, GameSettings.volume_offset_db(settings.effects))
	_set_bus_volume(Audio.VOICE_BUS, GameSettings.volume_offset_db(settings.voice))
	Audio.let_duck(Audio.VOICE_BUS, settings.voice > 0)
	Audio.let_duck(Audio.STINGS_BUS, settings.effects > 0)
	_set_bus_volume(Audio.AMBIENT_BUS, GameSettings.volume_offset_db(settings.ambience))
	Ambience.rain_offset_db = GameSettings.volume_offset_db(settings.ambience)
	# Setting the quality rebuilds the rain and the fog, so only when it actually changes
	if weather.quality != _chosen_quality():
		weather.quality = _chosen_quality()
		_apply_light_quality()
		_arcade_environment = null
	set_retro_filter(settings.retro_filter, false)
	_update_arcade_look()
	terminal_view.crt_material.set_shader_parameter("scan_alpha", GameSettings.CRT_SCAN_ALPHAS[settings.crt])
	Haptics.strength = settings.rumble
	ReelApp.easy_reel = settings.easy_reel
	barge.simple_steering = settings.simple_steering
	walker.brisk = settings.brisk_walk
	InputRemap.apply(settings.bindings)
	UiKit.text_scale = GameSettings.TEXT_SCALES[settings.text_size]
	fx.set_effects(settings.screen_effects)
	title.effects = settings.screen_effects
	dialogue.chars_per_second = GameSettings.TEXT_SPEEDS[settings.text_speed]
	if DisplayServer.get_name() != "headless":  # Tests run flat out
		Engine.max_fps = GameSettings.frame_cap_fps(settings.frame_cap)

func _set_bus_volume(bus_name: String, volume_db: float) -> void:
	var bus_index := AudioServer.get_bus_index(bus_name)
	if bus_index >= 0:
		AudioServer.set_bus_volume_db(bus_index, volume_db)

func _build_rain() -> void:
	# The rain follows the camera on its own; the weather node also wets every material it finds. The game camera
	# rides closer to the drops than the look-dev shots did, so thin the near streaks out and dim them a little.
	var streaks: GPUParticles3D = weather.get_node("Rain/Streaks")
	var drop := streaks.draw_pass_1.duplicate() as QuadMesh
	drop.material = drop.material.duplicate()
	drop.material.set_shader_parameter("rain_color", Color(0.62, 0.72, 0.88, 0.22))
	drop.material.set_shader_parameter("near_fade", 4.0)
	streaks.draw_pass_1 = drop
	_rain_drop = drop.material
	_rain_motion = streaks.process_material.duplicate()
	streaks.process_material = _rain_motion
	_sky_energy = environment.background_energy_multiplier
	weather.refresh_materials()

func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	hud = Hud.new()
	fishing_hud = FishingHud.new()
	ui.add_child(fishing_hud)
	dim = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.0, 0.0, 0.03, 0.55)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.visible = false
	ui.add_child(hud)
	catch_card = CatchCard.new()
	ui.add_child(catch_card)
	ui.add_child(dim)
	dialogue = DialogueBox.new()
	dialogue.finished.connect(_on_dialogue_finished)
	dialogue.line_started.connect(_stage_line)
	dialogue.voiced.connect(_mouth_the_words)
	ui.add_child(dialogue)
	menu = ChoiceMenu.new()
	menu.chosen.connect(_on_menu_chosen)
	ui.add_child(menu)
	hint_card = HintCard.new()
	ui.add_child(hint_card)
	terminal = TerminalScreen.new()
	add_child(terminal)
	barge.mount_terminal(terminal.get_texture())
	terminal_view = TerminalView.new(terminal.get_texture())
	ui.add_child(terminal_view)
	ship_log = ShipLogView.new()
	ui.add_child(ship_log)
	_build_feed()
	title = TitleScreen.new()
	title.chosen.connect(_on_title_chosen)
	ui.add_child(title)
	cold_open_log = ColdOpenLog.new()
	ui.add_child(cold_open_log)
	credits = CreditsRoll.new()
	ui.add_child(credits)
	focus_pause = FocusPause.new()
	focus_pause.allowed = func() -> bool: return mode != Mode.TITLE
	ui.add_child(focus_pause)
	fx = ScreenFx.new()
	remap_capture = RemapCapture.new()
	remap_capture.finished.connect(func() -> void:
		if current_menu is RemapMenu:
			current_menu.on_captured())
	add_child(remap_capture)
	add_child(fx)
	catch_card.fx = fx

# CAM 02: a small viewport onto the same world, watching the night rig on the stern
func _build_feed() -> void:
	feed = SubViewport.new()
	feed.size = TraceView.FEED_SIZE
	feed.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(feed)
	feed_camera = Camera3D.new()
	feed_camera.fov = 50.0
	feed.add_child(feed_camera)
	terminal.trace_view.feed = feed.get_texture()

# The feed renders only while the Signal trace is open, so it costs nothing the rest of the time
func _update_feed() -> void:
	var live := terminal.trace_app != null and mode == Mode.TERMINAL
	feed.render_target_update_mode = SubViewport.UPDATE_ALWAYS if live else SubViewport.UPDATE_DISABLED
	if live:
		feed_camera.global_transform = rig_camera()

# CAM 02: out over the water off the starboard quarter, looking back at the davit and down the cable into the water
func rig_camera() -> Transform3D:
	var head := barge.hull.to_global(barge.rig.head)
	var eye := barge.hull.to_global(barge.rig.head + Vector3(1.6, 0.9, 2.4))
	return Transform3D(Basis.looking_at(head + Vector3(0, -1.1, 0) - eye), eye)

# Lights far from the camera fade out, so only the street around the barge pays for its lamps and shop lights.
# The Deck preset also drops the lamps' shadows.
func _tune_lights() -> void:
	for l in builder.sign_lights:
		l.distance_fade_enabled = true
		l.distance_fade_begin = 35.0
		l.distance_fade_length = 10.0
		l.set_meta("casts_shadow_at_high", l.shadow_enabled)
	_apply_light_quality()
	for n in find_children("*", "Node3D", true, false):
		if n is NeonSign:
			_neon_signs.append(n)
			var spot: Variant = NeonReflection.water_spot(n.global_position) if NeonReflection.worth_reflecting(n) else null
			if spot != null:
				n.reflect_at(spot)

# The Deck preset drops the sign lights' shadows; high puts back the ones that had them
func _apply_light_quality() -> void:
	var deck := weather.quality == NightRainEnvironment.Quality.STEAM_DECK
	(builder.kit.water as ShaderMaterial).set_shader_parameter("motion", WATER_MOTION_ON_DECK or not deck)
	for l in builder.sign_lights:
		l.shadow_enabled = l.get_meta("casts_shadow_at_high", false) and not deck

# --- Time of day ---

func _apply_time_of_day(instant := false) -> void:
	# 0 at deep night, 1 at midday, eased through dawn and dusk
	var h := GameState.hour
	var daylight := clampf(smoothstep(5.0, 8.0, h) - smoothstep(17.5, 20.0, h), 0.0, 1.0)
	var dusk_hours: float = _sky.dusk_hours
	var dusk := clampf(1.0 - absf(h - 18.5) / dusk_hours, 0.0, 1.0) + clampf(1.0 - absf(h - 6.5) / dusk_hours, 0.0, 1.0)
	environment.ambient_light_color = NightLook.AMBIENT.lerp(_sky.ambient, daylight).lerp(Color(0.4, 0.2, 0.3), dusk * 0.3)
	environment.ambient_light_energy = lerpf(NightLook.AMBIENT_ENERGY, 1.4, daylight)
	environment.ambient_light_sky_contribution = lerpf(0.4, 0.2, daylight)
	environment.fog_light_color = NightLook.FOG.lerp(Color(0.45, 0.5, 0.55), daylight)
	environment.volumetric_fog_emission = NightLook.MIST_EMISSION.lerp(Color(0.12, 0.13, 0.15), daylight)
	environment.tonemap_exposure = lerpf(NightLook.EXPOSURE, 1.0, daylight)  # A touch brighter than the look-dev at night, so the canal reads from the barge camera
	sun.light_energy = lerpf(0.22, _sky.sun_energy, daylight) + _flash_boost
	var is_day := daylight > 0.5
	if is_day != _emitters_by_day:
		_emitters_by_day = is_day
		SoundEmitters.follow_daylight(get_tree(), daylight)
	sun.light_color = Color(0.55, 0.62, 0.95).lerp((_sky.sun as Color).lerp(_sky.dusk_sun, minf(dusk, 1.0)), daylight)
	_daylight = daylight
	if instant:
		_dusk_time = -1.0  # A jump in the clock ends any wave; the new hour sets the signs
	elif DuskWave.crossed(_last_hour, h):
		_start_dusk_wave()
	_last_hour = h
	if _probe_clock.needs_recapture(daylight):
		_retake_probes()
	if instant or absf(daylight - _last_daylight) > 0.01:
		_last_daylight = daylight
		_apply_depth_fog()
		barge.light_cabin(daylight)
		var shadows := Color(0.006, 0.012, 0.025).lerp(Color(0.0, 0.012, 0.03), daylight)
		(grade.material as ShaderMaterial).set_shader_parameter("shadow_tint", shadows)
		# The sky itself: the day's sky (grey overcast or clear blue), a tinted dusk, the neon-lit clouds or stars at night
		var sky := environment.sky.sky_material as ShaderMaterial
		sky.set_shader_parameter("zenith_color", NightLook.ZENITH.lerp(_sky.zenith, daylight))
		sky.set_shader_parameter("horizon_color", NightLook.HORIZON.lerp(_sky.horizon, daylight).lerp(_sky.dusk, minf(dusk, 1.0) * float(_sky.dusk_amount)))
		sky.set_shader_parameter("city_glow_color", NightLook.CITY_PINK.lerp(Color(0.9, 0.15, 0.5), daylight))
		sky.set_shader_parameter("city_glow_color_b", NightLook.CITY_CYAN.lerp(Color(0.1, 0.55, 0.75), daylight))
		sky.set_shader_parameter("city_glow_energy", lerpf(0.7, 0.12, daylight))
		sky.set_shader_parameter("cloud_cover", _sky.clouds)
		sky.set_shader_parameter("stars", float(_sky.stars) * (1.0 - daylight))
		environment.volumetric_fog_albedo = NightLook.MIST_ALBEDO.lerp(Color(0.85, 0.87, 0.9), daylight)
		var water := builder.kit.water as ShaderMaterial
		water.set_shader_parameter("sheen_color", NightLook.WATER_SKY.lerp(_sky.horizon, daylight))
		water.set_shader_parameter("sheen", 1.15 * (1.0 - daylight))
		# Signs, windows and glowing bits read as lit at night, and turn down in daylight
		var lit := lerpf(1.0, 0.3, daylight)
		if _dusk_time < 0.0:
			for sign in _neon_signs:
				sign.dim = DuskWave.sign_dim(daylight, DuskWave.signs_on(h))
		for m: ShaderMaterial in KenneyKit._mats.values():
			m.set_shader_parameter("window_energy", 1.2 * lit)
		var kit := builder.kit
		(kit.concrete_far as ShaderMaterial).set_shader_parameter("window_energy", 1.4 * lit)
		kit.glass.set_shader_parameter("energy", lit)
		kit.shop.set_shader_parameter("energy", 0.9 * lerpf(1.0, 0.6, daylight))
		kit.glow.set_shader_parameter("energy", lerpf(2.5, 2.0, daylight))
		builder.outer.skyline_material.set_shader_parameter("day", daylight)
		builder.outer.far_light_material.set_shader_parameter("day", daylight)
		builder.outer.silhouette_material.set_shader_parameter("day", daylight)
		builder.outer.searchlight_material.set_shader_parameter("day", daylight)
		AdvertScreen.far_material().set_shader_parameter("day", daylight)
		for l in builder.sign_lights:
			if not l.has_meta("night_energy"):
				l.set_meta("night_energy", l.light_energy)
			l.light_energy = l.get_meta("night_energy") * lerpf(1.0, 0.25, daylight)
	builder.koi_lights.visible = _koi_on_show or (GameState.flag("koi_released") and GameState.is_night())
	if instant or _weather_day != GameState.day:
		_apply_weather()

# 18:00: the signs come on down the canal from Rui's, with a buzz as the first ones catch
func _start_dusk_wave() -> void:
	_dusk_time = 0.0
	_dusk_delays = DuskWave.delays(_neon_signs.map(func(s: NeonSign) -> Vector3: return s.global_position), shore.rui_stall)
	Audio.play_cue("neon_buzz")

func dusk_wave_running() -> bool:
	return _dusk_time >= 0.0

func _run_dusk_wave(delta: float) -> void:
	if _dusk_time < 0.0:
		return
	_dusk_time += delta
	for i in mini(_neon_signs.size(), _dusk_delays.size()):
		_neon_signs[i].dim = DuskWave.sign_dim(_daylight, DuskWave.switched(_dusk_time - _dusk_delays[i]))
	if _dusk_time > DuskWave.SECONDS + DuskWave.SWITCH_SECONDS:
		_dusk_time = -1.0

# The probes keep the light they were taken in, so they're taken again when a game starts and when night falls
# and day comes: setting a probe's update mode again asks for a fresh capture, a probe a frame so no frame pays
# for all of them, and each keeps its old reflection until the new one lands
func _retake_probes() -> void:
	_probe_queue = builder.reflection_probes.duplicate()

func probes_to_retake() -> int:
	return _probe_queue.size()

func _retake_next_probe() -> void:
	if not _probe_queue.is_empty():
		_probe_queue.pop_front().update_mode = ReflectionProbe.UPDATE_ONCE

# Water is at y = 0. Fade the low bank of mist out by day.
func _apply_depth_fog() -> void:
	environment.fog_density = lerpf(_night_density, 0.01, _daylight)
	environment.fog_height = 2.0 * (1.0 - _daylight)
	environment.fog_height_density = 0.15 * (1.0 - _daylight)
	environment.fog_aerial_perspective = lerpf(0.55, 0.25, _daylight)

# Today's weather: how hard it rains, and how thick the fog sits on the canal
func _apply_weather() -> void:
	_weather_day = GameState.day
	apply_weather_look(GameState.weather())

# How a weather looks and sounds: rain, streaks leaning in the wind, fog, the signs' flicker, the barge's bob
func apply_weather_look(w: String) -> void:
	var look: Dictionary = WeatherLook.LOOKS[w]
	weather.rain = Calendar.RAIN[w]
	weather.get_node("Rain").intensity = look.streaks
	Ambience.set_weather(w)
	if _base_fog < 0.0:
		_base_fog = environment.volumetric_fog_density
	environment.volumetric_fog_density = _base_fog * look.fog
	_night_density = 0.006 * float(look.fog)
	_apply_depth_fog()
	var fall := WeatherLook.fall_velocity(look.wind)
	_rain_drop.set_shader_parameter("fall_velocity", fall)
	_rain_drop.set_shader_parameter("streak_length", look.streak_length)
	_rain_motion.direction = fall.normalized()
	for sign in _neon_signs:
		if not sign.has_meta("calm_flicker"):
			sign.set_meta("calm_flicker", sign.flicker)
		sign.flicker = NeonSign.Flicker.BROKEN if look.flicker == NeonSign.Flicker.BROKEN else sign.get_meta("calm_flicker")
	barge.bob_scale = look.bob
	_storm = w == "storm"
	SoundEmitters.mix(get_tree(), Ambience.indoors, _storm)
	if _sky != WeatherLook.SKIES[w]:
		_sky = WeatherLook.SKIES[w]
		_last_daylight = -1.0
		_weather_day = GameState.day
		_apply_time_of_day()

# A lightning strike: the sky and the water jump for two frames, brighter the nearer it struck
func flash(closeness: float) -> void:
	_flash_frames = FLASH_FRAMES
	_flash_boost = FLASH_ENERGY * lerpf(0.4, 1.0, closeness)
	environment.background_energy_multiplier = _sky_energy * lerpf(2.0, 5.0, closeness)

func _fade_flash() -> void:
	if _flash_frames <= 0:
		return
	_flash_frames -= 1
	if _flash_frames == 0:
		_flash_boost = 0.0
		environment.background_energy_multiplier = _sky_energy

# --- Camera ---

# Which kind of shot fits what the player is doing right now
func camera_shot() -> CameraRig.Shot:
	if mode == Mode.TITLE:
		return CameraRig.Shot.TITLE
	if is_resting():
		return CameraRig.Shot.REST
	if shore.is_ashore():
		if shore.inside:
			return CameraRig.Shot.SHOP
		if camera_rig.talk_focus != Vector3.INF and mode in [Mode.DIALOGUE, Mode.MENU]:
			return CameraRig.Shot.TALK
		return CameraRig.Shot.WALK
	if mode == Mode.FISH:
		return (mode_controllers[Mode.FISH] as FishMode).shot()
	return CameraRig.Shot.SAIL

func snap_camera() -> void:
	camera_rig.snap(camera_shot())

# --- Loop ---

func _process(delta: float) -> void:
	var act_down := Input.is_action_pressed("act")
	var input := WardInput.for_frame(act_down, _act_was_down)
	_act_was_down = act_down
	if fx.is_busy():  # Mid-cut the world keeps moving, but nobody's hands are on anything
		_buffer_press(input)
	else:
		mode_controllers[mode].process(delta, input.with_buffered(_buffered))
		_buffered = []
		if mode != Mode.ROAM:
			barge.drive(Vector2.ZERO, delta)
	_hold_rest_shot(delta)
	_run_story_shot(delta)
	_apply_time_of_day()
	shore.place_rui()
	_retake_next_probe()
	_run_dusk_wave(delta)
	_fade_flash()
	_update_arcade_look()
	Ambience.on_water = not shore.is_ashore()
	Ambience.set_music_state(Score.state_for(barge.rig.hauling, Ambience.indoors, Ambience.storming, _daylight, story_music))
	camera_rig.menu_beside = mode == Mode.MENU and menu.docked_right
	hud.dimmed = hud_dimmed_in(mode)
	camera_rig.update(delta, camera_shot())
	_animate_world(delta)
	_named_locals_watch_the_fisher()

# Once the screen is dark, the last button pressed is kept for the moment it opens; presses before that are mashing
func _buffer_press(input: WardInput) -> void:
	if not fx.past_cover():
		return
	if input.act_pressed:
		_buffered = ["act"]
		return
	for action in BUFFERED_ACTIONS:
		if Input.is_action_just_pressed(action):
			_buffered = [action]

# A small change of place: a quick blink and a soft swell
func blink_to(middle: Callable) -> void:
	Audio.play_cue("swell")
	fx.blink(middle)

func _named_locals_watch_the_fisher() -> void:
	var watch := walker.global_position + Vector3(0, FigureIdle.HEAD_HEIGHT, 0) if walker.visible else Vector3.INF
	for id: String in ["rui", "hex"]:
		local_idle(id).look_target = watch

# The named local speaking a line, or null for anyone else
func speaking_local(who: String) -> FigureIdle:
	var id := UiKit.portrait_for(who)
	return local_idle(id) if id in ["rui", "hex"] else null

func _stage_line(line: Dictionary) -> void:
	var speaker := speaking_local(String(line.who))
	if speaker:
		speaker.gesture(FigureIdle.gesture_for(line))
	if _staging.is_empty():
		return
	var staged: Dictionary = _staging[mini(dialogue.index, _staging.size() - 1)]
	_stage_music(staged.music)
	_stage_shot(staged.shot, String(line.who))

func _stage_music(music: String) -> void:
	match music:
		"finale", "ending":
			story_music = music
		"hush":
			if story_music == "":
				story_music = "finale"
		_:
			story_music = ""
	Ambience.hush(music == "hush", StoryStaging.HUSH_SECONDS)

func _stage_shot(shot: String, who: String) -> void:
	if shot == "":
		return
	if shot != story_shot:
		_story_shot_time = 0.0
		if shot == "seawall":
			camera.global_transform = StoryStaging.seawall_shot()  # A cut, held
		elif shot == "shrine":
			camera.global_transform = StoryStaging.shrine_shot()
			_release_the_koi()
	story_shot = shot
	if shot == "speaker" and speaking_local(who) != null:
		_story_speaker = who
	camera_rig.hold = true

# A push-in eases on toward the speaker; the fisher, if they're on the radio
func _run_story_shot(delta: float) -> void:
	if story_shot != "speaker":
		return
	_story_shot_time += delta
	var face: Vector3
	var facing: float
	var local := speaking_local(_story_speaker) if _story_speaker != "" else null
	if local != null:
		face = builder.locals[UiKit.portrait_for(_story_speaker)].global_position + Vector3(0, 1.55, 0)
		facing = local.face_yaw
	else:
		var fisher := walker if shore.is_ashore() else barge.fisher
		face = fisher.global_position + Vector3(0, 1.55, 0)
		facing = walker.heading if shore.is_ashore() else barge.heading
	var target := StoryStaging.push_shot(face, facing, _story_shot_time / StoryStaging.PUSH_SECONDS)
	camera.global_transform = camera.global_transform.interpolate_with(target, 1.0 - exp(-2.0 * delta))

# The ending's shot: the shrine koi circle in the canal, glowing, and the signs come up in a wave
func _release_the_koi() -> void:
	builder.show_koi_fish()
	builder.koi_lights.visible = true
	_koi_on_show = true
	_start_dusk_wave()

func _end_staging() -> void:
	if _staging.is_empty():
		return
	_staging = []
	_koi_on_show = false
	builder.koi_lights.visible = GameState.flag("koi_released") and GameState.is_night()
	story_shot = ""
	_story_speaker = ""
	camera_rig.hold = false
	_stage_music("")

func _mouth_the_words(who: String) -> void:
	var speaker := speaking_local(who)
	if speaker:
		speaker.speak()

func local_idle(id: String) -> FigureIdle:
	return builder.locals[id].get_node("Idle")

static func hud_dimmed_in(m: Mode) -> bool:
	return m in [Mode.MENU, Mode.DIALOGUE, Mode.LOG]

func _build_mode_controllers() -> void:
	walking = WalkMode.new(self)
	docking = DockMode.new(self)
	mode_controllers = {
		Mode.TITLE: TitleMode.new(self),
		Mode.ROAM: RoamMode.new(self),
		Mode.DIALOGUE: DialogueMode.new(self),
		Mode.MENU: MenuMode.new(self),
		Mode.LOG: LogMode.new(self),
		Mode.WALK: walking,
		Mode.TERMINAL: TerminalMode.new(self),
		Mode.HINT: HintMode.new(self),
		Mode.FISH: FishMode.new(self),
		Mode.DOCK: docking,
		Mode.OPEN: ColdOpenMode.new(self),
		Mode.CREDITS: CreditsMode.new(self),
	}

func _set_mode(new_mode: Mode) -> void:
	mode_controllers[mode].exit()
	mode = new_mode
	hud.visible = mode in [Mode.ROAM, Mode.WALK, Mode.DIALOGUE, Mode.MENU, Mode.FISH, Mode.HINT, Mode.DOCK]
	title.visible = mode == Mode.TITLE
	dim.visible = mode in [Mode.MENU, Mode.LOG]
	hud.credits_at_once = mode == Mode.MENU
	if mode != Mode.ROAM:
		hud.set_prompt("")
	mode_controllers[mode].enter()
	_update_arcade_look()

# Sleep in the cabin: the camera finds the cabin, its lamp dims and the rain on the roof rises as the screen fades;
# the day turns over behind a card naming the new hour, and the same shot wakes on the new light before the
# camera goes back behind the barge
func rest() -> void:
	var to: Dictionary = GameState.rest_target()
	var when := ""
	var hinted := false
	_rest_shot = INF
	Ambience.set_indoors(true)
	create_tween().tween_property(barge.cabin_lamp, "light_energy", 0.0, REST_FADE_SECONDS)
	await fx.slow_fade(func() -> void:
		when = GameState.rest()
		barge.can_move = not shore.is_ashore()
		GameState.save()
		Ambience.set_indoors(shore.inside)
		_apply_time_of_day(true)
		camera_rig.snap(CameraRig.Shot.REST)
		_rest_shot = REST_WAKE_SECONDS
		hinted = when == "morning" and show_hint(Onboarding.FIRST_MORNING)
	, "DAY %02d" % to.day, "%s  //  %02d:00  //  %s" % [Calendar.date_text(to.day).to_upper(), to.hour, Calendar.WEATHER_NAMES[Calendar.weather(to.day)].to_upper()], 1.0, REST_FADE_SECONDS)
	if not hinted:
		hud.toast(_wake_line(when))

func is_resting() -> bool:
	return _rest_shot > 0.0

# The waking shot holds a moment of sailing time, until it's over or the stick moves
func _hold_rest_shot(delta: float) -> void:
	if _rest_shot <= 0.0 or mode != Mode.ROAM or fx.is_busy():  # A hint card holds it, as it holds the clock
		return
	_rest_shot -= delta
	if WardInput.shaped(Input.get_vector("move_left", "move_right", "move_up", "move_down")).length() > 0.1:
		_rest_shot = 0.0

func _wake_line(when: String) -> String:
	if when == "dusk":
		return "You nap in the cabin until dusk. Sail to a fishing spot to spend the night there."
	var line := "You sleep until morning. %s today." % Calendar.WEATHER_NAMES[GameState.weather()]
	if Calendar.is_festival(GameState.day):
		line = "Lantern Night! Rui pays a quarter more for fish today."
	elif Calendar.day_of_season(GameState.day) == 1 and when == "morning":
		line = "%s has come to the ward. New fish are moving in the canals." % Calendar.SEASON_NAMES[GameState.season()]
	return line

# Chooses a fishing spot for the night: the choice dusk waits for. Tonight's dive is there; the barge stays free to
# roam, and the night ends when you sleep in the cabin.
func start_night(site: String) -> void:
	Audio.play_cue("ui_select")
	var hinted := false
	await fx.cut(func() -> void:
		GameState.start_night(site)
		barge.velocity = Vector3.ZERO
		GameState.save()
		_apply_time_of_day(true)
		hinted = show_hint(Onboarding.FIRST_NIGHT)
	, "NIGHT %02d" % GameState.day, FishDb.SPOT_NAMES.get(site, site).to_upper(), 1.0)
	if not hinted:
		hud.toast("The night is yours. Dive this site from the terminal, roam the ward, then sleep in the cabin.", 5.0)

# A first-time hint on its card, once ever; false if it has been seen
func show_hint(moment: String) -> bool:
	if GameState.take_hint(moment) == "":
		return false
	hint_card.show_hint(moment)
	_set_mode(Mode.HINT)
	return true

func nearest_spot() -> String:
	for spot: String in WardBuilder.SPOTS:
		var p: Vector3 = WardBuilder.SPOTS[spot]
		if Vector2(p.x, p.z).distance_to(Vector2(barge.position.x, barge.position.z)) < SPOT_RADIUS:
			return spot
	return ""

func nearest_local() -> String:
	for local: String in WardBuilder.LOCALS:
		if local == "rui" and shore.rui_in_shop:
			continue
		var p: Vector3 = WardBuilder.LOCALS[local]
		if Vector2(p.x, p.z).distance_to(Vector2(barge.position.x, barge.position.z)) < LOCAL_RADIUS:
			return local
	return ""

# The casts in play while fishing from the bow, or null
func active_reel() -> ReelApp:
	if mode == Mode.FISH:
		return (mode_controllers[Mode.FISH] as FishMode).reel
	return null

const FLOAT_FOLLOW := 6.0
const FLOAT_FOLLOW_BITE := 20.0  # Quick enough that a tug isn't smoothed away

func _animate_world(delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	_update_feed()
	var reel := active_reel()
	for spot: String in builder.spot_markers:
		var marker: Node3D = builder.spot_markers[spot]
		marker.visible = (reel == null or spot != reel.spot) and mode != Mode.OPEN and not _koi_on_show  # The ring makes way for the float and the koi; none in the past
		marker.scale = Vector3.ONE * (1.0 + sin(t * 2.0) * 0.06)
	if builder.koi_lights.visible:
		builder.koi_lights.rotation.y += delta * 0.4
	# The float bobs, dips hard on a bite and darts about with the fish while reeling
	var session := reel.session if reel != null else null
	# The bite light (a better rod's float): blinking for a nibble, burning on the bite
	barge.float_signal = ""
	if session and barge.line_out:
		if session.state == FishingSession.State.BITE:
			barge.float_signal = "bite"
		elif session.state_detail == "nibble":
			barge.float_signal = "nibble"
	if session and barge.line_out and not barge.is_casting():
		var base := barge.bobber_target
		var y := sin(t * 2.5) * 0.04
		var follow := FLOAT_FOLLOW
		if session.state_detail == "nibble":
			y = -0.05 + sin(t * 40.0) * 0.015  # A fish at the bait: a small, quick dip
		match session.state:
			FishingSession.State.BITE:
				var taken := barge.swirl.float_offset()
				base += barge.basis.x * taken.x + barge.forward() * taken.z
				y = taken.y
				follow = FLOAT_FOLLOW_BITE
			FishingSession.State.REELING:
				# A running fish drags the float well off to its side; a tell only leans it
				var reach := DART_REACH if session.state_detail in ["run", "jump"] else 1.2
				var side := barge.basis.x * float(session.fish_dir) * reach
				var pull := clampf(session.distance / maxf(session.cast_distance, 1.0), 0.0, 1.2)
				base = barge.line_home().lerp(barge.bobber_target, pull) + side
				y = -0.1 + sin(t * 14.0) * 0.05 * session.tension
		var current := barge.bobber.global_position
		barge.bobber.global_position = current.lerp(Vector3(base.x, y, base.z), clampf(delta * follow, 0, 1))

# --- Locals ---

func talk_to(local: String) -> void:
	if local == "rui":
		var ending_was_seen := GameState.flag("ending_seen")
		var greeting := Story.rui_greeting()
		GameState.apply_story_effects(greeting.effects)
		var lines := greeting.lines
		GameState.save()
		if lines.is_empty():
			open_menu(RuiMenu.new(self))
		elif GameState.flag("ending_seen") and not ending_was_seen:
			play_dialogue(lines, _set_mode.bind(Mode.CREDITS))  # The ending: the credits roll after her last line
		else:
			play_dialogue(lines, open_menu.bind(RuiMenu.new(self)))
	elif local == "yuki":
		var yuki := Story.yuki_visit()
		GameState.apply_story_effects(yuki.effects)
		GameState.save()
		play_dialogue(yuki.lines, _resume_free)
	else:
		var visit := Story.hex_visit()
		GameState.apply_story_effects(visit.effects)
		GameState.save()
		play_dialogue(visit.lines, open_menu.bind(HexMenu.new(self)))

# Stepping back from the terminal: a job whose board was just solved is told now (always tell), and pays when the
# client has had their say. A telling cut short by quitting plays the next time
func tell_or_resume() -> void:
	var job_id := JobBook.job_to_tell(GameState.jobs)
	if job_id == "":
		_resume_free()
		_point_to_the_board()
		return
	var telling := JobBook.telling(GameState.jobs, job_id)
	play_dialogue(telling.lines, _finish_telling.bind(telling.effects))

# The first time you step back with a job open, a hint says where its blanks are
func _point_to_the_board() -> void:
	var any_job_open := GameState.jobs.keys().any(func(job_id: String) -> bool: return JobBook.state(GameState.jobs, job_id) == JobBook.OPEN)
	if not any_job_open:
		return
	show_hint(Onboarding.FIRST_JOB)

func _finish_telling(effects: Array) -> void:
	GameState.apply_story_effects(effects)
	GameState.save()
	if JobBook.job_to_tell(GameState.jobs) != "":
		tell_or_resume()
	else:
		_resume_free()

func play_dialogue(lines: Array, then: Callable) -> void:
	if not GameState.flag("motif_heard_mei") and lines.any(func(l: Dictionary) -> bool: return UiKit.portrait_for(l.who) == "rui" and "Mei" in l.text):
		GameState.set_flag("motif_heard_mei")
		Ambience.play_motif()
	_after_dialogue = then
	_staging = StoryStaging.resolve(lines) if StoryStaging.is_staged(lines) else []
	if not _staging.is_empty():
		_story_shot_time = 0.0
	menu.close(false)  # Rui's stall menu reopens after she's done talking; it shouldn't sit under the dialogue box
	_set_mode(Mode.DIALOGUE)
	dialogue.play(lines)

func _on_barge_bumped(impact: float, _at: Vector3) -> void:
	Haptics.play("hull_bump", lerpf(0.4, 1.0, impact))
	camera_rig.shake(impact)

func _on_dialogue_finished() -> void:
	(mode_controllers[Mode.ROAM] as RoamMode).after_talk_left = RoamMode.AFTER_TALK
	_end_staging()
	if _after_dialogue.is_valid():
		var then := _after_dialogue
		_after_dialogue = Callable()
		then.call()
	else:
		_resume_free()

# Deep sonar: what's biting at a spot right now
func sonar_report(spot: String) -> String:
	var known := []
	var unknown := 0
	for fish: Dictionary in FishDb.candidates(spot, GameState.hour, GameState.caught, GameState.flags,
			GameState.conditions()):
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

const OLD_SAVE_NOTE := "Your save is from an older Static Tide and can't be continued. New game keeps a copy of it."
const START_OVER_NOTE := "Start over? Your ward, your log and your jobs go."

func _open_title() -> void:
	current_menu = null
	var options := []
	if GameState.can_continue():
		options.append({"id": "continue", "text": "Continue"})
	options.append({"id": "new", "text": "New game"})
	options.append({"id": "quit", "text": "Quit"})
	title.open(options)
	title.note = OLD_SAVE_NOTE if GameState.old_save_found else ""
	_set_mode(Mode.TITLE)
	if GameState.flag("ending_seen"):
		Ambience.play_motif()

func _on_title_chosen(id: String) -> void:
	match id:
		"continue":
			fx.cut(_start_game.bind(false), "DAY %02d" % GameState.day, "SALTLIGHT WARD  //  %s" % GameState.clock_text().right(5), 0.8)
		"new":
			if GameState.can_continue():
				_ask_start_over()
			else:
				_cut_to_new_game()
		"start_over":
			GameState.keep_previous_save()
			_cut_to_new_game()
		"never_mind":
			title_back()
		"quit":
			Lifecycle.write("quit from the title")  # quit() sends no close request, so say where it came from
			get_tree().quit()

# New game over a save that could be continued asks first, with the safe answer under the thumb
func _ask_start_over() -> void:
	title.open([{"id": "never_mind", "text": "Never mind"}, {"id": "start_over", "text": "Start over"}])
	title.pressed_start = true
	title.note = START_OVER_NOTE

# Back on the title: from the start-over question, the title's own rows again; otherwise nothing
func title_back() -> void:
	if title.note != START_OVER_NOTE:
		return
	_open_title()
	title.pressed_start = true
	title.selected = 1  # Back on New game, where the question came from

func _cut_to_new_game() -> void:
	if cold_open:
		fx.cut(_start_game.bind(true))  # Its card comes at the end of the open
	else:
		fx.cut(_start_game.bind(true), "SALTLIGHT WARD", "塩光区  //  DAY 01  //  18:00", 1.4)

# --- Menus ---

func open_menu(ward_menu: WardMenu, keep_row := 0) -> void:
	if current_menu == null:
		Audio.play_cue("menu_open")
	current_menu = ward_menu
	menu.dock_right(shore.is_ashore() and camera_rig.talk_focus != Vector3.INF)
	ward_menu.open(keep_row)

func close_menu_and_resume() -> void:
	Audio.play_cue("menu_close")
	menu.close()
	current_menu = null
	_resume_free()

# Back (B) in a menu: each menu knows where it goes back to
func _close_menu() -> void:
	if current_menu != null:
		current_menu.back()

func _on_menu_chosen(id: String) -> void:
	if current_menu != null:
		current_menu.choose(id)

# Save and go to the title: the fisher comes back aboard and the barge goes home
# Steps aft to the barge's terminal: the camera pushes into the screen and the controls hand over (TerminalMode)
# app_id opens one of its apps straight away ("reel" to fish the spot), or "" for its home screen
func open_terminal(app_id := "") -> void:
	Audio.play_cue("ui_select")
	terminal.spot = nearest_spot()
	terminal_app_to_open = app_id
	_set_mode(Mode.TERMINAL)

func open_log() -> void:
	Audio.play_cue("ui_select")
	ship_log.open()
	_set_mode(Mode.LOG)

# Fishing from the bow at the spot the barge is at (FishMode); stop_fishing puts the rod away
func start_fishing() -> void:
	Audio.play_cue("ui_select")
	barge.velocity = Vector3.ZERO  # Brought up at the spot, so the float stays where it was cast
	_set_mode(Mode.FISH)

func stop_fishing() -> void:
	_set_mode(Mode.ROAM)

func go_to_title() -> void:
	shore.reset()
	barge.position = WardBuilder.BARGE_START
	barge.velocity = Vector3.ZERO
	_open_title()

func _start_game(fresh: bool) -> void:
	if fresh:
		GameState.keep_old_save()  # An old save that can't be continued is copied aside, not written over
		GameState.reset()
		GameState.save()
	else:
		GameState.load_from_disk()
	menu.close()
	title.visible = false
	current_menu = null
	shore.reset()
	barge.position = WardBuilder.BARGE_START
	barge.heading = 0.0
	barge.can_move = true
	_set_mode(Mode.ROAM)
	_apply_time_of_day(true)
	shore.place_rui(true)
	_retake_probes()  # They were taken in the title's light
	if fresh and cold_open:
		_set_mode(Mode.OPEN)
	elif fresh:
		hud.toast(NEW_GAME_TOAST, 7.0)

const NEW_GAME_TOAST := "The Saltlight Ward, at dusk. Rain again. Sail to a fishing spot to spend the night, or call on Auntie Rui at the west end."

# Rui's last line of the hail hands the barge over
func after_cold_open() -> void:
	blink_to(func() -> void:
		camera_rig.hold = false
		barge.can_move = true
		_resume_free()
		snap_camera()
	)
	hud.toast(NEW_GAME_TOAST, 7.0)

# --- Ashore ---

# Back to whatever you were doing before a menu, a conversation or the ship log: walking if ashore, else sailing
func _resume_free() -> void:
	camera_rig.talk_focus = Vector3.INF
	_set_mode(Mode.WALK if shore.is_ashore() else Mode.ROAM)
