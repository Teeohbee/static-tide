class_name Ward
extends Node3D
# The game: the Saltlight Ward with your barge in it. Builds the ward (WardWorld), owns the camera (CameraRig) and the clock's look, and
# runs the modes: the title, roaming on the barge, fishing from the bow, walking ashore, the terminal, talking, the
# shop, the ship log and the pause menu.

enum Mode { TITLE, ROAM, DIALOGUE, MENU, LOG, WALK, TERMINAL, FISH, HINT, DOCK, OPEN, CREDITS }

const SPOT_RADIUS := 4.0
const LOCAL_RADIUS := 7.0
const FOV := 56.7  # The reference's lens
const DART_REACH := 2.5  # Metres a running fish drags the float off to its side

var terminal_app_to_open := ""  # The app the next open_terminal() asked for, read by TerminalMode
var mode := Mode.TITLE
var mode_controllers: Dictionary = {}  # Ward.Mode -> WardMode (see world/modes/)
var walking: WalkMode  # The walking mode, which knows who and what is in reach ashore
var docking: DockMode  # Easing into a mooring and down the gangplank, or back up it
var builder: WardWorld
var look: WardLook  # The hour, the weather and the picture they make
var barge: Barge
var camera: Camera3D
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
var grade: ColorRect  # The optional retro filter over the 3D world, under the UI
var retro_filter := false

static var settings_path := GameSettings.DEFAULT_PATH  # Tests point it at a scratch file
enum Back { TITLE, IN_THE_MORNING, AT_DUSK }

static var back_from_sea := Back.TITLE  # How NightOut hands the ward back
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
const LOOKING_MODES: Array[Mode] = [Mode.ROAM, Mode.WALK, Mode.FISH, Mode.DOCK, Mode.DIALOGUE]
const BUFFERED_ACTIONS: Array[String] = ["back", "pause", "fish_log", "rest", "next_target"]
var camera_rig: CameraRig  # Where the camera looks from, for each kind of shot
var _last_daylight := -1.0
var _last_hour := -1.0
const FLASH_FRAMES := 2
const DUSK_LOOKS_LIKE := 19.25  # The clock waits at 18:00 for a site, in this hour's light
const DAWN_LOOKS_LIKE := 6.25  # And you wake at 7:00 in this one's
const NIGHT_LOOKS_LIKE := 21.6
const MIST := 0.012  # Fog's own thickness, times how much more than usual the weather brings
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
var _daylight := 0.0
var _weather_day := -1  # The day whose weather is showing
var _dressed := ""  # The upgrades and tank the barge was last dressed for

var shore: Ashore  # Tied up at a mooring, the fisher on the quay or in Rui's shop
var walker: Walker
var target_marker := TargetMarker.new()  # Over whatever A will act on

func _ready() -> void:
	rng.randomize()
	settings = GameSettings.load_from(settings_path)
	on_a_deck_screen = GameSettings.on_a_deck_screen()
	_build_grade()
	builder = WardWorld.new(self)
	builder.build()
	look = builder.look
	barge = Barge.new()
	barge.name = "Barge"
	barge.position = WardPlaces.BARGE_START
	barge.bumped.connect(_on_barge_bumped)
	Ambience.lightning.connect(flash)
	add_child(barge)
	barge.go_to_helm()
	shore = Ashore.new(self)
	walker = shore.walker
	camera = Camera3D.new()
	camera.fov = FOV
	camera.near = 0.2
	camera.far = 1600.0
	add_child(camera)
	look.follow(camera)
	look.tug = barge.hull
	look.movers.assign([barge.hull, walker])
	camera_rig = CameraRig.new(camera, barge, walker, builder.walk_map)
	_build_ui()
	builder.painter.paint_all(self)
	add_child(target_marker)
	apply_settings()
	_build_mode_controllers()
	GameState.changed.connect(_redress)
	_redress()
	_apply_time_of_day(true)
	snap_camera()
	if back_from_sea == Back.TITLE:
		_open_title()
	else:
		_come_back_from_sea()
	if OS.has_feature("editor"):
		_add_dev_notes()

