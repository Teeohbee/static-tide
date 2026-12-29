class_name ScreenCheck
extends Node
# Looks at every screen as a Deck shows it and writes down what can't be read: screen.json, and a marked still of each bad one.
#   godot --path . res://tools/evaluate/screen_check.tscn -- --out=<folder> [--part=home|sea|big]
# big is every line and find at the largest text, for what doesn't fit, and needs no display.

const SIZE := Vector2i(1280, 800)
const MARK := Color.RED
const AHEAD: Array[float] = [35.0, 55.0, 75.0]  # Metres to still water
const MOMENTS := 6  # Of the twinkle
const CLEAR_OF_THE_TUG := 0.6  # Radians
const WIDE := 4.6  # Metres of still water, about the middle

var folder := "user://screen_check"
var part := ""
var found := {"lines": [], "finds_faults": false}
var _view := SubViewport.new()
var _tour: EveryScreen

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			folder = arg.trim_prefix("--out=")
		elif arg.begins_with("--part="):
			part = arg.trim_prefix("--part=")
	DirAccess.make_dir_recursive_absolute(folder)
	GameState.save_file_path = "user://screen_check_%s.json" % part
	Zone.settings_path = "user://screen_check_%s.cfg" % part
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Zone.settings_path))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_view.size = SIZE  # The same whatever the window is
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	_run.call_deferred()

func _run() -> void:
	if part == "big":
		await _try_big_text()
	else:
		await _look_round()
	var file := FileAccess.open(folder.path_join("screen-%s.json" % part), FileAccess.WRITE)
	file.store_string(JSON.stringify(found, "\t"))
	file.close()
	await AudioSettle.silence_and_settle(get_tree())
	get_tree().quit()

func _try_big_text() -> void:
	found = {"overflow": [], "looked_at": 0}
	_tour = EveryScreen.new(_view, func(screen: String) -> void:
		found.looked_at += 1
		for fault in Overflow.under(_view.get_child(-1)):
			found.overflow.append("%s: %s" % [screen, fault]))
	_tour.is_thorough = true
	_tour.text_size = GameSettings.TEXT_SCALES.size() - 1
	_tour.settles = 12  # A menu's still easing in till then
	await _tour.visit()
	for told: String in ["toasts", "offered", "explained", "buttons"]:
		found[told] = _tour.get(told)

func _look_round() -> void:
	found.finds_faults = await _finds_faults()
	_tour = EveryScreen.new(_view, _read)
	await _tour.visit(part)
	if part != "home":
		await _look_at_glints()

# Grey on grey, too small, and one that's fine
func _finds_faults() -> bool:
	var paper := ColorRect.new()
	paper.color = Color(0.2, 0.2, 0.2)
	paper.size = SIZE
	_view.add_child(paper)
	for word: Array in [[Color(0.3, 0.3, 0.3), 30], [Color.WHITE, 9], [Color.WHITE, 30]]:
		var label := UiKit.label("SALVAGE", word[1], word[0])
		label.position = Vector2(100, 100 * paper.get_child_count() + 100)
		paper.add_child(label)
	for i in 3:
		await get_tree().process_frame
	var pictures := Lettering.with_and_without(_view)
	paper.queue_free()
	var lines := Legibility.lines(pictures[0], pictures[1])
	lines.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at.position.y < b.at.position.y)
	return lines.map(_is_good) == [false, false, true]

static func _is_good(line: Dictionary) -> bool:
	return Legibility.is_readable(line) and line.letters >= Legibility.SMALLEST

func _read(screen: String) -> void:
	var pictures := Lettering.with_and_without(_view)
	var bad: Array[Rect2i] = []
	for line in Legibility.lines(pictures[0], pictures[1], _tour.decoration()):
		var at: Rect2i = line.at
		found.lines.append({"screen": screen, "at": [at.position.x, at.position.y, at.size.x, at.size.y], "letters": line.letters, "contrast": snappedf(line.contrast, 0.01), "needs": Legibility.needs(line)})
		if not _is_good(line):
			bad.append(at)
	var still := pictures[0]
	for at in bad:
		_mark(still, at.grow(4))
	still.save_png(folder.path_join(("bad-" if not bad.is_empty() else "") + screen + ".png"))

func _mark(still: Image, at: Rect2i) -> void:
	for edge: Rect2i in [Rect2i(at.position, Vector2i(at.size.x, 2)), Rect2i(at.position, Vector2i(2, at.size.y)),
			Rect2i(at.position.x, at.end.y - 2, at.size.x, 2), Rect2i(at.end.x - 2, at.position.y, 2, at.size.y)]:
		still.fill_rect(edge, MARK)

# The same still water with each kind of glint
func _look_at_glints() -> void:
	GameState.upgrades["lamp"] = 2
	var out: NightOut = (load(NightOut.SCENE) as PackedScene).instantiate()
	_view.add_child(out)
	out.focus_pause.allowed = func() -> bool: return false
	while out.fx.is_busy():
		await get_tree().process_frame
	out.settle_astern()
	out.hour = NightOut.NIGHT
	out.hud.visible = false
	out.barge.position = Vector3(-200, 0, 65)
	out.lamp = CLEAR_OF_THE_TUG
	out.rig.snap(CameraRig.Shot.SAIL)
	for frame in 90:  # The camera swings after the lamp
		await get_tree().process_frame
	found.glints = []
	for away in AHEAD:
		var pictures := [[], []]
		for moment in MOMENTS:
			for frame in 12:
				await get_tree().process_frame
			var at := out.barge.at() + out.look.beam_way * away
			for kind in 2:
				out.look.still.assign([Vector4(at.x, at.y, WIDE, kind)])
				pictures[kind].append(Lettering.drawn(_view).get_region(_where(out, out.look.still[0])))
		for kind in 2:
			pictures[kind][0].save_png(folder.path_join("glint-%dm-%s.png" % [away, ["plain", "special"][kind]]))
		for told in Glints.told_apart(pictures[0], pictures[1]):
			told.away = away
			found.glints.append(told)

func _where(out: NightOut, still: Vector4) -> Rect2i:
	var middle := Vector3(still.x, out.sea.height(Vector2(still.x, still.y)), still.y)
	var camera := out.rig.camera
	var edge := camera.unproject_position(middle + camera.global_basis.x * still.z)
	var centre := camera.unproject_position(middle)
	var half := Vector2(edge.x - centre.x, maxf((edge.x - centre.x) * 0.5, 12.0))
	return Rect2i(Rect2(centre - half, half * 2.0)).intersection(Rect2i(Vector2i.ZERO, SIZE))
