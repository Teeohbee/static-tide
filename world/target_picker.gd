class_name TargetPicker
extends RefCounted
# Of everything in reach, the one thing A does: whatever's nearest and most ahead, kept until something is clearly
# better, or picked by hand with the next-target button. No nodes.
# An offer is {id, text, from (what reach is measured to), reach, at (what to face and light up), do (Callable)}.
# One with faces = false is all round you, like a fishing ring.

const TURNED_AWAY := 0.8  # What having your back to it costs, against being at the edge of its reach
const ALL_ROUND := 0.3  # What a thing with no front costs instead
const KEPT := 0.2  # How much better something else has to be
const SLACK := 0.4  # Metres past its reach the kept one still holds
const MOST_OFFERS := 6  # More than are ever in reach at once
const CLOSE := 0.5  # Nearer than this, facing it means nothing
const WALKED_OFF := 3.0  # Metres from where one was picked by hand before the picking is automatic again

var current := ""
var in_reach: Array[Dictionary] = []
var _picked_from := Vector3.INF

func choose(here: Vector3, heading: float, offers: Array[Dictionary]) -> Dictionary:
	in_reach = offers.filter(func(offer: Dictionary) -> bool:
		return _away(here, offer.from) < offer.reach + (SLACK if offer.id == current else 0.0))
	var kept := _find(current)
	if _picked_from != Vector3.INF and not kept.is_empty() and here.distance_to(_picked_from) < WALKED_OFF:
		return kept
	_picked_from = Vector3.INF
	var best := {}
	var least := INF
	for offer in in_reach:
		var cost := _cost(here, heading, offer)
		if cost < least:
			least = cost
			best = offer
	current = best.get("id", "")
	return best

# The next thing in reach along from this one, round and round
func next(here: Vector3) -> Dictionary:
	if in_reach.size() < 2:
		return _find(current)
	var ids := in_reach.map(func(offer: Dictionary) -> String: return offer.id)
	ids.sort()
	current = ids[(ids.find(current) + 1) % ids.size()]
	_picked_from = here
	return _find(current)

func clear() -> void:
	current = ""
	in_reach.clear()
	_picked_from = Vector3.INF

func _cost(here: Vector3, heading: float, offer: Dictionary) -> float:
	var cost: float = _away(here, offer.from) / offer.reach - (KEPT if offer.id == current else 0.0)
	if not offer.get("faces", true):
		return cost + ALL_ROUND
	var to: Vector3 = offer.at - here
	if Vector2(to.x, to.z).length() < CLOSE:
		return cost
	return cost + absf(angle_difference(heading, atan2(-to.x, -to.z))) / PI * TURNED_AWAY

func _find(id: String) -> Dictionary:
	var at := in_reach.find_custom(func(offer: Dictionary) -> bool: return offer.id == id)
	return {} if at < 0 else in_reach[at]

static func _away(here: Vector3, there: Vector3) -> float:
	return Vector2(there.x, there.z).distance_to(Vector2(here.x, here.z))
