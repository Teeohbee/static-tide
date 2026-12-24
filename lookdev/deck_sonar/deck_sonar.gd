extends Node3D
# Throwaway: hooking by sonar from the open deck in fog, with the water in view.
# After `--`: --stills=<folder> takes pictures, --fps measures, --plays=<skill> plays by itself through a made-up pad,
# --full starts with the sonar filling the screen, and --film=<folder> keeps a picture every half second of that.

const MOORED := Vector2(-470, 137)
const HEADING := 238.0  # Degrees, 90 east
const HOUR := 21.8
const CARD_AFTER := 1.1  # Seconds to see it come up
# Drowned buildings in the fog: middle, size and height, in the console's frame
const DROWNED := [[Vector2(20, -52), Vector2(17, 12), 21.0], [Vector2(44, -78), Vector2(22, 16), 34.0], [Vector2(-20, -70), Vector2(20, 18), 28.0], [Vector2(58, -46), Vector2(12, 14), 12.0]]
const EYE := Vector3(0.45, 2.15, 3.05)  # In the console's frame, over the fisher's shoulder
const LOOKS_AT := Vector3(0.82, 1.62, -1.0)
# Closer in while something's on the hook, with the line still in the picture
const LEANS_TO := Vector3(0.80, 2.16, 2.42)
const LEANS_AT := Vector3(0.90, 1.70, -1.0)
# Over to the line when something's up
const TURNS_TO := Vector3(1.15, 2.05, 3.0)
const TURNS_AT := Vector3(2.05, 1.45, -1.0)
const LEAN_TAKES := 0.7  # Seconds, about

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
var machine := DeckMachine.new()
var gauges: Array[GaugeFace] = []
var rng := RandomNumberGenerator.new()
var run: SonarRun
var hud := DeckHud.new()
var since := 0.0  # Seconds in this stage
var waits_for_release := true
var pretend: PretendPad
var lean := 0.0
var looks_up := 0.0
var full := FullSonar.new()
var wants_full := false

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
	add_child(full)
	full.show_these(face, gauges)
	add_child(hud)
	face.pinged.connect(_on_pinged)
	rng.randomize()
	run = SonarRun.new(rng)
	_look_below()
	for arg in OS.get_cmdline_user_args():
		if arg == "--full":
			wants_full = true
		if arg == "--fps":
			_measure.call_deferred()
		if arg.begins_with("--plays="):
			rng.seed = 11
			run = SonarRun.new(rng)
			_look_below()
			pretend = PretendPad.new(SteerPlayer.Skill[arg.trim_prefix("--plays=").to_upper()], rng)
		if arg.begins_with("--film="):
			_film.call_deferred(arg.trim_prefix("--film="))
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
		gauge.title = ["LOAD", "WORTH"][i]
		gauge.red = [Vector2(0.75, 1.0), Vector2(0.0, 0.3)][i]
		gauges.append(gauge)
		var glass := _mount(gauge, GaugeFace.SIZE, DeckKit.DIALS[i], Vector2.ONE * DeckKit.DIAL)
		for setting: Array in [[&"bow", 0.0], [&"lines", 0.0], [&"gain", 0.60], [&"is_round", true]]:
			glass.set_shader_parameter(setting[0], setting[1])
	machine.hull = barge.hull
	machine.load_dial = gauges[0]
	machine.worth_dial = gauges[1]
	barge.machine = machine
	add_child(machine)

# Shows a drawn panel on the console
func _mount(panel: Control, pixels: Vector2i, at: Vector3, size: Vector2) -> ShaderMaterial:
	var view := SubViewport.new()
	view.size = pixels
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.disable_3d = true
	view.transparent_bg = true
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

func _look_below() -> void:
	since = 0.0
	waits_for_release = true
	machine.drop()
	hud.clear()
	hud.quiet()
	face.watch(run.haul, run.number())
	hud.hint("Where you hook it sets how it hangs, and it has to fit through the gaps." if run.number() < 3 else "")
	_offer()

func _offer() -> void:
	match run.stage:
		SonarRun.Stage.HAUL:
			hud.prompts.set_prompts([["STICK", "Steer" if run.haul.hooked else "Move the hook"], ["A", "Hold to lift"], ["LB", "Back to the deck" if wants_full else "Fill the screen"], ["X", "Start again"]])
		SonarRun.Stage.UP:
			hud.prompts.set_prompts([["A", "Next" if run.results.size() < SonarRun.THINGS else "What it fetched"]])
		SonarRun.Stage.TALLY:
			hud.prompts.set_prompts([["A", "Go again"], ["MENU", "Quit"]])

