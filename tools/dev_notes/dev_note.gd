class_name DevNote
extends RefCounted
# Writes one dev note: <id>.png, then <id>.json beside it. The JSON lands last and whole, so a note that can be
# read is complete. The /devnotes command picks up the ones whose status is "new".

const FOLDER := "res://.devnotes"

# The note's id, or "" if it couldn't be written
static func save(folder: String, text: String, screenshot: Image, context: Dictionary) -> String:
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		return ""
	var id := _free_id(folder)
	var path := folder.path_join(id)
	if screenshot.save_png(path + ".png") != OK:
		return ""
	var note := {
		"id": id,
		"status": "new",
		"note": text,
		"screenshot": id + ".png",
	}
	note.merge(context)
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		return ""
	var written := file.store_string(JSON.stringify(note, "\t", false) + "\n")
	file.close()
	if not written or DirAccess.rename_absolute(path + ".tmp", path + ".json") != OK:
		return ""
	return id

static func _free_id(folder: String) -> String:
	var stamp := Time.get_datetime_string_from_system().replace("T", "-").replace(":", "")
	var id := stamp
	var copy := 2
	while FileAccess.file_exists(folder.path_join(id + ".png")):
		id = "%s-%d" % [stamp, copy]
		copy += 1
	return id
