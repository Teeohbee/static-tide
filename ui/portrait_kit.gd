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
		"palette": {"cloth": Color("a9713c"), "accent": HarbourProps.CREAM, "hair": Color("8f8a86"), "scarf": HarbourProps.OXBLOOD,
			"pattern": Color("c9962e"), "shades": Color("5a3216"), "skin": Color("c79a7c")},
	},
	"hex": {
		"parts": [
			["cloth", [Vector2(6, 100), Vector2(13, 78), Vector2(34, 69), Vector2(66, 69), Vector2(87, 78), Vector2(94, 100)]],
			["trim", [Vector2(16, 82), Vector2(30, 72), Vector2(70, 72), Vector2(84, 82), Vector2(80, 88), Vector2(20, 88)]],  # Cream yoke
			["skin", [Vector2(44, 57), Vector2(56, 57), Vector2(57, 71), Vector2(43, 71)]],
			["metal", [Vector2(31, 74), Vector2(35, 65), Vector2(65, 65), Vector2(69, 74), Vector2(60, 79), Vector2(40, 79)]],  # Helmet ring
			["skin", [Vector2(37, 28), Vector2(63, 28), Vector2(65, 46), Vector2(59, 59), Vector2(50, 63), Vector2(41, 59), Vector2(35, 46)]],
			["hair", [Vector2(33, 42), Vector2(33, 26), Vector2(40, 14), Vector2(50, 10), Vector2(60, 14), Vector2(67, 26), Vector2(67, 42), Vector2(63, 34), Vector2(50, 31), Vector2(37, 34)]],
			["accent", [Vector2(53, 11), Vector2(60, 14), Vector2(64, 21), Vector2(60, 31), Vector2(54, 31)]],  # What's left of the green
			["metal", [Vector2(31, 31), Vector2(33, 22), Vector2(67, 22), Vector2(69, 31), Vector2(60, 34), Vector2(40, 34)]],  # Visor, pushed up
			["accent", [Vector2(34, 29.5), Vector2(35, 24.5), Vector2(65, 24.5), Vector2(66, 29.5), Vector2(59, 31.5), Vector2(41, 31.5)]],
		],
		"eyes": [Vector2(43, 44), Vector2(57, 44)], "mouth": Vector2(50, 54), "mouth_width": 7, "slit_eyes": false,
		"palette": {"cloth": Color("b5622f"), "trim": HarbourProps.CREAM, "metal": Color("8f897c"), "accent": HarbourProps.HEX_GREEN, "hair": Color("8f887f"), "skin": Color("654232")},
	},
	"marta": {
		"parts": [
			["cloth", [Vector2(10, 100), Vector2(18, 76), Vector2(37, 69), Vector2(63, 69), Vector2(82, 76), Vector2(90, 100)]],
			["trim", [Vector2(33, 75), Vector2(35, 55), Vector2(46, 66), Vector2(50, 80)]],  # High collar
			["trim", [Vector2(67, 75), Vector2(65, 55), Vector2(54, 66), Vector2(50, 80)]],
			["skin", [Vector2(45, 57), Vector2(55, 57), Vector2(55, 68), Vector2(50, 72), Vector2(45, 68)]],
			["skin", [Vector2(38, 26), Vector2(62, 26), Vector2(64, 44), Vector2(58, 57), Vector2(50, 61), Vector2(42, 57), Vector2(36, 44)]],
			["hair", [Vector2(32, 56), Vector2(31, 28), Vector2(40, 16), Vector2(60, 16), Vector2(69, 28), Vector2(68, 56), Vector2(61, 54), Vector2(63, 34), Vector2(52, 26), Vector2(38, 34), Vector2(39, 54)]],  # Bob, parted to one side
			["metal", [Vector2(63, 38), Vector2(69, 38), Vector2(69, 48), Vector2(63, 48)]],  # Earpiece
			["accent", {"circle": Vector2(66, 43), "radius": 1.8}],
			["metal", {"line": [Vector2(65, 48), Vector2(58, 54)]}],
		],
		"eyes": [Vector2(44, 42), Vector2(56, 42)], "mouth": Vector2(50, 52), "mouth_width": 6, "slit_eyes": false,
		"palette": {"cloth": Color("5a3d4a"), "trim": Color("c9962e"), "metal": HarbourProps.STEEL_IN, "accent": Color("ff7a9c"), "hair": Color("4a2b20"), "skin": Color("a9775a")},
	},
	"yuki": {
		"parts": [
			["hair", [Vector2(27, 96), Vector2(29, 34), Vector2(71, 34), Vector2(73, 96), Vector2(60, 90), Vector2(40, 90)]],  # Down the back
			["cloth", [Vector2(12, 100), Vector2(20, 79), Vector2(37, 71), Vector2(63, 71), Vector2(80, 79), Vector2(88, 100)]],
			["trim", [Vector2(44, 74), Vector2(56, 74), Vector2(54, 100), Vector2(46, 100)]],  # Jumper
			["skin", [Vector2(44, 57), Vector2(56, 57), Vector2(57, 71), Vector2(43, 71)]],
			["skin", [Vector2(37, 28), Vector2(63, 28), Vector2(65, 46), Vector2(59, 59), Vector2(50, 63), Vector2(41, 59), Vector2(35, 46)]],
			["accent", [Vector2(34, 68), Vector2(38, 61), Vector2(62, 61), Vector2(66, 68), Vector2(61, 77), Vector2(39, 77)]],  # Scarf
			["accent", [Vector2(53, 74), Vector2(61, 73), Vector2(63, 95), Vector2(54, 96)]],
			["hair", [Vector2(29, 72), Vector2(30, 28), Vector2(40, 15), Vector2(60, 15), Vector2(70, 28), Vector2(71, 72), Vector2(65, 72), Vector2(64, 40), Vector2(36, 40), Vector2(35, 72)]],  # Fringe
		],
		"eyes": [Vector2(43, 46), Vector2(57, 46)], "mouth": Vector2(50, 55), "mouth_width": 6, "slit_eyes": false,
		"palette": {"cloth": HarbourLocals.BOTTLE, "trim": HarbourProps.CREAM, "accent": HarbourProps.MUSTARD, "hair": HarbourLocals.INK_HAIR, "skin": HarbourLocals.YUKI_SKIN},
	},
	"pell": {
		"parts": [
			["cloth", [Vector2(8, 100), Vector2(15, 78), Vector2(34, 69), Vector2(66, 69), Vector2(85, 78), Vector2(92, 100)]],
			["trim", [Vector2(33, 71), Vector2(42, 62), Vector2(50, 78), Vector2(40, 84)]],  # Orange collar
			["trim", [Vector2(67, 71), Vector2(58, 62), Vector2(50, 78), Vector2(60, 84)]],
			["skin", [Vector2(44, 58), Vector2(56, 58), Vector2(57, 70), Vector2(50, 77), Vector2(43, 70)]],
			["strap", [Vector2(62, 72), Vector2(68, 71), Vector2(38, 100), Vector2(30, 100)]],  # Satchel strap
			["accent", [Vector2(26, 86), Vector2(31, 79), Vector2(41, 80), Vector2(44, 88), Vector2(38, 93), Vector2(28, 93)]],  # Cap, clipped to it
			["skin", [Vector2(37, 28), Vector2(63, 28), Vector2(65, 46), Vector2(59, 59), Vector2(50, 63), Vector2(41, 59), Vector2(35, 46)]],
			["hair", [Vector2(32, 34), Vector2(29, 22), Vector2(36, 12), Vector2(46, 9), Vector2(50, 4), Vector2(56, 9), Vector2(66, 13), Vector2(71, 23), Vector2(68, 34), Vector2(50, 30)]],  # Tied up
			["trim", [Vector2(34, 36), Vector2(35, 30), Vector2(65, 30), Vector2(66, 36), Vector2(50, 34)]],  # Headband
		],
		"eyes": [Vector2(43, 45), Vector2(57, 45)], "mouth": Vector2(50, 55), "mouth_width": 7, "slit_eyes": false,
		"palette": {"cloth": Color("6f7a3c"), "trim": Color("ac5a32"), "strap": HarbourProps.LEATHER, "accent": HarbourProps.RUST, "hair": Color("261c1c"), "skin": Color("785138")},
	},
	"ines": {
		"parts": [
			["cloth", [Vector2(10, 100), Vector2(17, 77), Vector2(36, 69), Vector2(64, 69), Vector2(83, 77), Vector2(90, 100)]],
			["trim", [Vector2(43, 72), Vector2(57, 72), Vector2(55, 100), Vector2(45, 100)]],  # Jumper
			["skin", [Vector2(45, 56), Vector2(55, 56), Vector2(55, 68), Vector2(50, 74), Vector2(45, 68)]],
			["skin", [Vector2(38, 27), Vector2(62, 27), Vector2(64, 45), Vector2(58, 58), Vector2(50, 62), Vector2(42, 58), Vector2(36, 45)]],
			["hair", [Vector2(30, 56), Vector2(31, 27), Vector2(41, 15), Vector2(59, 15), Vector2(69, 27), Vector2(70, 56), Vector2(63, 54), Vector2(63, 36), Vector2(37, 36), Vector2(37, 54)]],
			["cloth", [Vector2(29, 78), Vector2(28, 52), Vector2(37, 56), Vector2(47, 76), Vector2(42, 82)]],  # Collar up
			["cloth", [Vector2(71, 78), Vector2(72, 52), Vector2(63, 56), Vector2(53, 76), Vector2(58, 82)]],
			["accent", [Vector2(35, 38), Vector2(49, 38), Vector2(48, 49), Vector2(39, 49)]],  # Shades
			["accent", [Vector2(65, 38), Vector2(51, 38), Vector2(52, 49), Vector2(61, 49)]],
			["shades", [Vector2(37, 40), Vector2(47, 40), Vector2(46, 47), Vector2(40, 47)]],
			["shades", [Vector2(63, 40), Vector2(53, 40), Vector2(54, 47), Vector2(60, 47)]],
			["accent", {"line": [Vector2(48, 40), Vector2(52, 40)]}],
		],
		"eyes": [Vector2(43, 43), Vector2(57, 43)], "mouth": Vector2(50, 54), "mouth_width": 6, "slit_eyes": false,
		"palette": {"cloth": HarbourProps.OXBLOOD, "trim": HarbourProps.CREAM, "accent": Color("c9962e"), "shades": Color("3a2116"), "hair": HarbourLocals.BROWN_HAIR, "skin": HarbourLocals.INES_SKIN},
	},
	"bo": {
		"parts": [
			["cloth", [Vector2(4, 100), Vector2(12, 80), Vector2(32, 70), Vector2(68, 70), Vector2(88, 80), Vector2(96, 100)]],
			["trim", [Vector2(12, 82), Vector2(50, 92), Vector2(88, 82), Vector2(90, 87), Vector2(50, 98), Vector2(10, 87)]],  # Poncho stripes
			["accent", [Vector2(24, 75), Vector2(50, 82), Vector2(76, 75), Vector2(80, 78), Vector2(50, 87), Vector2(20, 78)]],
			["skin", [Vector2(44, 57), Vector2(56, 57), Vector2(57, 71), Vector2(43, 71)]],
			["skin", [Vector2(37, 32), Vector2(63, 32), Vector2(65, 48), Vector2(59, 61), Vector2(50, 65), Vector2(41, 61), Vector2(35, 48)]],
			["hair", [Vector2(30, 36), Vector2(38, 36), Vector2(39, 58), Vector2(36, 90), Vector2(29, 90), Vector2(30, 58)]],  # Plaits, gone grey
			["hair", [Vector2(70, 36), Vector2(62, 36), Vector2(61, 58), Vector2(64, 90), Vector2(71, 90), Vector2(70, 58)]],
			["hat", [Vector2(10, 33), Vector2(28, 27), Vector2(72, 27), Vector2(90, 33), Vector2(68, 38), Vector2(32, 38)]],  # Brim
			["hat", [Vector2(33, 29), Vector2(36, 12), Vector2(46, 8), Vector2(50, 11), Vector2(54, 8), Vector2(64, 12), Vector2(67, 29)]],
			["accent", [Vector2(33, 29), Vector2(34, 24), Vector2(66, 24), Vector2(67, 29)]],
		],
		"eyes": [Vector2(43, 47), Vector2(57, 47)], "mouth": Vector2(50, 57), "mouth_width": 7, "slit_eyes": false,
		"palette": {"cloth": Color("8a7a3c"), "trim": Color("6e2f22"), "accent": HarbourProps.RUST, "hat": Color("564032"), "hair": HarbourProps.GREY_HAIR, "skin": Color("a37755")},
	},
	"sefa": {
		"parts": [
			["cloth", [Vector2(4, 100), Vector2(12, 78), Vector2(33, 69), Vector2(67, 69), Vector2(88, 78), Vector2(96, 100)]],
			["trim", [Vector2(40, 70), Vector2(60, 70), Vector2(57, 100), Vector2(43, 100)]],  # Jumper
			["skin", [Vector2(44, 57), Vector2(56, 57), Vector2(57, 71), Vector2(43, 71)]],
			["cloth", [Vector2(30, 74), Vector2(35, 62), Vector2(45, 74), Vector2(40, 82)]],  # Collar
			["cloth", [Vector2(70, 74), Vector2(65, 62), Vector2(55, 74), Vector2(60, 82)]],
			["skin", [Vector2(35, 30), Vector2(65, 30), Vector2(66, 47), Vector2(60, 60), Vector2(50, 64), Vector2(40, 60), Vector2(34, 47)]],
			["hair", [Vector2(32, 34), Vector2(37, 34), Vector2(37, 52), Vector2(33, 50)]],
			["hair", [Vector2(68, 34), Vector2(63, 34), Vector2(63, 52), Vector2(67, 50)]],
			["hat", [Vector2(16, 33), Vector2(32, 28), Vector2(68, 28), Vector2(84, 33), Vector2(66, 36), Vector2(34, 36)]],  # Brim
			["hat", [Vector2(34, 30), Vector2(37, 13), Vector2(63, 13), Vector2(66, 30)]],
			["accent", [Vector2(34, 30), Vector2(35, 25), Vector2(65, 25), Vector2(66, 30)]],
		],
		"eyes": [Vector2(43, 45), Vector2(57, 45)], "mouth": Vector2(50, 55), "mouth_width": 7, "slit_eyes": false,
		"palette": {"cloth": HarbourProps.RUST, "trim": Color("c9a24a"), "accent": Color("b5522a"), "hat": Color("54402c"), "hair": HarbourLocals.INK_HAIR, "skin": HarbourLocals.SEFA_SKIN},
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
