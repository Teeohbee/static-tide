class_name SalvageModel
extends DeckKit
# A thing off the bed as you'd see it on the line, cut from the parts the sonar hears. Origin where it's hooked.

const SMALLER := 0.62  # The sonar's metres are generous
const DEPTH := 0.42
const COMES_ON := 0.03  # Lit from the first of dusk
const STOWED_SIZE := 0.75

static func of(thing: SalvageThing, hook: float) -> SalvageModel:
	var kit := SalvageModel.new()
	kit.begin_part("catch")
	kit.push(0, 0, 0, 0, PI / 2.0)
	var top := thing.top_at(hook)
	var look := SalvageLook.of(thing.name)
	for i in thing.parts.size() if look.is_empty() else 0:
		var part: Dictionary = thing.parts[i]
		var shape := PackedVector2Array()
		for point in thing.outlines[i]:
			shape.append(Vector2(point.x - hook, top - point.y) * SMALLER)
		kit._cut_out(shape, DEPTH * 0.5 * (0.8 if is_wheel(thing.parts, i) else 1.0) + i * 0.012, part.colour, part.get("lit", false))
	kit.pop()
	SalvageLook.draw(kit, look, Vector2(hook, top), SMALLER)
	for side: float in [-0.14, 0.14]:
		kit.tube(Vector3(side * SMALLER, 0, 0), Vector3(0, SteerHaul.STROP * SMALLER, 0), 0.012, 0.012, "cloth1", Role.CABLE, EXACT)
	kit.end_part()
	return kit

# A disc on its own is a wheel, thinner than what it carries; one drawn on something is a dial or a lamp, and sits proud
static func is_wheel(drawn: Array, i: int) -> bool:
	if drawn[i].shape != "disc":
		return false
	var middle := Vector2(drawn[i].at[0], drawn[i].at[1])
	return not drawn.slice(0, i).any(func(under: Dictionary) -> bool:
		return under.shape != "disc" and Geometry2D.is_point_in_polygon(middle, SalvageThing.outline_of(under)))

static func as_node(thing: SalvageThing, hook: float, surface: Material) -> Node3D:
	var made := Node3D.new()
	for piece: MeshInstance3D in of(thing, hook).to_pieces(surface):
		made.add_child(piece)
	return made

# Lays it on a deck, its underside at `spot`
static func lay(made: Node3D, spot: Vector3, place: int) -> void:
	var piece := made.get_child(0) as MeshInstance3D
	var bounds := piece.transform * piece.mesh.get_aabb()
	var turned := Basis(Vector3.UP, PI / 2.0 + 0.3 * (place + 1)).scaled(Vector3.ONE * STOWED_SIZE)
	made.transform = Transform3D(turned, spot - turned * Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z))

# Both faces and the rim, stood up by the frame it's drawn in
func _cut_out(shape: PackedVector2Array, half: float, paint: String, is_lit: bool) -> void:
	start(paint, Role.NEON if is_lit else Role.TANK, {"random": COMES_ON} if is_lit else {})
	for i in shape.size():
		var a := shape[i]
		var b := shape[(i + 1) % shape.size()]
		var out := Vector3(b.y - a.y, 0, a.x - b.x).normalized()
		quad(vertex(Vector3(a.x, -half, a.y), out, 0, 0), vertex(Vector3(b.x, -half, b.y), out, 1, 0), vertex(Vector3(b.x, half, b.y), out, 1, 1), vertex(Vector3(a.x, half, a.y), out, 0, 1))
	var corners := Geometry2D.triangulate_polygon(shape)
	for side: float in [-1.0, 1.0]:
		var rim: Array[int] = []
		for p in shape:
			rim.append(vertex(Vector3(p.x, side * half, p.y), Vector3.UP * side, p.x, p.y))
		for i in range(0, corners.size(), 3):
			triangle(rim[corners[i]], rim[corners[i + 1]], rim[corners[i + 2]])
