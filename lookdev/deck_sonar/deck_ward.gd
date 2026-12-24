class_name DeckWard
extends NightKit
# The flooded ward with no adverts on the skyline, which shone through any fog

func _towers(r: WardRng, from: float, to: float) -> void:
	for row: Array in [[33.0, -44.0, 45.0, 65.0], [46.0, -112.0, 90.0, 110.0]]:
		var x := from + 14.0
		while x < to:
			WardCity._tower(self, r, x, row[1] - r.next() * 22.0, 19.0 + r.next() * 10.0, row[2] + r.next() * row[3], int(r.next() * 5.0) as WardCity.Tower, 12)
			x += row[0] * (0.8 + r.next() * 0.5)
