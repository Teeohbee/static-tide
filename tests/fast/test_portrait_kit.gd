extends GdUnitTestSuite
# The regulars' portraits are shapes on a 100 x 100 grid, turned into draw commands for one of two looks: FILM for
# the dialogue box (their own colours, the film-title look) and FEED for a call on the relay (tones of one terminal colour
# with scanlines). Faces are flat planes with nothing drawn on them, and a speaking head nods.

const RECT := Rect2(10, 20, 132, 132)

func commands_of_kind(commands: Array, kind: String) -> Array:
	return commands.filter(func(command: Dictionary) -> bool: return command.kind == kind)

func test_the_three_regulars_have_portraits_and_the_machine_has_none() -> void:
	for who: String in ["rui", "hex", "marta"]:
		assert_bool(PortraitKit.has_portrait(who)).override_failure_message(who).is_true()
	assert_bool(PortraitKit.has_portrait("tidewarden")).is_false()
	assert_bool(PortraitKit.has_portrait("")).is_false()

func _every_portrait() -> Array:
	var all := PortraitKit.CAST.keys()
	for archetype: String in FigureKit.ARCHETYPES:
		all.append(PortraitKit.SILHOUETTE + archetype)
	return all

func test_every_shape_stays_on_its_grid() -> void:
	for who: String in _every_portrait():
		for point in PortraitKit.grid_points(who):
			assert_bool(Rect2(0, 0, 100, 100).has_point(point) or point.x == 100 or point.y == 100) \
				.override_failure_message("%s: %s" % [who, point]).is_true()

func test_a_portrait_fills_the_rect_it_is_given_and_no_more() -> void:
	var commands := PortraitKit.commands("rui", PortraitKit.Look.FILM, UiKit.AMBER, RECT, 0.0, false)
	assert_array(commands).is_not_empty()
	var inside := RECT.grow(0.5)
	for command: Dictionary in commands_of_kind(commands, "polygon"):
		for point: Vector2 in command.points:
			assert_bool(inside.has_point(point)).override_failure_message(str(point)).is_true()

func test_the_film_look_gives_them_their_own_skin_and_the_feed_look_does_not() -> void:
	for who: String in PortraitKit.CAST:
		var skin: Color = PortraitKit.CAST[who].palette.skin
		var film := PortraitKit.commands(who, PortraitKit.Look.FILM, UiKit.GREEN, RECT, 0.0, false)
		var feed := PortraitKit.commands(who, PortraitKit.Look.FEED, UiKit.GREEN, RECT, 0.0, false)
		assert_array(film.map(func(command: Dictionary) -> Color: return command.colour)).override_failure_message(who).contains([skin])
		assert_array(feed.map(func(command: Dictionary) -> Color: return command.colour)).override_failure_message(who).not_contains([skin])

func test_only_the_feed_look_has_scanlines() -> void:
	var film := PortraitKit.commands("marta", PortraitKit.Look.FILM, UiKit.PINK, RECT, 0.0, false)
	var feed := PortraitKit.commands("marta", PortraitKit.Look.FEED, UiKit.PINK, RECT, 0.0, false)
	assert_array(commands_of_kind(film, "scanline")).is_empty()
	assert_array(commands_of_kind(feed, "scanline")).is_not_empty()

func test_nothing_is_drawn_on_a_face_no_eyes_and_no_mouth() -> void:
	for who: String in _every_portrait():
		for time: float in [0.0, 0.05, 1.3]:
			for talking: bool in [false, true]:
				var drawn := PortraitKit.commands(who, PortraitKit.Look.FILM, UiKit.AMBER, RECT, time, talking)
				assert_array(commands_of_kind(drawn, "eye") + commands_of_kind(drawn, "mouth")).override_failure_message(who).is_empty()

func test_every_regulars_face_is_cut_into_planes_of_skin() -> void:
	for who: String in PortraitKit.CAST:
		var roles := PortraitKit.face_planes(PortraitKit.CAST[who]).map(func(plane: Array) -> String: return plane[0])
		for role: String in ["skin_shade", "skin_dark", "skin_light"]:
			assert_array(roles).override_failure_message("%s: %s" % [who, role]).contains([role])

func test_the_head_holds_still_until_they_talk_then_nods_and_the_body_stays_put() -> void:
	for time: float in [0.0, 0.1, 0.37, 1.2, 2.9]:
		assert_float(PortraitKit.nod(time, false)).is_equal(0.0)
	var talking_time := 0.2
	assert_float(PortraitKit.nod(talking_time, true)).is_greater(0.3)
	var quiet := PortraitKit.commands("rui", PortraitKit.Look.FILM, UiKit.AMBER, RECT, talking_time, false)
	var speaking := PortraitKit.commands("rui", PortraitKit.Look.FILM, UiKit.AMBER, RECT, talking_time, true)
	for i in quiet.size():
		if quiet[i].kind != "polygon":
			continue
		if quiet[i].head:
			assert_float(speaking[i].points[0].y).is_greater(quiet[i].points[0].y)
		else:
			assert_float(speaking[i].points[0].y).is_equal(quiet[i].points[0].y)

