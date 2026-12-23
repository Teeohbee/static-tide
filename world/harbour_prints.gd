class_name HarbourPrints
extends RefCounted
# Cloth prints for the figures HarbourTailor makes, each a small tile drawn once. Colours are display values.

const SIZE := 96

static var _made := {}

static func herringbone(ground: Color, thread: Color) -> ImageTexture:
	return _print(["herringbone", ground, thread], func(x: int, y: int) -> Color:
		var column := floori(x / 24.0)
		var slant := x + y if column % 2 else y - x
		return thread if posmod(slant, 12) < 4 else ground)

static func corduroy(ground: Color) -> ImageTexture:
	return _print(["corduroy", ground], func(x: int, _y: int) -> Color:
		return ground.darkened([0.0, 0.03, 0.12, 0.34, 0.3, 0.08][floori(x % 12 / 2.0)]))

static func plaid(ground: Color, wide: Color, narrow: Color) -> ImageTexture:
	return _print(["plaid", ground, wide, narrow], func(x: int, y: int) -> Color:
		var colour := ground
		for along: int in [x, y]:
			if along % 48 < 16:
				colour = colour.lerp(wide, 0.45)
			elif along % 48 in [30, 31, 32]:
				colour = colour.lerp(narrow, 0.7)
		return colour)

static func knit(ground: Color, band: Color, dots: Color) -> ImageTexture:
	return _print(["knit", ground, band, dots], func(x: int, y: int) -> Color:
		var zig := absi(x % 24 - 12)
		var colour := ground
		if posmod(y - zig, 48) < 10:
			colour = band
		elif posmod(y - 26, 48) < 5 and x % 12 < 6:
			colour = dots
		return colour.darkened(0.1 if (x + absi(y % 6 - 3)) % 6 < 2 else 0.0))

static func _print(key: Array, at: Callable) -> ImageTexture:
	if not _made.has(key):
		var image := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGB8)
		for y: int in SIZE:
			for x: int in SIZE:
				image.set_pixel(x, y, at.call(x, y))
		image.generate_mipmaps()
		_made[key] = ImageTexture.create_from_image(image)
	return _made[key]
