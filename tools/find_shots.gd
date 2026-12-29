extends Node
# Stills of finds out hauling: each on the full sonar, then on the line in the lamplight with its card.
#   godot --path . --resolution 1280x800 --fixed-fps 30 res://tools/find_shots.tscn -- --out=<folder> [--only=treasures|salvage|hold|lamp] [--from=0] [--count=100] [--line]

const SETTLES := 50  # Frames

var folder := "user://find_shots"
var only := ""
var line_only := false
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
				only = value
				finds = Treasures.all() if value == "treasures" else SalvageThing.records()
			"--line":
				line_only = true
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
	if only in ["hold", "lamp"]:
		await call("_" + only)
		get_tree().quit()
		return
	for i in finds.size():
		await _show(SalvageThing.new(finds[i]), "%02d-%s" % [from + i, String(finds[i].name).to_lower().replace(" ", "-").replace("'", "")])
	get_tree().quit()

func _show(thing: SalvageThing, shot: String) -> void:
	_out.cast_off("clear")
	var it := _out.night.lying[0]
	it.thing = thing
	_out.barge.position = Vector3(it.at.x, 0, it.at.y)
	_out._go_to_the_console()
	_out.drop.skip()
	_out.wants_full = true
	it.haul.hook = thing.balance.x
	if not line_only:
		await _still(shot + "-1-sonar")
	_out._surface(it.haul)
	await _still(shot + "-2-line")
	_out._stow()
	_out._stowed = 0
	for node in _out.barge.hull.get_children():
		if node == _out._catch:
			node.queue_free()

# Six finds stowed, seen from over the bow
func _hold() -> void:
	GameState.upgrades["hold"] = 2
	_out.cast_off("clear")
	for i in NightOut.STOWED_AT.size():
		var made := SalvageModel.as_node(SalvageThing.new((SalvageThing.records() + Treasures.all())[i * 2]), 0.0, _out.look.surface)
		_out.barge.hull.add_child(made)
		SalvageModel.lay(made, NightOut.STOWED_AT[i], i)
	_out.hour = NightOut.DUSK
	var over := Camera3D.new()
	add_child(over)
	for at: Vector3 in [Vector3(-3.0, 4.4, -5.4), Vector3(2.8, 3.4, -4.8)]:
		over.global_position = _out.barge.hull.to_global(at)
		over.look_at(_out.barge.hull.to_global(Vector3(0, 1.0, -1.9)))
		_out.process_mode = Node.PROCESS_MODE_DISABLED
		_out.rig.camera.global_transform = over.global_transform
		await _still("hold-%d" % int(at.x))
		_out.process_mode = Node.PROCESS_MODE_INHERIT

# Still water ahead with each lamp: a treasure nearest, then salvage
func _lamp() -> void:
	for tier in 3:
		GameState.upgrades["lamp"] = tier
		_out.cast_off("clear")
		_out.hour = NightOut.NIGHT
		var it := _out.night.lying
		it[0].thing = SalvageThing.new(SalvageThing.records()[0])
		it[1].thing = SalvageThing.new(Treasures.record("star_globe"))
		it[2].thing = it[0].thing
		_out.barge.position = Vector3(it[3].at.x, 0, it[3].at.y)
		var ahead := Vector2(-sin(_out.barge.heading), -cos(_out.barge.heading))
		var beside := ahead.orthogonal()
		it[0].at = it[3].at + ahead * 62.0 + beside * 9.0
		it[1].at = it[3].at + ahead * 40.0
		it[2].at = it[3].at + ahead * 84.0 - beside * 12.0
		_out._show_signs()
		await _still("lamp-%d" % tier)

func _still(shot: String) -> void:
	for frame in SETTLES:
		await get_tree().process_frame
	RenderingServer.force_draw()  # macOS stops drawing a covered window
	get_viewport().get_texture().get_image().save_png(folder.path_join(shot + ".png"))
