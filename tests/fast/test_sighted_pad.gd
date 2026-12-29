extends GameSuite
# The simulated player who has to see still water before steering for it

var _out: NightOut
var _pad: SightedPad

func before_test() -> void:
	super()
	_out = auto_free((load(NightOut.SCENE) as PackedScene).instantiate())
	add_child(_out)
	_out.set_process(false)
	_out.barge.set_process(false)
	_pad = SightedPad.new(SteerPlayer.Skill.AVERAGE, RandomNumberGenerator.new())

# Off the camera's middle, this far away
func _ahead(metres: float) -> Vector2:
	var camera := _out.rig.camera
	var way := -camera.global_basis.z
	return Vector2(camera.global_position.x, camera.global_position.z) + Vector2(way.x, way.z).normalized() * metres

func _lay(at: Vector2) -> void:
	_out.look.still.assign([Vector4(at.x, at.y, 4.0, 0.0)])

func test_still_water_close_ahead_is_steered_for() -> void:
	_lay(_ahead(50.0))
	_pad.look_round(_out)
	assert_vector(_pad._next(_out.night, Vector2.ZERO)).is_equal_approx(_ahead(50.0), Vector2.ONE * 0.1)

func test_still_water_behind_the_camera_or_too_far_to_make_out_isnt() -> void:
	for metres: float in [-50.0, 400.0]:
		_lay(_ahead(metres))
		_pad.look_round(_out)
		assert_array(_pad.seen).is_empty()

func test_whats_been_seen_is_remembered_until_its_gone() -> void:
	_lay(_ahead(50.0))
	_pad.look_round(_out)
	_out.rig.camera.rotate_y(PI)
	_pad.look_round(_out)
	assert_array(_pad.seen).has_size(1)
	_out.look.still.clear()
	_pad.look_round(_out)
	assert_array(_pad.seen).is_empty()
	assert_array(_pad.ever_seen).has_size(1)

func test_a_beginner_has_to_be_closer() -> void:
	var beginner := SightedPad.new(SteerPlayer.Skill.FIRST_TIMER, RandomNumberGenerator.new())
	var reach := func(pad: SightedPad) -> float:
		for metres in range(20, 400, 5):
			_lay(_ahead(metres))
			pad.seen.clear()
			pad.look_round(_out)
			if pad.seen.is_empty():
				return metres
		return INF
	var close: float = reach.call(beginner)
	var far: float = reach.call(_pad)
	print("Still water is made out at %d m by a beginner and %d m by an average player" % [close, far])
	assert_float(close).is_less(far)

func test_with_nothing_in_sight_it_makes_for_a_light() -> void:
	_out.look.still.clear()
	_pad.look_round(_out)
	assert_vector(_pad._next(_out.night, Vector2.ZERO)).is_not_equal(HaulPad.BY_THE_BUOY)
	_pad._visited.assign(NightLandmarks.ALL + [NightMap.LANTERN])
	assert_vector(_pad._next(_out.night, Vector2.ZERO)).is_equal(HaulPad.BY_THE_BUOY)

func test_a_corner_she_cant_turn_tightly_enough_for_is_let_go() -> void:
	_lay(_ahead(50.0))
	_pad.look_round(_out)
	var at := _out.barge.at()
	_pad._bound_for = _pad._next(_out.night, at)
	for i in 8:
		_pad._way.append(at + Vector2(2.0, (i - HaulPad.AHEAD) * HaulPlaces.CELL))
	_pad._sail(_out)
	assert_float(at.distance_to(_pad._way[HaulPad.AHEAD])).is_greater(HaulPad.NEAR)
