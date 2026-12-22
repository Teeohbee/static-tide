extends GameSuite
# The things on the water that mark the fishing spots: where they stand, that they can be seen from the way you come,
# and that they never keep the barge, the float or the koi from the spot.

const FLOOD_STEP := 0.5
# How you usually come to each: [barge, the way it's heading as x and z], from further off and then nearer
const APPROACHES := {
	"canal": [[Vector3(15, 0, -0.5), Vector2(-1, 0)], [Vector3(5, 0, -1.5), Vector2(-1, 0)]],
	"market": [[Vector3(-23, 0, -0.5), Vector2(-1, 0)], [Vector3(-33, 0, -1.5), Vector2(-1, 0)]],
	"drain": [[Vector3(27, 0, -22), Vector2(0, -1)], [Vector3(27, 0, -32), Vector2(0, -1)]],
	"arcade": [[Vector3(-19, 0, 55), Vector2(0, 1)], [Vector3(-19, 0, 64), Vector2(0, 1)]],
	"floodgate": [[Vector3(59, 0, 0), Vector2(1, 0)], [Vector3(69, 0, -1), Vector2(1, 0)]],
	"estuary": [[Vector3(133, 0, -11), Vector2(17, -9)], [Vector3(142, 0, -16), Vector2(8, -4)]],
}
const SCREEN := Vector2(1280, 800)
const BEHIND_THE_CABIN := Rect2(460, 395, 380, 405)
const HUD_PANELS := [Rect2(0, 0, 345, 170), Rect2(872, 0, 408, 170)]
const KOI_REACH := 3.0  # They circle 2.5 m out, side on
const BUOY_RADIUS := 0.77
const GIRTH := 1.1  # The widest landmark, from its middle

var ward: Ward

func before_test() -> void:
	super()
	ward = auto_free(load("res://world/ward.tscn").instantiate())
	add_child(ward)
	ward._start_game(true)

func _put_the_barge(at: Vector3, heading: Vector2) -> void:
	ward.barge.position = at
	ward.barge.heading = atan2(-heading.x, -heading.y)
	ward.barge.rotation.y = ward.barge.heading
	ward.barge.velocity = Vector3.ZERO

func _way_in(spot: String) -> Vector2:
	return APPROACHES[spot][1][1].normalized()

func _reachable_water() -> Dictionary:
	var start := Vector2i((Vector2(WardBuilder.BARGE_START.x, WardBuilder.BARGE_START.z) / FLOOD_STEP).round())
	var seen := {start: true}
	var edge: Array[Vector2i] = [start]
	while not edge.is_empty():
		var cell: Vector2i = edge.pop_back()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + step
			if not seen.has(next) and WardBuilder.in_water(Vector3(next.x, 0, next.y) * FLOOD_STEP):
				seen[next] = true
				edge.append(next)
	return seen

func test_the_barge_can_still_reach_the_middle_of_every_spot_and_every_mooring() -> void:
	var water := _reachable_water()
	var places := WardBuilder.SPOTS.duplicate()
	for dock: String in WardBuilder.DOCKS:
		places[dock] = WardBuilder.DOCKS[dock].barge
	for place: String in places:
		var cell := Vector2i((Vector2(places[place].x, places[place].z) / FLOOD_STEP).round())
		assert_bool(water.has(cell)).override_failure_message(place).is_true()

func test_sailing_straight_at_a_spot_gets_there() -> void:
	for spot: String in WardBuilder.SPOTS:
		for approach: Array in APPROACHES[spot]:
			_put_the_barge(approach[0], approach[1])
			var to_go := INF
			for frame in 900:
				var away: Vector3 = WardBuilder.SPOTS[spot] - ward.barge.position
				to_go = Vector2(away.x, away.z).length()
				if to_go < 0.5:
					break
				ward.barge.drive(Vector2(away.x, away.z).normalized() * clampf(to_go / 6.0, 0.3, 1.0), 1.0 / 60.0)
			assert_float(to_go).override_failure_message("%s from %s" % [spot, approach[0]]).is_less(0.5)

