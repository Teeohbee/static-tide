class_name PortraitKit
extends RefCounted
# The regulars' portraits, made in code. Each one is a few shapes on a 100 x 100 grid (polygons, circles, lines),
# turned into draw commands for one of two looks:
#   FILM: bone face, ink hair, the speaker's colour on clothes and one accent. The dialogue box, in the world's
#         film-title look.
#   FEED: three tones of one terminal colour with scanlines, like a call coming in. The relay, in the terminal's look.
# The same shapes serve both, so a regular looks like themselves on either side of the boundary. Faces are cut into
# flat planes like the figures' heads (ADR 0006), with nothing drawn on them; a speaking head nods. Commands are plain
# dictionaries so tests can read them; draw() is the only part that touches a canvas.

enum Look { FILM, FEED }

const NOD_DEPTH := 1.6  # Grid units the head dips on each beat of speech
const HAIR := Color("#1b1b26")
const SCANLINE_GAP := 3.0
const SCANLINE := Color(0.027, 0.027, 0.047, 0.38)
const LINE_WIDTH := 1.6  # On the grid; scaled with the portrait

# Each part is [role, shape]: a polygon is an array of points; {"circle": centre, "radius": r};
# {"ring": centre, "radius": r} (an outline); {"line": [from, to]}. Roles pick the colour: cloth, skin, hair, accent,
# feature. eyes and mouth are never drawn: they place the face's planes (face_planes).
const CAST := {
	"rui": {
		"parts": [
			["cloth", [Vector2(4, 100), Vector2(12, 78), Vector2(32, 70), Vector2(68, 70), Vector2(88, 78), Vector2(96, 100)]],
			["accent", [Vector2(24, 73), Vector2(42, 67), Vector2(46, 100), Vector2(18, 100)]],  # Fleece collar
			["accent", [Vector2(76, 73), Vector2(58, 67), Vector2(54, 100), Vector2(82, 100)]],
			["skin", [Vector2(43, 58), Vector2(57, 58), Vector2(57, 72), Vector2(43, 72)]],
			["scarf", [Vector2(41, 66), Vector2(59, 66), Vector2(56, 76), Vector2(60, 90), Vector2(50, 80), Vector2(41, 88), Vector2(45, 76)]],  # Knot
			["skin", [Vector2(34, 32), Vector2(66, 32), Vector2(67, 49), Vector2(61, 61), Vector2(50, 66), Vector2(39, 61), Vector2(33, 49)]],
			["hair", [Vector2(32, 46), Vector2(32, 33), Vector2(50, 27), Vector2(68, 33), Vector2(68, 46), Vector2(62, 36), Vector2(50, 33), Vector2(38, 36)]],
			["scarf", [Vector2(28, 54), Vector2(28, 28), Vector2(38, 14), Vector2(50, 10), Vector2(62, 14), Vector2(72, 28), Vector2(72, 54), Vector2(67, 34), Vector2(50, 25), Vector2(33, 34)]],  # Headscarf
			["pattern", {"circle": Vector2(40, 20), "radius": 2.6}],
			["pattern", {"circle": Vector2(50, 17), "radius": 2.6}],
			["pattern", {"circle": Vector2(60, 20), "radius": 2.6}],
			["pattern", {"circle": Vector2(33, 28), "radius": 2.4}],
			["pattern", {"circle": Vector2(67, 28), "radius": 2.4}],
			["shades", [Vector2(35, 42), Vector2(48, 42), Vector2(47, 51), Vector2(38, 51)]],
			["shades", [Vector2(65, 42), Vector2(52, 42), Vector2(53, 51), Vector2(62, 51)]],
			["feature", {"line": [Vector2(48, 43), Vector2(52, 43)]}],
		],
		"eyes": [Vector2(42, 46), Vector2(58, 46)], "mouth": Vector2(50, 57), "mouth_width": 8.0, "slit_eyes": false,
		"palette": {"cloth": Color("a9713c"), "accent": Color("d9c9a3"), "hair": Color("8f8a86"), "scarf": Color("5e1f22"),
			"pattern": Color("c9962e"), "shades": Color("5a3216"), "skin": Color("c79a7c")},
	},
	"hex": {
		"parts": [
			["cloth", [Vector2(6, 100), Vector2(14, 76), Vector2(34, 66), Vector2(66, 66), Vector2(86, 76), Vector2(94, 100)]],
			["cloth", [Vector2(32, 72), Vector2(30, 56), Vector2(40, 62), Vector2(60, 62), Vector2(70, 56), Vector2(68, 72)]],  # Collar up
			["skin", [Vector2(44, 56), Vector2(56, 56), Vector2(57, 68), Vector2(43, 68)]],
			["skin", [Vector2(37, 28), Vector2(63, 28), Vector2(65, 46), Vector2(59, 58), Vector2(50, 62), Vector2(41, 58), Vector2(35, 46)]],
			["hair", [Vector2(44, 30), Vector2(42, 14), Vector2(50, 4), Vector2(58, 14), Vector2(56, 30)]],  # Fin
			["hair", [Vector2(36, 34), Vector2(37, 27), Vector2(63, 27), Vector2(64, 34), Vector2(58, 30), Vector2(42, 30)]],
			["accent", [Vector2(34, 39), Vector2(66, 39), Vector2(66, 48), Vector2(34, 48)]],  # Visor
			["feature", {"line": [Vector2(34, 43), Vector2(31, 40)]}],  # Strap
			["feature", {"line": [Vector2(66, 43), Vector2(69, 40)]}],
			["cloth", [Vector2(70, 72), Vector2(84, 76), Vector2(86, 100), Vector2(74, 100)]],  # Bag
		],
		"eyes": [Vector2(43, 44), Vector2(57, 44)], "mouth": Vector2(50, 54), "mouth_width": 7.0, "slit_eyes": true,
		"palette": {"cloth": Color(0.1, 0.12, 0.14), "accent": Color(0.3, 1.0, 0.5), "hair": Color(0.25, 0.85, 0.5)},
	},
	"marta": {
		"parts": [
			["cloth", [Vector2(10, 100), Vector2(20, 74), Vector2(38, 68), Vector2(62, 68), Vector2(80, 74), Vector2(90, 100)]],
			["accent", [Vector2(36, 70), Vector2(40, 54), Vector2(47, 72)]],  # High collar
			["accent", [Vector2(64, 70), Vector2(60, 54), Vector2(53, 72)]],
			["skin", [Vector2(45, 58), Vector2(55, 58), Vector2(55, 68), Vector2(45, 68)]],
			["skin", [Vector2(38, 26), Vector2(62, 26), Vector2(64, 44), Vector2(58, 58), Vector2(50, 62), Vector2(42, 58), Vector2(36, 44)]],
			["hair", [Vector2(33, 54), Vector2(32, 28), Vector2(42, 17), Vector2(58, 17), Vector2(68, 28), Vector2(67, 54), Vector2(62, 54), Vector2(62, 32), Vector2(50, 25), Vector2(38, 32), Vector2(38, 54)]],
			["accent", [Vector2(62, 40), Vector2(66, 40), Vector2(66, 45), Vector2(62, 45)]],  # Earpiece
			["accent", {"line": [Vector2(64, 45), Vector2(59, 53)]}],
		],
		"eyes": [Vector2(44, 42), Vector2(56, 42)], "mouth": Vector2(50, 52), "mouth_width": 6.0, "slit_eyes": true,
	},
	"yuki": {
		"parts": [
			["cloth", [Vector2(10, 100), Vector2(18, 76), Vector2(36, 69), Vector2(64, 69), Vector2(82, 76), Vector2(90, 100)]],
			["skin", [Vector2(45, 58), Vector2(55, 58), Vector2(55, 70), Vector2(45, 70)]],
			["accent", [Vector2(35, 69), Vector2(65, 69), Vector2(60, 78), Vector2(40, 78)]],  # Scarf
			["skin", [Vector2(37, 27), Vector2(63, 27), Vector2(65, 45), Vector2(59, 59), Vector2(50, 63), Vector2(41, 59), Vector2(35, 45)]],
			["hair", [Vector2(32, 66), Vector2(31, 30), Vector2(40, 17), Vector2(60, 17), Vector2(69, 30), Vector2(68, 66), Vector2(63, 66), Vector2(63, 33), Vector2(50, 26), Vector2(37, 33), Vector2(37, 66)]],
		],
		"eyes": [Vector2(44, 43), Vector2(56, 43)], "mouth": Vector2(50, 53), "mouth_width": 6.0, "slit_eyes": false,
		"palette": {"cloth": Color(0.08, 0.14, 0.13), "accent": Color(0.5, 0.36, 0.08)},
	},
	"pell": {
		"parts": [
			["cloth", [Vector2(8, 100), Vector2(16, 77), Vector2(34, 70), Vector2(66, 70), Vector2(84, 77), Vector2(92, 100)]],
			["accent", [Vector2(30, 72), Vector2(36, 70), Vector2(76, 100), Vector2(68, 100)]],  # Satchel strap
			["skin", [Vector2(44, 59), Vector2(56, 59), Vector2(57, 71), Vector2(43, 71)]],
			["skin", [Vector2(35, 30), Vector2(65, 30), Vector2(66, 47), Vector2(60, 60), Vector2(50, 64), Vector2(40, 60), Vector2(34, 47)]],
			["hair", [Vector2(34, 38), Vector2(35, 30), Vector2(65, 30), Vector2(66, 38), Vector2(60, 33), Vector2(40, 33)]],
			["accent", [Vector2(33, 31), Vector2(34, 21), Vector2(44, 14), Vector2(58, 14), Vector2(66, 21), Vector2(67, 31)]],  # Cap
			["accent", [Vector2(26, 33), Vector2(50, 28), Vector2(50, 33), Vector2(28, 36)]],  # Peak
		],
		"eyes": [Vector2(43, 45), Vector2(57, 45)], "mouth": Vector2(50, 55), "mouth_width": 7.0, "slit_eyes": false,
		"palette": {"cloth": Color(0.1, 0.1, 0.14), "accent": Color(0.55, 0.22, 0.1)},
	},
	"ines": {
		"parts": [
			["cloth", [Vector2(10, 100), Vector2(18, 75), Vector2(36, 68), Vector2(64, 68), Vector2(82, 75), Vector2(90, 100)]],
			["cloth", [Vector2(33, 74), Vector2(31, 52), Vector2(40, 60), Vector2(60, 60), Vector2(69, 52), Vector2(67, 74)]],  # Collar up
			["skin", [Vector2(45, 56), Vector2(55, 56), Vector2(55, 66), Vector2(45, 66)]],
			["skin", [Vector2(38, 26), Vector2(62, 26), Vector2(64, 44), Vector2(58, 56), Vector2(50, 60), Vector2(42, 56), Vector2(36, 44)]],
			["hair", [Vector2(34, 50), Vector2(33, 26), Vector2(42, 16), Vector2(58, 16), Vector2(67, 26), Vector2(66, 50), Vector2(62, 50), Vector2(62, 30), Vector2(38, 30), Vector2(38, 50)]],
			["feature", [Vector2(37, 38), Vector2(63, 38), Vector2(62, 45), Vector2(52, 45), Vector2(50, 41), Vector2(48, 45), Vector2(38, 45)]],  # Shades
		],
		"eyes": [Vector2(44, 41), Vector2(56, 41)], "mouth": Vector2(50, 51), "mouth_width": 6.0, "slit_eyes": true,
		"palette": {"cloth": Color(0.2, 0.05, 0.06)},
	},
	"bo": {
		"parts": [
			["cloth", [Vector2(8, 100), Vector2(14, 80), Vector2(32, 72), Vector2(68, 72), Vector2(86, 80), Vector2(92, 100)]],
			["skin", [Vector2(44, 62), Vector2(56, 62), Vector2(57, 74), Vector2(43, 74)]],
			["skin", [Vector2(34, 32), Vector2(66, 32), Vector2(67, 50), Vector2(61, 63), Vector2(50, 67), Vector2(39, 63), Vector2(33, 50)]],
			["hair", [Vector2(33, 50), Vector2(33, 38), Vector2(37, 38), Vector2(38, 50)]],  # Grey at the temples
			["hair", [Vector2(67, 50), Vector2(67, 38), Vector2(63, 38), Vector2(62, 50)]],
			["accent", [Vector2(32, 36), Vector2(33, 24), Vector2(42, 16), Vector2(58, 16), Vector2(67, 24), Vector2(68, 36)]],  # Beanie
		],
		"eyes": [Vector2(43, 46), Vector2(57, 46)], "mouth": Vector2(50, 61), "mouth_width": 7.0, "slit_eyes": true,
		"palette": {"cloth": Color(0.15, 0.1, 0.08), "accent": Color(0.35, 0.16, 0.08), "hair": Color(0.55, 0.55, 0.58)},
	},
	"sefa": {
		"parts": [
			["cloth", [Vector2(6, 100), Vector2(14, 77), Vector2(33, 69), Vector2(67, 69), Vector2(86, 77), Vector2(94, 100)]],
			["skin", [Vector2(44, 58), Vector2(56, 58), Vector2(57, 70), Vector2(43, 70)]],
			["skin", [Vector2(35, 30), Vector2(65, 30), Vector2(66, 47), Vector2(60, 59), Vector2(50, 63), Vector2(40, 59), Vector2(34, 47)]],
			["accent", [Vector2(22, 31), Vector2(78, 31), Vector2(74, 26), Vector2(26, 26)]],  # Brim
			["accent", [Vector2(34, 27), Vector2(36, 14), Vector2(64, 14), Vector2(66, 27)]],  # Crown
			["hair", [Vector2(34, 40), Vector2(34, 31), Vector2(38, 31), Vector2(38, 42)]],
			["hair", [Vector2(66, 40), Vector2(66, 31), Vector2(62, 31), Vector2(62, 42)]],
		],
		"eyes": [Vector2(43, 44), Vector2(57, 44)], "mouth": Vector2(50, 54), "mouth_width": 7.0, "slit_eyes": false,
		"palette": {"cloth": Color(0.35, 0.16, 0.08)},
	},
}

