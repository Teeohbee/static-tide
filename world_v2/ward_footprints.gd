class_name WardFootprints
extends Resource
# What stands on each deck, baked from the drawn ward (world_v2/tools/bake.gd): one map a strip, one byte a cell,
# set where a body can't be

const CELL := 0.1
const BODY := 0.2
const BODY_FROM := 0.4
const BODY_TO := 1.65
const DEEP := 0.04

@export var maps: Array[PackedByteArray] = []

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
	return found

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
