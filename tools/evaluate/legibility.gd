class_name Legibility
extends RefCounted
# Measures lettering in a picture: how tall it is and how it stands out from what's behind it. No nodes.

const NEEDS := 4.5  # WCAG's contrast for text, and for large text
const LARGE_NEEDS := 3.0
const LARGE := 16  # Pixels: a capital in 24 px type
const SMALLEST := 9.0  # Pixels tall, Valve's floor for a Deck, and what it would rather see
const BETTER := 12.0
const SHOWS := 2  # Of 255
const SPECK := 6  # Pixels
const STROKE := 0.95  # How far up a letter's contrasts its strokes are, past the soft edges
const WORDS_APART := 1.2  # Of a line's height

# {at, letters: their usual height, tallest, contrast: the worst letter's}
static func lines(whole: Image, bare: Image, leave_out: Array[Rect2i] = []) -> Array[Dictionary]:
	var letters := _letters(whole, bare)
	letters.assign(letters.filter(func(letter: Dictionary) -> bool: return not leave_out.any(func(area: Rect2i) -> bool: return area.encloses(letter.at))))
	letters.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at.position.x < b.at.position.x)
	var made: Array[Dictionary] = []
	for letter in letters:
		var at: Rect2i = letter.at
		var found := {}
		for line in made:
			var so_far: Rect2i = line.at
			var shared := mini(so_far.end.y, at.end.y) - maxi(so_far.position.y, at.position.y)
			if shared * 2 >= mini(so_far.size.y, at.size.y) and at.position.x - so_far.end.x < maxi(so_far.size.y, at.size.y) * WORDS_APART:
				found = line
				break
		if found.is_empty():
			made.append({"at": at, "all": [letter]})
		else:
			found.at = (found.at as Rect2i).merge(at)
			found.all.append(letter)
	made = made.filter(func(line: Dictionary) -> bool: return line.all.size() > 2 or maxi(line.at.size.x, line.at.size.y) >= SMALLEST)  # Or it's the dot of an i
	for line in made:
		_sum_up(line)
	return made

# Dots and dashes don't count, unless they're all there is
static func _sum_up(line: Dictionary) -> void:
	var tallest: int = line.all.reduce(func(most: int, it: Dictionary) -> int: return maxi(most, it.at.size.y), 0)
	var proper: Array = line.all.filter(func(it: Dictionary) -> bool: return it.at.size.y * 2 >= tallest)
	var heights := proper.map(func(it: Dictionary) -> int: return it.at.size.y)
	heights.sort()
	line.erase("all")
	line.letters = float(heights[heights.size() >> 1])
	line.tallest = tallest
	line.contrast = proper.reduce(func(least: float, it: Dictionary) -> float: return minf(least, it.contrast), INF)

static func needs(line: Dictionary) -> float:
	return LARGE_NEEDS if line.tallest >= LARGE else NEEDS

static func is_readable(line: Dictionary) -> bool:
	return line.contrast >= needs(line)

static func contrast(a: Color, b: Color) -> float:
	var lighter := maxf(luminance(a), luminance(b))
	return (lighter + 0.05) / (minf(luminance(a), luminance(b)) + 0.05)

static func luminance(colour: Color) -> float:
	return colour.srgb_to_linear().get_luminance()

# Patches of touching pixels that differ between the two
static func _letters(whole: Image, bare: Image) -> Array[Dictionary]:
	var wide := whole.get_width()
	var a := whole.get_data()
	var b := bare.get_data()
	var runs: Array[Vector3i] = []  # From x, to x, y
	var parents: Array[int] = []
	var above := []
	for y in whole.get_height():
		var here := []
		var row := y * wide * 3
		if a.slice(row, row + wide * 3) != b.slice(row, row + wide * 3):
			var from := -1
			for x in wide + 1:
				var i := row + x * 3
				var differs := x < wide and (absi(a[i] - b[i]) >= SHOWS or absi(a[i + 1] - b[i + 1]) >= SHOWS or absi(a[i + 2] - b[i + 2]) >= SHOWS)
				if differs and from < 0:
					from = x
				elif not differs and from >= 0:
					here.append(runs.size())
					parents.append(runs.size())
					runs.append(Vector3i(from, x, y))
					from = -1
		for run: int in here:
			for up: int in above:
				if runs[up].x <= runs[run].y and runs[up].y >= runs[run].x:
					parents[_root(parents, up)] = _root(parents, run)
		above = here
	var patches := {}
	for run in runs.size():
		patches.get_or_add(_root(parents, run), []).append(runs[run])
	var letters: Array[Dictionary] = []
	for patch: Array in patches.values():
		var letter := _letter(patch, whole, bare)
		if letter.pixels >= SPECK:
			letters.append(letter)
	return letters

static func _root(parents: Array[int], run: int) -> int:
	while parents[run] != run:
		parents[run] = parents[parents[run]]
		run = parents[run]
	return run

static func _letter(patch: Array, whole: Image, bare: Image) -> Dictionary:
	var at := Rect2i(patch[0].x, patch[0].z, 0, 1)
	var contrasts := []
	for run: Vector3i in patch:
		at = at.merge(Rect2i(run.x, run.z, run.y - run.x, 1))
		for x in range(run.x, run.y):
			contrasts.append(contrast(whole.get_pixel(x, run.z), bare.get_pixel(x, run.z)))
	contrasts.sort()
	return {"at": at, "pixels": contrasts.size(), "contrast": contrasts[int((contrasts.size() - 1) * STROKE)]}