const SILHOUETTE := "local_"  # local_<FigureKit archetype>: a stranger, drawn as their build in shadow

static func has_portrait(who: String) -> bool:
	return CAST.has(who) or (who.begins_with(SILHOUETTE) and FigureKit.ARCHETYPES.has(who.trim_prefix(SILHOUETTE)))

static func portrait(who: String) -> Dictionary:
	return CAST[who] if CAST.has(who) else silhouette(who.trim_prefix(SILHOUETTE))

# A stranger of one of FigureKit's builds: shoulders, head and height from the archetype, all in shadow
static func silhouette(archetype: String) -> Dictionary:
	var a: Dictionary = FigureKit.ARCHETYPES[archetype]
	var shoulders := 28.0 * float(a.shoulders)
	var head := 15.0 * float(a.head)
	var top := 12.0 + 30.0 * (1.0 - minf(float(a.height), 1.0))  # Shorter builds sit lower in the frame
	var lean := 10.0 * float(a.hunch)
	var neck := Vector2(50.0 + lean, top + head * 2.0 + 4.0)
	var centre := Vector2(50.0 + lean * 1.4, top + head)
	return {
		"parts": [
			["shadow", [Vector2(50.0 - shoulders - 10.0, 100), Vector2(50.0 - shoulders, neck.y + 12.0), Vector2(neck.x - 8.0, neck.y + 4.0),
				Vector2(neck.x + 8.0, neck.y + 4.0), Vector2(50.0 + shoulders, neck.y + 12.0), Vector2(50.0 + shoulders + 10.0, 100)]],
			["shadow", [neck + Vector2(-6, -6), neck + Vector2(6, -6), neck + Vector2(6, 6), neck + Vector2(-6, 6)]],
			["shadow", {"circle": centre, "radius": head}],
		],
		"eyes": [centre + Vector2(-head * 0.35, 0), centre + Vector2(head * 0.35, 0)],
		"mouth": centre + Vector2(0, head * 0.5), "mouth_width": head * 0.4, "slit_eyes": true,
		"shadowed": true,
	}

