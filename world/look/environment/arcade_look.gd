extends RefCounted

static func strength(at: Vector3) -> float:
	var cut := Rect2(WardBuilder.CUT.x, WardBuilder.FRONT, WardBuilder.CUT.y - WardBuilder.CUT.x,
		WardBuilder.BASIN.position.y - WardBuilder.FRONT + 8.0)
	var point := Vector2(at.x, at.z)
	return maxf(_fade_from_edge(cut.grow(2.0), point), _fade_from_edge(WardBuilder.BASIN.grow(2.0), point))

static func _fade_from_edge(area: Rect2, point: Vector2) -> float:
	var inside := (point - area.get_center()).abs()
	var margin := area.size * 0.5 - inside
	return smoothstep(0.0, 7.0, minf(margin.x, margin.y))

static func apply(target: Environment, ward: Environment, weight: float, daylight: float) -> void:
	var night_weight := weight * lerpf(1.0, 0.35, daylight)
	target.ambient_light_color = ward.ambient_light_color.lerp(Color("#666d9e"), night_weight)
	target.ambient_light_energy = lerpf(ward.ambient_light_energy, 0.42, night_weight)
	target.ambient_light_sky_contribution = ward.ambient_light_sky_contribution * (1.0 - night_weight)
	target.tonemap_exposure = ward.tonemap_exposure
	target.background_energy_multiplier = ward.background_energy_multiplier
	target.fog_mode = Environment.FOG_MODE_DEPTH
	target.fog_light_color = ward.fog_light_color.lerp(Color("#161330"), night_weight)
	target.fog_density = lerpf(ward.fog_density, 0.85, night_weight)
	target.fog_depth_begin = lerpf(55.0, 12.0, night_weight)
	target.fog_depth_end = lerpf(145.0, 58.0, night_weight)
	target.fog_height_density = ward.fog_height_density * (1.0 - night_weight)
	target.fog_aerial_perspective = ward.fog_aerial_perspective * (1.0 - night_weight)
	target.volumetric_fog_density = ward.volumetric_fog_density * lerpf(1.0, 0.2, night_weight)
	target.volumetric_fog_albedo = ward.volumetric_fog_albedo
	target.volumetric_fog_emission = ward.volumetric_fog_emission
	target.glow_hdr_threshold = lerpf(ward.glow_hdr_threshold, 1.0, night_weight)
	target.glow_bloom = ward.glow_bloom * (1.0 - night_weight)
