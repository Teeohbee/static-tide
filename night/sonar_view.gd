class_name SonarView
extends RefCounted
# The part of the water the sonar shows. It rises with the load, and only eases for how the load hangs.

const PIXELS := Vector2i(960, 720)
const HEADER := 92.0
const METRES := 8.4  # Across the screen
const TALL := METRES * (PIXELS.y - HEADER) / PIXELS.x  # Under the header
const BED := 0.82  # Metres of it shown under the load
const UNDER := 0.45  # Metres kept clear below a load off the bed
const EASES := 5.0

var bottom := -BED  # Height off the bed at the screen's foot
var _below := -BED  # From the lift to the foot

func follow(haul: SteerHaul, delta: float) -> void:
	var wanted := -BED
	if haul.lift > 0.0:
		wanted = maxf(-BED, SteerHaul.bounds(haul.outline()).position.y - UNDER)
	_below = lerpf(_below, wanted - haul.lift, 1.0 - exp(-EASES * delta))
	bottom = haul.lift + _below

func top() -> float:
	return bottom + TALL

func shows(storey: SteerHaul.Storey) -> bool:
	return storey.top < top()

# The first storey not yet all on the screen, or null
func next_above(haul: SteerHaul) -> SteerHaul.Storey:
	for storey in haul.storeys:
		if not shows(storey):
			return storey
	return null
