class_name WardFootprints
extends Resource
# What stands on each deck, baked from the drawn ward (world_v2/tools/bake.gd): one map a strip, one byte a cell,
# set where a body can't be. And round the decks, where the camera's lens can't be.

const CELL := 0.1
const BODY := 0.2
const BODY_FROM := 0.4
const BODY_TO := 1.65
const DEEP := 0.04

const LENS := 0.2
const LENS_CELL := 0.25
const LENS_SPACE := AABB(Vector3(-15, 1.5, -26), Vector3(30, 17, 56))

@export var maps: Array[PackedByteArray] = []
@export var lens := PackedByteArray()

# One map for each strip of deck: where a body would be inside something
static func of_decks(solids: WardSolids, bare_decks: WardDecks) -> WardFootprints:
	var found := WardFootprints.new()
	for strip in bare_decks.strips:
		var size := strip.size()
		var map := PackedByteArray()
		map.resize(size.x * size.y)
		for x in size.x:
			for y in size.y:
				map[y * size.x + x] = int(not in_the_way(solids, strip.middle_of(Vector2i(x, y))).is_empty())
		found.maps.append(map)
	found._map_the_lens(solids)
	return found

func _map_the_lens(solids: WardSolids) -> void:
	var size := _lens_size()
	lens.resize(size.x * size.y * size.z)
	for shape in solids.shapes:
		if shape.role == WardPalette.Role.CABLE:
			continue
		for i in shape.pieces.size():
			var reach := shape.boxes[i].grow(LENS).intersection(LENS_SPACE)
			if not reach.has_volume():
				continue
			var from := _lens_cell(reach.position)
			var to := _lens_cell(reach.end - Vector3.ONE * 0.001)
			for x in range(from.x, to.x + 1):
				for y in range(from.y, to.y + 1):
					for z in range(from.z, to.z + 1):
						var n := x + size.x * (y + size.y * z)
						if lens[n] == 0:
							var half := Vector3.ONE * (LENS + LENS_CELL / 2.0)
							var middle := LENS_SPACE.position + (Vector3(x, y, z) + Vector3.ONE * 0.5) * LENS_CELL
							lens[n] = int(WardSolids.apart(PackedVector3Array(block(middle - Vector3(0, half.y, 0), half, half.y * 2.0)),
								shape.pieces[i], PackedVector3Array(), shape.axes[i], 0.0) < 0.0)

static func _lens_size() -> Vector3i:
	return Vector3i((LENS_SPACE.size / LENS_CELL).ceil())

static func _lens_cell(at: Vector3) -> Vector3i:
	return Vector3i(((at - LENS_SPACE.position) / LENS_CELL).floor())

# Whether a camera at a point would be looking out from inside something
func fills_the_lens(at: Vector3) -> bool:
	if lens.is_empty() or not LENS_SPACE.has_point(at):
		return false
	var size := _lens_size()
	var cell := _lens_cell(at)
	return lens[cell.x + size.x * (cell.y + size.y * cell.z)] == 1

static func in_the_way(solids: WardSolids, at: Vector3, deep := DEEP) -> Array[WardSolids.Shape]:
	return solids.inside(block(at + Vector3(0, BODY_FROM, 0), Vector3(BODY, 0, BODY), BODY_TO - BODY_FROM),
		PackedVector3Array(), deep)

static func block(foot: Vector3, half: Vector3, height: float) -> PackedVector3Array:
	var points := PackedVector3Array()
	for x: float in [-half.x, half.x]:
		for z: float in [-half.z, half.z]:
			for y: float in [0.0, height]:
				points.append(foot + Vector3(x, y, z))
	return points
