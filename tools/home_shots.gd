extends Node
# Saves stills of Home as the game shows it.
#   godot --path . --resolution 1280x800 res://tools/home_shots.tscn -- --out=/tmp/home [--only=title,talk]

const HOURS := {"dusk": 18.0, "morning": 7.0}

var out_dir := "/tmp/home"
var only := PackedStringArray()
var home: Home

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.trim_prefix("--out=")
		elif arg.begins_with("--only="):
			only = arg.trim_prefix("--only=").split(",")
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()

func _run() -> void:
	Zone.cold_open = false
	Zone.settings_path = "user://home_shots.cfg"
	GameState.save_file_path = "user://home_shots.json"
	GameState.reset()
	InputGlyphs.set_mode(InputGlyphs.Mode.PAD)
	home = (load(Home.SCENE) as PackedScene).instantiate()
	add_child(home)
	home.focus_pause.allowed = func() -> bool: return false
	if _wants("title"):
		await _shot("title", 60)
	for hour: String in HOURS:
		home._start_game(true)
		GameState.hour = HOURS[hour]
		home._apply_time_of_day(true)
		home.hud.toast("", 0.0)
		if _wants("walk"):
			await _stand("start-" + hour, RooftopPlan.STARTS_AT, RooftopPlan.FACING_IN)
			await _stand("sea-" + hour, Vector3(1.4, 1.3, 1.0), PI + 0.3)
			await _stand("canvas-" + hour, Vector3(2.4, 1.3, 3.2), 1.0)
			await _stand("garden-" + hour, Vector3(-3.0, 4.3, -4.4), PI + 0.5)
			await _stand("city-" + hour, Vector3(3.6, 1.3, -2.6), 0.0)
			await _stand("stairs-" + hour, Vector3(4.0, 1.3, -4.6), PI / 2.0)
	if _wants("talk"):
		for id: String in RooftopPlan.PEOPLE:
			home._resume_free()
			var at: Vector3 = RooftopPlan.PEOPLE[id][0]
			var turn: float = RooftopPlan.PEOPLE[id][1]
			var reach := 1.9 if id in HomeWalkMode.STALLS else 1.4
			home.walker.place(home.walk_map, _near(at, Vector2(-sin(turn), -cos(turn)), reach), turn + PI)
			home.walking.talk_on_foot(id)
			home.snap_camera()
			await _shot("talk-" + id)
			home.dialogue.visible = false
			home.dialogue.finished.emit()
			if home.mode == Zone.Mode.MENU:
				home.snap_camera()
				await _shot("menu-" + id)
	if _wants("menus"):
		home._resume_free()
		await _stand("tug", RooftopPlan.STARTS_AT, PI)
		home.open_menu(home.cabin_menu())
		await _shot("tug-menu")
		home._resume_free()
		home.camera_rig.snap(CameraRig.Shot.REST)
		home._rest_shot = INF
		await _shot("rest")
		home._rest_shot = 0.0
	if _wants("haul"):
		await _haul()
	if _wants("keepsakes"):
		await _keepsakes()
	if _wants("gear"):
		await _gear()
	if _wants("lighting"):
		await _lighting()
	if _wants("signs"):
		await _signs()
	if _wants("open"):
		Zone.cold_open = true
		home._start_game(true)
		for part in 3:
			home.mode_controllers[Zone.Mode.OPEN].elapsed = 0.5 + part * 3.5
			await _shot("open-%d" % part, 20)
		(home.mode_controllers[Zone.Mode.OPEN] as HomeOpenMode)._meet_rui()
		await _shot("hail", 90)
	get_tree().quit()