func _play(delta: float) -> void:
	since += delta
	if Input.is_action_just_pressed("rest"):
		run.restart()
		_look_below()
	if Input.is_action_just_pressed("next_target"):
		wants_full = not wants_full
		Audio.play_cue("ui_select")
		_offer()
	# What comes up is always seen from the deck
	var covered := wants_full and run.stage == SonarRun.Stage.HAUL
	if covered != full.visible:
		full.visible = covered
		look.rest(covered)
	if run.stage == SonarRun.Stage.HAUL:
		_haul(delta)
	else:
		_wait_for_a(delta)

func _haul(delta: float) -> void:
	var haul := run.haul
	var hold := Input.is_action_pressed("act")
	if not hold:
		waits_for_release = false
	hold = hold and not waits_for_release
	var move := Input.get_axis("move_left", "move_right")
	machine.follow(haul, hold, move, delta)
	var event := haul.step(minf(delta, 0.05), hold, move)
	barge.pulled = haul.tension if haul.hooked else 0.0
	if haul.hooked:
		Audio.reel_winch(haul.motor * 0.8, haul.hurt * 0.6)
		Audio.strain_cable(clampf(haul.tension * 0.7 + haul.hurt * 0.3, 0.0, 1.0))
		Haptics.hold("strain", haul.motor * 0.16 + haul.hurt * 0.5)
	match event:
		&"hooked":
			Audio.play_cue("hook_thunk")
			Haptics.play("hook", 0.6)
			hud.quiet()
			hud.hint("")
		&"free":
			Audio.play_cue("hull_bump")
			Haptics.play("load_free")
			barge.knock(0.4 + haul.thing.buried)
		&"down":
			Audio.play_cue("hull_bump", 0.7, -5.0)
			hud.say("Set down. Move the hook, then lift again.")
		&"bumped":
			face.dent(1.0)
			Audio.play_cue("line_hit")
			Audio.play_cue("hull_bump")
			Haptics.play("load_bump")
			barge.knock(1.0)
			hud.say("Too wide for that gap. Let it down and hook it nearer one end." if haul.too_wide else "That's knocked some value off it.")
		&"scraped":
			face.dent(0.5)
			Audio.play_cue("load_scrape")
			Haptics.play("load_scrape")
			barge.knock(0.3)
			hud.say("Scraped it.")
		&"landed":
			_surface()
	if event != &"":
		_offer()

func _on_pinged() -> void:
	if run.stage == SonarRun.Stage.HAUL and not run.haul.hooked:
		Audio.play_cue("sonar_ping")

func _surface() -> void:
	run.land()
	since = 0.0
	barge.pulled = 0.35
	Audio.play_cue("land_splash")
	Haptics.play("haul_land")
	hud.quiet()
	hud.hint("")
	var catch := Node3D.new()
	_place(SalvageModel.of(run.haul.thing, run.haul.hook), catch)
	machine.surface(run.haul, catch)

func _wait_for_a(delta: float) -> void:
	machine.hold_up(run.haul, delta)
	if run.stage == SonarRun.Stage.UP and since > CARD_AFTER and not hud.card.visible:
		hud.show_card(run.haul.thing, run.results[-1])
		Audio.play_cue("sell")
	if since < CARD_AFTER or not Input.is_action_just_pressed("act"):
		return
	run.go_on()
	if run.stage == SonarRun.Stage.HAUL:
		_look_below()
		return
	since = 0.0
	machine.drop()
	hud.clear()
	hud.show_tally(run)
	barge.pulled = 0.0
	_offer()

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
	if pretend != null:
		pretend.press(run, delta)
	_play(delta)
	lean = lerpf(lean, 1.0 if run.stage == SonarRun.Stage.HAUL and run.haul.hooked else 0.0, 1.0 - exp(-delta * 3.0 / LEAN_TAKES))
	looks_up = lerpf(looks_up, 1.0 if run.stage == SonarRun.Stage.UP else 0.0, 1.0 - exp(-delta * 3.0 / LEAN_TAKES))
	_place_camera()
	if Input.is_action_just_pressed("pause"):
		get_tree().quit()

func _place_camera() -> void:
	var steady := Transform3D(Basis(Vector3.UP, barge.heading), barge.position) * DeckKit.console()
	var eased := smoothstep(0.0, 1.0, lean)
	var turned := smoothstep(0.0, 1.0, looks_up)
	camera.look_at_from_position(steady * eye.lerp(LEANS_TO, eased).lerp(TURNS_TO, turned), steady * aim.lerp(LEANS_AT, eased).lerp(TURNS_AT, turned))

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

func _film(folder: String) -> void:
	get_window().size = Vector2i(1280, 800)
	for shot in 400:
		for frame in 30:
			await get_tree().process_frame
		var picture := get_viewport().get_texture().get_image()
		picture.resize(1280, roundi(1280.0 * picture.get_height() / picture.get_width()), Image.INTERPOLATE_BILINEAR)
		picture.save_jpg(folder.path_join("%03d.jpg" % shot))
