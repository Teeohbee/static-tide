class_name DeckWater
extends Node3D
# What the water does round the line: bubbles as a load nears, then the splash and the drips

const LIFT := 0.05  # Metres off the water
const FOAM := Color(0.62, 0.66, 0.60, 0.7)

var bubbles := _drops(26, 1.1, Vector3(0.45, 0.02, 0.25))
var splash := _drops(70, 1.0, Vector3(0.6, 0.05, 0.3))
var drips := _drops(34, 0.7, Vector3(0.6, 0.1, 0.12))

func _ready() -> void:
	position = DeckKit.SPOT + DeckKit.LINE_OUT + Vector3(0, LIFT, 0)
	rotation.y = DeckKit.TURNED
	bubbles.initial_velocity_max = 0.35
	bubbles.gravity = Vector3.ZERO
	splash.one_shot = true
	splash.explosiveness = 0.9
	splash.initial_velocity_min = 1.6
	splash.initial_velocity_max = 3.6
	drips.gravity = Vector3(0, -7.0, 0)
	drips.initial_velocity_max = 0.1
	drips.position.y = 1.0
	for drops: CPUParticles3D in [bubbles, splash, drips]:
		add_child(drops)

# near: 0 with the load on the bed, 1 as it breaks the surface
func stir(near: float, across: float) -> void:
	bubbles.emitting = near > 0.45
	bubbles.position.x = across * 0.14
	bubbles.scale = Vector3.ONE * lerpf(0.5, 1.5, near)

func take_the_hook() -> void:
	splash.emission_box_extents.x = 0.1
	splash.restart()

func break_surface(wide: float) -> void:
	bubbles.emitting = false
	splash.emission_box_extents.x = wide * 0.5
	drips.emission_box_extents.x = wide * 0.4
	splash.restart()
	drips.emitting = true

func settle() -> void:
	bubbles.emitting = false
	drips.emitting = false

static func _drops(amount: int, lasts: float, box: Vector3) -> CPUParticles3D:
	var drops := CPUParticles3D.new()
	drops.amount = amount
	drops.lifetime = lasts
	drops.emitting = false
	drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	drops.emission_box_extents = box
	drops.direction = Vector3.UP
	drops.spread = 28.0
	drops.gravity = Vector3(0, -8.0, 0)
	drops.scale_amount_min = 0.02
	drops.scale_amount_max = 0.06
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 0.8
	ball.radial_segments = 6
	ball.rings = 3
	drops.mesh = ball
	var foam := StandardMaterial3D.new()
	foam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	foam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	foam.albedo_color = FOAM
	drops.material_override = foam
	return drops
