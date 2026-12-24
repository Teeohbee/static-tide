extends GdUnitTestSuite

# Balance points measured in the browser version, unflipped
const BALANCES := {
	"Tin trunk": Vector2(0.0, 0.4546), "Outboard motor": Vector2(-0.6929, 0.5839), "Street lamp": Vector2(-0.9369, 0.3733),
	"Rocking horse": Vector2(0.1469, 0.8124), "Drinks machine": Vector2(0.3386, 0.4807), "Delivery moped": Vector2(-0.1668, 0.5547),
	"Barber's chair": Vector2(-0.0663, 0.5772), "Double bass": Vector2(0.0905, 0.6100),
}

func test_everything_balances_where_the_browser_version_does() -> void:
	assert_int(SalvageThing.records().size()).is_equal(BALANCES.size())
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