func test_hugging_the_wall_past_a_landmark_never_stops_the_barge_dead() -> void:
	var runs := [[WardBuilder.DOCKS.jetty.barge, Vector2.LEFT, -50.0], [WardBuilder.DOCKS.drain.barge, Vector2.DOWN, -30.0]]
	for z: float in [-5.0, -5.9, -6.6, -7.3]:
		runs.append_array([[Vector3(12, 0, z), Vector2.LEFT, -30.0], [Vector3(-20, 0, z), Vector2.RIGHT, 10.0],
			[Vector3(62, 0, z), Vector2.RIGHT, 100.0], [Vector3(100, 0, z), Vector2.LEFT, 70.0]])
	for run: Array in runs:
		_put_the_barge(run[0], run[1])
		var along := 0 if run[1].x != 0.0 else 2
		var way: float = run[1].x + run[1].y
		for frame in 900:
			ward.barge.drive(run[1], 1.0 / 60.0)
		assert_float(ward.barge.position[along] * way).override_failure_message(str(run)).is_greater(run[2] * way)

func test_the_spot_is_offered_from_as_far_off_as_ever() -> void:
	for spot: String in WardBuilder.SPOTS:
		var back := -Vector3(_way_in(spot).x, 0, _way_in(spot).y)
		ward.barge.position = WardBuilder.SPOTS[spot] + back * 3.9
		assert_str(ward.nearest_spot()).is_equal(spot)
		ward.barge.position = WardBuilder.SPOTS[spot] + back * 4.1
		assert_str(ward.nearest_spot()).is_equal("")

func test_sailing_at_the_landmark_itself_brings_up_the_spot() -> void:
	for spot: String in WardBuilder.SPOTS:
		var landmark: Vector3 = WardBuilder.LANDMARKS[spot]
		for approach: Array in APPROACHES[spot]:
			_put_the_barge(approach[0], approach[1])
			var offered := false
			for frame in 900:
				var away := landmark - ward.barge.position
				ward.barge.drive(Vector2(away.x, away.z).normalized() * 0.6, 1.0 / 60.0)
				offered = offered or ward.nearest_spot() == spot
			assert_bool(offered).override_failure_message("%s from %s" % [spot, approach[0]]).is_true()

func test_the_barge_stops_short_of_the_landmarks_in_open_water() -> void:
	for spot: String in ["drain", "arcade", "estuary"]:
		assert_bool(WardBuilder.in_water(WardBuilder.LANDMARKS[spot])).override_failure_message(spot).is_false()

func test_every_landmark_shows_past_the_cabin_and_the_hud_on_the_way_in() -> void:
	for spot: String in WardBuilder.SPOTS:
		var views: Array = APPROACHES[spot] + [[WardBuilder.SPOTS[spot], _way_in(spot)]]
		for view: Array in views:
			_put_the_barge(view[0], view[1])
			ward.snap_camera()
			var lamp: Vector3 = ward.camera.global_transform.affine_inverse() * SpotLandmarks.lamp_at(spot)
			var focal := SCREEN.y * 0.5 / tan(deg_to_rad(ward.camera.fov) * 0.5)
			var seen := SCREEN * 0.5 + Vector2(lamp.x, -lamp.y) / -lamp.z * focal
			var what := "%s from %s is at %s" % [spot, view[0], seen]
			assert_bool(Rect2(Vector2.ZERO, SCREEN).has_point(seen)).override_failure_message(what).is_true()
			for cover: Rect2 in HUD_PANELS + [BEHIND_THE_CABIN]:
				assert_bool(cover.has_point(seen)).override_failure_message(what).is_false()

