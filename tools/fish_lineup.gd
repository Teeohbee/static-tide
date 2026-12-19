extends Node3D
# Every fish in data/fish.json under neon, side on, for checking FishKit without fishing.
#   xvfb-run godot --path . res://tools/fish_lineup.tscn -- --out=/tmp/fish.png [--day]
# Each is drawn the same length so the shapes compare; the label under it gives its real one.

var out_path := "/tmp/fish_lineup.png"
var day := false
const COLUMNS := 7
const CELL := Vector2(1.5, 1.1)

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_path = arg.trim_prefix("--out=")
		elif arg == "--day":
			day = true
	var env := WorldEnvironment.new()
	env.environment = load("res://world/look/environment/night_rain.tres")
	add_child(env)
	var wall := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(14, 6, 0.3)
	wall.mesh = box
	wall.position = Vector3(0, 0, -1.2)
	wall.material_override = load("res://world/look/surfaces/wet_concrete.tres")
	add_child(wall)
	_light(Color(1.0, 0.62, 0.32), Vector3(-3, 2.0, 3), 5.0, 14.0)
	_light(Color(1.0, 0.18, 0.62), Vector3(4, -1.0, 2), 5.0, 10.0)
	_light(Color(0.15, 0.85, 1.0), Vector3(-4, -1.5, 2), 5.0, 10.0)
	if day:
		var sun := DirectionalLight3D.new()
		sun.rotation = Vector3(-0.5, 0.3, 0)
		sun.light_energy = 1.4
		add_child(sun)
	var all := FishDb.all()
	for i in all.size():
		var fish: Dictionary = all[i]
		@warning_ignore("integer_division")
		var at := Vector3((i % COLUMNS - (COLUMNS - 1) * 0.5) * CELL.x, 1.1 - (i / COLUMNS) * CELL.y, 0)
		var model := FishKit.make(fish, 1.1)
		model.position = at
		model.rotation.y = 0.35  # A little toward the camera, so both the side and the depth read
		add_child(model)
		var label := Label3D.new()
		label.text = "%s\n%.2f m" % [fish.name, fish.shape.length]
		label.font_size = 28
		label.pixel_size = 0.004
		label.position = at + Vector3(0, -0.45, 0.2)
		add_child(label)
	var camera := Camera3D.new()
	camera.position = Vector3(0, -0.1, 7.2)
	camera.fov = 50
	add_child(camera)
	_save.call_deferred()

func _light(color: Color, at: Vector3, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.light_color = color
	light.position = at
	light.light_energy = energy
	light.omni_range = reach
	add_child(light)

func _save() -> void:
	for i in 30:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_path)
	print("saved ", out_path)
	get_tree().quit()
