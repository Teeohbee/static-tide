class_name HaulBarge
extends DeckBarge
# The tug with the console aboard, steered from its levers while she's under way

var at_work := false

# She's steered standing, so there's no going to sit at the tiller
func go_to_helm() -> void:
	pass

func _process(delta: float) -> void:
	super(delta)
	if not at_work:
		machine.stow(_rudder, _throttle, delta)
