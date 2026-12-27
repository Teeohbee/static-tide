extends Node
# Stills of finds out hauling: each on the full sonar, then on the line in the lamplight with its card.
#   godot --path . --resolution 1280x800 --fixed-fps 30 res://tools/find_shots.tscn -- --out=<folder> [--only=treasures|salvage] [--from=0] [--count=100]

const SETTLES := 50  # Frames

var folder := "user://find_shots"
var _out: NightOut

func _ready() -> void:
	var finds := SalvageThing.records() + Treasures.all()
	var from := 0
	var count := finds.size()
	for arg in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		match arg.get_slice("=", 0):
			"--out":
				folder = value
			"--only":
				finds = Treasures.all() if value == "treasures" else SalvageThing.records()
			"--from":
				from = int(value)
			"--count":
				count = int(value)
	DirAccess.make_dir_recursive_absolute(folder)
	GameState.save_file_path = "user://find_shots_save.json"
	GameState.reset()
	InputGlyphs.set_mode(InputGlyphs.Mode.PAD)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_out = (load(NightOut.SCENE) as PackedScene).instantiate()
	add_child(_out)
	_out.focus_pause.allowed = func() -> bool: return false
	_run.call_deferred(finds.slice(from, from + count), from)

func _run(finds: Array, from: int) -> void:
	while _out.fx.is_busy():
		await get_tree().process_frame
	_out.hour = NightOut.NIGHT
	for i in finds.size():
		await _show(SalvageThing.new(finds[i]), "%02d-%s" % [from + i, String(finds[i].name).to_lower().replace(" ", "-").replace("'", "")])
	get_tree().quit()

func _show(thing: SalvageThing, shot: String) -> void:
	_out.cast_off("clear")
	var it := _out.night.lying[0]
	it.thing = thing
	_out.barge.position = Vector3(it.at.x, 0, it.at.y)
	_out._go_to_the_console()
	_out.wants_full = true
	it.haul.hook = thing.balance.x
	await _still(shot + "-1-sonar")
	_out._surface(it.haul)
	await _still(shot + "-2-line")
	_out._stow()
	_out._stowed = 0
	for node in _out.barge.hull.get_children():
		if node == _out._catch:
			node.queue_free()

func _still(shot: String) -> void:
	for frame in SETTLES:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(folder.path_join(shot + ".png"))