# By path: exports leave the script out, so nothing here may name its class
func _add_dev_notes() -> void:
	add_child((load("res://tools/dev_notes/dev_notes.gd") as GDScript).new(self) as Node)

# --- Scene ---

# The low-res retro filter (270 lines, ordered dither), under the UI. Hidden unless the setting is on.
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
	m.set_shader_parameter("mode", 1)
	m.set_shader_parameter("vignette", 0.0)
	m.set_shader_parameter("grain", 0.0)
	grade.material = m
	layer.add_child(grade)
	set_retro_filter(settings.retro_filter, false)

func set_retro_filter(on: bool, remember := true) -> void:
	retro_filter = on
	settings.retro_filter = on
	grade.visible = on
	if remember:
		settings.save()

func uses_deck_preset() -> bool:
	return GameSettings.uses_deck_preset(settings.quality, on_a_deck_screen)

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
	look.light_touch = uses_deck_preset()
	look.ink_on_people = settings.ink_on_people
	set_retro_filter(settings.retro_filter, false)
	terminal_view.crt_material.set_shader_parameter("scan_alpha", GameSettings.CRT_SCAN_ALPHAS[settings.crt])
	Haptics.strength = settings.rumble
	ReelApp.easy_reel = settings.easy_reel
	walker.brisk = settings.brisk_walk
	builder.markers.show_outlines = settings.spot_outlines
	InputRemap.apply(settings.bindings)
	UiKit.text_scale = GameSettings.TEXT_SCALES[settings.text_size]
	hud.apply_text_size()
	fx.set_effects(settings.screen_effects)
	fx.leave_the_picture_alone()
	title.effects = settings.screen_effects
	dialogue.chars_per_second = GameSettings.TEXT_SPEEDS[settings.text_speed]
	if DisplayServer.get_name() != "headless":  # Tests run flat out
		Engine.max_fps = GameSettings.frame_cap_fps(settings.frame_cap)

func _set_bus_volume(bus_name: String, volume_db: float) -> void:
	var bus_index := AudioServer.get_bus_index(bus_name)
	if bus_index >= 0:
		AudioServer.set_bus_volume_db(bus_index, volume_db)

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
	look.draw_through(feed_camera)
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

# --- Time of day ---

# The look's hour for the clock's: the clock holds dusk at 18:00 and starts the day at 7:00
static func look_hour(h: float) -> float:
	if h < 5.0 or h >= 23.0:
		return h
	if h < 7.0:
		return remap(h, 5.0, 7.0, 5.0, DAWN_LOOKS_LIKE)
	if h < 10.0:
		return remap(h, 7.0, 10.0, DAWN_LOOKS_LIKE, 10.0)
	if h < 16.0:
		return h
	if h < 18.0:
		return remap(h, 16.0, 18.0, 16.0, DUSK_LOOKS_LIKE)
	if h < 21.0:
		return remap(h, 18.0, 21.0, DUSK_LOOKS_LIKE, NIGHT_LOOKS_LIKE)
	return remap(h, 21.0, 23.0, NIGHT_LOOKS_LIKE, 23.0)

func _apply_time_of_day(instant := false) -> void:
	# 0 at deep night, 1 at midday, eased through dawn and dusk
	var h := GameState.hour
	var daylight := clampf(smoothstep(5.0, 8.0, h) - smoothstep(17.5, 20.0, h), 0.0, 1.0)
	var is_day := daylight > 0.5
	if is_day != _emitters_by_day:
		_emitters_by_day = is_day
		SoundEmitters.follow_daylight(get_tree(), daylight)
	_daylight = daylight
	look.hour = look_hour(h)
	if instant:
		_dusk_time = -1.0  # A jump in the clock ends any wave; the new hour sets the lamps
	elif DuskWave.crossed(_last_hour, h):
		_start_dusk_wave()
	_last_hour = h
	if instant or absf(daylight - _last_daylight) > 0.01:
		_last_daylight = daylight
		barge.light_cabin(daylight)
	builder.koi_lights.visible = _koi_on_show or (GameState.flag("koi_released") and GameState.is_night())
	if instant or _weather_day != GameState.day:
		_apply_weather()

