class_name RainMix
# How loud each of the four rain loops sits for how hard it's raining (0 to 1, Calendar.RAIN) and where the
# listener is: steady light rain, a heavy roar on top in a downpour, the canal's plinks around the barge, and
# the patter on a roof once indoors, where the street outside is muffled.

enum Place { STREET, WATER, INDOORS }

const LAYERS := ["light", "heavy", "water", "roof"]
const SILENT_DB := -60.0
const ON_WATER_STREET := 0.7  # Out on the canal the street's rain is further off
const INDOORS_STREET := 0.08
const ROOF := 0.6

static func amplitudes(rain: float, place: Place) -> Dictionary:
	rain = clampf(rain, 0.0, 1.0)
	var light := minf(rain * 2.0, 1.0)
	var heavy := smoothstep(0.5, 1.0, rain)
	var street: float = {Place.STREET: 1.0, Place.WATER: ON_WATER_STREET, Place.INDOORS: INDOORS_STREET}[place]
	return {
		"light": light * street,
		"heavy": heavy * street,
		"water": rain if place == Place.WATER else 0.0,
		"roof": rain * ROOF if place == Place.INDOORS else 0.0,
	}

static func layers_db(rain: float, place: Place) -> Dictionary:
	var db := {}
	var amplitude := amplitudes(rain, place)
	for layer: String in LAYERS:
		db[layer] = maxf(linear_to_db(amplitude[layer]), SILENT_DB) if amplitude[layer] > 0.0 else SILENT_DB
	return db