# Every point a portrait's shapes use, on its grid
static func grid_points(who: String) -> Array[Vector2]:
	var points: Array[Vector2] = []
	var design: Dictionary = portrait(who)
	for part: Array in design.parts:
		var shape: Variant = part[1]
		if shape is Array:
			points.append_array(shape)
		elif shape.has("line"):
			points.append_array(shape.line)
		else:
			var centre: Vector2 = shape.get("circle", shape.get("ring"))
			points.append(centre - Vector2(shape.radius, shape.radius))
			points.append(centre + Vector2(shape.radius, shape.radius))
	points.append_array(design.eyes)
	points.append(design.mouth)
	return points

# How far the head dips, 0 to NOD_DEPTH: still when quiet, a small nod on each beat while a line types
static func nod(time: float, talking: bool) -> float:
	if not talking:
		return 0.0
	return NOD_DEPTH * maxf(0.0, sin(time * 7.0)) * absf(sin(time * 1.7 + 1.0))

# The face's planes on the grid, from its outline (the largest skin polygon) and where its eyes and mouth sit: the
# side away from the light, the two eye sockets under the brow, the nose's lit and shadowed planes and the jaw's
# underside, each clipped to the face. [role, polygon]
static func face_planes(design: Dictionary) -> Array:
	var face := PackedVector2Array()
	for part: Array in design.parts:
		if part[0] == "skin" and part[1] is Array and (part[1] as Array).size() > face.size():
			face = PackedVector2Array(part[1])
	if face.size() < 3:
		return []
	var box := Rect2(face[0], Vector2.ZERO)
	for point in face:
		box = box.expand(point)
	var eyes: Array = design.eyes
	var eye_y: float = (eyes[0].y + eyes[1].y) * 0.5
	var mid: float = (eyes[0].x + eyes[1].x) * 0.5
	var mouth: Vector2 = design.mouth
	var planes := []
	var clip := func(role: String, poly: PackedVector2Array) -> void:
		for piece in Geometry2D.intersect_polygons(face, poly):
			planes.append([role, Array(piece)])
	clip.call("skin_shade", PackedVector2Array([Vector2(mid + 3.0, box.position.y), box.end + Vector2(0, -box.size.y), box.end, Vector2(mid + 1.0, box.end.y)]))
	for eye: Vector2 in eyes:
		clip.call("skin_dark", PackedVector2Array([eye + Vector2(-6.5, -3.0), eye + Vector2(6.5, -3.5), eye + Vector2(5.0, 2.5), eye + Vector2(-5.0, 2.0)]))
	var nose_foot := mouth.y - 3.5
	clip.call("skin_light", PackedVector2Array([Vector2(mid - 0.5, eye_y + 1.0), Vector2(mid + 0.5, eye_y + 1.0), Vector2(mid + 1.0, nose_foot), Vector2(mid - 3.5, nose_foot)]))
	clip.call("skin_dark", PackedVector2Array([Vector2(mid + 0.5, eye_y + 1.0), Vector2(mid + 4.0, nose_foot), Vector2(mid + 1.0, nose_foot)]))
	clip.call("skin_shade", PackedVector2Array([Vector2(box.position.x, mouth.y + 4.0), Vector2(box.end.x, mouth.y + 4.0), box.end, Vector2(box.position.x, box.end.y)]))
	return planes

