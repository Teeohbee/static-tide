class_name WardNoise
extends RefCounted
# The tiling noise every ward shader reads: R and G are soft fractals, B is white, A is cells

const SIZE := 256
const OCTAVES := 5

static var _seed := 9

static func make() -> ImageTexture:
	_seed = 9
	var lattices: Array[PackedFloat32Array] = []
	for k in 12:
		var lattice := PackedFloat32Array()
		lattice.resize(SIZE * SIZE)
		for i in lattice.size():
			lattice[i] = _next()
		lattices.append(lattice)
	var image := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBAH)
	for y in SIZE:
		for x in SIZE:
			var a := 0.0
			var b := 0.0
			var weight := 0.5
			var period := 8
			for o in OCTAVES:
				a += weight * _smooth(lattices[o], x, y, period)
				b += weight * _smooth(lattices[o + OCTAVES], x, y, period)
				weight *= 0.5
				period *= 2
			image.set_pixel(x, y, Color(_stretch(a), _stretch(b), _next(), lattices[11][y * SIZE + x]))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

static func _next() -> float:
	_seed = _seed * 16807 % 2147483647
	return _seed / 2147483647.0

static func _stretch(v: float) -> float:
	return clampf((v / 0.96875 - 0.5) * 1.75 + 0.5, 0.0, 1.0)

static func _smooth(lattice: PackedFloat32Array, x: int, y: int, period: int) -> float:
	var cell := float(SIZE) / period
	var i := floori(x / cell)
	var j := floori(y / cell)
	var a := x / cell - i
	var b := y / cell - j
	a = a * a * (3.0 - 2.0 * a)
	b = b * b * (3.0 - 2.0 * b)
	var near := lerpf(_at(lattice, i, j, period), _at(lattice, i + 1, j, period), a)
	return lerpf(near, lerpf(_at(lattice, i, j + 1, period), _at(lattice, i + 1, j + 1, period), a), b)

static func _at(lattice: PackedFloat32Array, u: int, v: int, period: int) -> float:
	return lattice[(v % period) * SIZE + u % period]
