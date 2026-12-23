extends Node3D
# A line-up of the ward's people under neon, for checking the cast and FigureKit without playing.
#   xvfb-run godot --path . res://tools/figure_lineup.tscn -- --out=/tmp/lineup.png [--day] [--close] [--face] [--silhouette]
#     [--walk=PHASE] [--jog=PHASE] [--fidget=SECONDS] [--fish=BEAT] [--wardrobe]
# Left to right: the fisher, Auntie Rui, Hex, then passers-by, one of each build in turn. --silhouette draws them
# unlit black on white: each should still read as a different person. --walk puts the fisher side-on, mid-walk at
# PHASE steps, and --jog the same mid-jog; --fidget holds Rui and Hex that far into their fidgets. --fish shows the fisher on the barge's bow,
# side-on, at a beat of a cast: wait, wind, whip, hook, fight, run or land. --wardrobe dresses each passer-by in
# one piece of the ward's kit. --face frames the fisher's head close, for the planed head.

var out_path := "/tmp/lineup.png"
var day := false
var close := false
var silhouette := false
var walk_phase := -1.0
var walk_speed := Walker.SPEED
var fidget_at := -1.0
var fish_beat := ""
var wardrobe := false
var face := false
const WARDROBE := [{"collar": true}, {"scarf": Color(0.5, 0.08, 0.1)}, {"hat": "", "hair_style": "long"},
	{"bag": Color(0.3, 0.18, 0.1)}, {"coat": Color(0.7, 0.12, 0.22)}, {"coat": Color(0.75, 0.6, 0.08), "coat_len": 1.0}]

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_path = arg.trim_prefix("--out=")
		elif arg == "--day":
			day = true
		elif arg == "--close":
			close = true
		elif arg == "--silhouette":
			silhouette = true
		elif arg.begins_with("--walk="):
			walk_phase = float(arg.trim_prefix("--walk="))
		elif arg.begins_with("--jog="):
			walk_phase = float(arg.trim_prefix("--jog="))
			walk_speed = Walker.JOG_SPEED
		elif arg.begins_with("--fish="):
			fish_beat = arg.trim_prefix("--fish=")
		elif arg == "--wardrobe":
			wardrobe = true
		elif arg == "--face":
			face = true
		elif arg.begins_with("--fidget="):
			fidget_at = float(arg.trim_prefix("--fidget="))
	var env := LineupNight.environment()
	add_child(env)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40, 40)
	ground.mesh = plane
	ground.material_override = LineupNight.concrete()
	add_child(ground)
	var wall := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(30, 8, 0.5)
	wall.mesh = box
	wall.position = Vector3(0, 4, -3)
	wall.material_override = LineupNight.concrete()
	add_child(wall)
	_light(Color(1.0, 0.62, 0.32), Vector3(-2, 3.2, 3), 4.0, 12.0)
	_light(Color(1.0, 0.18, 0.62), Vector3(6, 2.5, -1.5), 5.0, 9.0)
	_light(Color(0.15, 0.85, 1.0), Vector3(-6, 2.5, -1.5), 5.0, 9.0)
	if day:
		var sun := DirectionalLight3D.new()
		sun.rotation = Vector3(-0.8, 0.6, 0)
		sun.light_energy = 1.4
		add_child(sun)

	if fish_beat != "":
		_fishing(fish_beat)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var x := -4.2
	var fisher: Node3D
	if walk_phase >= 0.0:
		var walker := FisherFigure.new()
		walker.animate(1.0, walk_phase, walk_speed)
		walker.rotation.y = PI * 0.5
		fisher = walker
	else:
		fisher = HarbourCast.fisher()
		fisher.rotation.y = PI + 0.5
	fisher.position = Vector3(x, 0, 0)
	add_child(fisher)
	var rui := _named("rui", x + 1.2)
	rui.rotation.y = PI - 0.3
	var hex := _named("hex", x + 2.4)
	for named: Node3D in [rui, hex]:
		var idle: FigureIdle = named.get_node("Idle")
		idle.auto = fidget_at < 0.0
		if fidget_at >= 0.0:
			FigurePose.apply(named, FigurePose.sample(idle.fidget, fidget_at))
	var m := ProcMesh.Merger.new()
	var g := ProcMesh.Merger.new()
	var poses := [FigureKit.Pose.STAND, FigureKit.Pose.WALK, FigureKit.Pose.LEAN, FigureKit.Pose.SIT, FigureKit.Pose.STAND, FigureKit.Pose.WALK]
	for i in poses.size():
		var spec := FigureKit.random_spec(rng, poses[i], FigureKit.COATS[i % FigureKit.COATS.size()], i % 3 == 1)
		spec["archetype"] = FigureKit.ARCHETYPES.keys()[i % FigureKit.ARCHETYPES.size()]
		if wardrobe:
			spec.merge(WARDROBE[i], true)
		FigureKit.emit(m, g, FigureKit.glow_material(), Transform3D(Basis(Vector3.UP, PI + rng.randf_range(-0.6, 0.6)), Vector3(x + 3.8 + i * 1.1, 0, 0)), spec)
	m.commit(self, "Crowd")
	g.commit(self, "CrowdGlow", false)
	if silhouette:
		_black_on_white(env, ground, wall)

	var cam := Camera3D.new()
	add_child(cam)
	if walk_phase >= 0.0:
		cam.look_at_from_position(Vector3(-4.2, 1.0, 3.0), Vector3(-4.2, 0.85, 0), Vector3.UP)
		cam.fov = 40
	elif fidget_at >= 0.0:
		cam.look_at_from_position(Vector3(-2.4, 1.5, 3.0), Vector3(-2.4, 1.25, 0), Vector3.UP)
		cam.fov = 40
	elif face:
		cam.look_at_from_position(Vector3(-3.62, 1.62, 1.05), Vector3(-4.2, 1.6, 0), Vector3.UP)
		cam.fov = 26
	elif close:
		cam.look_at_from_position(Vector3(-2.8, 1.65, 2.6), Vector3(-3.0, 1.2, 0), Vector3.UP)
		cam.fov = 40
	else:
		cam.look_at_from_position(Vector3(0.6, 1.6, 6.5), Vector3(0.6, 0.9, 0), Vector3.UP)
		cam.fov = 55
	cam.current = true
	_capture.call_deferred()

