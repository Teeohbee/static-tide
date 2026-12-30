extends SceneTree
# Fails if a still is missing, the wrong size, blank, or the same picture as another. tools/render.sh runs it after each render:
#   godot --headless --path . -s res://tools/check_stills.gd -- --size=1280x800 --log=<the render's log> [--since=<when it began, in Unix time>]

const LOOKED_AT := Vector2i(48, 30)
const FLAT := 0.02  # From the darkest to the lightest of the middle of the picture

func _init() -> void:
	var size := ""
	var log_path := ""
	var since := 0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--size="):
			size = arg.trim_prefix("--size=")
		elif arg.begins_with("--log="):
			log_path = arg.trim_prefix("--log=")
		elif arg.begins_with("--since="):
			since = int(arg.trim_prefix("--since="))
	var faults := faults_in(FileAccess.get_file_as_string(log_path).split("\n"), size, since)
	for fault in faults:
		print("BAD STILL ", fault)
	quit(0 if faults.is_empty() else 1)

static func faults_in(lines: PackedStringArray, size: String, since := 0) -> Array[String]:
	var faults: Array[String] = []
	var seen := {}
	for line in lines:
		if not line.begins_with("STILL "):
			continue
		var told := line.split(" ", true, 5)
		var path := told[5]
		var shot := path.get_file()
		var picture := Image.load_from_file(path) if FileAccess.file_exists(path) else null
		if picture == null or picture.is_empty():
			faults.append("%s wasn't saved" % shot)
			continue
		if FileAccess.get_modified_time(path) < since:
			faults.append("%s is an old picture: this one wasn't saved" % shot)
			continue
		var is_size := "%dx%d" % [picture.get_width(), picture.get_height()]
		if told[2] == "window" and is_size != size:
			faults.append("%s is %s, not %s" % [shot, is_size, size])
		var fingerprint := hash(picture.get_data())
		if seen.has(fingerprint):
			faults.append("%s is the same picture as %s" % [shot, seen[fingerprint]])
		seen[fingerprint] = shot
		if is_blank(picture):
			faults.append("%s is blank" % shot)
	return faults

static func is_blank(picture: Image) -> bool:
	var small := picture.duplicate() as Image
	small.convert(Image.FORMAT_RGB8)
	small.resize(LOOKED_AT.x, LOOKED_AT.y, Image.INTERPOLATE_BILINEAR)
	var low := 1.0
	var high := 0.0
	@warning_ignore("integer_division")
	for x in range(LOOKED_AT.x / 6, LOOKED_AT.x * 5 / 6):
		@warning_ignore("integer_division")
		for y in range(LOOKED_AT.y / 6, LOOKED_AT.y * 5 / 6):
			var light := small.get_pixel(x, y).get_luminance()
			low = minf(low, light)
			high = maxf(high, light)
	return high - low < FLAT