static func role_colour(role: String, look: Look, colour: Color, palette := {}) -> Color:
	if role == "shadow":
		return colour.darkened(0.5) if look == Look.FILM else colour.darkened(0.55)
	var shades := {"skin_light": -0.08, "skin_shade": 0.22, "skin_dark": 0.42}
	if shades.has(role):
		var skin := role_colour("skin", look, colour, palette)
		var amount: float = shades[role]
		return skin.lightened(-amount) if amount < 0.0 else skin.darkened(amount)
	if look == Look.FILM:
		if palette.has(role):
			return palette[role]
		match role:
			"cloth": return colour.darkened(0.62)
			"skin": return UiKit.BONE
			"hair": return HAIR
			"accent": return colour
		return UiKit.INK
	match role:
		"cloth": return colour.darkened(0.58)
		"skin": return colour.darkened(0.1)
		"hair": return colour.darkened(0.8)
		"accent": return colour.lightened(0.6)
	return colour.darkened(0.85)

# The draw commands for one frame of a portrait inside rect. Each is a dictionary with a kind (polygon, circle,
# ring, line, scanline), whether it is part of the head (it nods), and what draw() needs for it.
static func commands(who: String, look: Look, colour: Color, rect: Rect2, time: float, talking: bool) -> Array:
	var design: Dictionary = portrait(who)
	var palette: Dictionary = design.get("palette", {})
	var scale := rect.size / 100.0
	var to_rect := func(point: Vector2) -> Vector2: return rect.position + point * scale
	var width := LINE_WIDTH * scale.x
	var neck_y: float = design.mouth.y + 9.0
	var dip := Vector2(0, nod(time, talking))
	var parts: Array = design.parts.duplicate()
	if not design.get("shadowed", false):
		var planes := face_planes(design)
		var at := parts.size()
		for i in parts.size():
			if parts[i][0] == "skin" and parts[i][1] is Array and (parts[i][1] as Array).size() > 4:
				at = i + 1
		for plane: Array in planes:
			parts.insert(at, plane)
			at += 1
	var drawn: Array = []
	for part: Array in parts:
		var role: String = part[0]
		var shape: Variant = part[1]
		var part_colour := role_colour(role, look, colour, palette)
		var head := _centre(shape).y < neck_y
		var place := func(point: Vector2) -> Vector2: return to_rect.call(point + (dip if head else Vector2.ZERO))
		if shape is Array:
			var points := PackedVector2Array()
			for point: Vector2 in shape:
				points.append(place.call(point))
			drawn.append({"kind": "polygon", "points": points, "colour": part_colour, "head": head})
		elif shape.has("line"):
			drawn.append({"kind": "line", "from": place.call(shape.line[0]), "to": place.call(shape.line[1]),
				"colour": part_colour, "width": width, "head": head})
		else:
			var kind := "circle" if shape.has("circle") else "ring"
			drawn.append({"kind": kind, "centre": place.call(shape.get(kind)), "radius": shape.radius * scale.x,
				"colour": part_colour, "width": width, "head": head})
	if look == Look.FEED:
		var y := 0.0
		while y < rect.size.y:
			drawn.append({"kind": "scanline", "rect": Rect2(rect.position + Vector2(0, y), Vector2(rect.size.x, 1)),
				"colour": SCANLINE})
			y += SCANLINE_GAP
	return drawn

static func draw(canvas: CanvasItem, drawn: Array) -> void:
	for command: Dictionary in drawn:
		match command.kind:
			"polygon":
				canvas.draw_colored_polygon(command.points, command.colour)
			"circle":
				canvas.draw_circle(command.centre, command.radius, command.colour)
			"ring":
				canvas.draw_arc(command.centre, command.radius, 0.0, TAU, 32, command.colour, command.width, true)
			"line":
				canvas.draw_line(command.from, command.to, command.colour, command.width, true)
			"scanline":
				canvas.draw_rect(command.rect, command.colour)

static func _centre(shape: Variant) -> Vector2:
	if shape is Array:
		var sum := Vector2.ZERO
		for point: Vector2 in shape:
			sum += point
		return sum / maxf(1.0, (shape as Array).size())
	if shape.has("line"):
		return (shape.line[0] + shape.line[1]) * 0.5
	return shape.get("circle", shape.get("ring"))
