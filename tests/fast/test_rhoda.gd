extends GameSuite
# The tug you haul with: what the lifting gear and cameras count on, whatever is drawn round it

const PIVOTS := {
	"drum": Vector3(0.52, 0.95, 3.88),
	"line": Vector3(3.39, 2.75, 3.94),
	"hook_lever": Vector3(-0.380, 1.495, 3.043),
	"lift_lever": Vector3(-0.189, 1.495, 3.222),
}

func _pieces(levels := {}) -> Dictionary:
	var kit := RhodaKit.new(levels)
	kit.build()
	var made := {}
	for piece in kit.to_pieces(null):
		made[String(piece.name)] = auto_free(piece)
	return made

func test_the_working_parts_turn_about_the_same_places_whatever_the_winch() -> void:
	for tier in Upgrades.max_level("haul_winch") + 1:
		var pieces := _pieces({"haul_winch": tier})
		for part: String in PIVOTS:
			var give := Vector3(0.02, 0.08 if part == "drum" else 0.02, 0.02)
			assert_vector((pieces[part] as Node3D).position).override_failure_message("%s, tier %d" % [part, tier]).is_equal_approx(PIVOTS[part], give)

func test_the_line_goes_in_over_the_side() -> void:
	var pieces := _pieces()
	var line := pieces["line"] as WardPiece
	assert_float(line.position.x).is_equal_approx(DeckKit.SPOT.x, 0.15)
	assert_float(line.position.z).is_equal_approx(DeckKit.SPOT.z, 0.01)
	assert_float(line.mesh.get_aabb().size.y).is_equal_approx(DeckKit.LINE_LONG, 0.05)

func test_the_hull_is_the_wards_tug() -> void:
	var box := (_pieces()["tug"] as WardPiece).mesh.get_aabb()
	assert_float(box.size.x).is_equal_approx(8.4, 0.6)

# What's drawn, boiled down: each part's corners added up, and its lights
func _drawn(rhoda: Rhoda) -> Dictionary:
	var drawn := {}
	for piece: WardPiece in rhoda.get_children():
		var corners := Vector3.ZERO
		for corner in piece.mesh.get_faces():
			corners += corner.abs()
		drawn[String(piece.name)] = [corners.snappedf(0.01), piece.glows.size()]
	return drawn

func _with(levels: Dictionary) -> Rhoda:
	var rhoda: Rhoda = auto_free(Rhoda.new(null))
	rhoda.dress(levels)
	return rhoda

func _for_sale() -> Array:
	return Upgrades.all().filter(func(entry: Dictionary) -> bool: return entry.id not in Parked.GEAR)

func _everything() -> Dictionary:
	var levels := {}
	for entry: Dictionary in _for_sale():
		levels[entry.id] = Upgrades.max_level(entry.id)
	return levels

func test_everything_you_can_buy_changes_how_she_looks() -> void:
	for entry: Dictionary in _for_sale():
		var previous := _drawn(_with({}))
		for tier in range(1, Upgrades.max_level(entry.id) + 1):
			var now := _drawn(_with({entry.id: tier}))
			assert_bool(now != previous).override_failure_message("%s tier %d looks the same" % [entry.id, tier]).is_true()
			previous = now

func test_buying_something_redraws_her_in_place() -> void:
	var rhoda := _with({})
	var bare := _drawn(rhoda)
	rhoda.dress(_everything())
	assert_dict(_drawn(rhoda)).is_equal(_drawn(_with(_everything())))
	rhoda.dress({})
	assert_dict(_drawn(rhoda)).is_equal(bare)

func _at_sea() -> Barge:
	var out: NightOut = auto_free((load(NightOut.SCENE) as PackedScene).instantiate())
	add_child(out)
	return out.barge

func test_she_carries_what_you_bought_out_to_sea() -> void:
	GameState.upgrades = _everything()
	var barge := _at_sea()
	assert_dict(_drawn(barge.rhoda)).is_equal(_drawn(_with(_everything())))
	for replaced: String in ["Tug", "Locker", "Tiller", "Dressing"]:
		assert_bool((barge.hull.get_node(replaced) as Node3D).visible).override_failure_message(replaced).is_false()

func _at_home() -> Home:
	var home: Home = auto_free((load(Home.SCENE) as PackedScene).instantiate())
	add_child(home)
	home._start_game(true)
	return home

func test_shes_the_same_boat_at_home_and_at_sea() -> void:
	var at_home := _at_home().barge
	GameState.upgrades = _everything()
	GameState.changed.emit()
	assert_dict(_drawn(at_home.rhoda)).is_equal(_drawn(_with(_everything())))
	for replaced: String in ["Tug", "Locker", "Tiller", "Dressing"]:
		assert_bool((at_home.hull.get_node(replaced) as Node3D).visible).override_failure_message(replaced).is_false()

func test_what_hex_sells_goes_straight_on_her() -> void:
	var home := _at_home()
	var bare := _drawn(home.barge.rhoda)
	GameState.credits = 1000
	home.open_menu(ShopMenu.new(home, "hex"))
	home.current_menu.choose("buy:haul_winch")
	assert_dict(_drawn(home.barge.rhoda)).is_not_equal(bare)
	assert_dict(_drawn(home.barge.rhoda)).is_equal(_drawn(_with({"haul_winch": 1})))
