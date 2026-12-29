extends Node
# Stills of RHODA with nothing, each tier and everything bought:
#   godot --windowed --resolution 1280x800 --path . res://tools/tug_shots.tscn -- --out=/tmp/tug [--looks=0,all] [--places=home,sea,outline] [--extra]
const SIZE := Vector2i(1280, 800)
const HEX := ["engine", "hold", "haul_winch", "lamp"]
const DECOR := ["lanterns", "planters", "deck_chair", "koi_sign", "radio", "wind_chimes", "hammock"]
const LOOKS := {"0": 0, "1": 1, "2": 2, "all": 2}
const VIEWS := {"stern": [Vector3(4.3, 4.3, 8.0), Vector3(0.7, 1.7, 1.3)], "bow": [Vector3(-4.9, 4.0, -5.6), Vector3(0.1, 1.8, 0.1)]}
const SHADOWS := Color("e6d9b8")
var out_dir := ""
var looks := PackedStringArray(["0", "1", "2", "all"])
var places := PackedStringArray(["home", "sea", "outline"])
var extra := false

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.trim_prefix("--out=")
		elif arg.begins_with("--looks="):
			looks = arg.trim_prefix("--looks=").split(",")
		elif arg.begins_with("--places="):
			places = arg.trim_prefix("--places=").split(",")
		elif arg == "--extra":
			extra = true
	DirAccess.make_dir_recursive_absolute(out_dir)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Zone.cold_open = false
	var mine := "tug_shots_%s" % places[0]
	Zone.settings_path = "user://%s.cfg" % mine
	GameState.save_file_path = "user://%s.json" % mine
	InputGlyphs.set_mode(InputGlyphs.Mode.PAD)
	_run.call_deferred()

func _buy(look: String) -> void:
	GameState.reset()
	for id: String in HEX:
		GameState.upgrades[id] = LOOKS[look]
	if look == "all":
		for id: String in DECOR:
			GameState.upgrades[id] = 1

func _run() -> void:
	for look in looks:
		_buy(look)
		_count(look)
		if "outline" in places:
			await _outline(look)
		if "home" in places:
			await _home(look)
		if "sea" in places:
			await _sea(look)
	get_tree().quit()

func _count(look: String) -> void:
	var kit := RhodaKit.new(GameState.upgrades)
	kit.build()
	var total := 0
	for part: WardMesher.Part in kit.parts.values():
		total += int(part.indices.size() / 3.0)
	print("TRIANGLES %s %d" % [look, total])

func _outline(look: String) -> void:
	var view := SubViewport.new()
	view.size = SIZE
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var sky := WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = SHADOWS
	view.add_child(sky)
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color = Color("1c1512")
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	var kit := RhodaKit.new(GameState.upgrades)
	kit.build()
	for piece: MeshInstance3D in kit.to_pieces(ink):
		if piece.name == "hook":
			piece.position.y = Rhoda.STOWED
		if piece.name == "line":
			piece.scale.y = (DeckKit.HEAD.y - Rhoda.STOWED) / DeckKit.LINE_LONG
		view.add_child(piece)
	var water := MeshInstance3D.new()
	water.mesh = BoxMesh.new()
	(water.mesh as BoxMesh).size = Vector3(0.1, 2.0, 40.0)
	water.position = Vector3(-6, -1.0, 0)
	var sea := ink.duplicate() as StandardMaterial3D
	sea.albedo_color = Color("5d7480")
	water.material_override = sea
	view.add_child(water)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 7.6
	view.add_child(camera)
	camera.look_at_from_position(Vector3(-20, 2.4, 0), Vector3(0, 2.4, 0))
	for frame in 6:
		await get_tree().process_frame
	RenderingServer.force_draw()
	view.get_texture().get_image().save_png(out_dir.path_join("%s-outline.png" % look))
	view.free()

