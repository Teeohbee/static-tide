extends SceneTree

func _initialize() -> void:
	var scripts := OS.get_cmdline_user_args()
	var failed := scripts.is_empty()
	for path: String in scripts:
		var resource_path := "res://" + path
		if ResourceLoader.has_cached(resource_path):
			continue
		var script := load(resource_path) as GDScript
		if script == null:
			printerr("Failed to load ", path)
			failed = true
	quit(int(failed))
