extends Node3D
# A line-up of the ward's people under neon, for checking FigureKit without playing.
#   xvfb-run godot --path . res://tools/figure_lineup.tscn -- --out=/tmp/lineup.png [--day] [--close]
# Left to right: the fisher, Auntie Rui, Hex, then passers-by in every pose.

var out_path := "/tmp/lineup.png"
var day := false
var close := false

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_path = arg.trim_prefix("--out=")
		elif arg == "--day":
			day = true
		elif arg == "--close":
			close = true
	var env := WorldEnvironment.new()
	env.environment = load("res://world/look/environment/night_rain.tres")
	add_child(env)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40, 40)
	ground.mesh = plane
	ground.material_override = load("res://world/look/surfaces/wet_pavers.tres")
	add_child(ground)
	var wall := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(30, 8, 0.5)
	wall.mesh = box
	wall.position = Vector3(0, 4, -3)
	wall.material_override = load("res://world/look/surfaces/wet_concrete.tres")
	add_child(wall)
	_light(Color(1.0, 0.62, 0.32), Vector3(-2, 3.2, 3), 4.0, 12.0)
	_light(Color(1.0, 0.18, 0.62), Vector3(6, 2.5, -1.5), 5.0, 9.0)
	_light(Color(0.15, 0.85, 1.0), Vector3(-6, 2.5, -1.5), 5.0, 9.0)
	if day:
		var sun := DirectionalLight3D.new()
		sun.rotation = Vector3(-0.8, 0.6, 0)
		sun.light_energy = 1.4
		add_child(sun)

	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var builder := WardBuilder.new(self)
	var x := -4.2
	var fisher := FigureKit.make({
		"pose": FigureKit.Pose.FISH, "skin": Color(0.62, 0.45, 0.34),
		"coat": Color(0.85, 0.62, 0.12), "coat_len": 0.55, "hat": "hood", "hat_color": Color(0.85, 0.62, 0.12),
		"trousers": Color(0.06, 0.12, 0.14), "shoes": Color(0.1, 0.08, 0.06), "scarf": Color(0.08, 0.3, 0.32), "lift": 0.06,
	})
	fisher.position = Vector3(x, 0, 0)
	fisher.rotation.y = PI + 0.5
	add_child(fisher)
	var rui := builder._make_rui(self, Vector3(x + 1.2, 0, 0))
	rui.rotation.y = PI - 0.3
	builder._make_hex(self, Vector3(x + 2.4, 0, 0))
	var m := ProcMesh.Merger.new()
	var g := ProcMesh.Merger.new()
	var poses := [FigureKit.Pose.STAND, FigureKit.Pose.WALK, FigureKit.Pose.LEAN, FigureKit.Pose.SIT, FigureKit.Pose.STAND, FigureKit.Pose.WALK]
	for i in poses.size():
		var spec := FigureKit.random_spec(rng, poses[i], FigureKit.COATS[i % FigureKit.COATS.size()], i % 3 == 1)
		FigureKit.emit(m, g, FigureKit.glow_material(), Transform3D(Basis(Vector3.UP, PI + rng.randf_range(-0.6, 0.6)), Vector3(x + 3.8 + i * 1.1, 0, 0)), spec)
	m.commit(self, "Crowd")
	g.commit(self, "CrowdGlow", false)

	var cam := Camera3D.new()
	add_child(cam)
	if close:
		cam.look_at_from_position(Vector3(-2.8, 1.65, 2.6), Vector3(-3.0, 1.2, 0), Vector3.UP)
		cam.fov = 40
	else:
		cam.look_at_from_position(Vector3(0.6, 1.6, 6.5), Vector3(0.6, 0.9, 0), Vector3.UP)
		cam.fov = 55
	cam.current = true
	_capture.call_deferred()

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
