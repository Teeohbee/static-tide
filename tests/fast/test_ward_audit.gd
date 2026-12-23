extends GameSuite
# Holds the ward to every check in tools/audit/ward_audit.gd: nothing floats, everywhere joins up, the tug fits, and
# everything there is to do can be got at.

static var _audit: WardAudit

var ward: Ward

func before_test() -> void:
	super()
	ward = auto_free(load("res://world/ward.tscn").instantiate())
	add_child(ward)
	ward._start_game(true)
	GameState.hour = 12.0
	ward.shore.go("jetty")
	ward.set_process(false)
	if _audit == null:
		_audit = WardAudit.new(ward)
	_audit.ward = ward

func after() -> void:
	_audit = null

@warning_ignore("unused_parameter")
func test_nothing_is_wrong_with(check: String, test_parameters := [
	["support"], ["doubled_faces"], ["footing"], ["people"], ["routes"], ["gaps"], ["banks"], ["drive"], ["camera"], ["walk"], ["camera_on_foot"],
	["zones"], ["approach_afloat"], ["approach_on_foot"]]) -> void:
	var wrong := _audit.run(check)
	assert_array(wrong).override_failure_message("\n".join(wrong)).is_empty()

func test_every_check_is_held_to() -> void:
	assert_array(WardAudit.names()).has_size(14)

# A check that can't fail proves nothing
func test_the_checks_notice_what_they_are_for() -> void:
	assert_float(_audit.water.narrowest([Vector2(-12.0, -21.0), Vector2(-14.0, -18.0)]).width).is_less(WardPlaces.HULL_WIDTH)
	assert_bool(is_nan(_audit.solids.floor_under(Vector2(0.9, -10), 1.0, 2.0))).is_true()
	assert_float(WardPlaces.hull_clearance(Vector3(-12, 0, -14), 0.0)).is_less(0.0)