func _keepsakes() -> void:
	home._start_game(true)
	home.hud.toast("", 0.0)
	var items := Treasures.ids(Treasures.ITEM)
	for first: int in [0, 2]:
		GameState.treasures = {}
		for id: String in items.slice(first, first + 4):
			GameState.treasures[id] = Treasures.ABOARD
		GameState.changed.emit()
		home.camera_rig.hold = true
		home.camera.global_position = home.barge.hull.to_global(Vector3(-2.6, 4.2, -4.6))
		home.camera.look_at(home.barge.hull.to_global(Vector3(0, 1.0, -1.9)))
		await _shot("aboard-%d" % first)
		home.camera_rig.hold = false
	for id in items:
		GameState.hand_over(id)
	for hour: String in HOURS:
		GameState.hour = HOURS[hour]
		home._apply_time_of_day(true)
		for id in items:
			var on: Array = RooftopPlan.KEEPSAKES[id]
			home.camera_rig.hold = true
			home.camera.global_position = on[0] + Basis(Vector3.UP, float(on[1])) * Vector3(0.7, 1.5, 2.6)
			home.camera.look_at(on[0] + Vector3(0, 0.6, 0))
			await _shot("keepsake-%s-%s" % [id, hour], 12)
			home.camera_rig.hold = false
	for id: String in RooftopPlan.PEOPLE:
		home._resume_free()
		var at: Vector3 = RooftopPlan.PEOPLE[id][0]
		var turn: float = RooftopPlan.PEOPLE[id][1]
		home.walker.place(home.walk_map, _near(at, Vector2(-sin(turn), -cos(turn)), 1.9 if id in HomeWalkMode.STALLS else 1.4), turn + PI)
		home.walking.talk_on_foot(id)
		home.snap_camera()
		await _shot("keepsake-talk-" + id)
		home.dialogue.visible = false
	home._resume_free()
	home.open_menu(PauseMenu.new(home))
	await _shot("pause")
	home.menu.close(false)

# The tug with nothing from Hex, then a tier at a time, with a full hold
func _gear() -> void:
	home._start_game(true)
	home.hud.toast("", 0.0)
	GameState.hour = HOURS.morning
	home._apply_time_of_day(true)
	GameState.haul = SalvageThing.records().slice(0, Home.HAUL_AT.size()).map(func(record: Dictionary) -> Dictionary:
		return {"name": record.name, "worth": int(record.worth), "fetched": int(record.worth), "condition": 1.0})
	home.camera_rig.hold = true
	for tier in 3:
		for id: String in ["engine"] + Parked.ONLY_HERE:
			GameState.upgrades[id] = tier
		GameState.changed.emit()
		home.barge.dress(GameState.upgrades, GameState.tank)
		for view: Array in [["bow", Vector3(-3.4, 4.6, -5.6), Vector3(0, 1.4, -1.6)], ["stern", Vector3(3.6, 3.8, 6.6), Vector3(0, 1.4, 1.6)]]:
			home.camera.global_position = home.barge.hull.to_global(view[1])
			home.camera.look_at(home.barge.hull.to_global(view[2]))
			await _shot("gear-%s-%d" % [view[0], tier])
	home.camera_rig.hold = false

# From Hex's counter to two signs lit, as it plays
func _lighting() -> void:
	home._start_game(true)
	home.hud.toast("", 0.0)
	GameState.hour = 13.0
	home._apply_time_of_day(true)
	for id: String in ["open_sign", "neon_cat"]:
		GameState.treasures[id] = Treasures.ABOARD
	GameState.changed.emit()
	home.open_menu(home.local_menu("hex"))
	await _shot("lighting-00-counter")
	for id: String in ["open_sign", "neon_cat"]:
		home.current_menu.choose("mend:" + id)
		if id == "open_sign":
			await _shot("lighting-01-mending", 90)
		home.dialogue.visible = false
		home.dialogue.finished.emit()
	home.current_menu.choose("leave")
	for i in 14:
		await get_tree().create_timer(0.6).timeout
		await _shot("lighting-%02d" % (i + 2), 1)

