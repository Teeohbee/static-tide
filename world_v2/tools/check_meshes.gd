extends SceneTree
# Compares every vertex the kit makes with a dump of the reference's own (17 floats a vertex):
#   godot --headless --path . -s res://world_v2/tools/check_meshes.gd -- --ref=<folder of .bin files>

const STRIDE := 17
const NAMES := ["x", "y", "z", "nx", "ny", "nz", "r", "g", "b", "role", "id", "random", "sway", "u", "v", "du", "dv"]
# What the reference draws as people, which the game replaces with its own
const PERSON := 7.0

func _init() -> void:
	var folder := ""
	for arg in OS.get_cmdline_user_args():
		folder = arg.trim_prefix("--ref=")
	var began := Time.get_ticks_msec()
	_check(folder, "static", WardPlan.build, 77, 1)
	_check(folder, "tug", WardTug.build, 5, 700)
	_check(folder, "car", WardPlan.carriage, 77, 1100)
	_check(folder, "fan", WardPlan.fan, 77, 1150)
	_check(folder, "mill", WardPlan.turbine, 77, 1180)
	_check(folder, "wheel", WardCity.wheel, 77, 1210)
	_check(folder, "tram", WardCity.tram, 77, 1300)
	_check(folder, "ship", WardCity.airship, 77, 1400)
	print("took %d ms" % (Time.get_ticks_msec() - began))
	quit()

func _check(folder: String, model: String, build: Callable, seed_value: int, first_id: int) -> void:
	var kit := WardKit.new(seed_value)
	kit.log_vertices = true
	kit.next_id = first_id
	kit.on_the_boat = model == "tug"
	build.call(kit)
	var theirs := FileAccess.get_file_as_bytes("%s/%s.bin" % [folder, model]).to_float32_array()
	var kept := PackedFloat32Array()
	for i in range(0, theirs.size(), STRIDE):
		if theirs[i + 9] != PERSON:
			kept.append_array(theirs.slice(i, i + STRIDE))
	var ours := kit.logged
	var worst := PackedFloat32Array()
	worst.resize(STRIDE)
	var first_bad := -1
	for i in mini(ours.size(), kept.size()):
		var off := absf(ours[i] - kept[i])
		worst[i % STRIDE] = maxf(worst[i % STRIDE], off)
		if first_bad < 0 and off > 0.004 * maxf(1.0, absf(kept[i]) * 0.05):
			first_bad = i
	@warning_ignore("integer_division")
	print("%s: %d vertices, reference %d" % [model, ours.size() / STRIDE, kept.size() / STRIDE])
	if first_bad >= 0:
		@warning_ignore("integer_division")
		var row := first_bad / STRIDE
		print("  first difference at vertex %d (%s)\n   ours   %s\n   theirs %s" % [row, NAMES[first_bad % STRIDE],
			ours.slice(row * STRIDE, row * STRIDE + STRIDE), kept.slice(row * STRIDE, row * STRIDE + STRIDE)])
	else:
		print("  all match; worst position error %.5f m" % maxf(worst[0], maxf(worst[1], worst[2])))
