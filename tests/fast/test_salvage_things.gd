extends GdUnitTestSuite

# Balance points measured in the browser version, unflipped
const BALANCES := {
	"Tin trunk": Vector2(0.0, 0.4546), "Outboard motor": Vector2(-0.6929, 0.5839), "Street lamp": Vector2(-0.9369, 0.3733),
	"Rocking horse": Vector2(0.1469, 0.8124), "Drinks machine": Vector2(0.3386, 0.4807), "Delivery moped": Vector2(-0.1668, 0.5547),
	"Barber's chair": Vector2(-0.0663, 0.5772), "Double bass": Vector2(0.0905, 0.6100),
}

func test_everything_balances_where_the_browser_version_does() -> void:
	for thing_name: String in BALANCES:
		assert_vector(SalvageThing.named(thing_name).balance).override_failure_message(thing_name) \
			.is_equal_approx(BALANCES[thing_name], Vector2(0.01, 0.01))

func test_a_flipped_thing_is_its_own_mirror() -> void:
	for thing_name: String in BALANCES:
		var one := SalvageThing.named(thing_name)
		var other := SalvageThing.named(thing_name, true)
		assert_float(other.balance.x).is_equal_approx(-one.balance.x, 0.001)
		assert_float(other.left).is_equal_approx(-one.right, 0.001)

func test_the_heavy_end_sounds_denser() -> void:
	var motor := SalvageThing.named("Outboard motor")
	assert_float(motor.density_at(-1.0, 0.5)).is_greater(motor.density_at(0.5, 0.55) + 0.4)
	assert_float(motor.density_at(0.0, 1.5)).is_equal(0.0)

func test_there_are_forty_kinds_worth_what_the_prices_expect() -> void:
	var names := {}
	var worth := 0.0
	for record: Dictionary in SalvageThing.records():
		names[record.name] = true
		worth += float(record.worth) / SalvageThing.records().size()
		assert_str(record.note).override_failure_message(record.name).is_not_empty()
		assert_bool(record.parts.any(func(part: Dictionary) -> bool: return part.get("lit", false))).override_failure_message("%s has nothing powered" % record.name).is_true()
	assert_int(names.size()).is_equal(40)
	assert_float(worth).is_equal_approx(37.0, 2.0)

func test_everything_can_hang_narrow_enough_for_every_gap() -> void:
	var narrowest: float = SteerHaul.GAPS.min()
	for record: Dictionary in SalvageThing.records() + Treasures.all():
		var trial := SteerHaul.new(SalvageThing.new(record), RandomNumberGenerator.new())
		var best := INF
		for step in 80:
			trial.hook = lerpf(trial.thing.left + 0.05, trial.thing.right - 0.05, step / 79.0)
			trial.tilt = trial.hangs_at()
			best = minf(best, SteerHaul.bounds(trial.outline()).size.x)
		assert_float(best).override_failure_message("%s hangs %.1f m wide at best" % [record.name, best]).is_less(narrowest - 0.6)

func test_every_kind_has_a_look_that_fits_what_the_sonar_shows() -> void:
	for record: Dictionary in SalvageThing.records() + Treasures.all():
		var look := SalvageLook.of(record.name)
		assert_array(look).override_failure_message("%s has no look" % record.name).is_not_empty()
		assert_bool(look.any(func(shape: Dictionary) -> bool: return shape.get("lit", false))).override_failure_message("%s has nothing powered" % record.name).is_true()
		var thing := SalvageThing.new(record)
		var piece := SalvageModel.of(thing, thing.balance.x).to_pieces(null)[0]
		var drawn := piece.mesh.get_aabb()
		piece.free()
		var wide := (thing.right - thing.left) * SalvageModel.SMALLER
		assert_float(drawn.size.x).override_failure_message("%s is drawn %.2f m wide, not %.2f" % [record.name, drawn.size.x, wide]).is_equal_approx(wide, 0.3)

func test_no_look_costs_more_than_the_deck_can_spare() -> void:
	for record: Dictionary in SalvageThing.records() + Treasures.all():
		var piece := SalvageModel.of(SalvageThing.new(record), 0.0).to_pieces(null)[0]
		var triangles: float = piece.mesh.surface_get_array_index_len(0) / 3.0
		piece.free()
		assert_float(triangles).override_failure_message("%s takes %d triangles" % [record.name, triangles]).is_less(9000.0)

func test_the_sea_grows_on_everything_and_the_same_way_each_time() -> void:
	for record: Dictionary in SalvageThing.records() + Treasures.all():
		var thing := SalvageThing.new(record)
		var look := SalvageLook.of(record.name)
		var grown := SeaGrowth.on(look, thing, false)
		assert_array(grown).override_failure_message("Nothing grows on %s" % record.name).is_not_empty()
		assert_array(SeaGrowth.on(look, thing, false)).is_equal(grown)

func test_what_somebody_misses_has_less_growing_on_it() -> void:
	for id in Treasures.ids(Treasures.ITEM):
		var thing := SalvageThing.new(Treasures.record(id))
		var look := SalvageLook.of(thing.name)
		assert_int(SeaGrowth.on(look, thing, true).size()).override_failure_message(id).is_less(SeaGrowth.on(look, thing, false).size())

func test_nothing_grows_over_a_light() -> void:
	var board := [{"shape": "slab", "at": [0.0, 0.5], "size": [2.0, 1.0], "z": 0.0, "half": 0.2, "bevel": 0.0, "colour": "#333333"}]
	var lamp := [{"shape": "slab", "at": [0.0, 0.5], "size": [2.0, 1.0], "z": 0.2, "half": 0.02, "bevel": 0.0, "colour": "#ffffff", "lit": true}]
	var thing := SalvageThing.new({"name": "Board", "note": "", "buried": 0.0, "parts": [{"shape": "box", "at": [0, 0.5], "size": [2.0, 1.0], "density": 1.0}]})
	assert_array(SeaGrowth.on(board, thing, false)).is_not_empty()
	assert_array(SeaGrowth.on(board + lamp, thing, false)).is_empty()