func _signs() -> void:
	home._start_game(true)
	home.hud.toast("", 0.0)
	var every := Treasures.ids(Treasures.SIGN)
	for lit: int in [0, 3, 6]:
		for id: String in every.slice(0, lit):
			GameState.hand_over(id)
		for hour: String in HOURS:
			GameState.hour = HOURS[hour]
			home._apply_time_of_day(true)
			home.camera_rig.hold = true
			home.camera.global_position = Vector3(1.0, 9.0, 13.0)
			home.camera.look_at(Vector3(0, 3.2, -2.0))
			await _shot("signs-%d-%s" % [lit, hour], 12)
			home.camera_rig.hold = false
			home.snap_camera()
			await _shot("signs-%d-%s-afoot" % [lit, hour], 12)
	GameState.hour = HOURS.dusk
	home._apply_time_of_day(true)
	home.camera_rig.hold = true
	for id: String in every:
		home.camera.global_transform = Home.sign_view(id)
		await _shot("sign-" + id, 12)
	home.camera_rig.hold = false
	home.snap_camera()

func _haul() -> void:
	home._resume_free()
	for count: int in [1, 4, 6]:
		GameState.haul = []
		for i in count:
			var record: Dictionary = SalvageThing.records()[i]
			GameState.haul.append({"name": record.name, "worth": int(record.worth), "fetched": roundi(float(record.worth) * 0.85), "condition": 0.85})
		GameState.changed.emit()
		home.open_menu(home.local_menu("hex"))
		await _shot("haul-menu-%d" % count)
		home.menu.close(false)
		home._resume_free()
	home.settings.text_size = GameSettings.TEXT_SCALES.size() - 1
	home.apply_settings()
	home.open_menu(home.local_menu("hex"))
	await _shot("haul-menu-6-big-text")
	home.menu.close(false)
	home._resume_free()
	home.hud.toast(home._wake_line("morning"))
	await _shot("haul-toast-big-text")
	home.settings.text_size = 0
	home.apply_settings()
	home.hud.toast(home._wake_line("morning"))
	await _shot("haul-toast")
	home.hud.toast("", 0.0)
	for first: int in [0, 4]:
		GameState.haul = SalvageThing.records().slice(first, first + 4).map(func(record: Dictionary) -> Dictionary:
			return {"name": record.name, "worth": int(record.worth), "fetched": int(record.worth), "condition": 1.0})
		GameState.changed.emit()
		for hour: String in HOURS:
			GameState.hour = HOURS[hour]
			home._apply_time_of_day(true)
			var shot := "%s-%d" % [hour, first]
			await _stand("haul-plank-" + shot, RooftopPlan.STARTS_AT, PI)
			await _stand("haul-edge-" + shot, Vector3(1.4, 1.3, 5.4), PI)
			home.camera_rig.snap(CameraRig.Shot.REST)
			home._rest_shot = INF
			await _shot("haul-wake-" + shot)
			home._rest_shot = 0.0
			home.camera_rig.hold = true
			home.camera.global_position = home.barge.hull.to_global(Vector3(-2.6, 4.2, -4.6))
			home.camera.look_at(home.barge.hull.to_global(Vector3(0, 1.0, -1.9)))
			await _shot("haul-close-" + shot)
			home.camera_rig.hold = false

func _wants(part: String) -> bool:
	return only.is_empty() or part in only

func _near(at: Vector3, way: Vector2, reach: float) -> Vector3:
	home.walk_map.near_y = at.y
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.4, -2.4, PI]:
		var p := Vector2(at.x, at.z) + way.rotated(turn) * reach
		if home.walk_map.can_stand(p):
			return Vector3(p.x, at.y, p.y)
	return at

func _stand(shot_name: String, at: Vector3, facing: float) -> void:
	home.walker.place(home.walk_map, at, facing)
	home.camera_rig.yaw = facing
	home.snap_camera()
	await _shot(shot_name)

func _shot(shot_name: String, frames := 30) -> void:
	for i in frames:
		await get_tree().process_frame
	RenderingServer.force_draw()  # macOS stops drawing a covered window
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out_dir, shot_name])
