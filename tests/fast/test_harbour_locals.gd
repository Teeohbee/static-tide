extends GdUnitTestSuite
# Everyone the ward knows by name has a body of their own, on the cast's shared skeleton

const EVERYONE := ["rui", "hex", "courier", "watcher", "bo", "yuki", "regular"]
const TRIANGLES := 2000  # The heaviest of the eight has 1,793, and clothes and props come on top

func _play(id: String) -> Node3D:
	var figure: Node3D = auto_free(HarbourCast.play(id))
	add_child(figure)
	return figure

func _everybody() -> Dictionary:
	var figures := {"the player": auto_free(HarbourCast.fisher())}
	add_child(figures["the player"])
	for id: String in EVERYONE:
		figures[id] = _play(id)
	return figures

func _body(figure: Node3D) -> MeshInstance3D:
	return figure.find_children("*_Body", "MeshInstance3D", true, false)[0]

func _triangles(figure: Node3D) -> int:
	var corners := 0
	for piece: MeshInstance3D in figure.find_children("*", "MeshInstance3D", true, false):
		if piece.visible:
			corners += piece.mesh.get_faces().size()
	return roundi(corners / 3.0)

func test_no_two_of_them_share_a_model() -> void:
	var bodies := {}
	for id: String in EVERYONE:
		bodies[_body(_play(id)).name] = true
	bodies[_body(auto_free(HarbourCast.fisher())).name] = true
	assert_int(bodies.size()).is_equal(EVERYONE.size() + 1)

func test_they_all_have_the_same_bones() -> void:
	var cast := HarbourFigure.skeleton_of(_play("rui"))
	for id: String in EVERYONE:
		var skeleton := HarbourFigure.skeleton_of(_play(id))
		assert_int(skeleton.get_bone_count()).override_failure_message(id).is_equal(cast.get_bone_count())
		for bone: int in cast.get_bone_count():
			assert_int(skeleton.find_bone(cast.get_bone_name(bone))).override_failure_message("%s %s" % [id, cast.get_bone_name(bone)]).is_not_equal(-1)

func test_nobody_costs_more_than_the_model_cast() -> void:
	var figures := _everybody()
	for who: String in figures:
		var triangles := _triangles(figures[who])
		assert_int(triangles).override_failure_message("%s: %d" % [who, triangles]).is_between(700, TRIANGLES + 400)

func test_everybody_wears_the_harbour_pin_on_the_front() -> void:
	var everybody := {"the player": HarbourCast.fisher()}
	for id: String in EVERYONE:
		everybody[id] = HarbourCast.play(id)
	for spot: Array in WardPlaces.bystanders():
		everybody["%s %d" % [spot[0], spot[1]]] = HarbourCast.bystander(spot[0], spot[1])
	for who: String in everybody:
		var figure: Node3D = auto_free(everybody[who])
		add_child(figure)
		var pins := figure.find_children("Pin", "MeshInstance3D", true, false)
		assert_int(pins.size()).override_failure_message(who).is_equal(1)
		assert_float((pins[0] as Node3D).global_position.z).override_failure_message(who).is_less(-0.05)

func test_what_the_rebuilt_ones_hold_is_in_their_hands() -> void:
	for held: Array in [["watcher", "r", Vector3(0.056, 1.224, -0.275)], ["yuki", "l", Vector3(-0.081, 0.9785, -0.2565)], ["regular", "l", Vector3(-0.09, 0.94, -0.36)]]:
		var figure := _play(held[0])
		assert_float(HarbourFigure.held_at(figure, held[1]).distance_to(held[2])).override_failure_message(held[0]).is_less(0.02)

func test_sefa_sits_with_his_feet_off_the_seat_and_above_the_floor() -> void:
	var figure := _play("regular")
	var segs: Dictionary = figure.get_meta("segments")
	for side: String in ["l", "r"]:
		var shin: Node3D = segs["shin_" + side]
		var foot := FigurePose.in_figure(figure, shin) * (shin.get_meta("tip") as Vector3)
		assert_float(foot.y).is_between(0.05, 0.45)
		assert_float(foot.z).is_less(-0.2)

func test_sefas_knees_clear_the_counter() -> void:
	const KNEE := 0.055
	var figure := _play("regular")
	var segs: Dictionary = figure.get_meta("segments")
	var counter := WardShop.REGULAR.z - (WardShop.COUNTER_Z + WardShop.COUNTER_REACH)
	for side: String in ["l", "r"]:
		var knee := FigurePose.in_figure(figure, segs["shin_" + side]).origin
		assert_float(-knee.z + KNEE).is_less(counter)

