class_name WholeGame
extends Node
# Plays a new game from the title by pad, night after night, till everything's found and bought, and logs it.
#   godot --headless --fixed-fps 60 --path . res://tools/evaluate/whole_game.tscn -- --out=<file.json> [--skill=average] [--seed=1] [--nights=25] [--wander=<seconds> [--at-sea]]

signal finished

const NO_NEWS := 900.0  # Seconds with nothing done before it counts as stuck
const GEAR: Array[String] = ["engine", "hold", "haul_winch", "lamp"]
const DAYS_END := 25

var skill := SteerPlayer.Skill.AVERAGE
var seed_of_it := 1
var most_nights := DAYS_END
var wanders_for := 0.0
var wanders_at_sea := false  # Or from the title
var log := PlayLog.new()
var stage := Node.new()
var is_over := false
var home_pad := HomePad.new(log)
var night_pad: SightedPad
var wanderer: Wanderer
var stuck := ""
var _rng := RandomNumberGenerator.new()
var _last_news := 0.0
var _was: Node
var _haul: SteerHaul
var _aboard := 0
var _landed_at: Array[Vector2] = []
var _had := {}
var _told := {}
var _upgrades := {}
var _out := ""

func _init() -> void:
	add_child(stage)
	stage.child_entered_tree.connect(_seed_the_night)

# It hasn't dealt yet, so the same game can be played again
func _seed_the_night(node: Node) -> void:
	if node is NightOut:
		var out := node as NightOut
		out.rng.seed = _rng.randi()
		out.sea.gusts.rng.seed = out.rng.seed

func _ready() -> void:
	_read_the_arguments()
	_rng.seed = seed_of_it
	seed(seed_of_it)
	if wanders_for > 0.0:
		wanderer = Wanderer.new(_rng.randi())
	Zone.back_from_sea = Zone.Back.TITLE
	stage.add_child((load(Home.SCENE) as PackedScene).instantiate())

func _read_the_arguments() -> void:
	if get_tree().current_scene != self:
		return
	GameState.save_file_path = "user://whole_game_save.json"
	Zone.settings_path = "user://whole_game_settings.cfg"
	GameState.reset()
	for arg in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		match arg.get_slice("=", 0):
			"--out":
				_out = value
			"--skill":
				skill = SteerPlayer.Skill[value.to_upper()]
			"--seed":
				seed_of_it = int(value)
			"--nights":
				most_nights = int(value)
			"--wander":
				wanders_for = float(value)
			"--at-sea":
				wanders_at_sea = true
	finished.connect(_write_it_down)

func _process(delta: float) -> void:
	if is_over or stage.get_child_count() == 0:
		return
	var here := stage.get_child(stage.get_child_count() - 1)
	if here != _was:
		_arrive(here)
	if wanderer and log.total("wander") < wanders_for and (log.night > 0 or not wanders_at_sea):
		wanderer.play(here, delta)
		log.spend("wander", delta)
		_last_news = log.now
		return
	if wanderer and log.total("wander") >= wanders_for:
		wanderer.let_go()
		wanderer = null
		home_pad.arrive()
		most_nights += log.night
		log.note("wandered", {"left_in": here.name, "mode": (here as Home).mode if here is Home else -1})
	if here is Home:
		_at_home(here as Home, delta)
	elif here is NightOut:
		_at_sea(here as NightOut, delta)
	_look_for_news()
	if here is Home and (here as Home).mode == Zone.Mode.WALK and not wanderer and _has_everything():
		_finish()
		return
	if log.now - _last_news > NO_NEWS:
		stuck = "%s at %.0f s, night %d" % [here.name, log.now, log.night]
		_finish()

func _arrive(here: Node) -> void:
	_was = here
	home_pad.let_go()
	if night_pad:
		night_pad.let_go()
	if here is Home:
		(here as Home).focus_pause.allowed = func() -> bool: return false
		home_pad.arrive()
		_last_news = log.now
		if log.night > 0:
			_sum_up_the_night()
			print("Night %d over at %.0f min" % [log.night, log.now / 60.0])
			if not wanderer and log.night >= most_nights:
				_finish()
	elif here is NightOut:
		(here as NightOut).focus_pause.allowed = func() -> bool: return false
		night_pad = SightedPad.new(skill, _rng)
		_aboard = 0
		_landed_at.clear()
		_haul = null
		_last_news = log.now
		log.begin_night()
		if (here as NightOut).night == null:
			return
		_dealt(here as NightOut)

func _dealt(out: NightOut) -> void:
	log.note("dealt", {"places": out.night.lying.map(func(it: HaulNight.Lying) -> Array: return [it.at.x, it.at.y]), "hold": out.night.hold})

