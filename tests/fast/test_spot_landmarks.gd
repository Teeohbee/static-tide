extends GameSuite
# The things on the water that mark the fishing spots: that they never keep the barge, the float or the koi from the spot

const KOI_REACH := 3.0  # They circle 2.5 m out, side on
const GIRTH := 1.1  # The widest landmark, from its middle

var ward: Ward

func before_test() -> void:
	super()
	ward = auto_free(load("res://world/ward.tscn").instantiate())
	add_child(ward)
	ward._start_game(true)

func test_the_spot_is_offered_within_its_ring_and_no_further() -> void:
	for spot: String in WardPlaces.SPOTS:
		for way: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
			ward.barge.position = WardPlaces.SPOTS[spot] + way * 3.9
			assert_str(ward.nearest_spot()).is_equal(spot)
			ward.barge.position = WardPlaces.SPOTS[spot] + way * 4.1
			assert_str(ward.nearest_spot()).is_not_equal(spot)

func test_a_tug_lies_easy_at_every_spot_whichever_way_it_points() -> void:
	for spot: String in WardPlaces.SPOTS:
		for quarter in 8:
			var room := WardPlaces.hull_clearance(WardPlaces.SPOTS[spot], quarter * TAU / 8.0)
			assert_float(room).override_failure_message("%s, heading %d/8" % [spot, quarter]).is_greater(-1.0)

func test_the_barge_stops_short_of_the_landmarks() -> void:
	for spot: String in WardPlaces.LANDMARKS:
		assert_bool(WardPlaces.in_water(WardPlaces.LANDMARKS[spot])).override_failure_message(spot).is_false()

func test_the_koi_circle_clear_of_the_landmark() -> void:
	assert_float((WardPlaces.SPOTS.canal as Vector3).distance_to(WardPlaces.LANDMARKS.canal)).is_greater(KOI_REACH + GIRTH - 0.1)

func test_a_landmark_stays_put_while_you_fish_beside_it() -> void:
	ward.barge.position = WardPlaces.SPOTS.canal
	ward.start_fishing()
	ward._animate_world(0.1)
	assert_bool(ward.builder.markers.by_spot.canal.is_visible_in_tree()).is_true()

# --- The outline setting ---

func test_the_spots_have_no_outline_until_the_setting_asks_for_one() -> void:
	ward._animate_world(0.1)
	for spot: String in WardPlaces.SPOTS:
		assert_bool(_outline(spot).is_visible_in_tree()).override_failure_message(spot).is_false()
	ward.settings.spot_outlines = true
	ward.apply_settings()
	ward._animate_world(0.1)
	for spot: String in WardPlaces.SPOTS:
		assert_bool(_outline(spot).is_visible_in_tree()).override_failure_message(spot).is_true()
		assert_vector(_outline(spot).global_position * Vector3(1, 0, 1)).is_equal_approx(WardPlaces.SPOTS[spot], Vector3.ONE * 0.001)

func test_the_outline_makes_way_for_the_float() -> void:
	ward.settings.spot_outlines = true
	ward.apply_settings()
	ward.barge.position = WardPlaces.SPOTS.canal
	ward.start_fishing()
	ward._animate_world(0.1)
	assert_bool(_outline("canal").is_visible_in_tree()).is_false()
	assert_bool(_outline("market").is_visible_in_tree()).is_true()

func test_the_menu_turns_the_outline_on_and_remembers_it() -> void:
	var page := SettingsMenu.new(ward)
	page.group = SettingsMenu.Group.ACCESSIBILITY
	ward.open_menu(page)
	page.choose("spot_outlines")
	ward._animate_world(0.1)
	assert_bool(_outline("canal").is_visible_in_tree()).is_true()
	assert_bool(GameSettings.load_from(Ward.settings_path).spot_outlines).is_true()

func _outline(spot: String) -> Node3D:
	return ward.builder.markers.by_spot[spot].get_node("Outline")
