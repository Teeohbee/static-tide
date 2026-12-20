class_name ProcMesh
## Procedural mesh helpers for Static Tide: bevelled boxes, tubes along curves,
## lofted hulls, and a merger that bakes many parts into one mesh per material
## (few draw calls, which matters on Steam Deck).

static var _cache := {}


## Box with rounded edges and corners. `r` is the bevel radius, `steps` its segments.
static func rounded_box(size: Vector3, r := 0.05, steps := 2) -> ArrayMesh:
	var key := "rb%s_%s_%d" % [size, r, steps]
	if _cache.has(key):
		return _cache[key]
	var h := size * 0.5
	r = minf(r, minf(h.x, minf(h.y, h.z)) * 0.95)
	var inner := h - Vector3.ONE * r
	var coords := func(e: float, ie: float) -> PackedFloat32Array:
		var a := PackedFloat32Array()
		for i in steps + 1:
			a.append(-e + (e - ie) * float(i) / steps)
		for i in steps + 1:
			a.append(ie + (e - ie) * float(i) / steps)
		return a
	var cx: PackedFloat32Array = coords.call(h.x, inner.x)
	var cy: PackedFloat32Array = coords.call(h.y, inner.y)
	var cz: PackedFloat32Array = coords.call(h.z, inner.z)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# six faces: axis, sign
	for axis in 3:
		for sgn: float in [-1.0, 1.0]:
			var ua := (axis + 1) % 3
			var va := (axis + 2) % 3
			var cu: PackedFloat32Array = [cx, cy, cz][ua]
			var cv: PackedFloat32Array = [cx, cy, cz][va]
			var grid := []
			for j in cv.size():
				var row := []
				for i in cu.size():
					var p := Vector3.ZERO
					p[axis] = h[axis] * sgn
					p[ua] = cu[i]
					p[va] = cv[j]
					var q := p.clamp(-inner, inner)
					var d := p - q
					var n := d.normalized() if d.length() > 1e-6 else Vector3.ZERO
					if n == Vector3.ZERO:
						n[axis] = sgn
					row.append([q + n * r, n, Vector2(float(i) / (cu.size() - 1), float(j) / (cv.size() - 1))])
				grid.append(row)
			for j in cv.size() - 1:
				for i in cu.size() - 1:
					var a: Array = grid[j][i]
					var b: Array = grid[j][i + 1]
					var c: Array = grid[j + 1][i + 1]
					var d2: Array = grid[j + 1][i]
					var tris := [a, c, b, a, d2, c] if sgn > 0 else [a, b, c, a, c, d2]
					for v: Array in tris:
						st.set_normal(v[1])
						st.set_uv(v[2])
						st.add_vertex(v[0])
	var m := st.commit()
	_cache[key] = m
	return m


## A tube along a polyline (pipes, cables, rails).
static func tube(points: PackedVector3Array, radius: float, sides := 6) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := []
	var loop := points.size() >= 4 and points[0].is_equal_approx(points[-1])
	var count := points.size() - 1 if loop else points.size()
	for i in count:
		var before := posmod(i - 1, count) if loop else maxi(i - 1, 0)
		var after := posmod(i + 1, count) if loop else mini(i + 1, count - 1)
		var t := (points[after] - points[before]).normalized()
		var up := Vector3.UP if absf(t.y) < 0.95 else Vector3.RIGHT
		var s := t.cross(up).normalized()
		var u := s.cross(t).normalized()
		var ring := []
		for k in sides:
			var a := TAU * k / sides
			var n := s * cos(a) + u * sin(a)
			ring.append([points[i] + n * radius, n])
		rings.append(ring)
	for i in (count if loop else count - 1):
		var next := (i + 1) % count
		for k in sides:
			var following := (k + 1) % sides
			var a: Array = rings[i][k]
			var b: Array = rings[i][following]
			var c: Array = rings[next][following]
			var d: Array = rings[next][k]
			for v: Array in [a, b, c, a, c, d]:
				st.set_normal(v[1])
				st.add_vertex(v[0])
	if not loop:
		var start_normal := (points[0] - points[1]).normalized()
		var end_normal := (points[-1] - points[-2]).normalized()
		for k in sides:
			var following := (k + 1) % sides
			st.set_normal(start_normal)
			st.add_vertex(points[0])
			st.add_vertex(rings[0][following][0])
			st.add_vertex(rings[0][k][0])
			st.set_normal(end_normal)
			st.add_vertex(points[-1])
			st.add_vertex(rings[-1][k][0])
			st.add_vertex(rings[-1][following][0])
	return st.commit()