func test_the_gauge_mast_stands_clear_of_the_gate_tower_from_water_to_lamp() -> void:
	var mast: Node3D = ward.builder.spot_markers.floodgate.get_node("Landmark")
	var tower_x := [WardBuilder.SEAWALL_X - 0.5, WardBuilder.SEAWALL_X + 8.5]
	for view: Array in APPROACHES.floodgate + [[WardBuilder.SPOTS.floodgate, _way_in("floodgate")]]:
		_put_the_barge(view[0], view[1])
		ward.snap_camera()
		var from := ward.camera.global_position
		var opening := INF  # How far left of straight ahead the gap between the towers reaches, as a slope
		for x: float in tower_x:
			opening = minf(opening, (from.z + WardBuilder.CANAL_HALF) / (x - from.x))
		var reaches := 0.0
		for mesh: MeshInstance3D in mast.find_children("*", "MeshInstance3D", true, false):
			for corner in mesh.mesh.get_faces():
				var at := mesh.global_transform * corner
				reaches = maxf(reaches, (from.z - at.z) / (at.x - from.x))
		assert_float(reaches).override_failure_message("from %s: %.3f of %.3f" % [view[0], reaches, opening]).is_less(opening - 0.005)

func test_a_cast_on_the_way_in_lands_clear_of_the_landmark_wherever_the_fish_runs() -> void:
	for spot: String in WardBuilder.SPOTS:
		_put_the_barge(WardBuilder.SPOTS[spot], _way_in(spot))
		var across := ward.barge.global_basis.x * Ward.DART_REACH
		for float_at: Vector3 in [ward.barge.line_home(), ward.barge.cast_point(0.0), ward.barge.cast_point(100.0)]:
			for drag: Vector3 in [Vector3.ZERO, across, -across]:
				var p := float_at + drag
				var landmark: Vector3 = WardBuilder.LANDMARKS[spot]
				var gap := Vector2(p.x, p.z).distance_to(Vector2(landmark.x, landmark.z))
				assert_float(gap).override_failure_message("%s: the float at %s" % [spot, p]).is_greater(GIRTH)

func test_the_koi_circle_clear_of_the_lantern_buoy() -> void:
	var gap := WardBuilder.SPOTS.canal.distance_to(WardBuilder.LANDMARKS.canal) as float
	assert_float(gap).is_greater(KOI_REACH + BUOY_RADIUS)

func test_a_landmark_stays_put_while_you_fish_beside_it() -> void:
	ward.barge.position = WardBuilder.SPOTS.canal
	ward.start_fishing()
	ward._animate_world(0.1)
	assert_bool(ward.builder.spot_markers.canal.is_visible_in_tree()).is_true()

func test_each_landmark_has_one_light_of_its_own_and_it_casts_no_shadow() -> void:
	for spot: String in WardBuilder.SPOTS:
		var lights: Array = ward.builder.spot_markers[spot].find_children("*", "Light3D", true, false)
		assert_int(lights.size()).override_failure_message(spot).is_equal(1)
		assert_bool(lights[0].shadow_enabled).is_false()
		assert_array(ward.builder.sign_lights).contains([lights[0]])

# --- The outline setting ---

func test_the_spots_have_no_outline_until_the_setting_asks_for_one() -> void:
	ward._animate_world(0.1)
	for spot: String in WardBuilder.SPOTS:
		assert_bool(_outline(spot).is_visible_in_tree()).override_failure_message(spot).is_false()
	ward.settings.spot_outlines = true
	ward.apply_settings()
	ward._animate_world(0.1)
	for spot: String in WardBuilder.SPOTS:
		assert_bool(_outline(spot).is_visible_in_tree()).override_failure_message(spot).is_true()
		assert_vector(_outline(spot).global_position * Vector3(1, 0, 1)).is_equal_approx(WardBuilder.SPOTS[spot], Vector3.ONE * 0.001)

func test_the_outline_makes_way_for_the_float() -> void:
	ward.settings.spot_outlines = true
	ward.apply_settings()
	ward.barge.position = WardBuilder.SPOTS.canal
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
	return ward.builder.spot_markers[spot].get_node("Outline")
