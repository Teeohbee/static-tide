extends Node
# Runs every check on the ward and prints what's wrong: godot --headless --path . res://tools/ward_audit.tscn
# With names after --, only those: -- footing drive

func _ready() -> void:
	Ward.cold_open = false
	GameState.save_file_path = "user://ward_audit_save.json"
	var ward: Ward = (load("res://world/ward.tscn") as PackedScene).instantiate()
	add_child(ward)
	ward._start_game(true)
	GameState.hour = 12.0
	ward.shore.go("jetty")
	ward.set_process(false)
	var audit := WardAudit.new(ward)
	var asked := OS.get_cmdline_user_args()
	var wrong := 0
	for check in WardAudit.names():
		if not asked.is_empty() and check not in asked:
			continue
		var began := Time.get_ticks_msec()
		var found := audit.run(check)
		wrong += found.size()
		print("CHECK %-18s %d wrong  (%.1f s)" % [check, found.size(), (Time.get_ticks_msec() - began) / 1000.0])
		for line in found:
			print("  ", line)
	print("AUDIT %s: %d wrong" % ["clean" if wrong == 0 else "failed", wrong])
	get_tree().quit(int(wrong > 0))