func _named(id: String, x: float) -> Node3D:
	var figure := HarbourCast.play(id)
	figure.position.x = x
	figure.rotation.y = PI
	add_child(figure)
	FigureIdle.attach(figure, WardWorld.FIDGETS[id])
	return figure

# The barge's fisher held at a beat of a cast, seen side-on from the starboard
func _fishing(beat: String) -> void:
	var barge := Barge.new()
	barge.position = Vector3(0, 0, 6)  # Clear of the wall
	add_child(barge)
	var frames := {"wait": 60, "wind": 60, "whip": 5, "hook": 4, "fight": 60, "run": 60, "land": 25}
	match beat:
		"whip":
			barge.whip()
		"hook":
			barge.set_hook()
		"land":
			barge.lift_catch(FishDb.get_fish("chrome_carp"), 20.0)
	for frame in int(frames.get(beat, 60)):
		match beat:
			"wind":
				barge.wind(1.0)
			"fight":
				barge.strain(0.5, 0.0, 1.0 / 60.0, 1.0)
			"run":
				barge.strain(0.9, 1.0, 1.0 / 60.0, 0.0)
		barge.set_process(false)
		barge._process(1.0 / 60.0)
	barge._stop_rod_tween()  # Held at this frame, not settled back by the whip's tween
	var eye := barge.fisher.global_transform * Vector3(2.6, 1.3, -0.4)
	var cam := Camera3D.new()
	add_child(cam)
	cam.look_at_from_position(eye, barge.fisher.global_transform * Vector3(0, 1.05, -0.4), Vector3.UP)
	cam.fov = 45
	cam.current = true
	_capture.call_deferred()

func _black_on_white(env: WorldEnvironment, ground: Node3D, wall: Node3D) -> void:
	ground.visible = false
	wall.visible = false
	var white := Environment.new()
	white.background_mode = Environment.BG_COLOR
	white.background_color = Color.WHITE
	env.environment = white
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color.BLACK
	for mesh: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if mesh != ground and mesh != wall:
			mesh.material_override = black

func _light(c: Color, p: Vector3, e: float, r: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = e
	l.omni_range = r
	l.position = p
	l.shadow_enabled = true
	add_child(l)

func _capture() -> void:
	for i in 30:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_path)
	print("saved ", out_path)
	get_tree().quit()