func test_dialogue_speakers_name_their_portraits() -> void:
	assert_str(UiKit.portrait_for("Auntie Rui")).is_equal("rui")
	assert_str(UiKit.portrait_for("Hex")).is_equal("hex")
	assert_str(UiKit.portrait_for("Marta")).is_equal("marta")
	assert_str(UiKit.portrait_for("TIDEWARDEN")).is_equal("")  # Keeps its mark: it's a machine
	assert_str(UiKit.portrait_for("Old Bo")).is_equal("bo")

func test_the_dialogue_box_shows_a_face_for_a_regular_and_a_mark_for_the_machine() -> void:
	var box: DialogueBox = auto_free(DialogueBox.new())
	add_child(box)
	box.play([{"who": "Auntie Rui", "text": "Sit, sit."}, {"who": "TIDEWARDEN", "text": "LOG 0412."},
		{"who": "Marta", "text": "work for you."}])
	assert_str(box.portrait_id).is_equal("rui")
	box.advance()  # Finish typing
	box.advance()
	assert_str(box.portrait_id).is_equal("")
	box.advance()
	box.advance()
	assert_str(box.portrait_id).is_equal("marta")

func test_a_relay_caller_shows_its_speakers_face() -> void:
	var deadcast_marta := RelayScripts.contact_display("marta")  # Real data, while the Deadcast placeholders load
	if not deadcast_marta.is_empty():
		assert_str(RelayView.portrait_for(deadcast_marta)).is_equal("marta")
	assert_str(RelayView.portrait_for({"caller_id": "M. VOSS", "speaker": "marta"})).is_equal("marta")
	assert_str(RelayView.portrait_for({"caller_id": "AXIOM CREDIT", "speaker": "axiom"})).is_equal("")
	assert_str(RelayView.portrait_for({"caller_id": "NOBODY"})).is_equal("")

func test_every_person_who_speaks_has_a_face_and_only_the_machine_keeps_a_mark() -> void:
	for who: String in UiKit.SPEAKERS:
		var face := UiKit.portrait_for(who)
		if who == "TIDEWARDEN":
			assert_str(face).is_equal("")
		else:
			assert_bool(PortraitKit.has_portrait(face)).override_failure_message(who).is_true()
	for id: String in Story.PASSERBY_NAMES:
		var speaker_name: String = Story.PASSERBY_NAMES[id]
		assert_bool(PortraitKit.has_portrait(UiKit.portrait_for(speaker_name))).override_failure_message(speaker_name).is_true()

func test_they_are_painted_in_what_their_models_wear() -> void:
	var worn := {
		"rui": {"accent": HarbourProps.CREAM, "scarf": HarbourProps.OXBLOOD}, "hex": {"accent": HarbourProps.HEX_GREEN},
		"yuki": {"cloth": HarbourLocals.BOTTLE, "accent": HarbourProps.MUSTARD}, "ines": {"cloth": HarbourProps.OXBLOOD},
		"sefa": {"cloth": HarbourProps.RUST}, "bo": {"hair": HarbourProps.GREY_HAIR}, "pell": {"accent": HarbourProps.RUST},
	}
	for who: String in worn:
		var film := PortraitKit.commands(who, PortraitKit.Look.FILM, UiKit.AMBER, RECT, 0.0, false)
		var colours := film.map(func(command: Dictionary) -> Color: return command.colour)
		for role: String in worn[who]:
			assert_that(PortraitKit.CAST[who].palette[role]).override_failure_message("%s %s" % [who, role]).is_equal(worn[who][role])
			assert_array(colours).override_failure_message("%s %s" % [who, role]).contains([worn[who][role]])

func test_the_feed_look_keeps_to_its_terminal_colour_whatever_the_palette() -> void:
	var feed := PortraitKit.commands("rui", PortraitKit.Look.FEED, UiKit.AMBER, RECT, 0.0, false)
	var drawn := feed.map(func(command: Dictionary) -> Color: return command.colour)
	for worn: Color in PortraitKit.CAST.rui.palette.values():
		assert_array(drawn).override_failure_message(str(worn)).not_contains([worn])

func test_each_build_of_stranger_has_its_own_silhouette() -> void:
	var heads := {}
	for archetype: String in FigureKit.ARCHETYPES:
		var who: String = PortraitKit.SILHOUETTE + archetype
		assert_bool(PortraitKit.has_portrait(who)).is_true()
		var head: Dictionary = PortraitKit.portrait(who).parts[-1][1]
		heads[archetype] = head.radius
	assert_float(heads.kid).is_greater(heads.slim)
	assert_bool(PortraitKit.has_portrait(PortraitKit.SILHOUETTE + "giant")).is_false()

func test_hats_and_hair_stand_apart_from_the_face_they_sit_on() -> void:
	for who: String in PortraitKit.CAST:
		var palette: Dictionary = PortraitKit.CAST[who].get("palette", {})
		var speaker_colour := UiKit.BONE
		for speaker_name: String in UiKit.SPEAKERS:
			if UiKit.SPEAKERS[speaker_name].get("portrait", "") == who:
				speaker_colour = UiKit.SPEAKERS[speaker_name].color
		for role: String in ["accent", "hair"]:
			var colour := PortraitKit.role_colour(role, PortraitKit.Look.FILM, speaker_colour, palette)
			assert_bool(colour.is_equal_approx(UiKit.BONE)).override_failure_message("%s %s" % [who, role]).is_false()
