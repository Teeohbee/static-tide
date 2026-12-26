class_name WardSet
extends Node3D
# The ward and the city, and everything in them that moves by itself

const TUG_MOORING := Vector3(0.75, 0, -1.5)
const TUG_HEADING := -0.5
const TRAM_TRACK := 300.0
const WHEEL := Vector3(21, 29, -138)
static var TURBINE := WardPlan.on_b(9.8, 20.4, 1.0)

var tug_adrift := true  # Rocking at the reference's mooring; off once the game steers it

var tug: Node3D

func _ready() -> void:
	tug = $Tug
	add_child(WardSparks.new())
	$Boathook.free()
	($Fan as Node3D).position = Vector3(-3.6, -5.1, 5.4)
	($Turbine as Node3D).position = TURBINE
	($Wheel as Node3D).position = WHEEL

# The game sails its own tug: this one goes
func hand_over_the_tug() -> void:
	tug_adrift = false
	remove_child(tug)
	tug.queue_free()

func animate(t: float) -> void:
	if tug_adrift:
		tug.position = TUG_MOORING + Vector3(0.1 * sin(t * 0.31), 0.02 + 0.09 * sin(t * 0.83) + 0.04 * sin(t * 1.37 + 1.0), 0.08 * sin(t * 0.23))
		tug.basis = Basis.from_euler(Vector3(0.035 * sin(t * 0.71 + 0.6) + 0.012 * sin(t * 1.9), TUG_HEADING + 0.025 * sin(t * 0.19),
			0.022 * sin(t * 0.57)), EULER_ORDER_XYZ)
	($Carriage as Node3D).position = Vector3(fposmod(t * 0.55 + 9.0, 40.0) - 20.0, -7.6, 9.4 + 0.3 * sin(t * 0.1))
	($Fan as Node3D).rotation.y = t * 0.45
	($Turbine as Node3D).basis = Basis.from_euler(Vector3(0, -0.5, t * 1.6), EULER_ORDER_XYZ).scaled(Vector3.ONE * 0.62)
	move_the_city(self, t)

static func move_the_city(city: Node3D, t: float) -> void:
	(city.get_node("Wheel") as Node3D).rotation.z = t * 0.055
	var airship: Node3D = city.get_node("Airship")
	airship.position = Vector3(2.0 + 17.0 * sin(t * 0.021 + 0.2), 84.0 + 2.0 * sin(t * 0.13), -152)
	airship.rotation.y = 0.1 * sin(t * 0.05)
	for i in 3:
		var x := fposmod(t * (-12.0 if i == 1 else 14.0) + i * 96 + 40, TRAM_TRACK) - TRAM_TRACK / 2.0
		(city.get_node("Tram%d" % (i + 1)) as Node3D).position = Vector3(x, 33.8, -141.9 if i == 1 else -140.1)
