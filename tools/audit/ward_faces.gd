class_name WardFaces
extends RefCounted
# Finds two shapes drawn with a face in the same place, which flicker against each other

const SAME_PLANE := 0.0015
const LEAST_AREA := 0.06
const SMALL := 0.004  # Square metres: a triangle too small to notice

static func doubled(solids: WardSolids) -> Array[Dictionary]:
	var planes := {}
	for n in solids.shapes.size():
		var shape := solids.shapes[n]
		if shape.role in [WardPalette.Role.CABLE, WardPalette.Role.LEAF]:
			continue
		for t in range(0, shape.triangles.size(), 3):
			var a := shape.triangles[t]
			var across := (shape.triangles[t + 1] - a).cross(shape.triangles[t + 2] - a)
			if across.length() * 0.5 < SMALL:
				continue
			var normal := across.normalized()
			var key := Vector4i(roundi(normal.x * 200), roundi(normal.y * 200), roundi(normal.z * 200), roundi(normal.dot(a) / SAME_PLANE / 2.0))
			if not planes.has(key):
				planes[key] = []
			planes[key].append([n, t])
	var found := {}
	for key: Vector4i in planes:
		var here: Array = planes[key]
		for i in here.size():
			for j in range(i + 1, here.size()):
				if here[i][0] == here[j][0]:
					continue
				var pair := Vector2i(mini(here[i][0], here[j][0]), maxi(here[i][0], here[j][0]))
				var one := solids.shapes[pair.x]
				var two := solids.shapes[pair.y]
				if not one.box.intersects(two.box.grow(0.01)):
					continue
				var shared := _shared(solids.shapes[here[i][0]], here[i][1], solids.shapes[here[j][0]], here[j][1])
				if shared.area > 0.0 and _shows(solids, shared):
					if not found.has(pair):
						found[pair] = {"a": "%s %s" % [one.part, WardPalette.Role.find_key(one.role)], "b": "%s %s" % [two.part, WardPalette.Role.find_key(two.role)], "boxes": [one.box, two.box], "area": 0.0, "at": shared.at}
					found[pair].area += shared.area
	var out: Array[Dictionary] = []
	out.assign(found.values().filter(func(pair: Dictionary) -> bool: return pair.area > LEAST_AREA))
	return out

# Not shut away inside something else
static func _shows(solids: WardSolids, face: Dictionary) -> bool:
	const OFF := 0.012
	var dot := AABB(face.at, Vector3.ZERO).grow(0.004)
	return solids.inside(PackedVector3Array([dot.position + face.out * OFF, dot.end + face.out * OFF]), PackedVector3Array(), 0.0).is_empty()

static func _shared(a: WardSolids.Shape, t: int, b: WardSolids.Shape, u: int) -> Dictionary:
	var origin := a.triangles[t]
	var x := (a.triangles[t + 1] - origin).normalized()
	var y := (a.triangles[t + 1] - origin).cross(a.triangles[t + 2] - origin).cross(x).normalized()
	var one := PackedVector2Array()
	var two := PackedVector2Array()
	for k in 3:
		one.append(Vector2((a.triangles[t + k] - origin).dot(x), (a.triangles[t + k] - origin).dot(y)))
		two.append(Vector2((b.triangles[u + k] - origin).dot(x), (b.triangles[u + k] - origin).dot(y)))
	for piece in Geometry2D.intersect_polygons(one, two):
		var area := 0.0
		var middle := Vector2.ZERO
		for k in piece.size():
			area += piece[k].cross(piece[(k + 1) % piece.size()]) * 0.5
			middle += piece[k] / piece.size()
		return {"area": absf(area), "at": origin + x * middle.x + y * middle.y, "out": x.cross(y)}
	return {"area": 0.0, "at": origin}
