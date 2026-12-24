extends Node3D
# Throwaway: sail out to the lantern at Washline as night falls, and home as the day breaks.
# LB or C changes the weather, Y or Tab leaves one idea out at a time, X or R starts the evening again, pause quits.
# After `--`: --weather=<name>, --without=<idea,idea>, --start=<share of the way>, --view=side, --sail times the trip,
# --stills=<folder> takes pictures, --fps measures, --hands plays it with pressed buttons. The rest are in NightPilot.

const DUSK := 19.15
const NIGHT := 21.8
const SMALL_HOURS := 27.7  # The next day's hours carry on past 24
const DAWN := 30.4
const NIGHT_BY := 0.75  # Share of the way out by which it's dark
const DAWN_BY := 0.92
const TURNED_WITHIN := 13.0
const STOPPED := 0.9
const NIGHT_PASSES := 0.5  # Hours a second, at most
const LIGHT_CHANGES := 0.12
const HOME_AGAIN := 25.0
const TRAM_TRACK := 1000.0
const LAMP_HANGS := Vector3(1.3, 13.3, 0)  # From the foot of the lantern's mast
const WIND_EVERY := 2.4  # Seconds
const SQUALL := 0.0045  # How much a gust thickens the air
const FLASH_FADES := 4.5  # A second

var map := NightMap.new()
var look := NightLook.new()
var weather := NightWeather.new()
var sea := NightSea.new()
var barge := NightBarge.new()
var rig: NightCamera
var settings: GameSettings
var hour := DUSK
var has_turned := false
var _furthest := 0.0
var _trams: Array[Node3D] = []
var _airship: Node3D
var _lamp: WardPiece
var _lamp_swing := Vector2.ZERO  # Along the wind and across it, in radians
var _lamp_speed := Vector2.ZERO
var _until_wind := 0.0
var _gust_was := 0.0
var _autopilot: NightPilot
var _label: Label
var _label_left := 0.0

func _ready() -> void:
	settings = GameSettings.load_from(GameSettings.DEFAULT_PATH)
	InputRemap.apply(settings.bindings)
	Haptics.strength = settings.rumble
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	look.sea = sea
	look.weather = weather
	add_child(look)
	_build()
	barge.name = "Barge"
	barge.hull_shape = NightHull.new(map)
	barge.sea = sea
	barge.weather = weather
	add_child(barge)
	barge.go_to_helm()
	look.tug = barge.hull
	look.movers.assign([barge.hull])
	var camera := Camera3D.new()
	camera.fov = 56.7
	camera.near = 0.2
	camera.far = 3000.0
	add_child(camera)
	look.follow(camera)
	rig = NightCamera.new(camera, barge, map)
	rig.steadiness = NightCamera.EFFECTS[settings.screen_effects]
	look.steadiness = rig.steadiness
	barge.slammed.connect(_on_slammed)
	Ambience.lightning.connect(strike)
	var painter := WardPainter.new(look)
	add_child(painter)
	painter.paint_all(self)
	Ambience.on_water = true
	_add_label()
	_read_arguments()
	cast_off()
	_autopilot = _pilot()
	if _autopilot != null:
		add_child(_autopilot)

func _pilot() -> NightPilot:
	return NightPilot.asked_for(self)

func _add_label() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_label = UiKit.label("", 22)
	_label.position = Vector2(40, 32)
	layer.add_child(_label)

func _read_arguments() -> void:
	weather.turn_to("calm")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--weather="):
			weather.turn_to(arg.trim_prefix("--weather="))
		if arg.begins_with("--without="):
			for idea in arg.trim_prefix("--without=").split(","):
				weather.off[idea] = true

func _say(words: String) -> void:
	_label.text = words
	_label_left = 3.0

# Everything on, then each idea left out in turn, then everything again
func _leave_one_out() -> void:
	var was := NightWeather.IDEAS.find(weather.off.keys()[0]) if weather.off.size() == 1 else -1
	weather.off.clear()
	if was + 1 < NightWeather.IDEAS.size():
		weather.off[NightWeather.IDEAS[was + 1]] = true
	_say("%s, everything" % weather.name if weather.off.is_empty() else "%s without %s" % [weather.name, NightWeather.IDEAS[was + 1]])

