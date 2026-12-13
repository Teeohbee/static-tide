extends GdUnitTestSuite
# The regulars' portraits are shapes on a 100 x 100 grid, turned into draw commands for one of two looks: FILM for
# the dialogue box (bone faces, the film-title look) and FEED for a call on the relay (tones of one terminal colour
# with scanlines). Mouths move while a line types and eyes blink now and then.

const RECT := Rect2(10, 20, 132, 132)

func commands_of_kind(commands: Array, kind: String) -> Array:
	return commands.filter(func(command): return command.kind == kind)

func test_the_three_regulars_have_portraits_and_the_machine_has_none() -> void:
	for who in ["rui", "hex", "marta"]:
		assert_bool(PortraitKit.has_portrait(who)).override_failure_message(who).is_true()
	assert_bool(PortraitKit.has_portrait("tidewarden")).is_false()
	assert_bool(PortraitKit.has_portrait("")).is_false()

func test_every_shape_stays_on_its_grid() -> void:
	for who in PortraitKit.CAST:
		for point in PortraitKit.grid_points(who):
			assert_bool(Rect2(0, 0, 100, 100).has_point(point) or point.x == 100 or point.y == 100) \
				.override_failure_message("%s: %s" % [who, point]).is_true()

func test_a_portrait_fills_the_rect_it_is_given_and_no_more() -> void:
	var commands := PortraitKit.commands("rui", PortraitKit.Look.FILM, UiKit.AMBER, RECT, 0.0, false)
	assert_array(commands).is_not_empty()
	var inside := RECT.grow(0.5)
	for command in commands_of_kind(commands, "polygon"):
		for point: Vector2 in command.points:
			assert_bool(inside.has_point(point)).override_failure_message(str(point)).is_true()

func test_the_film_look_gives_bone_faces_and_the_feed_look_does_not() -> void:
	var film := PortraitKit.commands("hex", PortraitKit.Look.FILM, UiKit.GREEN, RECT, 0.0, false)
	var feed := PortraitKit.commands("hex", PortraitKit.Look.FEED, UiKit.GREEN, RECT, 0.0, false)
	var film_colours := film.map(func(command): return command.colour)
	var feed_colours := feed.map(func(command): return command.colour)
	assert_array(film_colours).contains([UiKit.BONE])
	assert_array(feed_colours).not_contains([UiKit.BONE])

func test_only_the_feed_look_has_scanlines() -> void:
	var film := PortraitKit.commands("marta", PortraitKit.Look.FILM, UiKit.PINK, RECT, 0.0, false)
	var feed := PortraitKit.commands("marta", PortraitKit.Look.FEED, UiKit.PINK, RECT, 0.0, false)
	assert_array(commands_of_kind(film, "scanline")).is_empty()
	assert_array(commands_of_kind(feed, "scanline")).is_not_empty()

func test_the_mouth_stays_shut_until_they_talk() -> void:
	for time in [0.0, 0.1, 0.37, 1.2, 2.9]:
		assert_float(PortraitKit.mouth_open(time, false)).is_equal(0.0)
	var opened := [0.0, 0.1, 0.37, 1.2, 2.9].map(func(time): return PortraitKit.mouth_open(time, true))
	assert_float(opened.max()).is_greater(0.3)
	for amount in opened:
		assert_float(amount).is_between(0.0, 1.0)

func test_eyes_blink_briefly_every_few_seconds() -> void:
	assert_bool(PortraitKit.is_blinking(0.05)).is_true()
	assert_bool(PortraitKit.is_blinking(1.0)).is_false()
	assert_bool(PortraitKit.is_blinking(PortraitKit.BLINK_EVERY + 0.05)).is_true()

func test_a_talking_mouth_is_taller_than_a_shut_one() -> void:
	var talking_time := 0.1
	assert_float(PortraitKit.mouth_open(talking_time, true)).is_greater(0.0)
	var shut := commands_of_kind(PortraitKit.commands("rui", PortraitKit.Look.FILM, UiKit.AMBER, RECT, talking_time, false), "mouth")
	var open := commands_of_kind(PortraitKit.commands("rui", PortraitKit.Look.FILM, UiKit.AMBER, RECT, talking_time, true), "mouth")
	assert_float(open[0].rect.size.y).is_greater(shut[0].rect.size.y)

func test_dialogue_speakers_name_their_portraits() -> void:
	assert_str(UiKit.portrait_for("Auntie Rui")).is_equal("rui")
	assert_str(UiKit.portrait_for("Hex")).is_equal("hex")
	assert_str(UiKit.portrait_for("Marta")).is_equal("marta")
	assert_str(UiKit.portrait_for("TIDEWARDEN")).is_equal("")  # Keeps its mark: it's a machine
	assert_str(UiKit.portrait_for("Old Bo")).is_equal("")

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
