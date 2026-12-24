extends Node3D
# Throwaway: sail out to the lantern at Washline as night falls, and home as the day breaks.
# X or the rest key starts the evening again; pause quits. After `--`: --sail times the trip, --stills=<folder> takes pictures, --fps measures.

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
const WEATHER := "sunset"
const TRAM_TRACK := 1000.0

var map := NightMap.new()
var look := NightLook.new()
var barge := Barge.new()
var rig: NightCamera
var settings: GameSettings
var hour := DUSK
var has_turned := false
var _furthest := 0.0
var _trams: Array[Node3D] = []
var _airship: Node3D
var _autopilot: NightPilot

func _ready() -> void:
	settings = GameSettings.load_from(GameSettings.DEFAULT_PATH)
	InputRemap.apply(settings.bindings)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	add_child(look)
	_build()
	barge.name = "Barge"
	barge.hull_shape = NightHull.new(map)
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
	var painter := WardPainter.new(look)
	add_child(painter)
	painter.paint_all(self)
	var weather: Dictionary = WeatherLook.LOOKS[WEATHER]
	look.sky = WeatherLook.sky(WEATHER)
	look.clear_air = weather.fog
	barge.bob_scale = weather.bob
	Ambience.set_weather(WEATHER)
	Ambience.on_water = true
	cast_off()
	_autopilot = _pilot()
	if _autopilot != null:
		add_child(_autopilot)

func _pilot() -> NightPilot:
	return NightPilot.asked_for(self)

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
	rig.snap(CameraRig.Shot.SAIL)

func _process(delta: float) -> void:
	var input := WardInput.for_frame(false, false)
	if _autopilot != null:
		_autopilot.steer(delta)
	else:
		_drive(input, delta)
	var push := input.look()
	if settings.invert_y:
		push.y = -push.y
	_look(push, delta)
	_pass_the_night(delta)
	_move_the_city()
	if input.just_pressed("rest"):
		cast_off()
	if input.just_pressed("pause"):
		get_tree().quit()

func _drive(input: WardInput, delta: float) -> void:
	barge.drive(input.rudder(), input.throttle(), delta)

func _look(push: Vector2, delta: float) -> void:
	rig.look(push, CameraRig.Shot.SAIL, delta)
	rig.update(delta, CameraRig.Shot.SAIL)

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
	show_hour(hour)
	var daylight := clampf(smoothstep(5.0, 8.0, look.hour) - smoothstep(17.5, 20.0, look.hour), 0.0, 1.0)
	Ambience.set_music_state(Score.state_for(false, false, false, daylight))

# Home leaves its lamps on till the sky is light
func show_hour(at: float) -> void:
	look.hour = fposmod(at, 24.0)
	look.lamps_held = lerpf(0.95, 0.36, smoothstep(28.8, 30.3, at)) if at > NIGHT else -1.0

func _move_the_city() -> void:
	for i in _trams.size():
		var x := fposmod(look.time * (-12.0 if i == 1 else 14.0) + i * 340.0, TRAM_TRACK) - TRAM_TRACK / 2.0
		_trams[i].position = Vector3(x, 33.8, -256.9 if i == 1 else -255.1)
	_airship.position = Vector3(-160.0 + 60.0 * sin(look.time * 0.021), 104.0 + 2.0 * sin(look.time * 0.13), -300.0)
