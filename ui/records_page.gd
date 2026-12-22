class_name RecordsPage
extends LogPage
# The ship log's records: everything landed, to read again as it came up.

const SCRAMBLED_MARK := "■■"

func tab_title() -> String:
	return "RECORDS"

func progress() -> String:
	return "%d LANDED" % entries.size()

func read_entries() -> Array:
	return ShipLog.records().map(func(entry: Dictionary) -> Dictionary:
		return entry.merged({"mark": SCRAMBLED_MARK if entry.redacted > 0 else ""}))

func empty_text() -> String:
	return "Nothing landed yet. What you haul up at night is kept here to read again."

func detail_blocks() -> Array[Dictionary]:
	var entry: Dictionary = entries[selected]
	var blocks: Array[Dictionary] = [
		block(entry.title.to_upper(), UiKit.DISPLAY_FONT, 30, UiKit.BONE, 8.0),
		block("FROM %s" % FishDb.SPOT_NAMES[entry.site].to_upper(), UiKit.MONO_FONT, 20, UiKit.AMBER, 18.0),
	]
	for line: String in entry.lines:
		blocks.append(block(line, UiKit.MONO_FONT, 22, UiKit.BONE, 6.0))
	blocks[-1].gap = 18.0
	if entry.aside != "":
		blocks.append(block("Hex: " + entry.aside, UiKit.BODY_FONT, 24, UiKit.TEAL))
	if entry.haul_again:
		blocks.append(block("Some of it didn't come through. Another haul there might clear it.", UiKit.BODY_FONT, 24, UiKit.DIM))
	return blocks