func _build() -> void:
	var kit := NightKit.new(map)
	kit.build()
	for part_name: String in kit.parts:
		var part: WardMesher.Part = kit.parts[part_name]
		if part.points.is_empty():
			continue
		var piece := WardPiece.new()
		piece.name = part_name
		piece.mesh = kit.mesh_of(part_name)
		piece.material_override = look.surface
		piece.glows = part.glows
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.extra_cull_margin = 1.0
		if part_name.begins_with("city"):
			piece.layers = WardLook.CITY_LAYER
		piece.transform = part.frame
		add_child(piece)
	for i in 3:
		_trams.append(_baked("tram"))
	_airship = _baked("airship")
	_lamp = get_node("lantern_lamp") as WardPiece
	_lamp.position = Vector3(NightMap.LANTERN.x, 0, NightMap.LANTERN.y) + LAMP_HANGS

func _baked(part: String) -> Node3D:
	var made: Node3D = (load("res://world_v2/parts/baked/%s.tscn" % part) as PackedScene).instantiate()
	add_child(made)
	return made

func cast_off() -> void:
	hour = DUSK
	has_turned = false
	_furthest = 0.0
	barge.position = Vector3.ZERO
	barge.velocity = Vector3.ZERO
	barge.heading = atan2(30.0, -27.5)
	_blow(0.0, true)
	rig.snap(CameraRig.Shot.SAIL)

# The weather where the tug is, and what it does to the sea, the sky and the light
func _blow(delta: float, at_once := false) -> void:
	sea.time += delta
	weather.advance(Vector2(barge.position.x, barge.position.z).length(), delta, at_once)
	sea.swell = weather.swell
	sea.gusts = weather.gusts
	barge.bob_scale = weather.bob
	look.sky = weather.sky
	look.rain = weather.rain
	look.mist = weather.mist + SQUALL * sea.gust(Vector2(barge.position.x, barge.position.z))
	look.clear_air = weather.clear_air
	look.slant = weather.slant
	look.streak_length = weather.streak_length

func strike(closeness: float) -> void:
	if weather.has("lightning"):
		look.lightning(closeness * lerpf(0.3, 1.0, weather.closeness), rig.camera.global_rotation.y)

func _on_slammed(force: float) -> void:
	if weather.has("camera"):
		rig.kick(0.012 * force * rig.steadiness)
	if weather.has("lens") and force > 0.45:
		look.soak(force)
	if weather.has("sound"):
		Audio.play_cue("bow_slam", lerpf(1.15, 0.9, force), lerpf(-9.0, 0.0, force))
	if weather.has("rumble"):
		Haptics.play("bow_slam", force)

# What the wind does to everything that isn't the boat
func _weather_effects(delta: float) -> void:
	var at := Vector2(barge.position.x, barge.position.z)
	var gust := sea.gust(at)
	look.strike = 0.0 if look.strike < 0.02 else look.strike * exp(-FLASH_FADES * delta)
	var into_it := maxf(0.0, -NightSea.WIND.dot(Vector2(-rig.camera.global_basis.z.x, -rig.camera.global_basis.z.z)))
	look.wet_the_lens(weather.rain * weather.gusts * (0.25 + 0.55 * into_it) if weather.has("lens") else 0.0, delta)
	look.surface.set_shader_parameter(&"blow", (0.45 * weather.gusts + 0.55 * gust) if weather.has("wind") else 0.0)
	_swing_the_lamp(delta)
	if weather.has("rumble"):
		if gust > 0.4 and _gust_was <= 0.4:
			Haptics.play("gust", gust)
		if barge.uphill > 0.05 and barge.velocity.length() > 1.0:
			Haptics.hold("climb", clampf(barge.uphill * 5.0, 0.0, 1.0))
	if weather.has("sound"):
		if gust > 0.4 and _gust_was <= 0.4:
			Audio.play_cue("gust")
		_until_wind -= delta
		if weather.gusts > 0.08 and _until_wind <= 0.0:
			_until_wind = WIND_EVERY
			Audio.play_cue("wind", lerpf(0.85, 1.1, weather.gusts), linear_to_db(weather.gusts))
	_gust_was = gust

