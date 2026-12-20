class_name WardScript
# The ward's own script, drawn as neon tube strokes. Each glyph is a few strokes on a cell 1 wide and 1.4 tall.

const STROKE := 0.09
const ADVANCE := 1.35
const LINE := 1.75

const GLYPHS := {
	"a": [[Vector2(0, 0), Vector2(0, 1.4)], [Vector2(0, 1.4), Vector2(1, 0.9)], [Vector2(0, 0.5), Vector2(1, 0.5)]],
	"e": [[Vector2(1, 1.4), Vector2(0, 0.7)], [Vector2(0, 0.7), Vector2(1, 0)], [Vector2(0.5, 0.35), Vector2(0.5, 1.05)]],
	"i": [[Vector2(0.5, 0), Vector2(0.5, 1.4)], [Vector2(0, 1.0), Vector2(1, 1.4)]],
	"k": [[Vector2(0, 1.4), Vector2(1, 1.4)], [Vector2(1, 1.4), Vector2(1, 0)], [Vector2(0, 0.7), Vector2(1, 0.7)], [Vector2(0, 0.7), Vector2(0, 0)]],
	"l": [[Vector2(0, 1.4), Vector2(0, 0)], [Vector2(0, 0), Vector2(1, 0.4)]],
	"m": [[Vector2(0, 0), Vector2(0.5, 1.4)], [Vector2(0.5, 1.4), Vector2(1, 0)], [Vector2(0, 1.4), Vector2(1, 1.4)]],
	"n": [[Vector2(0, 1.4), Vector2(1, 0)], [Vector2(1, 1.4), Vector2(1, 0.7)], [Vector2(0, 0.7), Vector2(0, 0)]],
	"o": [[Vector2(0, 0), Vector2(1, 0)], [Vector2(1, 0), Vector2(1, 1.4)], [Vector2(1, 1.4), Vector2(0, 1.4)], [Vector2(0.5, 0.7), Vector2(0.5, 0.7)]],
	"r": [[Vector2(0, 0), Vector2(0, 1.4)], [Vector2(0, 0.7), Vector2(1, 1.4)], [Vector2(0.5, 1.05), Vector2(1, 0)]],
	"s": [[Vector2(0, 1.4), Vector2(1, 1.4)], [Vector2(0, 0.7), Vector2(1, 0.7)], [Vector2(0, 0), Vector2(1, 0)], [Vector2(0.5, 1.4), Vector2(0.5, 0)]],
	"t": [[Vector2(0, 1.4), Vector2(1, 1.4)], [Vector2(0.5, 1.4), Vector2(0.5, 0)], [Vector2(0, 0), Vector2(0.5, 0.5)]],
	"u": [[Vector2(0, 1.4), Vector2(0, 0)], [Vector2(0, 0), Vector2(1, 0)], [Vector2(1, 0), Vector2(1, 1.4)], [Vector2(0.5, 1.4), Vector2(0.5, 0.7)]],
	"v": [[Vector2(0, 1.4), Vector2(0.5, 0)], [Vector2(0.5, 0), Vector2(1, 1.4)], [Vector2(0, 0.7), Vector2(1, 0.7)]],
}

# The letters of `text` the script can't draw ("" when it can draw them all); spaces and new lines are fine
static func missing(text: String) -> String:
	var out := ""
	for c in text:
		if c != " " and c != "\n" and not GLYPHS.has(c):
			out += c
	return out

# A mesh of tube strokes, `height` tall per letter, centred on the origin; "\n" starts a line below
static func mesh(text: String, height: float) -> ArrayMesh:
	var unit := height / 1.4
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lines := text.split("\n")
	var widest := 0
	for line in lines:
		widest = maxi(widest, line.length())
	var width := (widest - 1) * ADVANCE + 1.0
	var tall := (lines.size() - 1) * LINE + 1.4
	for row in lines.size():
		var line: String = lines[row]
		var x0 := -width * 0.5 + (widest - line.length()) * ADVANCE * 0.5
		var y0 := tall * 0.5 - 1.4 - row * LINE
		for i in line.length():
			for stroke: Array in GLYPHS.get(line[i], []):
				var a: Vector2 = (stroke[0] + Vector2(x0 + i * ADVANCE, y0)) * unit
				var b: Vector2 = (stroke[1] + Vector2(x0 + i * ADVANCE, y0)) * unit
				_tube(st, a, b, STROKE * unit)
	st.generate_normals()
	return st.commit()

static func _tube(st: SurfaceTool, a: Vector2, b: Vector2, thick: float) -> void:
	var box := BoxMesh.new()
	box.size = Vector3(a.distance_to(b) + thick, thick, thick * 0.6)
	var mid := (a + b) * 0.5
	var xf := Transform3D(Basis(Vector3.BACK, (b - a).angle()), Vector3(mid.x, mid.y, 0))
	st.append_from(box, 0, xf)