# 18:00: the ward's lamps come on, each at its own moment, with a buzz as the first ones catch
func _start_dusk_wave() -> void:
	_dusk_time = 0.0
	Audio.play_cue("neon_buzz")

func dusk_wave_running() -> bool:
	return _dusk_time >= 0.0

func _run_dusk_wave(delta: float) -> void:
	look.lamps_held = -1.0
	if _dusk_time < 0.0:
		return
	_dusk_time += delta
	look.lamps_held = _dusk_time / DuskWave.SECONDS * WardHour.at(look.hour, look.rain, look.sky).lamps
	if _dusk_time > DuskWave.SECONDS:
		_dusk_time = -1.0
		look.lamps_held = -1.0

# Today's weather: how hard it rains, and how thick the fog sits on the water
func _apply_weather() -> void:
	_weather_day = GameState.day
	apply_weather_look(GameState.weather())

# How a weather looks and sounds: sky, rain, wind, fog, signs, the tug's bob
func apply_weather_look(w: String) -> void:
	var weather: Dictionary = WeatherLook.LOOKS[w]
	look.rain = Calendar.RAIN[w]
	look.mist = maxf(float(weather.fog) - 1.0, 0.0) * MIST
	look.clear_air = minf(weather.fog, 1.0)
	look.sky = WeatherLook.sky(w)
	look.slant = WeatherLook.slant(weather.wind)
	look.streak_length = weather.streak_length
	look.broken_signs = weather.broken_signs
	Ambience.set_weather(w)
	barge.bob_scale = weather.bob
	_storm = w == "storm"
	SoundEmitters.mix(get_tree(), Ambience.indoors, _storm)

# A lightning strike: the sky and the water jump for two frames, brighter the nearer it struck
func flash(closeness: float) -> void:
	_flash_frames = FLASH_FRAMES
	look.flash = lerpf(0.4, 1.0, closeness)

func _fade_flash() -> void:
	if _flash_frames <= 0:
		return
	_flash_frames -= 1
	if _flash_frames == 0:
		look.flash = 0.0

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
		return CameraRig.Shot.FIRST_PERSON if (mode_controllers[Mode.WALK] as WalkMode).first_person else CameraRig.Shot.WALK
	if mode == Mode.FISH:
		return (mode_controllers[Mode.FISH] as FishMode).shot()
	return CameraRig.Shot.SAIL

# The right stick turns the camera wherever the player has the controls or is watching the ward
func _look_around(input: WardInput, delta: float) -> void:
	var push := input.look() if mode in LOOKING_MODES and not fx.is_busy() else Vector2.ZERO
	if settings.invert_y:
		push.y = -push.y
	camera_rig.look(push, camera_shot(), delta)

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
			barge.drive(0.0, 0.0, delta)
	_look_around(input, delta)
	_hold_rest_shot(delta)
	_run_story_shot(delta)
	_apply_time_of_day()
	shore.place_rui()
	_run_dusk_wave(delta)
	_fade_flash()
	Ambience.on_water = not shore.is_ashore()
	Ambience.at_terminal = mode == Mode.TERMINAL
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
	_clear_the_frame(shot)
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
		face = walker.global_position + Vector3(0, 1.55, 0) if shore.is_ashore() else barge.fisher_face()
		facing = walker.heading if shore.is_ashore() else barge.heading - PI * 0.6  # Off the quarter, clear of the wheelhouse
	var target := StoryStaging.push_shot(face, facing, _story_shot_time / StoryStaging.PUSH_SECONDS)
	camera.global_transform = camera.global_transform.interpolate_with(target, 1.0 - exp(-2.0 * delta))

# The tug may be lying right where the koi swim, so it's out of the picture for that shot
func _clear_the_frame(shot: String) -> void:
	barge.visible = shot != "shrine"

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
	_clear_the_frame("")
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
	target_marker.put_out()
	mode_controllers[mode].enter()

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

# Out on NightOut until daybreak. The save waits at dusk, so a night that's quit starts again from there.
func go_hauling() -> void:
	GameState.save()
	barge.can_move = false
	await fx.go_dark()
	SceneSwap.to(self, NightOut.SCENE)

