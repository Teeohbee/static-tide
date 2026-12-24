class_name SalvageModel
extends DeckKit
# A thing off the bed as you'd see it on the line, cut from the parts the sonar hears. Origin where it's hooked.

const SMALLER := 0.62  # The sonar's metres are generous
const DEPTH := 0.42

static func of(thing: SalvageThing, hook: float) -> SalvageModel:
	var kit := SalvageModel.new()
	kit.begin_part("catch")
	kit.push(0, 0, 0, 0, PI / 2.0)
	var top := thing.top_at(hook)
	for i in thing.parts.size():
		var part: Dictionary = thing.parts[i]
		var shape := PackedVector2Array()
		for point in SalvageThing.outline_of(part):
			shape.append(Vector2((-point.x if thing.flipped else point.x) - hook, top - point.y) * SMALLER)
		kit._cut_out(shape, DEPTH * 0.5 * (0.8 if part.shape == "disc" else 1.0) + i * 0.012, part.colour)
	kit.pop()
	for side: float in [-0.14, 0.14]:
		kit.tube(Vector3(side * SMALLER, 0, 0), Vector3(0, SteerHaul.STROP * SMALLER, 0), 0.012, 0.012, "cloth1", Role.CABLE, EXACT)
	kit.end_part()
	return kit

# Both faces and the rim, stood up by the frame it's drawn in
func _cut_out(shape: PackedVector2Array, half: float, paint: String) -> void:
	start(paint, Role.TANK)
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
