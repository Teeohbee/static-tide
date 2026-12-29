class_name EveryScreen
extends RefCounted
# Goes round the slice's screens one at a time, so something can look at each: await look.call(name)

const WEATHERS := {"dusk": [18.0, "drizzle"], "dusk-clear": [18.0, "clear"], "dusk-storm": [18.0, "storm"], "morning": [7.5, "drizzle"], "midday-clear": [13.0, "clear"], "midday-fog": [13.0, "fog"]}
const PLENTY := 9999

var stage: Node  # What each place goes into
var look: Callable
var toasts: Array[String] = []  # What came up and went away
var offered := {}  # Menu -> the ids of its rows
var explained: Array[String] = []  # What's said under them
var buttons := {}  # Labels of the buttons shown
var text_size := 0
var is_thorough := false  # Every line of talk and every find, or one of each kind
var place: MenuHost
var settles := 30  # Frames before each look

func _init(on: Node, at_each: Callable) -> void:
	stage = on
	look = at_each

func visit(part := "") -> void:
	Zone.back_from_sea = Zone.Back.TITLE
	Zone.cold_open = false
	GameState.reset()
	InputGlyphs.set_mode(InputGlyphs.Mode.PAD)
	if part != "sea":
		await _home()
	if part != "home":
		await _sea()

func _wait(frames: int) -> void:
	for i in frames:
		await stage.get_tree().process_frame

func _look(at: String) -> void:
	await _wait(settles)
	for bar in stage.find_children("*", "PromptBar", true, false):
		for prompt: Array in (bar as PromptBar).prompts:
			buttons[prompt[0]] = true
	await look.call(at)

func _open(scene: String) -> MenuHost:
	place = (load(scene) as PackedScene).instantiate()
	stage.add_child(place)
	place.get("focus_pause").allowed = func() -> bool: return false
	place.settings.text_size = text_size
	place.apply_settings()
	return place

# --- Home ---

func _home() -> void:
	var home := _open(Home.SCENE) as Home
	await _titles(home)
	home._start_game(true)
	await _look("home-welcome")
	await _hours(home)
	await _wakings(home)
	await _talk(home)
	await _home_menus(home)
	home.queue_free()
	await _wait(2)

func _titles(home: Home) -> void:
	GameState.old_save_found = true
	home._open_title()
	home.title._time = PI / 4.4  # Where PRESS TO BEGIN is brightest
	home.title.set_process(false)
	await _look("title")
	home.title.pressed_start = true
	home.title.queue_redraw()
	await _look("title-rows")
	home._ask_start_over()
	home.title.queue_redraw()
	await _look("title-start-over")
	home.title.set_process(true)
	GameState.old_save_found = false

func _hours(home: Home) -> void:
	home.hud._toast_t = INF
	for hour: String in WEATHERS:
		GameState.hour = WEATHERS[hour][0]
		home._apply_time_of_day(true)
		home.apply_weather_look(WEATHERS[hour][1])
		home.snap_camera()
		await _look("home-" + hour)
	GameState.hour = WEATHERS.dusk[0]
	home._apply_time_of_day(true)

func _wakings(home: Home) -> void:
	_bring_things_home()
	for when: String in ["morning", "dusk"]:
		toasts.append(home._wake_line(when))
		home.hud.toast(toasts[-1])
		await _look("home-wake-" + when)
	home.hud._toast_t = INF

func _bring_things_home() -> void:
	GameState.haul = SalvageThing.records().slice(0, 6).map(func(record: Dictionary) -> Dictionary:
		return {"name": record.name, "worth": int(record.worth), "fetched": int(record.worth), "condition": 1.0})
	GameState.treasures = {Treasures.ids(Treasures.ITEM)[0]: Treasures.ABOARD, Treasures.ids(Treasures.SIGN)[0]: Treasures.ABOARD}
	GameState.changed.emit()

func _talk(home: Home) -> void:
	home.hud.visible = false  # It steps back while someone talks
	for id: String in RooftopPlan.PEOPLE:
		var person: Dictionary = HomeTalk.data().people[id]
		var texts: Array = person.meets + person.thanks + person.misses + person.after
		for chat: Array in person.says:
			texts.append_array(chat)
		var lines := HomeTalk._spoken(id, texts)
		if id == "hex":
			for sign_id: String in HomeTalk.data().mends:
				lines.append_array(HomeTalk.mending(sign_id))
		if id == "rui":
			lines.append_array(HomeTalk.hail())
		if not is_thorough:
			lines.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.text.length() > b.text.length())
			lines.resize(1)
		for i in lines.size():
			home.play_dialogue([lines[i]], home._resume_free)
			home.hud.visible = false
			home.dialogue.text_label.visible_characters = -1
			await _look("talk-%s-%d" % [id, i])
			home.dialogue.visible = false
			home.dialogue.finished.emit()

