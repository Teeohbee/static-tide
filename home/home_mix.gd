class_name HomeMix
extends RefCounted
# How loud each layer of Home's music is: by day or by evening, with a part for each thing returned and a hum for each sign lit

const PARTS := {"soup_pot": "rui", "arcade_cabinet": "hex", "delivery_bike": "pell", "accordion": "bo", "stone_lantern": "yuki", "star_globe": "ines"}
const SIGNS := {"neon_moon": "moon", "neon_bath": "bath", "open_sign": "open", "neon_cat": "cat", "neon_peach": "peach", "neon_swallow": "swallow"}

# In Music.PIECES' order. evening is 0 by day to 1 once dusk has fallen. With everything found the accordion has the tune
static func layers(returned: Array[String], lit: Array[String], evening: float, everything := false) -> Array[float]:
	var loud: Array[float] = [1.0 - evening, evening]
	for id: String in PARTS:
		loud.append(1.0 if id in returned and not (everything and id == "accordion") else 0.0)
	loud.append(float(everything))
	for id: String in SIGNS:
		loud.append(evening if id in lit else 0.0)
	return loud