func _at_home(home: Home, delta: float) -> void:
	home_pad.play(home, delta)
	log.spend(home_pad.doing, delta)
	if home.mode == Zone.Mode.WALK and not _told.has("control"):
		_told["control"] = true
		log.note("control")
	if home.mode == Zone.Mode.DIALOGUE and home.dialogue.index < home.dialogue.lines.size():
		var line: Dictionary = home.dialogue.lines[home.dialogue.index]
		var key := "%d %s" % [log.night, line.text]
		if not _told.has(key):
			log.note("line", {"is_new": not _told.has(line.text), "text": line.text})
			_told[key] = true
			_told[line.text] = true

func _at_sea(out: NightOut, delta: float) -> void:
	if out.menu.is_open():
		night_pad.pad.tick(delta)
		night_pad.pad.tap("back")
		log.spend("menu", delta)
		return
	if out.fx.is_busy() or out.leaving:
		log.spend("wait", delta)
		return
	night_pad.play(out, delta)
	var night := out.night
	match night.stage:
		HaulNight.Stage.SAILING:
			var is_empty := not night.is_homeward and not night_pad.sees_something
			log.watch("empty", is_empty, delta)
			log.spend("homeward" if night.is_homeward else "empty" if is_empty else "sail", delta)
		HaulNight.Stage.HAULING:
			log.watch("empty", false, delta)
			log.spend("lift" if night.current.haul.hooked else "hook", delta)
			_haul = night.current.haul
		HaulNight.Stage.UP:
			log.spend("reveal", delta)
	if night.results.size() > _aboard:
		_aboard = night.results.size()
		var it := night.results[-1]
		log.note("landed", {"name": it.name, "condition": it.condition, "fetched": it.fetched, "seconds": _haul.seconds, "treasure": it.treasure})
		if it.treasure != "" or not _had.has(it.name):
			log.note("new", {"why": it.name})
		_had[it.name] = true
		_landed_at.append(out.barge.at())
		_last_news = log.now

# Of what lay no further out than the furthest thing brought up, what was sailed past
func _sum_up_the_night() -> void:
	var dealt: Array[Vector2] = []
	dealt.assign(log.all("dealt")[-1].places.map(func(at: Array) -> Vector2: return Vector2(at[0], at[1])))
	var furthest: float = _landed_at.reduce(func(most: float, at: Vector2) -> float: return maxf(most, at.length()), 0.0) + HaulNight.WITHIN
	var on_the_way := dealt.filter(func(at: Vector2) -> bool: return at.length() <= furthest)
	log.note("night_over", {"dealt": dealt.size(), "seen": night_pad.ever_seen.size(), "landed": _aboard, "left": night_pad.given_up.size(),
		"on_the_way": on_the_way.size(), "backed_off": night_pad.backed_off, "wandered": wanders_for > 0.0})

func _look_for_news() -> void:
	for id: String in GameState.upgrades:
		if GameState.upgrades[id] != _upgrades.get(id, 0):
			_upgrades[id] = GameState.upgrades[id]
			log.note("bought", {"id": id, "level": GameState.upgrades[id]})
			log.note("new", {"why": id})
			_last_news = log.now
	for id: String in GameState.treasures:
		if Treasures.is_home(GameState.treasures, id) and not _told.has("home " + id):
			_told["home " + id] = true
			log.note("returned", {"id": id})
			log.note("new", {"why": id})

func _has_everything() -> bool:
	return Treasures.unfound(GameState.treasures).is_empty() and Upgrades.all().all(func(entry: Dictionary) -> bool:
		return not (entry.id in GEAR or entry.kind == "decor") or Upgrades.is_maxed(GameState.upgrades, entry.id))

func _finish() -> void:
	is_over = true
	home_pad.let_go()
	if night_pad:
		night_pad.let_go()
	log.note("over", {"stuck": stuck, "everything": _has_everything()})
	finished.emit()

func _write_it_down() -> void:
	var doing := {}
	for span in log.spans:
		doing[span.doing] = doing.get(span.doing, 0.0) + span.seconds
	var file := FileAccess.open(_out, FileAccess.WRITE)
	file.store_string(JSON.stringify({"skill": SteerPlayer.Skill.keys()[skill].to_lower(), "seed": seed_of_it, "wandered": wanders_for, "stuck": stuck,
		"everything": _has_everything(), "nights": log.night, "seconds": log.now, "doing": doing, "night_lengths": log.night_lengths(),
		"longest_empty": log.longest_stretch("empty"), "quiet_nights": log.most_quiet_nights("new"), "notes": log.notes}, "\t"))
	file.close()
	print("%s, seed %d: %d nights, %.0f min%s" % [SteerPlayer.Skill.keys()[skill].to_lower(), seed_of_it, log.night, log.now / 60.0, "" if stuck == "" else ", STUCK in " + stuck])
	await AudioSettle.silence_and_settle(get_tree())
	get_tree().quit(0 if stuck == "" else 1)
