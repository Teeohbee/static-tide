extends SceneTree
## Generates the look-dev resources and scenes. Re-run after changing this file:
##   godot --headless --path . -s res://lookdev/tools/build_lookdev.gd
## The generated .tscn/.tres files are committed, so you only need this to
## regenerate the test set from scratch; hand edits in the editor are fine too.

const D := "res://lookdev/"
const K := "res://world/look/"  # The look kit the game uses: environment, rain, surfaces, water, neon, props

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
	for k: String in params:
		m.set_shader_parameter(k, params[k])
	return m


# --- materials --------------------------------------------------------------

func _save_materials() -> void:
	_save(_shader_mat(K + "surfaces/wet_ground.gdshader", {
		"wet_roughness": 0.18, "puddle_coverage": 0.55,
	}), K + "surfaces/wet_pavers.tres")
	_save(_shader_mat(K + "surfaces/wet_ground.gdshader", {
		"use_pavers": false, "puddle_coverage": 0.55, "grain_scale": 3.0,
		"color_a": Color(0.05, 0.05, 0.055), "color_b": Color(0.09, 0.085, 0.09),
	}), K + "surfaces/wet_asphalt.tres")
	_save(_shader_mat(K + "water/canal_water.gdshader"), K + "water/canal_water.tres")
	_save(_shader_mat(K + "surfaces/building_facade.gdshader"), K + "surfaces/building_facade.tres")
	_save(_shader_mat(K + "surfaces/building_facade.gdshader", {
		"ground_floor_height": 10000.0,
		"wall_color": Color(0.08, 0.085, 0.09), "wall_color_b": Color(0.12, 0.12, 0.11),
	}), K + "surfaces/wet_concrete.tres")


# --- environment ------------------------------------------------------------

func _save_environment() -> void:
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = load(K + "environment/night_sky.gdshader")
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
	_save(env, K + "environment/night_rain.tres")


func _own(n: Node, owner: Node) -> void:
	n.owner = owner
	for c in n.get_children():
		_own(c, owner)


func _pack(scene_root: Node, path: String) -> void:
	var ps := PackedScene.new()
	var err := ps.pack(scene_root)
	assert(err == OK)
	_save(ps, path)
	scene_root.free()


func _save_rain() -> void:
	var scene_root := Node3D.new()
	scene_root.name = "Rain"
	scene_root.set_script(load(K + "rain/rain_controller.gd"))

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
	quad.material = _shader_mat(K + "rain/rain_streak.gdshader", {"fall_velocity": fall})
	streaks.draw_pass_1 = quad
	scene_root.add_child(streaks)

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
	squad.material = _shader_mat(K + "rain/rain_splash.gdshader")
	splashes.draw_pass_1 = squad
	scene_root.add_child(splashes)
	streaks.sub_emitter = NodePath("../Splashes")

	var hf := GPUParticlesCollisionHeightField3D.new()
	hf.name = "HeightField"
	hf.size = Vector3(44, 60, 44)
	hf.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_256
	hf.update_mode = GPUParticlesCollisionHeightField3D.UPDATE_MODE_WHEN_MOVED
	scene_root.add_child(hf)

	for c in scene_root.get_children():
		c.owner = scene_root
	_pack(scene_root, K + "rain/rain.tscn")


func _save_env_scene() -> void:
	var scene_root := Node3D.new()
	scene_root.name = "NightRainEnvironment"
	scene_root.set_script(load(K + "environment/night_rain_environment.gd"))

	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = load(K + "environment/night_rain.tres")
	scene_root.add_child(we)

	var moon := DirectionalLight3D.new()
	moon.name = "Moon"
	moon.rotation_degrees = Vector3(-38, 35, 0)
	moon.light_color = Color(0.55, 0.62, 0.95)
	moon.light_energy = 0.22
	moon.shadow_enabled = true
	moon.light_volumetric_fog_energy = 0.4
	scene_root.add_child(moon)

	var rain: Node = load(K + "rain/rain.tscn").instantiate()
	scene_root.add_child(rain)

	we.owner = scene_root
	moon.owner = scene_root
	rain.owner = scene_root
	_pack(scene_root, K + "environment/night_rain_environment.tscn")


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
	s.set_script(load(K + "neon/neon_sign.gd"))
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
	var scene_root := Node3D.new()
	scene_root.name = "LookdevRainNeon"
	scene_root.set_script(load(D + "tools/lookdev_director.gd"))
	_root = scene_root

	var env: Node = load(K + "environment/night_rain_environment.tscn").instantiate()
	scene_root.add_child(env)

	var cam := Camera3D.new()
	cam.name = "Camera"
	cam.position = Vector3(0, 3.2, 9.5)
	cam.current = true
	cam.far = 400.0
	scene_root.add_child(cam)

	var hud := CanvasLayer.new()
	hud.name = "HUD"
	var label := Label.new()
	label.name = "Label"
	label.position = Vector2(16, 12)
	label.add_theme_color_override("font_color", Color(0.8, 0.9, 1.0, 0.8))
	label.add_theme_font_size_override("font_size", 14)
	hud.add_child(label)
	scene_root.add_child(hud)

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
	gmat.shader = load(K + "environment/grade_post.gdshader")
	rect.material = gmat
	grade.add_child(rect)
	scene_root.add_child(grade)

	# The set is generated in code when the scene loads (props/lookdev_set.gd).
	var set_root := Node3D.new()
	set_root.name = "Set"
	set_root.set_script(load(D + "props/lookdev_set.gd"))
	scene_root.add_child(set_root)

	env.owner = scene_root
	cam.owner = scene_root
	_own(hud, scene_root)
	_own(grade, scene_root)
	set_root.owner = scene_root
	_pack(scene_root, D + "lookdev_rain_neon.tscn")
