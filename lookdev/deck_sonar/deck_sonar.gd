extends Node3D
# Throwaway: hooking by sonar from the open deck in fog, with the water in view.
# After `--`: --stills=<folder> takes pictures, --fps measures.

const MOORED := Vector2(-470, 137)
const HEADING := 238.0  # Degrees, 90 east
const HOUR := 21.8
# Drowned buildings in the fog: middle, size and height, in the console's frame
const DROWNED := [[Vector2(20, -52), Vector2(17, 12), 21.0], [Vector2(44, -78), Vector2(22, 16), 34.0], [Vector2(-20, -70), Vector2(20, 18), 28.0], [Vector2(58, -46), Vector2(12, 14), 12.0]]
const EYE := Vector3(0.45, 2.15, 3.05)  # In the console's frame, over the fisher's shoulder
const LOOKS_AT := Vector3(0.82, 1.62, -1.0)

const SHOTS := {"amber": [EYE, LOOKS_AT], "close": [Vector3(0.15, 2.1, 1.75), Vector3(0.12, 1.88, 0)], "later": [Vector3(0.15, 2.1, 1.75), Vector3(0.12, 1.88, 0)], "tech": [Vector3(3.4, 2.6, 3.6), Vector3(0.6, 1.5, -0.2)]}

var eye := EYE
var aim := LOOKS_AT
var map := NightMap.new()
var look := DeckLook.new()
var weather := NightWeather.new()
var sea := NightSea.new()
var barge := DeckBarge.new()
var camera := Camera3D.new()
var face := SonarFace.new()
var gauges: Array[GaugeFace] = []

func _ready() -> void:
	look.sea = sea
	look.weather = weather
	add_child(look)
	_build_ward()
	barge.hull_shape = NightHull.new(map)
	barge.sea = sea
	barge.weather = weather
	add_child(barge)
	barge.position = Vector3(MOORED.x, 0, MOORED.y)
	barge.heading = -deg_to_rad(HEADING)
	look.tug = barge.hull
	look.movers.assign([barge.hull])
	_fit_out()
	camera.fov = 56.7
	camera.near = 0.1
	camera.far = 3000.0
	add_child(camera)
	look.follow(camera)
	var painter := WardPainter.new(look)
	add_child(painter)
	painter.paint_all(self)
	Ambience.on_water = true
	weather.turn_to("fog")
	look.hour = HOUR
	_blow(0.0, true)
	_dummy_echo()
	for arg in OS.get_cmdline_user_args():
		if arg == "--fps":
			_measure.call_deferred()
		if arg.begins_with("--stills="):
			_take_pictures.call_deferred(arg.trim_prefix("--stills="))

func _build_ward() -> void:
	var kit := DeckWard.new(map)
	kit.build()
	var moored := Transform3D(Basis(Vector3.UP, -deg_to_rad(HEADING)), Vector3(MOORED.x, 0, MOORED.y)) * DeckKit.console()
	kit.begin_part("drowned")
	for block: Array in DROWNED:
		var shape := PackedVector2Array()
		for corner: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
			var at: Vector2 = block[0] + corner * block[1]
			var world := moored * Vector3(at.x, 0, at.y)
			shape.append(Vector2(world.x, world.z))
		kit.block(shape, -6.0, block[2], "slab")
		kit._windows(shape, block[2], false)
	kit.end_part()
	_place(kit, self)

func _place(kit: WardKit, parent: Node3D) -> void:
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
		parent.add_child(piece)

func _fit_out() -> void:
	var kit := DeckKit.new()
	kit.build()
	_place(kit, barge.hull)
	_mount(face, SonarFace.SIZE, DeckKit.SCREEN_AT, DeckKit.SCREEN)
	for i in 2:
		var gauge := GaugeFace.new()
		gauge.title = ["LOAD", "LINE"][i]
		gauge.red_from = [0.75, 1.0][i]
		gauge.share = [0.34, 0.8][i]
		gauges.append(gauge)
		var glass := _mount(gauge, GaugeFace.SIZE, DeckKit.DIALS[i], Vector2.ONE * DeckKit.DIAL)
		for setting: Array in [[&"bow", 0.0], [&"lines", 0.0], [&"gain", 0.60], [&"is_round", true]]:
			glass.set_shader_parameter(setting[0], setting[1])

# Shows a drawn panel on the console
func _mount(panel: Control, pixels: Vector2i, at: Vector3, size: Vector2) -> ShaderMaterial:
	var view := SubViewport.new()
	view.size = pixels
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.disable_3d = true
	panel.size = pixels
	view.add_child(panel)
	add_child(view)
	var glass := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = size
	glass.mesh = quad
	var shine := ShaderMaterial.new()
	shine.shader = preload("res://lookdev/deck_sonar/deck_screen.gdshader")
	shine.set_shader_parameter(&"screen_texture", view.get_texture())
	glass.material_override = shine
	glass.transform = DeckKit.console() * Transform3D(Basis.IDENTITY, at)
	barge.hull.add_child(glass)
	return shine

# Stands in for a contact until the hooking is built
func _dummy_echo() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	face.strokes = SonarFace.echo_of(_outboard, -1.8, 1.8, 1.4, rng)
	face.top_at = func(x: float) -> float: return 1.2 if x > 0.35 else 0.62

func _outboard(x: float, y: float) -> float:
	var top := 1.2 - 0.9 * maxf(0.0, absf(x - 0.95) - 0.38)
	if x > 0.4 and x < 1.5 and y < top and y > 0.12:
		return 1.0
	if x > -1.35 and x <= 0.4 and absf(y - 0.52) < 0.11:
		return 0.35
	return 0.3 if absf(x + 1.45) < 0.1 + 0.12 * y and y < 1.0 else 0.0

func _blow(delta: float, at_once := false) -> void:
	sea.time += delta
	weather.advance(MOORED.length(), delta, at_once)
	sea.swell = weather.swell
	sea.gusts = weather.gusts
	barge.bob_scale = weather.bob
	look.sky = weather.sky
	look.rain = 0.0
	look.mist = weather.mist
	look.clear_air = weather.clear_air
	look.slant = weather.slant
	look.streak_length = weather.streak_length

func _process(delta: float) -> void:
	_blow(delta)
	_place_camera()
	if Input.is_action_just_pressed("pause"):
		get_tree().quit()

func _place_camera() -> void:
	var steady := Transform3D(Basis(Vector3.UP, barge.heading), barge.position) * DeckKit.console()
	camera.look_at_from_position(steady * eye, steady * aim)

func _measure() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for warm in 120:
		await get_tree().process_frame
	var frames: Array[float] = []
	var total := 0.0
	while total < 10.0:
		await get_tree().process_frame
		frames.append(get_process_delta_time())
		total += frames[-1]
	frames.sort()
	print("%.0f fps average, %.0f at the slowest 1%%, at %s" % [frames.size() / total, 1.0 / frames[int(frames.size() * 0.99)], get_window().size])
	get_tree().quit()

func _take_pictures(folder: String) -> void:
	get_window().size = Vector2i(1280, 800)
	for shot: String in SHOTS:
		eye = SHOTS[shot][0]
		aim = SHOTS[shot][1]
		for frame in (90 if shot == "later" else 40):
			await get_tree().process_frame
		RenderingServer.force_draw(false)
		var picture := get_viewport().get_texture().get_image()
		picture.resize(1280, roundi(1280.0 * picture.get_height() / picture.get_width()), Image.INTERPOLATE_LANCZOS)
		picture.save_png(folder.path_join(shot + ".png"))
	get_tree().quit()