func _home_menus(home: Home) -> void:
	for credits: int in [0, PLENTY]:
		GameState.credits = credits
		var menus := {"tug": home.cabin_menu(), "catalogue": ShopMenu.new(home, "catalogue"), "hex": home.local_menu("hex"), "hex-work": ShopMenu.new(home, "hex"), "pause": home.pause_menu()}
		for menu: String in menus:
			await _open_and_look(menus[menu], "%s-%d" % [menu, credits])
	await _settings("home")
	home.menu.close(false)

func _open_and_look(menu: ZoneMenu, at: String) -> void:
	place.open_menu(menu)
	offered[at] = place.menu.options.map(func(row: Dictionary) -> String: return row.id)
	explained.append_array(place.menu.options.map(ChoiceMenu.reason))
	place.get("hud").visible = false
	for row in place.menu.options.size() if is_thorough else 1:
		place.menu.select(row)
		await _look("%s%s" % [at, "-%d" % (row + 1) if is_thorough else ""])

func _settings(where: String) -> void:
	for group in SettingsMenu.Group.size():
		var menu := SettingsMenu.new(place)
		menu.group = group as SettingsMenu.Group
		await _open_and_look(menu, "settings-%s-%s" % [where, SettingsMenu.GROUP_NAMES[group].to_lower()])
	await _open_and_look(RemapMenu.new(place), "buttons-" + where)

# The numbers beside a menu's rows, which say nothing
func decoration() -> Array[Rect2i]:
	var numbers: Array[Rect2i] = []
	if place is Home and (place as Home).title.visible:
		numbers.append(Rect2i(60, 480, 60, 240))
	if place.menu.visible:
		for row in place.menu.rows:
			numbers.append(Rect2i(row.get_global_rect().position, Vector2(UiKit.px(50), row.size.y)))
	return numbers

# --- Out hauling ---

func _sea() -> void:
	GameState.credits = 0
	GameState.treasures = {}
	var out := _open(NightOut.SCENE) as NightOut
	out.rng.seed = 11
	out.fx.set_process(true)
	await _wait(100)
	await _look("night-card")
	while out.fx.is_busy():
		await stage.get_tree().process_frame
	out.cast_off("drizzle")
	await _look("sea-dusk")
	await _said_at_sea(out)
	await _at_the_console(out)
	await _finds(out)
	await _open_and_look(out.pause_menu(), "sea-pause")
	await _settings("sea")
	out.menu.close(false)
	out.queue_free()
	await _wait(2)

func _said_at_sea(out: NightOut) -> void:
	out.barge.position = Vector3(-200, 0, 65)
	for hour: Array in [["night", NightOut.NIGHT], ["dawn", NightOut.DAWN]]:
		out.hour = hour[1]
		for i in Fleeting.said_at_sea().size() if is_thorough else 1:
			out.hud.say(Fleeting.said_at_sea()[i])
			await _look("sea-%s-%d" % [hour[0], i])
	out.hour = NightOut.NIGHT

func _at_the_console(out: NightOut) -> void:
	var at := out.night.lying[0].at
	out.barge.position = Vector3(at.x, 0, at.y)
	out._go_to_the_console()
	out.drop.skip()
	await _wait(120)
	await _look("console")
	out.wants_full = true
	await _look("sonar")
	out.wants_full = false

func _finds(out: NightOut) -> void:
	var finds := SalvageThing.records() + Treasures.all()
	if not is_thorough:
		finds = [finds[0], Treasures.all()[0]]
	for record: Dictionary in finds:
		var thing := SalvageThing.new(record)
		for condition: float in [0.62] if is_thorough else [1.0, 0.62]:
			out.hud.show_card(thing, {"name": thing.name, "treasure": thing.treasure, "worth": thing.worth, "fetched": roundi(thing.worth * condition), "condition": condition})
			await _look("find-%s-%d" % [thing.name.to_lower().replace(" ", "-").replace("'", ""), roundi(condition * 100)])
	out.hud.clear()
	out.night.leave()
	out._leave_the_console()
