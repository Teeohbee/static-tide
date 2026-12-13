class_name PortraitKit
extends RefCounted
# The regulars' portraits, made in code. Each one is a few shapes on a 100 x 100 grid (polygons, circles, lines),
# turned into draw commands for one of two looks:
#   FILM: bone face, ink hair, the speaker's colour on clothes and one accent. The dialogue box, in the world's
#         film-title look.
#   FEED: three tones of one terminal colour with scanlines, like a call coming in. The relay, in the terminal's look.
# The same shapes serve both, so a regular looks like themselves on either side of the boundary. Commands are plain
# dictionaries so tests can read them; draw() is the only part that touches a canvas.

enum Look { FILM, FEED }

const BLINK_EVERY := 3.4  # Seconds between blinks
const BLINK_LENGTH := 0.12
const HAIR := Color("#1b1b26")
const SCANLINE_GAP := 3.0
const SCANLINE := Color(0.027, 0.027, 0.047, 0.38)
const LINE_WIDTH := 1.6  # On the grid; scaled with the portrait

# Each part is [role, shape]: a polygon is an array of points; {"circle": centre, "radius": r};
# {"ring": centre, "radius": r} (an outline); {"line": [from, to]}. Roles pick the colour: cloth, skin, hair, accent,
# feature. eyes and mouth are drawn on top and animate.
const CAST := {
	"rui": {
		"parts": [
			["cloth", [Vector2(8, 100), Vector2(16, 78), Vector2(34, 70), Vector2(66, 70), Vector2(84, 78), Vector2(92, 100)]],
			["accent", [Vector2(38, 100), Vector2(40, 76), Vector2(60, 76), Vector2(62, 100)]],  # Apron
			["skin", [Vector2(44, 60), Vector2(56, 60), Vector2(57, 72), Vector2(43, 72)]],
			["skin", [Vector2(34, 30), Vector2(66, 30), Vector2(68, 48), Vector2(62, 62), Vector2(50, 67), Vector2(38, 62), Vector2(32, 48)]],
			["hair", {"circle": Vector2(50, 17), "radius": 9.0}],  # Bun
			["hair", [Vector2(31, 42), Vector2(32, 26), Vector2(42, 20), Vector2(58, 20), Vector2(68, 26), Vector2(69, 42), Vector2(64, 32), Vector2(36, 32)]],
			["accent", {"line": [Vector2(55, 8), Vector2(67, 24)]}],  # Hairpin
			["feature", {"ring": Vector2(42, 46), "radius": 6.0}],  # Glasses
			["feature", {"ring": Vector2(58, 46), "radius": 6.0}],
			["feature", {"line": [Vector2(48, 46), Vector2(52, 46)]}],
		],
		"eyes": [Vector2(42, 46), Vector2(58, 46)], "mouth": Vector2(50, 57), "mouth_width": 8.0, "slit_eyes": false,
	},
	"hex": {
		"parts": [
			["cloth", [Vector2(6, 100), Vector2(14, 76), Vector2(34, 66), Vector2(66, 66), Vector2(86, 76), Vector2(94, 100)]],
			["cloth", [Vector2(30, 70), Vector2(28, 40), Vector2(36, 22), Vector2(64, 22), Vector2(72, 40), Vector2(70, 70)]],  # Hood
			["skin", [Vector2(44, 58), Vector2(56, 58), Vector2(57, 70), Vector2(43, 70)]],
			["skin", [Vector2(36, 28), Vector2(64, 28), Vector2(66, 46), Vector2(60, 60), Vector2(50, 64), Vector2(40, 60), Vector2(34, 46)]],
			["hair", [Vector2(34, 38), Vector2(34, 24), Vector2(46, 15), Vector2(66, 17), Vector2(71, 30), Vector2(66, 50), Vector2(62, 36), Vector2(56, 28), Vector2(40, 31)]],
			["accent", [Vector2(33, 26), Vector2(67, 26), Vector2(67, 31), Vector2(33, 31)]],  # Goggles, pushed up
			["accent", [Vector2(37, 22), Vector2(48, 22), Vector2(48, 31), Vector2(37, 31)]],
			["accent", [Vector2(52, 22), Vector2(63, 22), Vector2(63, 31), Vector2(52, 31)]],
			["accent", {"circle": Vector2(33, 46), "radius": 4.0}],  # Headset
			["accent", {"line": [Vector2(33, 50), Vector2(42, 58)]}],
		],
		"eyes": [Vector2(43, 44), Vector2(57, 44)], "mouth": Vector2(50, 54), "mouth_width": 7.0, "slit_eyes": false,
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
}

static func has_portrait(who: String) -> bool:
	return CAST.has(who)

# Every point a portrait's shapes use, on its grid
static func grid_points(who: String) -> Array[Vector2]:
	var points: Array[Vector2] = []
	var portrait: Dictionary = CAST[who]
	for part: Array in portrait.parts:
		var shape = part[1]
		if shape is Array:
			points.append_array(shape)
		elif shape.has("line"):
			points.append_array(shape.line)
		else:
			var centre: Vector2 = shape.get("circle", shape.get("ring"))
			points.append(centre - Vector2(shape.radius, shape.radius))
			points.append(centre + Vector2(shape.radius, shape.radius))
	points.append_array(portrait.eyes)
	points.append(portrait.mouth)
	return points

# How far open the mouth is, 0 to 1. Shut when not talking; a chattering open-and-shut while a line types.
static func mouth_open(time: float, talking: bool) -> float:
	if not talking:
		return 0.0
	return maxf(0.0, sin(time * 14.0)) * absf(sin(time * 3.3 + 1.0))

static func is_blinking(time: float) -> bool:
	return fmod(time, BLINK_EVERY) < BLINK_LENGTH

static func role_colour(role: String, look: Look, colour: Color) -> Color:
	if look == Look.FILM:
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
# ring, line, eye, mouth, scanline) and what draw() needs for it.
static func commands(who: String, look: Look, colour: Color, rect: Rect2, time: float, talking: bool) -> Array:
	var portrait: Dictionary = CAST[who]
	var scale := rect.size / 100.0
	var to_rect := func(point: Vector2) -> Vector2: return rect.position + point * scale
	var width := LINE_WIDTH * scale.x
	var drawn: Array = []
	for part: Array in portrait.parts:
		var role: String = part[0]
		var shape = part[1]
		var part_colour := role_colour(role, look, colour)
		if shape is Array:
			var points := PackedVector2Array()
			for point: Vector2 in shape:
				points.append(to_rect.call(point))
			drawn.append({"kind": "polygon", "points": points, "colour": part_colour})
		elif shape.has("line"):
			drawn.append({"kind": "line", "from": to_rect.call(shape.line[0]), "to": to_rect.call(shape.line[1]),
				"colour": part_colour, "width": width})
		else:
			var kind := "circle" if shape.has("circle") else "ring"
			drawn.append({"kind": kind, "centre": to_rect.call(shape.get(kind)), "radius": shape.radius * scale.x,
				"colour": part_colour, "width": width})
	var feature := role_colour("feature", look, colour)
	var blinking := is_blinking(time)
	for eye: Vector2 in portrait.eyes:
		var size := Vector2(5.2, 1.4) if blinking or portrait.slit_eyes else Vector2(2.8, 3.2)
		drawn.append({"kind": "eye", "rect": Rect2(to_rect.call(eye - size / 2.0), size * scale), "colour": feature})
	var mouth_size := Vector2(portrait.mouth_width, 1.4 + mouth_open(time, talking) * 3.2)
	var mouth_corner: Vector2 = portrait.mouth - Vector2(portrait.mouth_width / 2.0, 0.7)
	drawn.append({"kind": "mouth", "rect": Rect2(to_rect.call(mouth_corner), mouth_size * scale), "colour": feature})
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
			"eye", "mouth", "scanline":
				canvas.draw_rect(command.rect, command.colour)