## Points along a hanging cable between a and b.
static func catenary(a: Vector3, b: Vector3, sag: float, segments := 12) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for i in segments + 1:
		var t := float(i) / segments
		var p := a.lerp(b, t)
		p.y -= sag * 4.0 * t * (1.0 - t)
		pts.append(p)
	return pts


## A boat hull lofted along -Z (bow at -Z). Rounded bilge, raked bow, flat transom.
static func hull(length: float, beam: float, depth: float, sections := 14, around := 9) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := []
	for i in sections + 1:
		var t := float(i) / sections # 0 stern .. 1 bow
		var z := length * 0.5 - t * length
		var w := beam * 0.5 * (1.0 - pow(maxf(t - 0.55, 0.0) / 0.45, 1.8) * 0.97)
		var d := depth * (1.0 - pow(maxf(t - 0.6, 0.0) / 0.4, 1.5) * 0.6)
		var sheer := pow(t, 3.0) * depth * 0.35 # bow rises
		var ring := PackedVector3Array()
		for k in around + 1:
			var a := PI * float(k) / around # 0..PI, port gunwale -> keel -> starboard gunwale
			var x := -cos(a) * w
			var y := -sin(a) * d
			# flatten the bottom a bit
			y = maxf(y, -d * 0.92)
			ring.append(Vector3(x, y + sheer, z))
		rings.append(ring)
	for i in sections:
		for k in around:
			var a: Vector3 = rings[i][k]
			var b: Vector3 = rings[i][k + 1]
			var c: Vector3 = rings[i + 1][k + 1]
			var d: Vector3 = rings[i + 1][k]
			for v: Vector3 in [a, b, c, a, c, d]:
				st.add_vertex(v)
	var stern: PackedVector3Array = rings[0]
	var bow: PackedVector3Array = rings[-1]
	for k in range(1, around):
		st.add_vertex(stern[0])
		st.add_vertex(stern[k + 1])
		st.add_vertex(stern[k])
		st.add_vertex(bow[0])
		st.add_vertex(bow[k])
		st.add_vertex(bow[k + 1])
	st.generate_normals()
	return st.commit()


## Bakes many (mesh, transform, colour) parts into one mesh per material.
class Merger:
	var _parts := {} # Material -> [arrays accum]

	func add(mesh: Mesh, xf: Transform3D, mat: Material, color := Color.WHITE) -> void:
		if not _parts.has(mat):
			_parts[mat] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray(), "i": PackedInt32Array()}
		var acc: Dictionary = _parts[mat]
		var basis := xf.basis.inverse().transposed()
		for s in mesh.get_surface_count():
			var arr := mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var uvs: Variant = arr[Mesh.ARRAY_TEX_UV]
			var idx: Variant = arr[Mesh.ARRAY_INDEX]
			var base: int = acc.v.size()
			for k in verts.size():
				acc.v.append(xf * verts[k])
				acc.n.append((basis * norms[k]).normalized() if norms.size() > k else Vector3.UP)
				acc.uv.append(uvs[k] if uvs != null and uvs.size() > k else Vector2.ZERO)
				acc.c.append(color)
			if idx != null and idx.size() > 0:
				for k: int in idx:
					acc.i.append(base + k)
			else:
				for k in verts.size():
					acc.i.append(base + k)

	func add_box(size: Vector3, pos: Vector3, mat: Material, color := Color.WHITE, r := 0.04, rot := Vector3.ZERO) -> void:
		add(ProcMesh.rounded_box(size, r), Transform3D(Basis.from_euler(rot), pos), mat, color)

	func commit(parent: Node3D, name: String, shadows := true) -> void:
		var i := 0
		for mat: Material in _parts:
			var acc: Dictionary = _parts[mat]
			if acc.v.is_empty():
				continue
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = acc.v
			arr[Mesh.ARRAY_NORMAL] = acc.n
			arr[Mesh.ARRAY_TEX_UV] = acc.uv
			arr[Mesh.ARRAY_COLOR] = acc.c
			arr[Mesh.ARRAY_INDEX] = acc.i
			var m := ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			var mi := MeshInstance3D.new()
			mi.name = "%s%d" % [name, i]
			mi.mesh = m
			mi.material_override = mat
			if not shadows:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(mi)
			i += 1
		_parts.clear()
