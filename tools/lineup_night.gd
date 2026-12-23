class_name LineupNight
extends RefCounted
# The plain night the figure and fish line-ups are lit in

static func environment() -> WorldEnvironment:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.03, 0.025, 0.06)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.16, 0.14, 0.26)
	e.ambient_light_energy = 0.7
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 1.1
	e.tonemap_white = 6.0
	e.glow_enabled = true
	e.glow_hdr_threshold = 1.2
	var night := WorldEnvironment.new()
	night.environment = e
	return night

static func concrete() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.3, 0.3, 0.33)
	m.roughness = 0.6
	return m
