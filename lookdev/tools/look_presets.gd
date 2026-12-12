class_name LookPresets
## Art-direction mock-ups: restyles the look-dev scene at runtime so very
## different directions can be compared from the same set.
##   ... -- --capture=/tmp/shots --look=retro|anime|noir


static func apply(look: String, root: Node3D, env_node: NightRainEnvironment, grade: ColorRect) -> void:
	var env: Environment = env_node.get_node("WorldEnvironment").environment
	var moon: DirectionalLight3D = env_node.get_node("Moon")
	var sky: ShaderMaterial = env.sky.sky_material
	var gm := grade.material as ShaderMaterial
	var facade: ShaderMaterial = load("res://world/look/surfaces/building_facade.tres")
	grade.visible = true
	var palette: Array = []
	var lamp_color := Color(1.0, 0.62, 0.32)
	var lamp_energy := 6.0
	match look:
		"graded", "retro_graded":
			# Default look: deep blacks, pink and cyan dominant, teal shadows, film vignette.
			env.ambient_light_energy = 0.85
			env.tonemap_exposure = 1.25
			env.fog_light_color = Color(0.1, 0.1, 0.2)
			env.adjustment_saturation = 1.1
			sky.set_shader_parameter("city_glow_color", Color(0.9, 0.15, 0.5))
			sky.set_shader_parameter("city_glow_color_b", Color(0.1, 0.55, 0.75))
			gm.set_shader_parameter("mode", 1 if look == "retro_graded" else 0)
			gm.set_shader_parameter("pixel_height", 270.0)
			gm.set_shader_parameter("levels", 12.0)
			gm.set_shader_parameter("contrast", 1.08)
			gm.set_shader_parameter("saturation", 1.05)
			gm.set_shader_parameter("shadow_tint", Color(0.0, 0.012, 0.03))
			gm.set_shader_parameter("highlight_tint", Color(1.0, 0.98, 0.97))
			gm.set_shader_parameter("vignette", 0.35)
			gm.set_shader_parameter("grain", 0.025)
			return
		"retro":
			# Low-res late-90s: chunky pixels, dithered banding, thick coloured fog, loud neon.
			env_node.rain = 0.8
			env.ssao_enabled = false
			env.tonemap_exposure = 1.5
			env.fog_light_color = Color(0.25, 0.08, 0.3)
			env.fog_density = 0.02
			env.volumetric_fog_density = 0.015
			env.volumetric_fog_emission = Color(0.05, 0.01, 0.06)
			env.glow_intensity = 0.7
			env.ambient_light_color = Color(0.3, 0.15, 0.4)
			env.ambient_light_energy = 1.2
			sky.set_shader_parameter("horizon_color", Color(0.35, 0.08, 0.35))
			palette = [Color(1.0, 0.1, 0.6), Color(0.1, 1.0, 0.9), Color(1.0, 0.85, 0.1), Color(0.5, 0.3, 1.0)]
			gm.set_shader_parameter("mode", 1)
			gm.set_shader_parameter("pixel_height", 240.0)
			gm.set_shader_parameter("levels", 7.0)
			gm.set_shader_parameter("saturation", 1.25)
			gm.set_shader_parameter("vignette", 0.25)
		"anime":
			# Cel-shaded anime: flat colour bands, ink lines, blood-red and cyan, hard bloom.
			env_node.rain = 0.6
			env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
			env.tonemap_exposure = 1.15
			env.volumetric_fog_enabled = false
			env.ambient_light_color = Color(0.12, 0.14, 0.3)
			env.ambient_light_energy = 1.4
			env.fog_light_color = Color(0.08, 0.1, 0.22)
			env.fog_density = 0.012
			env.glow_bloom = 0.0
			env.glow_intensity = 1.4
			env.glow_hdr_threshold = 1.2
			sky.set_shader_parameter("horizon_color", Color(0.25, 0.05, 0.1))
			sky.set_shader_parameter("city_glow_color", Color(1.0, 0.1, 0.15))
			moon.light_energy = 0.7
			moon.light_color = Color(0.5, 0.7, 1.0)
			palette = [Color(1.0, 0.05, 0.1), Color(0.0, 0.9, 1.0), Color(1.0, 0.95, 0.9), Color(1.0, 0.4, 0.0)]
			lamp_color = Color(0.6, 0.85, 1.0)
			lamp_energy = 8.0
			facade.set_shader_parameter("wall_color", Color(0.18, 0.2, 0.32))
			facade.set_shader_parameter("wall_color_b", Color(0.22, 0.22, 0.36))
			gm.set_shader_parameter("mode", 2)
			gm.set_shader_parameter("levels", 4.0)
			gm.set_shader_parameter("saturation", 1.35)
			gm.set_shader_parameter("contrast", 1.1)
			gm.set_shader_parameter("vignette", 0.2)
		"noir":
			# Painterly neo-noir: thick haze, teal shadows, amber and magenta highlights,
			# brush-stroke filter, grain and a widescreen crop.
			env_node.rain = 1.0
			env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
			env.tonemap_exposure = 1.35
			env.fog_light_color = Color(0.1, 0.16, 0.18)
			env.fog_density = 0.018
			env.volumetric_fog_density = 0.035
			env.volumetric_fog_albedo = Color(0.9, 0.95, 1.0)
			env.volumetric_fog_anisotropy = 0.6
			env.glow_bloom = 0.06
			env.glow_intensity = 0.9
			env.ambient_light_color = Color(0.1, 0.2, 0.22)
			sky.set_shader_parameter("horizon_color", Color(0.25, 0.15, 0.1))
			sky.set_shader_parameter("city_glow_color", Color(1.0, 0.5, 0.2))
			sky.set_shader_parameter("city_glow_color_b", Color(0.2, 0.6, 0.7))
			moon.light_energy = 0.4
			palette = [Color(1.0, 0.5, 0.1), Color(1.0, 0.15, 0.5), Color(0.2, 0.9, 0.9)]
			lamp_color = Color(1.0, 0.55, 0.2)
			lamp_energy = 9.0
			gm.set_shader_parameter("mode", 3)
			gm.set_shader_parameter("paint_radius", 3.0)
			gm.set_shader_parameter("shadow_tint", Color(0.0, 0.05, 0.07))
			gm.set_shader_parameter("highlight_tint", Color(1.05, 0.95, 0.85))
			gm.set_shader_parameter("contrast", 1.15)
			gm.set_shader_parameter("vignette", 0.5)
			gm.set_shader_parameter("grain", 0.05)
			gm.set_shader_parameter("letterbox", 0.11)
		_:
			grade.visible = false
			return

	var i := 0
	for s in root.find_children("*", "Node3D", true, false):
		if s is NeonSign:
			s.color = palette[i % palette.size()]
			s.frame_color = palette[(i + 1) % palette.size()]
			if look == "retro":
				s.glow_energy = 5.0
			i += 1
	if look == "anime" or look == "noir":
		for s in root.find_children("*", "Node3D", true, false):
			if s is NeonSign:
				s.fog_halo = 0.0 if look == "anime" else 1.0
	for l in root.find_children("*", "SpotLight3D", true, false):
		l.light_color = lamp_color
		l.light_energy = lamp_energy
