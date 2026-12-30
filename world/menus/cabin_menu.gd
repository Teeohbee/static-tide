class_name CabinMenu
extends ZoneMenu
# The cabin: rest or go out hauling

func choose(id: String) -> void:
	match id:
		"rest":
			back()
			zone.rest()
		"haul":
			back()
			zone.go_hauling()
		"close":
			back()

func _rest_text() -> String:
	if GameState.phase() == Clock.Phase.DAY:
		return "Rest until dusk"
	return "Skip tonight"
