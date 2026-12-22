class_name JobsPage
extends LogPage
# The ship log's jobs: who asked, what the board still needs and which waters to try, or how a told job turned out.

func tab_title() -> String:
	return "JOBS"

func progress() -> String:
	var told := entries.filter(func(job: Dictionary) -> bool: return job.state == JobBook.TOLD).size()
	return "%d OPEN   %d TOLD" % [entries.size() - told, told]

func read_entries() -> Array:
	return ShipLog.jobs().map(func(job: Dictionary) -> Dictionary:
		return job.merged({"group": "Told" if job.state == JobBook.TOLD else "Open"}))

func empty_text() -> String:
	return "No jobs yet. Moor somewhere at dusk, haul up what's down there and see who it belonged to."

func detail_blocks() -> Array[Dictionary]:
	var job: Dictionary = entries[selected]
	var blocks: Array[Dictionary] = [
		block(job.title.to_upper(), UiKit.DISPLAY_FONT, 30, UiKit.BONE, 8.0),
		block("%s ASKED" % job.client.to_upper(), UiKit.MONO_FONT, 20, UiKit.AMBER),
		block(job.asks, UiKit.BODY_FONT, 26, UiKit.BONE, 18.0),
	]
	if job.state == JobBook.TOLD:
		var turned_out := ShipLog.outcome(job.id)
		blocks.append(heading("How it was told"))
		for line: Dictionary in turned_out.telling:
			blocks.append(block("%s: %s" % [line.who, line.text], UiKit.BODY_FONT, 24, UiKit.BONE, 6.0))
		blocks[-1].gap = 18.0
		blocks.append(heading("Since then"))
		blocks.append(block(turned_out.after, UiKit.BODY_FONT, 24, UiKit.BONE))
		return blocks
	blocks.append(heading("The board"))
	blocks.append(block(ShipLog.missing(job.id), UiKit.BODY_FONT, 26, UiKit.BONE, 18.0))
	blocks.append(heading("Where to look"))
	var waters := ShipLog.leads(job.id)
	if waters.is_empty():
		blocks.append(block("Everything's up. What's left is on the board.", UiKit.BODY_FONT, 26, UiKit.BONE))
	for water in waters:
		blocks.append(block(FishDb.SPOT_NAMES[water.site], UiKit.BOLD_FONT, 26, UiKit.BONE if water.reachable else UiKit.DIM, 0.0))
		blocks.append(block(water.text, UiKit.BODY_FONT, 24, UiKit.DIM, 8.0))
	return blocks
