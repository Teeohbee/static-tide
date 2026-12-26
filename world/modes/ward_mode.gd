class_name WardMode
extends ZoneMode
# A mode only the ward has

var ward: Ward

func _init(mode_ward: Ward) -> void:
	super(mode_ward)
	ward = mode_ward
