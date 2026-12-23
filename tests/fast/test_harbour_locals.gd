extends GdUnitTestSuite
# Everyone the ward knows by name has a body of their own, on the cast's shared skeleton

const EVERYONE := ["rui", "hex", "courier", "watcher", "bo", "yuki", "regular"]
const TRIANGLES := 2000  # The heaviest of the eight has 1,793, and clothes and props come on top

func _play(id: String) -> Node3D:
	var figure: Node3D = auto_free(HarbourCast.play(id))
	add_child(figure)
	return figure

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
	for id: String in EVERYONE:
		var triangles := _triangles(_play(id))
		assert_int(triangles).override_failure_message("%s: %d" % [id, triangles]).is_between(700, TRIANGLES + 400)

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
