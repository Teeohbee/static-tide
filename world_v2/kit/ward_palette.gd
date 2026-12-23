class_name WardPalette
extends RefCounted
# The ward's paint, in display (sRGB) values, and the roles its surfaces play in the shaders

enum Role { WALL, GLASS, LIT, METAL, WOOD, CLOTH, LEAF, PERSON, LAMP, CABLE, TUG, TANK, CITY, SHEET, DEEP, PANEL, AD, STRIP,
	CROWD, WHITE, NEON, GARDEN }

const CITY_ROLES := [Role.CITY, Role.AD, Role.STRIP, Role.CROWD, Role.WHITE, Role.GARDEN]

const PAINT := {
	"wallA": "f2b08c", "wallB": "f4d9a8", "wallC": "d99690", "slab": "ffe6bc", "glass": "3f6f8f", "lit": "ffe9a0",
	"frame": "fff0d0", "sheet1": "4fae9e", "sheet2": "dd5a40", "sheet3": "f2b844", "rust": "a85240", "steel": "7f8fa8",
	"wood": "d08a50", "wood2": "96583a", "tarp1": "2f9aa8", "tarp2": "f09a3e", "tarp3": "c9d0c0", "cloth1": "fff6e4",
	"cloth2": "ee5a4a", "cloth3": "5aa0d8", "cloth4": "ffd04a", "cloth5": "7d9a6a", "leaf1": "3a8a62", "leaf2": "6fb060",
	"pot": "a8623e", "tank": "3b86b8", "tank2": "fff2d0", "hull": "e2452f", "hull2": "28486b", "cabin": "fff0c4",
	"cabin2": "2fa39a", "funnel": "e0a030", "rubber": "2c2c2e", "city": "fdfcf8", "city2": "f3f2f6", "crane": "f6bf2e",
	"crane2": "d98f26", "panel": "25437c", "lamp": "ffd88a", "deep": "5a6a6a", "rope": "c8b48a", "cable": "3a2a48",
	"nred": "ff5a48", "namber": "ffb03a", "npink": "ff86a8", "njade": "58e0a4", "ncream": "ffe6b8", "nsalv": "c4ecff",
	"cwhite": "f6f8fb", "cgreen": "7fc48f", "cstrip": "e6fbff", "nboard": "33262f",
}

static func colour(paint: String) -> Color:
	return Color(String(PAINT.get(paint, paint)))