func _come_back_from_sea() -> void:
	var slept := back_from_sea == Back.IN_THE_MORNING
	back_from_sea = Back.TITLE
	_start_game(false)
	if not slept:
		fx.come_up()
		return
	camera_rig.snap(CameraRig.Shot.REST)
	_rest_shot = REST_WAKE_SECONDS
	var hinted := show_hint(Onboarding.FIRST_MORNING)
	await fx.come_up("DAY %02d" % GameState.day, "%s  //  %02d:00  //  %s" % [Calendar.date_text(GameState.day).to_upper(), int(GameState.hour), Calendar.WEATHER_NAMES[GameState.weather()].to_upper()], 1.0)
	if not hinted:
		hud.toast(_wake_line("morning"))

func is_resting() -> bool:
	return _rest_shot > 0.0

# The waking shot holds a moment of sailing time, until it's over or the helm moves
func _hold_rest_shot(delta: float) -> void:
	if _rest_shot <= 0.0 or mode != Mode.ROAM or fx.is_busy():  # A hint card holds it, as it holds the clock
		return
	_rest_shot -= delta
	var input := WardInput.new()
	if input.stick().length() > 0.1 or input.throttle() != 0.0:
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
	for spot: String in WardPlaces.SPOTS:
		if _metres_off(WardPlaces.SPOTS[spot]) < SPOT_RADIUS:
			return spot
	return ""

# Those of Rui and Hex who can be hailed from the water, wherever the barge is
func locals_to_hail() -> Array:
	return WardPlaces.LOCALS.filter(func(local: String) -> bool: return local != "rui" or not shore.rui_in_shop)

# Puts the marker and the one prompt on what A will do
func show_target(target: Dictionary, among: TargetPicker, others := []) -> void:
	var at: Vector3 = target.get("light", target.at)
	target_marker.point_at(at, target.get("tall", TargetMarker.ABOVE_HEAD), target.get("wide", 0.55))
	var prompts := [["A", target.text]]
	if among.in_reach.size() > 1:
		prompts.append(["LB", "Next"])
	hud.set_prompts(prompts + others)

func _metres_off(p: Vector3) -> float:
	return Vector2(p.x, p.z).distance_to(Vector2(barge.position.x, barge.position.z))

# The casts in play while fishing from the bow, or null
func active_reel() -> ReelApp:
	if mode == Mode.FISH:
		return (mode_controllers[Mode.FISH] as FishMode).reel
	return null

const FLOAT_FOLLOW := 6.0
const FLOAT_FOLLOW_BITE := 20.0  # Quick enough that a tug isn't smoothed away

func _animate_world(delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	builder.ward_set.animate(look.time)
	target_marker.advance(delta)
	look.tug_lamps = barge.lamp_share()
	_update_feed()
	var reel := active_reel()
	builder.markers.advance(delta, barge.position, reel.spot if reel != null else "", mode != Mode.OPEN, _koi_on_show)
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
	_move_the_fisher()

func stop_fishing() -> void:
	_set_mode(Mode.ROAM)
	_move_the_fisher()

# Between the helm and the bow, behind a blink
func _move_the_fisher() -> void:
	blink_to(func() -> void:
		if mode == Mode.FISH:
			barge.go_to_bow()
		else:
			barge.go_to_helm()
		snap_camera())

func go_to_title() -> void:
	shore.reset()
	barge.position = WardPlaces.BARGE_START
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
	barge.position = WardPlaces.BARGE_START
	barge.heading = WardPlaces.BARGE_HEADING
	barge.can_move = true
	_set_mode(Mode.ROAM)
	_apply_time_of_day(true)
	shore.place_rui(true)
	if fresh and cold_open:
		_set_mode(Mode.OPEN)
	elif fresh:
		hud.toast(NEW_GAME_TOAST, 7.0)

const NEW_GAME_TOAST := "The Saltlight Ward, at dusk. Rain again. Sail to a fishing spot to spend the night, or call on Auntie Rui, up on the gallery under the RUI'S sign."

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
