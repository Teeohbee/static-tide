class_name WardMode
extends RefCounted
# One of the ward's modes (Ward.Mode): what the player's hands do while it's on. The ward keeps one per mode,
# calls exit on the old one and enter on the new one when the mode changes, and process on the current one every
# frame (except mid-cut, when nobody's hands are on anything).

var ward: Ward

func _init(mode_ward: Ward) -> void:
	ward = mode_ward

func enter() -> void:
	pass

func exit() -> void:
	pass

func process(_delta: float, _input: WardInput) -> void:
	pass
