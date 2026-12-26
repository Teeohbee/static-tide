class_name ZoneMode
extends RefCounted
# One of a zone's modes (Zone.Mode): what the player's hands do while it's on. The zone keeps one per mode,
# calls exit on the old one and enter on the new one when the mode changes, and process on the current one every
# frame (except mid-cut, when nobody's hands are on anything).

var zone: Zone

func _init(mode_zone: Zone) -> void:
	zone = mode_zone

func enter() -> void:
	pass

func exit() -> void:
	pass

func process(_delta: float, _input: WardInput) -> void:
	pass