func _home(look: String) -> void:
	var home: Home = (load(Home.SCENE) as PackedScene).instantiate()
	add_child(home)
	home.focus_pause.allowed = func() -> bool: return false
	home._start_game(true)
	_buy(look)
	GameState.haul = SalvageThing.records().slice(0, 6 if extra else 4).map(func(r: Dictionary) -> Dictionary:
		return {"name": r.name, "worth": int(r.worth), "fetched": int(r.worth), "condition": 1.0})
	GameState.changed.emit()
	home.barge.dress(GameState.upgrades, [])
	home.hud.toast("", 0.0)
	GameState.hour = 9.0
	home._apply_time_of_day(true)
	home.walker.place(home.walk_map, RooftopPlan.STARTS_AT, PI)
	home.camera_rig.yaw = PI
	home.camera_rig.hold = false
	home.snap_camera()
	for frame in 45:
		await get_tree().process_frame
	for node in home.find_children("*", "", true, false):
		if node is TargetMarker:
			(node as TargetMarker).put_out()
			(node as Node3D).visible = false
	home.hud.visible = false
	home.walker.visible = false
	home.process_mode = Node.PROCESS_MODE_DISABLED
	await _still("%s-gangplank" % look, 6)
	home.camera_rig.hold = true
	for view: String in VIEWS if extra else {}:
		home.camera.global_position = home.barge.hull.to_global(VIEWS[view][0])
		home.camera.look_at(home.barge.hull.to_global(VIEWS[view][1]))
		await _still("%s-home-%s" % [look, view], 12)
	if extra:
		home.camera.global_position = home.barge.hull.to_global(Vector3(-3.6, 5.2, 0.6))
		home.camera.look_at(home.barge.hull.to_global(Vector3(0, 2.0, 0.6)))
		await _still("%s-home-above" % look, 12)
	home.queue_free()
	await get_tree().process_frame

func _sea(look: String) -> void:
	_buy(look)
	seed(4)
	var out: NightOut = (load(NightOut.SCENE) as PackedScene).instantiate()
	add_child(out)
	out.focus_pause.allowed = func() -> bool: return false
	out.rng.seed = 11
	out.cast_off("clear")
	while out.fx.is_busy():
		await get_tree().process_frame
	out.barge.position = Vector3(-70, 0, 20)
	for hour: Array in [["dusk", NightOut.DUSK], ["night", NightOut.NIGHT]]:
		out.hour = hour[1]
		out.hud.visible = false
		await _still("%s-sail-%s" % [look, hour[0]], 200 if hour[0] == "dusk" else 30)
		if hour[0] == "night":
			continue
		var over := Camera3D.new()
		out.add_child(over)
		for view: String in VIEWS:
			over.global_position = out.barge.hull.to_global(VIEWS[view][0])
			over.look_at(out.barge.hull.to_global(VIEWS[view][1]))
			out.process_mode = Node.PROCESS_MODE_DISABLED
			out.rig.camera.global_transform = over.global_transform
			await _still("%s-%s" % [look, view], 12)
			out.process_mode = Node.PROCESS_MODE_INHERIT
		if extra:
			out.barge.fisher.visible = false
			over.global_position = out.barge.hull.to_global(Vector3(-0.67, 2.2, 3.36))
			over.look_at(out.barge.hull.to_global(Vector3(-0.8, 2.0, -6.0)))
			out.process_mode = Node.PROCESS_MODE_DISABLED
			out.rig.camera.global_transform = over.global_transform
			await _still("%s-skipper" % look, 12)
			out.process_mode = Node.PROCESS_MODE_INHERIT
			out.barge.fisher.visible = true
		over.queue_free()
	var it := out.night.lying[0]
	out.barge.position = Vector3(it.at.x, 0, it.at.y)
	out._go_to_the_console()
	out.drop.skip()
	await _still("%s-console" % look, 150)
	if extra:
		out.process_mode = Node.PROCESS_MODE_DISABLED
		for lean: Array in [["hooked", 1.0, 0.0], ["lifted", 1.0, 1.0]]:
			out.deck._lean = lean[1]
			out.deck._turn = lean[2]
			out.rig.camera.global_transform = out.deck.camera_at()
			await _still("%s-console-%s" % [look, lean[0]], 6)
	out.queue_free()
	await get_tree().process_frame

func _still(shot: String, frames := 45) -> void:
	if get_window().size != SIZE:  # The game goes full screen as it starts
		get_window().mode = Window.MODE_WINDOWED
		for frame in 60:
			await get_tree().process_frame
		get_window().size = SIZE
	for frame in frames:
		await get_tree().process_frame
	RenderingServer.force_draw()
	var image := get_viewport().get_texture().get_image()
	if image.get_size() != SIZE:
		print("WRONG SIZE %s %s" % [shot, image.get_size()])
	image.save_png(out_dir.path_join(shot + ".png"))
