@tool
class_name RainController
extends Node3D
## Camera-following rain: streak particles that collide with the world through a
## height field and spawn a splash where they land. Drop rain.tscn anywhere in a
## scene; it finds the active camera on its own.

@export_range(0.0, 1.0) var intensity: float = 1.0:
	set(value):
		intensity = value
		_apply_intensity()
## Node to follow. Empty means the viewport's current camera.
@export var follow_target: Node3D
## How far ahead of the camera to centre the rain box, so drops land where you look.
@export var look_ahead: float = 8.0
## Height above the follow target that drops spawn from.
@export var spawn_height: float = 14.0
## Max streaks at intensity 1. Deck preset lowers this.
@export var max_streaks: int = 9000:
	set(value):
		max_streaks = value
		if is_node_ready():
			$Streaks.amount = max_streaks

@onready var _streaks: GPUParticles3D = $Streaks
@onready var _splashes: GPUParticles3D = $Splashes
@onready var _heightfield: GPUParticlesCollisionHeightField3D = $HeightField


func _ready() -> void:
	_streaks.amount = max_streaks
	_apply_intensity()


func _apply_intensity() -> void:
	if not is_node_ready():
		return
	_streaks.amount_ratio = intensity
	_streaks.emitting = intensity > 0.001
	_splashes.amount_ratio = intensity


func _process(_delta: float) -> void:
	var target := follow_target
	if target == null:
		target = get_viewport().get_camera_3d()
	if target == null:
		return
	var fwd := -target.global_basis.z
	fwd.y = 0.0
	if fwd.length_squared() > 0.0001:
		fwd = fwd.normalized()
	var centre := target.global_position + fwd * look_ahead
	_streaks.global_position = Vector3(centre.x, target.global_position.y + spawn_height, centre.z)
	_heightfield.global_position = Vector3(centre.x, target.global_position.y, centre.z)
