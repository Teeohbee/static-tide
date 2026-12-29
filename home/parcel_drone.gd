class_name ParcelDrone
extends Node3D
# A Junk and Joy delivery drone, and the parcel under it

const Role := WardPalette.Role
const EXACT := {"exact": true}
const HANGS := 0.55  # The parcel's middle, below the drone's

var parcel: Node3D

func _init() -> void:
	name = "ParcelDrone"
	add_child(_make(draw))
	parcel = _make(draw_parcel.bind(Vector3(0, -HANGS, 0), 0.42))
	add_child(parcel)

static func draw(b: WardKit) -> void:
	b.box(Vector3.ZERO, Vector3(0.5, 0.16, 0.36), "cloth1", Role.TANK, EXACT)
	b.box(Vector3(0, 0.1, 0), Vector3(0.34, 0.06, 0.26), "npink", Role.TANK, EXACT)
	b.box(Vector3(0, 0, 0.19), Vector3(0.2, 0.06, 0.02), "njade", Role.LAMP, {"exact": true, "random": 0.03})
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var end := Vector3(x * 0.42, 0.06, z * 0.36)
			b.tube(Vector3(x * 0.2, 0.02, z * 0.14), end, 0.03, 0.025, "frame", Role.TANK, EXACT)
			b.pillar(end, 0.03, 0.03, 0.08, "cable", Role.METAL, EXACT)
			b.pillar(end + Vector3(0, 0.08, 0), 0.24, 0.24, 0.015, "tarp3", Role.TANK, {"sides": 12, "exact": true})
		b.tube(Vector3(x * 0.16, -0.08, -0.16), Vector3(x * 0.16, -0.2, -0.16), 0.015, 0.015, "cable", Role.METAL, EXACT)
		b.tube(Vector3(x * 0.16, -0.08, 0.16), Vector3(x * 0.16, -0.2, 0.16), 0.015, 0.015, "cable", Role.METAL, EXACT)

static func draw_parcel(b: WardKit, middle: Vector3, size: float) -> void:
	b.box(middle, Vector3(size, size * 0.8, size), "npink", Role.TANK, EXACT)
	b.box(middle, Vector3(size * 0.2, size * 0.8 + 0.02, size + 0.02), "cloth1", Role.TANK, EXACT)
	b.box(middle, Vector3(size + 0.02, size * 0.8 + 0.012, size * 0.2), "cloth1", Role.TANK, EXACT)

static func _make(build: Callable) -> Node3D:
	var kit := WardKit.new(7)
	build.call(kit)
	return kit.to_pieces(WardLook.SURFACE)[0]
