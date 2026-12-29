extends GameSuite
# Ordering for the tug at the Junk and Joy kiosk, and the drone that brings it

var home: Home

func before_test() -> void:
	super()
	home = auto_free((load(Home.SCENE) as PackedScene).instantiate())
	add_child(home)
	home._start_game(true)
	GameState.hour = 10.0
	GameState.credits = 500

func _order(ids: Array) -> void:
	home.open_menu(HomeKioskMenu.new(home))
	for id: String in ids:
		home.current_menu.choose("buy:" + id)

func _until(is_so: Callable) -> void:
	for i in 1500:
		if is_so.call():
			return
		await get_tree().process_frame
	fail("It never happened")

func _is_delivering() -> bool:
	return home.mode == Zone.Mode.DELIVERY and not home.fx.is_busy()

func _aboard() -> Array:
	return home._fitted().keys()

func test_everything_for_sale_has_a_place_on_the_tug() -> void:
	var sold := Upgrades.all().filter(func(it: Dictionary) -> bool: return it.shop == "catalogue").map(func(it: Dictionary) -> String: return it.id)
	assert_array(RooftopPlan.ORDERS.keys()).contains_exactly_in_any_order(sold)

func test_you_order_by_walking_up_to_the_kiosk() -> void:
	home.walker.place(home.walk_map, RooftopPlan.KIOSK_FRONT, 0.0)
	var offers := home.walking._offers().filter(func(it: Dictionary) -> bool: return it.id == "kiosk")
	assert_int(offers.size()).is_equal(1)
	(offers[0].do as Callable).call()
	assert_object(home.current_menu).is_instanceof(HomeKioskMenu)

func test_an_order_is_paid_for_and_saved_before_it_arrives() -> void:
	_order(["lanterns"])
	assert_int(GameState.credits).is_equal(480)
	assert_array(_aboard()).not_contains(["lanterns"])
	GameState.load_from_disk()
	assert_int(Upgrades.level(GameState.upgrades, "lanterns")).is_equal(1)

func test_what_you_cant_afford_isnt_sent() -> void:
	GameState.credits = 5
	_order(["lanterns"])
	assert_array(home.orders_due).is_empty()

func test_the_drone_brings_each_thing_in_turn() -> void:
	_order(["lanterns", "radio"])
	home.current_menu.back()
	await _until(_is_delivering)
	assert_vector(home.camera.global_position).is_equal_approx(Home.order_view("lanterns").origin, Vector3.ONE * 0.01)
	assert_array(_aboard()).not_contains(["lanterns", "radio"])
	await _until(func() -> bool: return "lanterns" in _aboard())
	assert_array(_aboard()).not_contains(["radio"])
	await _until(func() -> bool: return "radio" in _aboard())
	await _until(func() -> bool: return home.mode == Zone.Mode.WALK and not home.fx.is_busy())
	assert_int(Audio.cue_history.count("drone_drops")).is_equal(2)
	assert_bool(home.camera_rig.hold).is_false()

func test_a_lands_it_and_then_moves_on() -> void:
	_order(["koi_sign"])
	home.current_menu.back()
	await _until(_is_delivering)
	var delivery := home.mode_controllers[Zone.Mode.DELIVERY] as HomeDeliveryMode
	var press := WardInput.for_frame(true, false)
	delivery.process(0.01, press)
	assert_array(_aboard()).contains(["koi_sign"])
	assert_int(home.mode).is_equal(Zone.Mode.DELIVERY)
	delivery.process(0.01, press)
	await _until(func() -> bool: return home.mode == Zone.Mode.WALK)

func test_leaving_with_nothing_ordered_goes_straight_back() -> void:
	_order([])
	home.current_menu.back()
	assert_int(home.mode).is_equal(Zone.Mode.WALK)
	assert_bool(home.fx.is_busy()).is_false()
