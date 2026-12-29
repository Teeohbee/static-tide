extends GdUnitTestSuite
# The tug you haul with: what the lifting gear and cameras count on, whatever is drawn round it

const PIVOTS := {
	"drum": Vector3(0.52, 0.95, 3.88),
	"line": Vector3(3.39, 2.75, 3.94),
	"hook_lever": Vector3(-0.380, 1.495, 3.043),
	"lift_lever": Vector3(-0.189, 1.495, 3.222),
}

func _pieces(kit: DeckKit) -> Dictionary:
	kit.build()
	var made := {}
	for piece in kit.to_pieces(null):
		made[String(piece.name)] = auto_free(piece)
	return made

func test_the_working_parts_turn_about_the_same_places() -> void:
	var pieces := _pieces(DeckKit.new())
	for part: String in PIVOTS:
		assert_vector((pieces[part] as Node3D).position).override_failure_message(part).is_equal_approx(PIVOTS[part], Vector3.ONE * 0.02)

func test_the_line_goes_in_over_the_side() -> void:
	var pieces := _pieces(DeckKit.new())
	var line := pieces["line"] as WardPiece
	assert_float(line.position.x).is_equal_approx(DeckKit.SPOT.x, 0.15)
	assert_float(line.position.z).is_equal_approx(DeckKit.SPOT.z, 0.01)
	assert_float(line.mesh.get_aabb().size.y).is_equal_approx(DeckKit.LINE_LONG, 0.05)

func test_the_hull_is_the_wards_tug() -> void:
	var box := (_pieces(DeckKit.new())["tug"] as WardPiece).mesh.get_aabb()
	assert_float(box.size.x).is_equal_approx(8.4, 0.6)
