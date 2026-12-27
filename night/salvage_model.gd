class_name SalvageModel
extends DeckKit
# A thing off the bed as you'd see it on the line, drawn from its look. Origin where it's hooked.

const SMALLER := 0.62  # The sonar's metres are generous
const STOWED_SIZE := 0.75

static func of(thing: SalvageThing, hook: float) -> SalvageModel:
	var kit := SalvageModel.new()
	kit.begin_part("catch")
	var look := SalvageLook.of(thing.name)
	var from := Vector2(hook, thing.top_at(hook))
	var is_missed: bool = Treasures.record(thing.treasure).get("kind", "") == Treasures.ITEM
	SalvageLook.draw(kit, look + SeaGrowth.on(look, thing, is_missed), from, SMALLER, is_missed)
	for side: float in [-0.14, 0.14]:
		kit.tube(Vector3(side * SMALLER, 0, 0), Vector3(0, SteerHaul.STROP * SMALLER, 0), 0.012, 0.012, "cloth1", Role.CABLE, EXACT)
	kit.end_part()
	return kit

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
