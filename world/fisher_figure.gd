class_name FisherFigure
extends Node3D
# The fisher in a yellow raincoat: hood, coat, boots and sleeves, built from primitives. Feet at the origin,
# facing -z. The same figure stands at the barge's bow and walks the quays.
#
# Animation hook: animate(stride, phase) is called every frame by whatever carries the figure. stride is 0
# standing still and 1 at a full walk; phase counts steps (one whole number per step). A restyled figure only
# needs the same method to plug into the walker and the barge.

const COAT := Color(0.95, 0.75, 0.15)
const SKIN := Color(0.8, 0.6, 0.45)
const BOOTS := Color(0.08, 0.16, 0.17)

var legs: Array[Node3D] = []
var arms: Array[Node3D] = []
var torso: Node3D

func _init() -> void:
	var b := WardBuilder.new(self)
	var coat_mat := WardBuilder.flat_material(COAT, 0.5)
	torso = Node3D.new()
	add_child(torso)
	var coat := CapsuleMesh.new()
	coat.radius = 0.3
	coat.height = 1.05
	var coat_mi := MeshInstance3D.new()
	coat_mi.mesh = coat
	coat_mi.material_override = coat_mat
	coat_mi.position.y = 0.72
	torso.add_child(coat_mi)
	b.sphere(torso, 0.22, Vector3(0, 1.38, 0), WardBuilder.flat_material(SKIN, 0.7))
	var hood := b.sphere(torso, 0.26, Vector3(0, 1.45, 0.04), coat_mat)
	hood.scale = Vector3(1, 0.8, 1)
	# Legs hang from the hips and swing about them; the boots poke out under the coat
	var boot_mat := WardBuilder.flat_material(BOOTS, 0.35)
	for side in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.position = Vector3(side * 0.13, 0.42, 0)
		add_child(hip)
		b.cylinder(hip, 0.08, 0.36, Vector3(0, -0.2, 0), boot_mat, 8)
		b.box(hip, Vector3(0.16, 0.09, 0.26), Vector3(0, -0.375, -0.04), boot_mat)
		legs.append(hip)
	# Sleeves from the shoulders
	for side in [-1.0, 1.0]:
		var shoulder := Node3D.new()
		shoulder.position = Vector3(side * 0.31, 1.12, 0)
		torso.add_child(shoulder)
		b.cylinder(shoulder, 0.075, 0.5, Vector3(0, -0.24, 0), coat_mat, 8)
		b.sphere(shoulder, 0.06, Vector3(0, -0.5, 0), WardBuilder.flat_material(SKIN, 0.7))
		arms.append(shoulder)

func animate(stride: float, phase: float) -> void:
	var swing := sin(phase * PI) * 0.55 * stride
	legs[0].rotation.x = swing
	legs[1].rotation.x = -swing
	arms[0].rotation.x = -swing * 0.8
	arms[1].rotation.x = swing * 0.8
	torso.rotation.y = swing * 0.12
