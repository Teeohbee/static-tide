class_name WardPiece
extends MeshInstance3D
# One baked piece of the ward, with the light its lamps throw (WardMesher.Part.glows)

@export var glows := PackedFloat32Array()

func _ready() -> void:
	if not glows.is_empty():
		add_to_group(WardLook.LAMP_GROUP)
