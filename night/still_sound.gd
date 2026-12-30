class_name StillSound
extends RefCounted
# How still water sounds: the sea hushes as you near it, and a bloop says the line can go down

const HUSHED := Vector2(HaulNight.WITHIN, 25.0)  # Metres off something, where the sea is quietest and where that starts
const LEFT_AT := 11.0  # Metres off before coming back can bloop again

var _seen: Array[HaulNight.Lying] = []
var _blooped: HaulNight.Lying

# 0 out in the open to 1 over something
static func hush(night: HaulNight, at: Vector2) -> float:
	match night.stage:
		HaulNight.Stage.HAULING, HaulNight.Stage.UP:
			return 1.0
		HaulNight.Stage.SAILING:
			var it := _nearest(night, at)
			return clampf(inverse_lerp(HUSHED.y, HUSHED.x, it.at.distance_to(at)), 0.0, 1.0) if it != null else 0.0
	return 0.0

# Whether the water's just gone still round something for the first time tonight
func goes_still(night: HaulNight, at: Vector2) -> bool:
	var it := _nearest(night, at)
	if night.stage != HaulNight.Stage.SAILING or it == null or it in _seen or it.at.distance_to(at) > HUSHED.y:
		return false
	_seen.append(it)
	return true

func bloops(night: HaulNight, at: Vector2, speed: float) -> bool:
	if _blooped != null and _blooped.at.distance_to(at) > LEFT_AT:
		_blooped = null
	if not night.can_hook(at, speed) or night.nearest(at) == _blooped:
		return false
	_blooped = night.nearest(at)
	return true

# With no room left there's nothing to find
static func _nearest(night: HaulNight, at: Vector2) -> HaulNight.Lying:
	var found: HaulNight.Lying = null
	if night.is_full():
		return found
	for it in night.lying:
		if found == null or it.at.distance_to(at) < found.at.distance_to(at):
			found = it
	return found
