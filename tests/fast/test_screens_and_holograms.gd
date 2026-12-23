extends GameSuite
# The ward has adverts on its screens and a hologram over each district, all cheap enough for the Deck

@warning_ignore("unused_parameter")
func before(do_skip := true, skip_reason := "The old world's look; the game now runs in world_v2") -> void:
	pass

const SCREEN_BUDGET := 30  # Unshaded quads; each is one draw call

var ward: Variant

func before_test() -> void:
	super()
	ward = auto_free(load("res://world/ward.tscn").instantiate())
	add_child(ward)

func _holograms() -> Array:
	return ward.find_children("*", "Hologram", true, false)

func test_each_district_has_its_hologram() -> void:
	var names := _holograms().map(func(h: Hologram) -> StringName: return h.name)
	for want: String in ["KoiHologram", "NoodleHologram", "TidewardenHologram"]:
		assert_array(names).contains([want])

func test_the_holograms_hang_over_their_districts() -> void:
	var at := {}
	for h: Hologram in _holograms():
		at[h.name] = h.global_position
	assert_float(Vector2(at.KoiHologram.x, at.KoiHologram.z).distance_to(Vector2(-4, -9))).is_less(4.0)
	assert_float(Vector2(at.NoodleHologram.x, at.NoodleHologram.z).distance_to(Vector2(WardBuilder.LOCALS.rui.x, WardBuilder.LOCALS.rui.z))).is_less(6.0)
	assert_float(at.TidewardenHologram.x).is_greater(WardBuilder.SPOTS.floodgate.x - 10.0)
	for h: Hologram in _holograms():
		assert_float(h.global_position.y).is_greater(4.0)

func test_screens_and_holograms_cast_no_shadows_and_stay_in_budget() -> void:
	var screens: Variant = ward.find_children("*", "AdvertScreen", true, false)
	assert_int(screens.size()).is_between(10, SCREEN_BUDGET)
	for g: GeometryInstance3D in screens + _holograms():
		assert_int(g.cast_shadow).is_equal(GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		assert_float(g.visibility_range_end).is_greater(0.0)

func test_neighbouring_screens_do_not_show_the_same_advert_in_step() -> void:
	var seeds: Variant = ward.find_children("*", "AdvertScreen", true, false).map(func(s: AdvertScreen) -> int: return s.advert_seed)
	var unique := {}
	for s: int in seeds:
		unique[s] = true
	@warning_ignore("integer_division")
	assert_int(unique.size()).is_greater(seeds.size() / 2)

func test_a_hologram_is_culled_against_its_whole_turn() -> void:
	for h: Hologram in _holograms():
		var shape := h.mesh.get_aabb()
		var turned := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO) * shape
		assert_bool(h.custom_aabb.encloses(shape)).override_failure_message(h.name).is_true()
		assert_bool(h.custom_aabb.encloses(turned)).override_failure_message(h.name).is_true()

func test_some_arcade_cabinets_are_dying() -> void:
	var levels: Variant = ward.find_children("*", "AdvertScreen", true, false).map(func(s: AdvertScreen) -> float: return s.get_instance_shader_parameter(&"level"))
	assert_int(levels.filter(func(l: float) -> bool: return l < 0.5).size()).is_greater_equal(3)
