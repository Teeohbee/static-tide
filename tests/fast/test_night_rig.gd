extends GdUnitTestSuite
# The night rig on the stern: it lowers its grab when a haul starts and brings it up with the record, shakes and
# sparks on a hit, lists the barge aft and steams under load, and stows when the haul ends.

var barge: Barge
var rig: NightRig

func before_test() -> void:
	barge = auto_free(Barge.new())
	add_child(barge)
	await get_tree().process_frame
	barge.dress({"winch": 1}, [])
	rig = barge.rig

func _run(seconds: float) -> void:
	for frame in int(seconds * 60.0):
		rig._process(1.0 / 60.0)

func test_it_stays_stowed_until_a_haul_starts() -> void:
	assert_bool(rig.is_out()).is_false()
	rig.begin()
	assert_bool(rig.is_out()).is_true()

func test_the_grab_goes_under_and_comes_up_with_the_record() -> void:
	rig.begin()
	rig.progress = 0.0
	_run(0.1)
	assert_float(rig.grab_position().y).is_less(-2.0)
	rig.progress = 1.0
	_run(0.1)
	assert_float(rig.grab_position().y).is_between(-0.6, 0.0)

func test_a_bigger_hit_shakes_the_cable_harder_and_throws_sparks() -> void:
	rig.begin()
	rig.hit(0.1)
	var small := rig.shake
	assert_bool(rig._sparks.emitting).is_true()
	rig.shake = 0.0
	rig.hit(0.3)
	assert_float(rig.shake).is_greater(small)
	_run(1.0)
	assert_float(rig.shake).is_less(0.01)  # And it settles

func test_the_load_lists_the_barge_aft_and_steams_the_drum_near_the_red() -> void:
	rig.begin()
	rig.set_load(0.5)
	_run(0.05)
	assert_float(rad_to_deg(barge.list_aft)).is_equal_approx(1.5, 0.01)
	assert_bool(rig._steam.emitting).is_false()
	rig.set_load(1.0)
	_run(0.05)
	assert_float(rad_to_deg(barge.list_aft)).is_equal_approx(3.0, 0.01)
	assert_bool(rig._steam.emitting).is_true()

func test_when_the_haul_ends_the_grab_comes_up_and_the_rig_stows() -> void:
	rig.begin()
	rig.set_load(0.8)
	_run(0.1)
	rig.end(HaulSim.CLEAN)
	_run(NightRig.STOW_SECONDS + 0.2)
	assert_bool(rig.is_out()).is_false()
	assert_float(barge.list_aft).is_equal(0.0)

func test_the_cable_leaves_from_the_winch_the_barge_has() -> void:
	var heads: Array = []
	for tier in 3:
		barge.dress({"winch": tier}, [])
		heads.append(rig.head)
	assert_float(heads[2].y).is_greater(heads[1].y)  # A taller davit
	assert_float(heads[1].y).is_greater(heads[0].y)  # A hand crank has no davit at all
