class_name WardPalette
extends RefCounted
# The ward's paint, in display (sRGB) values, and the roles its surfaces play in the shaders

enum Role { WALL, GLASS, LIT, METAL, WOOD, CLOTH, LEAF, PERSON, LAMP, CABLE, TUG, TANK, CITY, SHEET, DEEP, PANEL, AD, STRIP,
	CROWD, WHITE, NEON, GARDEN, SALVAGE }

const CITY_ROLES := [Role.CITY, Role.AD, Role.STRIP, Role.CROWD, Role.WHITE, Role.GARDEN]

const PAINT := {
	"wallA": "c48f6b", "wallB": "d9c69a", "wallC": "9c6a52", "slab": "cdb78c", "glass": "4a5a58", "lit": "ffd98a",
	"frame": "e6d9b8", "sheet1": "667a3d", "sheet2": "b85a2b", "sheet3": "c9962e", "rust": "7c3f2a", "steel": "8a8478",
	"wood": "a06a3c", "wood2": "6b4328", "tarp1": "4d6b5c", "tarp2": "c8742f", "tarp3": "b3a888", "cloth1": "e6d9b8",
	"cloth2": "8e3026", "cloth3": "5d7480", "cloth4": "d0a03a", "cloth5": "7d8a4e", "leaf1": "4a5c33", "leaf2": "6f7f42",
	"pot": "8a4f30", "tank": "52656a", "tank2": "ddcfa8", "hull": "8e2f22", "hull2": "2f3a36", "cabin": "e6d9b8",
	"cabin2": "667a3d", "funnel": "c9962e", "rubber": "2c2c2e", "city": "8d8070", "city2": "9a8c78", "crane": "c9962e",
	"crane2": "9c6a24", "panel": "3a3f3c", "lamp": "ffc36b", "deep": "4a5248", "rope": "b39a6c", "cable": "2e211c",
	"nred": "ff5a3c", "namber": "ffa63c", "npink": "e84a97", "njade": "2fe0d0", "ncream": "ffe0a8", "ngreen": "5cff74", "nsalv": "cfe0c8",
	"cwhite": "a39684", "cgreen": "6f7f42", "cstrip": "e0b070", "nboard": "2a1c17",
}

static func colour(paint: String) -> Color:
	return Color(String(PAINT.get(paint, paint)))