func _swing_the_lamp(delta: float) -> void:
	var gust := sea.gust(NightMap.LANTERN)
	var blow := weather.gusts if weather.has("wind") else 0.0
	var pull := Vector2(0.18 * blow + 0.42 * gust * blow + 0.10 * blow * sin(sea.time * 1.7), 0.14 * blow * sin(sea.time * 2.3 + 1.0))
	_lamp_speed += ((pull - _lamp_swing) * 6.0 - _lamp_speed * 0.6) * delta
	_lamp_swing += _lamp_speed * delta
	_lamp.set_instance_shader_parameter(&"swing", _lamp_swing)

func _process(delta: float) -> void:
	var input := WardInput.for_frame(false, false)
	_blow(delta)
	if _autopilot != null and not _autopilot.hands:
		_autopilot.steer(delta)
	else:
		if _autopilot != null:
			_autopilot.press(delta)
		_drive(input, delta)
	var push := input.look()
	if settings.invert_y:
		push.y = -push.y
	_look(push, delta)
	_pass_the_night(delta)
	_move_the_city()
	_weather_effects(delta)
	_label_left -= delta
	_label.modulate.a = clampf(_label_left, 0.0, 1.0)
	_switches(input)
	if input.just_pressed("pause"):
		get_tree().quit()

func _drive(input: WardInput, delta: float) -> void:
	barge.drive(input.rudder(), input.throttle(), delta)

func _look(push: Vector2, delta: float) -> void:
	rig.look(push, CameraRig.Shot.SAIL, delta)
	rig.update(delta, CameraRig.Shot.SAIL)

func _switches(input: WardInput) -> void:
	if input.just_pressed("next_target"):
		weather.next()
		_say(weather.name)
	if input.just_pressed("fish_log"):
		_leave_one_out()
	if input.just_pressed("rest"):
		cast_off()

# The hour follows the trip, not a clock: it only ever goes on, and waits when you do
func _pass_the_night(delta: float) -> void:
	var at := Vector2(barge.position.x, barge.position.z)
	var out := NightMap.LANTERN.length()
	if not has_turned:
		_furthest = maxf(_furthest, 1.0 - at.distance_to(NightMap.LANTERN) / out)
		hour = move_toward(hour, lerpf(DUSK, NIGHT, clampf(_furthest / NIGHT_BY, 0.0, 1.0)), LIGHT_CHANGES * delta)
		if at.distance_to(NightMap.LANTERN) < TURNED_WITHIN and barge.velocity.length() < STOPPED:
			has_turned = true
			_furthest = 0.0
			Audio.play_cue("swell")
	else:
		_furthest = maxf(_furthest, 1.0 - maxf(at.length() - HOME_AGAIN, 0.0) / (out - HOME_AGAIN))
		var due := lerpf(SMALL_HOURS, DAWN, clampf(_furthest / DAWN_BY, 0.0, 1.0))
		hour = move_toward(hour, due, (NIGHT_PASSES if hour < SMALL_HOURS else LIGHT_CHANGES) * delta)
	_show_the_night()

func _show_the_night() -> void:
	show_hour(hour)
	(barge.wake as NightWake).light = look.foam()
	var daylight := clampf(smoothstep(5.0, 8.0, look.hour) - smoothstep(17.5, 20.0, look.hour), 0.0, 1.0)
	Ambience.set_music_state(Score.state_for(false, false, Ambience.storming and weather.closeness > 0.5, daylight))

# Home leaves its lamps on till the sky is light
func show_hour(at: float) -> void:
	look.hour = fposmod(at, 24.0)
	look.lamps_held = lerpf(0.95, 0.36, smoothstep(28.8, 30.3, at)) if at > NIGHT else -1.0

func _move_the_city() -> void:
	for i in _trams.size():
		var x := fposmod(look.time * (-12.0 if i == 1 else 14.0) + i * 340.0, TRAM_TRACK) - TRAM_TRACK / 2.0
		_trams[i].position = Vector3(x, 33.8, -256.9 if i == 1 else -255.1)
	_airship.position = Vector3(-160.0 + 60.0 * sin(look.time * 0.021), 104.0 + 2.0 * sin(look.time * 0.13), -300.0)
