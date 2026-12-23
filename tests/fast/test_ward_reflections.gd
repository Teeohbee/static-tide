extends GameSuite
# The signs along the canal smear their colour on the water, within the Deck's budget

@warning_ignore("unused_parameter")
func before(do_skip := true, skip_reason := "The old world's look; the game now runs in world_v2") -> void:
	pass

const BUDGET := 40  # Transparent strips on the water; each costs a little fill

func test_signs_near_the_canal_reflect_and_the_rest_do_not() -> void:
	var ward: Variant = auto_free(load("res://world/ward.tscn").instantiate())
	add_child(ward)
	var reflections: Variant = ward.find_children("*", "NeonReflection", true, false)
	assert_int(reflections.size()).is_between(5, BUDGET)
	for reflection: NeonReflection in reflections:
		var sign: NeonSign = reflection.get_parent()
		var flat_reach := Vector2(sign.global_position.x, sign.global_position.z).distance_to(Vector2(reflection.global_position.x, reflection.global_position.z))
		assert_float(flat_reach).is_less_equal(NeonReflection.REACH)
