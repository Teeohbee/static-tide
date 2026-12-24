class_name ThingsKit
extends WardKit
# Placeholder shapes for what lies on the bottom, and the drowned room each lies in

const BOTTOM := -4.7
const FORMS := ["case", "pole", "block", "frame"]

# Its middle at the origin, its length along x, the heavy end where the weight is
func thing(what: Dictionary) -> void:
	begin_part("thing")
	var half: float = what.half
	var weight: float = what.weight_at
	var paint: String = what.get("paint", "sheet3")
	match what.get("form", "case"):
		"pole":
			tube(Vector3(-half, 0, 0), Vector3(half, 0, 0), 0.09, 0.09, "steel", Role.METAL, {"sides": 7})
			ball(Vector3(weight, 0, 0), Vector3(0.42, 0.42, 0.42), paint, Role.TANK, {"sides": 9})
		"block":
			box(Vector3(weight * 0.3, 0, 0), Vector3(half * 1.4, 0.4, 0.5), "steel", Role.SHEET)
			box(Vector3(weight, 0.12, 0), Vector3(0.75, 0.8, 0.75), paint, Role.SHEET)
		"frame":
			for z: float in [-0.35, 0.35]:
				box(Vector3(0, 0, z), Vector3(half * 2.0, 0.12, 0.12), "frame", Role.WOOD)
			for x: float in [-half, 0.0, half]:
				box(Vector3(x, 0, 0), Vector3(0.12, 0.12, 0.8), "frame", Role.WOOD)
			box(Vector3(weight, 0.05, 0), Vector3(0.6, 0.5, 0.8), paint, Role.SHEET)
		_:
			box(Vector3.ZERO, Vector3(half * 2.0, 0.3, 0.55), "wood", Role.WOOD)
			box(Vector3(weight, 0.18, 0), Vector3(0.6, 0.62, 0.66), paint, Role.SHEET)
	end_part()

# A roof with low walls round it, open one way
func room(gap: float) -> void:
	begin_part("room")
	box(Vector3(0, BOTTOM - 0.3, 0), Vector3(11, 0.6, 11), "slab", Role.WALL, EXACT)
	const PIECES := 14
	for i in PIECES:
		var angle := TAU * i / PIECES
		if absf(angle_difference(angle, gap)) < TowHaul.GAP + 0.12:
			continue
		var at := Vector2.from_angle(angle) * (TowHaul.ROOM + 0.9)
		box(Vector3(at.x, BOTTOM + 0.55, at.y), Vector3(0.45, 1.3, 1.65), "frame", Role.WALL, {"turn_y": -angle, "exact": true})
	end_part()

func piece(part_name: String, material: Material) -> WardPiece:
	var made := WardPiece.new()
	made.name = part_name
	made.mesh = mesh_of(part_name)
	made.material_override = material
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return made
