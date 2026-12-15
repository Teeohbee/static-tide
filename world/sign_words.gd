class_name SignWords
# What the ward's street signs say. Japanese words are checked (meaning beside each); a WARD_MARK word is in
# the ward's own script (WardScript), and the English is shop names, not categories.

const WARD_MARK := "~"

const JAPANESE := {
	"酒": "sake", "寿司": "sushi", "喫茶": "coffee house", "銭湯": "public bath", "質屋": "pawnshop",
	"釣具": "fishing tackle", "占い": "fortune telling", "営業中": "open for business", "魚": "fish",
	"薬": "pharmacy", "居酒屋": "izakaya", "麺": "noodles", "鰻": "eel", "焼鳥": "grilled chicken skewers",
	"ゲームセンター": "game centre", "100円": "100 yen",
}

const WARD := ["velo", "kasu", "orin", "temu", "sila", "nok", "uremi", "talo"]

const STREET := [
	"酒", "寿司", "喫茶", "銭湯", "質屋", "釣具", "占い", "営業中", "魚", "薬", "麺", "鰻", "焼鳥",
	"~velo", "~kasu", "~orin", "~temu", "~sila", "~nok", "~uremi", "~talo",
	"LOW TIDE", "KOI & COIL", "HERON", "SALT 9", "WET WIRE", "MOTH", "OLD EEL", "TIN CAN", "HALF MOON", "STATIC",
]
