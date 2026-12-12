extends SceneTree
## Generates the look-dev resources and scenes. Re-run after changing this file:
##   godot --headless --path . -s res://lookdev/tools/build_lookdev.gd
## The generated .tscn/.tres files are committed, so you only need this to
## regenerate the test set from scratch; hand edits in the editor are fine too.

const D := "res://lookdev/"

var _rng := RandomNumberGenerator.new()
var _root: Node3D


func _initialize() -> void:
	_rng.seed = 7
	_save_materials()
	_save_environment()
	_save_rain()
	_save_env_scene()
	_save_main_scene()
	print("lookdev build done")
	quit()


func _save(res: Resource, path: String) -> void:
	var err := ResourceSaver.save(res, path)
	assert(err == OK, "failed to save %s" % path)
	res.take_over_path(path)
	# Headless runs don't compile shaders, so ShaderMaterials save every uniform
	# as null, which overrides the shader defaults with zero. Strip those lines.
	var text := FileAccess.get_file_as_string(path)
	var lines := text.split("\n")
	var kept := PackedStringArray()
	for line in lines:
		if not (line.begins_with("shader_parameter/") and line.ends_with("= null")):
			kept.append(line)
	var fa := FileAccess.open(path, FileAccess.WRITE)
	fa.store_string("\n".join(kept))
	fa.close()


