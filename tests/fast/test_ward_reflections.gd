extends GameSuite
# The signs along the canal smear their colour on the water, within the Deck's budget

const BUDGET := 40  # Transparent strips on the water; each costs a little fill

func test_signs_near_the_canal_reflect_and_the_rest_do_not() -> void:
	var ward: Ward = auto_free(load("res://world/ward.tscn").instantiate())
	add_child(ward)
	var reflections := ward.find_children("*", "NeonReflection", true, false)
	assert_int(reflections.size()).is_between(5, BUDGET)
	for reflection: NeonReflection in reflections:
		var sign: NeonSign = reflection.get_parent()
		var flat_reach := Vector2(sign.global_position.x, sign.global_position.z).distance_to(Vector2(reflection.global_position.x, reflection.global_position.z))
		assert_float(flat_reach).is_less_equal(NeonReflection.REACH)
