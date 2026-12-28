class_name Glints
extends RefCounted
# Whether the glint over something special can be told from salvage's by its shape, as different eyes see it. No nodes.

# How each sees linear colour, from Machado, Oliveira and Fernandes (2009) at full strength
const EYES := {
	"most eyes": [Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)],
	"no red (protanopia)": [Vector3(0.152286, 1.052583, -0.204868), Vector3(0.114503, 0.786281, 0.099216), Vector3(-0.003882, -0.048116, 1.051998)],
	"no green (deuteranopia)": [Vector3(0.367322, 0.860646, -0.227968), Vector3(0.280085, 0.672501, 0.047413), Vector3(-0.011820, 0.042940, 0.968881)],
	"no blue (tritanopia)": [Vector3(1.255528, -0.076749, -0.178779), Vector3(-0.078411, 0.930809, 0.147602), Vector3(0.004733, 0.691367, 0.303900)],
	"grey": [Vector3(0.2126, 0.7152, 0.0722), Vector3(0.2126, 0.7152, 0.0722), Vector3(0.2126, 0.7152, 0.0722)],
}
const STANDS_OUT := 20.0  # CIELAB steps from the water; about 2 can just be seen
const BIGGER := 1.5  # Times as tall

static func seen(colour: Color, eyes: String) -> Color:
	var light := colour.srgb_to_linear()
	var all := Vector3(light.r, light.g, light.b)
	var rows: Array = EYES[eyes]
	return Color(clampf(rows[0].dot(all), 0, 1), clampf(rows[1].dot(all), 0, 1), clampf(rows[2].dot(all), 0, 1)).linear_to_srgb()

# Each pair of pictures is of the same water at the same moment, and each pair at another. {eyes, plain, special: how tall, contrast: the faintest special's with the water, is_told}
static func told_apart(plain: Array, special: Array) -> Array[Dictionary]:
	var told: Array[Dictionary] = []
	for eyes: String in EYES:
		var most := 0
		var least := 1000
		var faintest := INF
		for i in plain.size():
			most = maxi(most, int(measured(plain[i], special[i], eyes).x))
			var star := measured(special[i], plain[i], eyes)
			least = mini(least, int(star.x))
			faintest = minf(faintest, star.y)
		told.append({"eyes": eyes, "plain": most, "special": least, "contrast": snappedf(faintest, 0.1), "is_told": least > 0 and least >= most * BIGGER})
	return told

# The tallest unbroken upright line of glint in pixels, and its contrast with the water. A glint stands out and isn't in the other picture.
static func measured(picture: Image, other: Image, eyes: String) -> Vector2:
	var wide := picture.get_width()
	var tall := picture.get_height()
	var colours: Array[Color] = []
	for x in wide:
		for y in tall:
			colours.append(seen(picture.get_pixel(x, y), eyes))
	var water := _middling(colours)
	var best := Vector2(0, 1)
	for x in wide:
		var run := 0
		for y in tall:
			var colour := colours[x * tall + y]
			var is_glint := picture.get_pixel(x, y) != other.get_pixel(x, y) and lab(colour).distance_to(lab(water)) >= STANDS_OUT
			run = run + 1 if is_glint else 0
			if run > best.x:
				best = Vector2(run, Legibility.contrast(colour, water))
	return best

static func _middling(colours: Array[Color]) -> Color:
	var by_light := colours.duplicate()
	by_light.sort_custom(func(a: Color, b: Color) -> bool: return Legibility.luminance(a) < Legibility.luminance(b))
	return by_light[by_light.size() >> 1]

static func lab(colour: Color) -> Vector3:
	var light := colour.srgb_to_linear()
	var x := _bend((0.4124 * light.r + 0.3576 * light.g + 0.1805 * light.b) / 0.9505)
	var y := _bend(0.2126 * light.r + 0.7152 * light.g + 0.0722 * light.b)
	var z := _bend((0.0193 * light.r + 0.1192 * light.g + 0.9505 * light.b) / 1.089)
	return Vector3(116.0 * y - 16.0, 500.0 * (x - y), 200.0 * (y - z))

static func _bend(t: float) -> float:
	return pow(t, 1.0 / 3.0) if t > 0.008856 else 7.787 * t + 16.0 / 116.0