func _shader_mat(shader_path: String, params := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(shader_path)
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m


# --- materials --------------------------------------------------------------

func _save_materials() -> void:
	_save(_shader_mat(D + "surfaces/wet_ground.gdshader"), D + "surfaces/wet_pavers.tres")
	_save(_shader_mat(D + "surfaces/wet_ground.gdshader", {
		"use_pavers": false, "puddle_coverage": 0.55, "grain_scale": 3.0,
		"color_a": Color(0.05, 0.05, 0.055), "color_b": Color(0.09, 0.085, 0.09),
	}), D + "surfaces/wet_asphalt.tres")
	_save(_shader_mat(D + "water/canal_water.gdshader"), D + "water/canal_water.tres")
	_save(_shader_mat(D + "surfaces/building_facade.gdshader"), D + "surfaces/building_facade.tres")
	_save(_shader_mat(D + "surfaces/building_facade.gdshader", {
		"ground_floor_height": 10000.0,
		"wall_color": Color(0.08, 0.085, 0.09), "wall_color_b": Color(0.12, 0.12, 0.11),
	}), D + "surfaces/wet_concrete.tres")


# --- environment ------------------------------------------------------------

func _save_environment() -> void:
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = load(D + "environment/night_sky.gdshader")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color = Color(0.16, 0.14, 0.26)
	env.ambient_light_sky_contribution = 0.4
	env.ambient_light_energy = 0.7
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY

	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.1
	env.tonemap_white = 6.0

	env.ssr_enabled = true
	env.ssr_max_steps = 64
	env.ssr_fade_in = 0.12
	env.ssr_fade_out = 2.0
	env.ssr_depth_tolerance = 0.4

	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.6

	env.glow_enabled = true
	env.glow_normalized = false
	for i in 7:
		env.set_glow_level(i, [0.0, 0.6, 0.9, 1.0, 0.8, 0.6, 0.0][i])
	env.glow_intensity = 0.7
	env.glow_strength = 1.0
	env.glow_bloom = 0.02
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.glow_hdr_threshold = 0.9
	env.glow_hdr_scale = 2.0

	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color(0.13, 0.1, 0.2)
	env.fog_light_energy = 1.0
	env.fog_density = 0.01
	env.fog_aerial_perspective = 0.25
	env.fog_sky_affect = 0.35

	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.025
	env.volumetric_fog_albedo = Color(0.75, 0.78, 0.9)
	env.volumetric_fog_emission = Color(0.012, 0.008, 0.02)
	env.volumetric_fog_anisotropy = 0.35
	env.volumetric_fog_length = 64.0
	env.volumetric_fog_detail_spread = 2.0
	env.volumetric_fog_ambient_inject = 0.15
	env.volumetric_fog_sky_affect = 0.25
	env.volumetric_fog_temporal_reprojection_enabled = true

	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.15
	_save(env, D + "environment/night_rain.tres")


func _own(n: Node, owner: Node) -> void:
	n.owner = owner
	for c in n.get_children():
		_own(c, owner)


func _pack(root: Node, path: String) -> void:
	var ps := PackedScene.new()
	var err := ps.pack(root)
	assert(err == OK)
	_save(ps, path)
	root.free()


func _save_rain() -> void:
	var root := Node3D.new()
	root.name = "Rain"
	root.set_script(load(D + "rain/rain_controller.gd"))

	var streaks := GPUParticles3D.new()
	streaks.name = "Streaks"
	streaks.amount = 9000
	streaks.lifetime = 1.3
	streaks.preprocess = 1.3
	streaks.fixed_fps = 60
	streaks.local_coords = false
	streaks.visibility_aabb = AABB(Vector3(-30, -40, -30), Vector3(60, 45, 60))
	streaks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(18, 1, 18)
	var fall := Vector3(1.4, -22.0, 0.5)
	pm.direction = fall.normalized()
	pm.spread = 1.5
	pm.initial_velocity_min = 21.0
	pm.initial_velocity_max = 23.5
	pm.gravity = Vector3.ZERO
	pm.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	pm.sub_emitter_mode = ParticleProcessMaterial.SUB_EMITTER_AT_COLLISION
	pm.sub_emitter_amount_at_collision = 1
	streaks.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	quad.material = _shader_mat(D + "rain/rain_streak.gdshader", {"fall_velocity": fall})
	streaks.draw_pass_1 = quad
	root.add_child(streaks)

	var splashes := GPUParticles3D.new()
	splashes.name = "Splashes"
	splashes.amount = 4000
	splashes.lifetime = 0.28
	splashes.fixed_fps = 60
	splashes.local_coords = false
	splashes.visibility_aabb = AABB(Vector3(-30, -40, -30), Vector3(60, 45, 60))
	splashes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sm := ParticleProcessMaterial.new()
	sm.direction = Vector3.UP
	sm.spread = 20.0
	sm.initial_velocity_min = 0.2
	sm.initial_velocity_max = 0.6
	sm.gravity = Vector3(0, -4.0, 0)
	splashes.process_material = sm
	var squad := QuadMesh.new()
	squad.size = Vector2(1, 1)
	squad.material = _shader_mat(D + "rain/rain_splash.gdshader")
	splashes.draw_pass_1 = squad
	root.add_child(splashes)
	streaks.sub_emitter = NodePath("../Splashes")

	var hf := GPUParticlesCollisionHeightField3D.new()
	hf.name = "HeightField"
	hf.size = Vector3(44, 60, 44)
	hf.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_256
	hf.update_mode = GPUParticlesCollisionHeightField3D.UPDATE_MODE_WHEN_MOVED
	root.add_child(hf)

	for c in root.get_children():
		c.owner = root
	_pack(root, D + "rain/rain.tscn")


func _save_env_scene() -> void:
	var root := Node3D.new()
	root.name = "NightRainEnvironment"
	root.set_script(load(D + "environment/night_rain_environment.gd"))

	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = load(D + "environment/night_rain.tres")
	root.add_child(we)

	var moon := DirectionalLight3D.new()
	moon.name = "Moon"
	moon.rotation_degrees = Vector3(-38, 35, 0)
	moon.light_color = Color(0.55, 0.62, 0.95)
	moon.light_energy = 0.22
	moon.shadow_enabled = true
	moon.light_volumetric_fog_energy = 0.4
	root.add_child(moon)

	var rain: Node = load(D + "rain/rain.tscn").instantiate()
	root.add_child(rain)

	we.owner = root
	moon.owner = root
	rain.owner = root
	_pack(root, D + "environment/night_rain_environment.tscn")


# --- test set ---------------------------------------------------------------

func _box(parent: Node, name: String, size: Vector3, pos: Vector3, mat: Material, shadows := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	if not shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _emissive(c: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	return m


func _flat(c: Color, rough := 0.6, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


func _node(parent: Node, name: String) -> Node3D:
	var n := Node3D.new()
	n.name = name
	parent.add_child(n)
	return n


const NEON := {
	"pink": Color(1.0, 0.12, 0.55),
	"cyan": Color(0.1, 0.85, 1.0),
	"amber": Color(1.0, 0.5, 0.08),
	"violet": Color(0.6, 0.25, 1.0),
	"green": Color(0.2, 1.0, 0.5),
	"red": Color(1.0, 0.08, 0.12),
}


func _sign(parent: Node, text: String, col: String, frame: String, pos: Vector3, rot_y: float, flicker := 1, size := 64) -> void:
	var s := Node3D.new()
	s.set_script(load(D + "neon/neon_sign.gd"))
	s.name = "Sign_" + text.replace("\n", "").replace(" ", "").replace("&", "")
	s.position = pos
	s.rotation.y = rot_y
	s.set("text", text)
	s.set("color", NEON[col])
	s.set("frame_color", NEON[frame])
	s.set("show_frame", frame != col)
	s.set("flicker", flicker)
	s.set("flicker_seed", _rng.randi_range(0, 100))
	s.set("font_size", size)
	parent.add_child(s)


func _save_main_scene() -> void:
	var root := Node3D.new()
	root.name = "LookdevRainNeon"
	root.set_script(load(D + "tools/lookdev_director.gd"))
	_root = root

	var env: Node = load(D + "environment/night_rain_environment.tscn").instantiate()
	root.add_child(env)

	var cam := Camera3D.new()
	cam.name = "Camera"
	cam.position = Vector3(0, 3.2, 9.5)
	cam.current = true
	cam.far = 400.0
	root.add_child(cam)

	var hud := CanvasLayer.new()
	hud.name = "HUD"
	var label := Label.new()
	label.name = "Label"
	label.position = Vector2(16, 12)
	label.add_theme_color_override("font_color", Color(0.8, 0.9, 1.0, 0.8))
	label.add_theme_font_size_override("font_size", 14)
	hud.add_child(label)
	root.add_child(hud)

	# Full-screen grade used by the art-direction mock-ups (hidden by default)
	var grade := CanvasLayer.new()
	grade.name = "Grade"
	grade.layer = -1
	var rect := ColorRect.new()
	rect.name = "Rect"
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.visible = false
	var gmat := ShaderMaterial.new()
	gmat.shader = load(D + "environment/grade_post.gdshader")
	rect.material = gmat
	grade.add_child(rect)
	root.add_child(grade)

	var set_root := _node(root, "Set")
	var pavers: Material = load(D + "surfaces/wet_pavers.tres")
	var concrete: Material = load(D + "surfaces/wet_concrete.tres")
	var facade: Material = load(D + "surfaces/building_facade.tres")
	var water: Material = load(D + "water/canal_water.tres")

	# Canal
	var canal := _node(set_root, "Canal")
	var wmi := MeshInstance3D.new()
	wmi.name = "Water"
	var plane := PlaneMesh.new()
	plane.size = Vector2(8.4, 140)
	plane.subdivide_width = 8
	plane.subdivide_depth = 140
	wmi.mesh = plane
	wmi.material_override = water
	wmi.position = Vector3(0, -0.6, -40)
	canal.add_child(wmi)
	for side: float in [-1.0, 1.0]:
		var tag := "L" if side < 0 else "R"
		_box(canal, "Walkway" + tag, Vector3(5, 3, 140), Vector3(side * 6.5, -1.5, -40), pavers)
		_box(canal, "Wall" + tag, Vector3(0.3, 3.2, 140), Vector3(side * 4.1, -1.45, -40), concrete)
		_box(canal, "Kerb" + tag, Vector3(0.45, 0.14, 140), Vector3(side * 4.2, 0.07, -40), concrete)

	# Buildings along both banks
	var blocks := _node(set_root, "Buildings")
	var signs := _node(set_root, "NeonSigns")
	var lights := _node(set_root, "Lights")
	var awning_mat := _flat(Color(0.05, 0.05, 0.06), 0.4, 0.5)
	var shop_mat := _shader_mat(D + "surfaces/shopfront.gdshader")
	for side: float in [-1.0, 1.0]:
		var z := 20.0
		var i := 0
		while z > -100.0:
			var w := _rng.randf_range(5.0, 10.0)
			var depth := _rng.randf_range(6.0, 9.0)
			var h := _rng.randf_range(7.0, 22.0) if z > -60.0 else _rng.randf_range(16.0, 40.0)
			var cz := z - w * 0.5
			var b := _box(blocks, "Block%s%d" % ["L" if side < 0 else "R", i],
					Vector3(depth, h, w), Vector3(side * (9.0 + depth * 0.5), h * 0.5, cz), facade)
			b.set_instance_shader_parameter(&"seed", _rng.randf() * 100.0)
			# rooftop clutter
			if _rng.randf() < 0.6:
				_box(blocks, "Roof%d_%d" % [side, i], Vector3(2, 1.2, 1.6),
						Vector3(side * (9.0 + depth * 0.5 + _rng.randf_range(-1, 1)), h + 0.6, cz), concrete)
			# shopfront + awning with a warm interior light
			if z > -60.0 and _rng.randf() < 0.7:
				var fx := side * 8.98
				var shop := MeshInstance3D.new()
				shop.name = "Shop%d_%d" % [side, i]
				var q := QuadMesh.new()
				q.size = Vector2(w * 0.6, 2.2)
				shop.mesh = q
				shop.material_override = shop_mat
				shop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				shop.position = Vector3(fx, 1.25, cz)
				shop.rotation.y = -side * PI * 0.5
				shop.set_instance_shader_parameter(&"seed", _rng.randf() * 10.0)
				blocks.add_child(shop)
				_box(blocks, "Awning%d_%d" % [side, i], Vector3(1.4, 0.08, w * 0.7), Vector3(side * 8.3, 2.7, cz), awning_mat)
				var strip_col: Color = NEON.values()[_rng.randi() % NEON.size()]
				_box(blocks, "AwningStrip%d_%d" % [side, i], Vector3(0.04, 0.04, w * 0.7),
						Vector3(side * 7.6, 2.66, cz), _emissive(strip_col, 6.0), false)
				var shop_light := OmniLight3D.new()
				shop_light.name = "ShopLight%d_%d" % [side, i]
				shop_light.light_color = Color(1.0, 0.62, 0.35)
				shop_light.light_energy = 1.2
				shop_light.omni_range = 5.0
				shop_light.position = Vector3(side * 7.8, 1.6, cz)
				lights.add_child(shop_light)
			z -= w + (_rng.randf_range(1.0, 3.0) if _rng.randf() < 0.35 else 0.0)
			i += 1

	# End-of-canal skyline and a big billboard
	_box(blocks, "TowerFar", Vector3(14, 70, 12), Vector3(-4, 35, -125), facade).set_instance_shader_parameter(&"seed", 4.2)
	_box(blocks, "TowerFar2", Vector3(12, 55, 12), Vector3(14, 27.5, -115), facade).set_instance_shader_parameter(&"seed", 9.1)
	_box(blocks, "Billboard", Vector3(10, 5, 0.2), Vector3(-4, 40, -118.8), _emissive(Color(1.0, 0.15, 0.5), 3.0), false)

	# Neon signs facing the canal (left bank faces +X, right bank faces -X)
	var L := PI * 0.5
	var R := -PI * 0.5
	_sign(signs, "TIDE BAR", "pink", "cyan", Vector3(-8.85, 4.6, -4.0), L)
	_sign(signs, "BAIT & TACKLE", "amber", "amber", Vector3(-8.85, 5.4, -16.5), L)
	_sign(signs, "NOODLES", "cyan", "pink", Vector3(8.85, 4.4, -9.0), R)
	_sign(signs, "LUCKY CATCH", "green", "violet", Vector3(8.85, 6.2, -24.0), R, 2)
	_sign(signs, "HOTEL", "red", "red", Vector3(-8.85, 11.0, -30.0), L, 1, 96)
	_sign(signs, "KARAOKE", "violet", "pink", Vector3(8.85, 8.0, -44.0), R)
	# Projecting vertical signs, facing down the canal toward the player
	_sign(signs, "B\nA\nI\nT", "cyan", "pink", Vector3(-8.0, 6.5, -1.0), 0.0, 1, 72)
	_sign(signs, "O\nP\nE\nN", "pink", "pink", Vector3(8.0, 5.5, -13.0), 0.0, 2, 64)
	_sign(signs, "R\nA\nM\nE\nN", "amber", "cyan", Vector3(-8.0, 7.5, -22.0), 0.0, 1, 72)
	_sign(signs, "2\n4\nH", "green", "green", Vector3(8.0, 6.5, -36.0), 0.0, 1, 72)

	# Footbridge
	var bridge := _node(set_root, "Bridge")
	_box(bridge, "Deck", Vector3(9.0, 0.5, 3.0), Vector3(0, 3.4, -30), concrete)
	_box(bridge, "RailN", Vector3(9.0, 0.9, 0.12), Vector3(0, 4.1, -28.6), concrete)
	_box(bridge, "RailS", Vector3(9.0, 0.9, 0.12), Vector3(0, 4.1, -31.4), concrete)
	_box(bridge, "UnderGlow", Vector3(8.6, 0.05, 0.08), Vector3(0, 3.12, -28.7), _emissive(NEON["cyan"], 8.0), false)
	_sign(bridge, "STATIC TIDE", "pink", "cyan", Vector3(0, 4.15, -28.5), 0.0, 1, 48)
	var bl := OmniLight3D.new()
	bl.name = "UnderBridgeLight"
	bl.light_color = NEON["cyan"]
	bl.light_energy = 2.0
	bl.omni_range = 6.0
	bl.light_volumetric_fog_energy = 2.0
	bl.position = Vector3(0, 2.6, -28.4)
	bridge.add_child(bl)

	# Street lamps: warm sodium pools on the wet walkways
	var post_mat := _flat(Color(0.04, 0.045, 0.05), 0.4, 0.7)
	var head_mat := _emissive(Color(1.0, 0.62, 0.3), 5.0)
	var lamps := _node(set_root, "StreetLamps")
	var n := 0
	for side: float in [-1.0, 1.0]:
		var lz := 6.0 if side < 0 else 0.0
		while lz > -60.0:
			var lamp := _node(lamps, "Lamp%d" % n)
			lamp.position = Vector3(side * 4.7, 0, lz)
			_box(lamp, "Post", Vector3(0.12, 4.4, 0.12), Vector3(0, 2.2, 0), post_mat)
			_box(lamp, "Arm", Vector3(0.9, 0.08, 0.08), Vector3(-side * 0.4, 4.35, 0), post_mat)
			_box(lamp, "Head", Vector3(0.4, 0.1, 0.25), Vector3(-side * 0.8, 4.27, 0), head_mat, false)
			var spot := SpotLight3D.new()
			spot.name = "Light"
			spot.light_color = Color(1.0, 0.62, 0.32)
			spot.light_energy = 6.0
			spot.spot_range = 9.0
			spot.spot_angle = 52.0
			spot.spot_attenuation = 1.2
			spot.light_volumetric_fog_energy = 1.2
			spot.shadow_enabled = n % 3 == 0
			spot.position = Vector3(-side * 0.8, 4.2, 0)
			spot.rotation_degrees = Vector3(-90, 0, 0)
			lamp.add_child(spot)
			lz -= 13.0
			n += 1

	# Placeholder barge with a cosy lantern (the core game supplies the real one)
	var barge := _node(set_root, "BargePlaceholder")
	barge.position = Vector3(0, -0.6, 2.0)
	_box(barge, "Hull", Vector3(2.2, 0.7, 5.0), Vector3(0, 0.15, 0), _flat(Color(0.45, 0.12, 0.08), 0.45))
	_box(barge, "Deck", Vector3(2.0, 0.06, 4.8), Vector3(0, 0.52, 0), _flat(Color(0.42, 0.3, 0.2), 0.35))
	_box(barge, "Cabin", Vector3(1.5, 1.1, 1.6), Vector3(0, 1.1, 1.3), _flat(Color(0.2, 0.42, 0.45), 0.4))
	_box(barge, "CabinRoof", Vector3(1.7, 0.08, 1.8), Vector3(0, 1.69, 1.3), _flat(Color(0.5, 0.48, 0.45), 0.25, 0.3))
	_box(barge, "StringLights", Vector3(0.03, 0.03, 3.0), Vector3(0, 1.75, -0.4), _emissive(Color(1.0, 0.75, 0.4), 6.0), false)
	_box(barge, "CabinWindow", Vector3(1.2, 0.35, 0.02), Vector3(0, 1.25, 0.49), _emissive(Color(1.0, 0.7, 0.4), 2.5), false)
	_box(barge, "Rod", Vector3(0.03, 0.03, 3.2), Vector3(0.9, 1.6, -2.6), post_mat).rotation_degrees = Vector3(25, 20, 0)
	var lantern_mesh := MeshInstance3D.new()
	lantern_mesh.name = "Lantern"
	var sph := SphereMesh.new()
	sph.radius = 0.1
	sph.height = 0.2
	sph.radial_segments = 8
	sph.rings = 4
	lantern_mesh.mesh = sph
	lantern_mesh.material_override = _emissive(Color(1.0, 0.65, 0.3), 8.0)
	lantern_mesh.position = Vector3(-0.7, 1.4, -1.6)
	barge.add_child(lantern_mesh)
	var lantern := OmniLight3D.new()
	lantern.name = "LanternLight"
	lantern.light_color = Color(1.0, 0.62, 0.3)
	lantern.light_energy = 1.6
	lantern.omni_range = 5.0
	lantern.light_volumetric_fog_energy = 1.5
	lantern.shadow_enabled = true
	var deck_light := OmniLight3D.new()
	deck_light.name = "DeckFill"
	deck_light.light_color = Color(1.0, 0.7, 0.45)
	deck_light.light_energy = 0.8
	deck_light.omni_range = 4.0
	deck_light.position = Vector3(0.6, 2.0, 3.2)
	barge.add_child(deck_light)
	lantern.position = Vector3(-0.7, 1.35, -1.6)
	barge.add_child(lantern)

	# Reflection probe so the water still reflects neon that SSR can't see
	var probe := ReflectionProbe.new()
	probe.name = "CanalReflections"
	probe.size = Vector3(20, 24, 100)
	probe.position = Vector3(0, 6, -25)
	probe.box_projection = true
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	set_root.add_child(probe)

	env.owner = root
	cam.owner = root
	_own(hud, root)
	_own(grade, root)
	_own(set_root, root)
	_pack(root, D + "lookdev_rain_neon.tscn")