func test_everybodys_joints_are_where_a_bodys_are() -> void:
	var figures := _everybody()
	figures.erase("regular")  # Seated
	for who: String in figures:
		var segs: Dictionary = figures[who].get_meta("segments")
		var joint := func(seg: String) -> Vector3: return FigurePose.in_figure(figures[who], segs[seg]).origin
		assert_float(joint.call("shin_l").y).override_failure_message(who).is_between(0.4, 0.6)
		assert_float(joint.call("thigh_l").y).override_failure_message(who).is_greater(joint.call("shin_l").y + 0.3)
		assert_float(joint.call("upper_arm_r").y).override_failure_message(who).is_greater(joint.call("forearm_r").y + 0.1)
		assert_float(joint.call("upper_arm_r").x).override_failure_message(who).is_greater(0.1)
		assert_float(joint.call("upper_arm_l").x).override_failure_message(who).is_less(-0.1)
		assert_float(joint.call("head").y).override_failure_message(who).is_greater(joint.call("upper_arm_r").y)

func test_they_stand_at_their_own_heights() -> void:
	var tall := {}
	for id: String in ["yuki", "rui", "hex", "courier"]:
		tall[id] = HarbourFigure.skeleton_of(_play(id)).get_bone_global_rest(HarbourFigure.skeleton_of(_play(id)).find_bone("Head")).origin.y
	assert_float(tall.rui).override_failure_message(str(tall)).is_greater(tall.yuki + 0.02)
	assert_float(tall.hex).override_failure_message(str(tall)).is_greater(tall.rui + 0.02)
	assert_float(tall.courier).override_failure_message(str(tall)).is_greater(tall.hex + 0.02)

func test_each_has_what_you_would_know_them_by() -> void:
	var known_by := {"the player": ["Scarf"], "rui": ["Ladle", "ApronBib", "ApronSkirt"], "hex": ["VisorBand", "VisorLens"], "courier": ["Strap", "Satchel", "Cap"],
		"watcher": ["Shades", "Binoculars"], "bo": ["Radio"], "yuki": ["Scarf", "FeedTin"], "regular": ["Hat", "Bowl", "Chopsticks"]}
	var figures := _everybody()
	for who: String in known_by:
		var showing: Array = (figures[who] as Node3D).find_children("*", "MeshInstance3D", true, false) \
			.filter(func(piece: MeshInstance3D) -> bool: return piece.is_visible_in_tree()).map(func(piece: MeshInstance3D) -> String: return piece.name)
		assert_array(showing).override_failure_message("%s: %s" % [who, showing]).contains(known_by[who])
		for put_away: String in ["TrawlerBoss_GaffHook", "NeonAngler_FibreRod"]:
			assert_array(showing).override_failure_message(who).not_contains([put_away])

func test_the_player_wears_a_mustard_jacket_and_a_teal_scarf() -> void:
	var fisher: Node3D = auto_free(HarbourCast.fisher())
	var body := _body(fisher)
	var dyes := range(body.mesh.get_surface_count()).map(func(i: int) -> Variant: return (body.get_active_material(i) as ShaderMaterial).get_shader_parameter(&"dye"))
	var mustard := HarbourProps.MUSTARD
	assert_array(dyes).contains([Vector4(mustard.r, mustard.g, mustard.b, 1.0)])
	var scarf: MeshInstance3D = fisher.find_children("Scarf", "MeshInstance3D", true, false)[0]
	for colour: Color in scarf.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]:
		assert_float(colour.g).is_greater(colour.r + 0.1)

func test_nothing_is_painted_on_the_faces_cut_here_but_skin() -> void:
	var skins := {"watcher": HarbourLocals.INES_SKIN, "yuki": HarbourLocals.YUKI_SKIN, "regular": HarbourLocals.SEFA_SKIN}
	for id: String in skins:
		var figure := _play(id)
		var skeleton := HarbourFigure.skeleton_of(figure)
		var neck := skeleton.get_bone_global_rest(skeleton.find_bone("Head")).origin.y
		var skin: Color = skins[id]
		var seen := 0
		var mesh := _body(figure).mesh
		for surface: int in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(surface)
			for i: int in (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
				var p: Vector3 = arrays[Mesh.ARRAY_VERTEX][i]
				if p.y < neck + 0.02 or p.y > neck + 0.1 or p.z < 0.06 or absf(p.x) > 0.05:
					continue
				var paint: Color = (arrays[Mesh.ARRAY_COLOR][i] as Color).linear_to_srgb()
				assert_float(paint.r / skin.r).override_failure_message("%s %s %s" % [id, p, paint]).is_between(0.7, 1.05)
				assert_float(paint.g / paint.r).override_failure_message("%s %s %s" % [id, p, paint]).is_equal_approx(skin.g / skin.r, 0.06)
				seen += 1
		assert_int(seen).override_failure_message(id).is_greater(12)
