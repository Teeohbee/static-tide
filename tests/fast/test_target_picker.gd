extends GdUnitTestSuite
# Which of several things in reach A acts on

const NORTH := 0.0
const EAST := -PI / 2
const WEST := PI / 2

var picker: TargetPicker

func before_test() -> void:
	picker = TargetPicker.new()

func _offer(id: String, at: Vector3, reach := 5.0) -> Dictionary:
	return {"id": id, "text": id, "from": at, "reach": reach, "at": at}

func _pick(here: Vector3, heading: float, offers: Array[Dictionary]) -> String:
	return picker.choose(here, heading, offers).get("id", "")

func test_nothing_in_reach_is_nothing() -> void:
	assert_str(_pick(Vector3.ZERO, NORTH, [_offer("far", Vector3(9, 0, 0))])).is_equal("")

func test_the_nearer_of_two_ahead_wins() -> void:
	assert_str(_pick(Vector3.ZERO, NORTH, [_offer("far", Vector3(0.5, 0, -4)), _offer("near", Vector3(-0.5, 0, -2))])).is_equal("near")

func test_facing_one_picks_it_though_the_other_is_a_little_nearer() -> void:
	var offers: Array[Dictionary] = [_offer("west", Vector3(-2, 0, 0)), _offer("east", Vector3(2.6, 0, 0))]
	assert_str(_pick(Vector3.ZERO, EAST, offers)).is_equal("east")
	picker.clear()
	assert_str(_pick(Vector3.ZERO, WEST, offers)).is_equal("west")

func test_it_does_not_flicker_between_two_alike() -> void:
	var offers: Array[Dictionary] = [_offer("a", Vector3(-1, 0, -2)), _offer("b", Vector3(1, 0, -2))]
	var first := _pick(Vector3.ZERO, NORTH, offers)
	for frame in 200:
		var wobble := sin(frame * 0.7)
		assert_str(_pick(Vector3(wobble * 0.15, 0, 0), wobble * 0.12, offers)).is_equal(first)

func test_it_does_not_flicker_at_the_edge_of_reach() -> void:
	var offers: Array[Dictionary] = [_offer("a", Vector3(0, 0, -5))]
	assert_str(_pick(Vector3(0, 0, -0.1), NORTH, offers)).is_equal("a")
	assert_str(_pick(Vector3(0, 0, 0.2), NORTH, offers)).is_equal("a")
	assert_str(_pick(Vector3(0, 0, 0.6), NORTH, offers)).is_equal("")

func test_the_button_goes_round_all_of_them_and_back() -> void:
	var offers: Array[Dictionary] = [_offer("a", Vector3(-1, 0, -2)), _offer("b", Vector3(1, 0, -2)), _offer("c", Vector3(0, 0, 3))]
	var seen := [_pick(Vector3.ZERO, NORTH, offers)]
	for press in 3:
		seen.append(picker.next(Vector3.ZERO).id)
	assert_array(seen.slice(0, 3)).contains_exactly_in_any_order(["a", "b", "c"])
	assert_str(seen[3]).is_equal(seen[0])

func test_one_picked_by_hand_stays_until_you_move_off() -> void:
	var offers: Array[Dictionary] = [_offer("ahead", Vector3(0, 0, -2)), _offer("behind", Vector3(0, 0, 3))]
	_pick(Vector3.ZERO, NORTH, offers)
	assert_str(picker.next(Vector3.ZERO).id).is_equal("behind")
	assert_str(_pick(Vector3(0, 0, -0.5), NORTH, offers)).is_equal("behind")
	offers[1].reach = 1.0
	assert_str(_pick(Vector3(0, 0, -0.5), NORTH, offers)).is_equal("ahead")
