class_name Lettering
extends RefCounted
# Finds the lettering on the screen by drawing the same frame with and without it

const FONTS: Array[FontFile] = [UiKit.DISPLAY_FONT, UiKit.BODY_FONT, UiKit.BOLD_FONT, UiKit.MONO_FONT, SonarFace.FONT]
const MOST_DRAWS := 8

# The frame as it is, then with every letter gone but its outline left. Nothing moves between the two.
static func with_and_without(viewport: Viewport) -> Array[Image]:
	var sheets := _sheets()
	var whole := drawn(viewport)
	for sheet: RID in sheets:
		var blank: Image = (sheets[sheet] as Image).duplicate()
		blank.fill(Color(1, 1, 1, 0))
		RenderingServer.texture_2d_update(sheet, blank, 0)
	var bare := drawn(viewport)
	for sheet: RID in sheets:
		RenderingServer.texture_2d_update(sheet, sheets[sheet], 0)
	if drawn(viewport).get_data() != whole.get_data():
		push_error("The picture moved, so its lettering can't be told from the rest")
	return [whole, bare]

# Again and again till nothing changes, as a screen within the screen is a draw behind
static func drawn(viewport: Viewport) -> Image:
	var last: Image = null
	for i in MOST_DRAWS:
		RenderingServer.force_draw(false)
		var picture := viewport.get_texture().get_image()
		picture.convert(Image.FORMAT_RGB8)
		if last != null and picture.get_data() == last.get_data():
			break
		last = picture
	return last

# The textures the letters are drawn from
static func _sheets() -> Dictionary:
	var server := TextServerManager.get_primary_interface()
	var sheets := {}
	for font: FontFile in FONTS + [ThemeDB.fallback_font]:
		for rid in font.get_rids():
			for size: Vector2i in server.font_get_size_cache_list(rid):
				if size.y != 0:
					continue
				for glyph in server.font_get_glyph_list(rid, size):
					var sheet := server.font_get_glyph_texture_rid(rid, size, glyph)
					if sheet.is_valid() and not sheets.has(sheet):
						sheets[sheet] = RenderingServer.texture_2d_get(sheet)
	return sheets
