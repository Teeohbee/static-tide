class_name CampaignPlayer
extends RefCounted
# Plays the whole story by the rules, from the first dusk to the epilogue, so tests and tools/campaign_balance.gd can
# check it can be finished and how long it takes. It knows only what the game tells it: it moors where the ship log
# points, answers the relay, fills a board once the bank holds its words, sees whoever is waiting, and buys the gear
# the log asks for. It drives the terminal's own apps and GameState, with no ward and no sailing.

enum Hands { STEADY, SLOPPY }  # Lets go whenever the haul warns it to, or misses the odd warning
enum Purse { SAVES, SPENDS }  # Buys only the gear the story asks for, or anything at Rui's as soon as it can
enum Quits { NEVER, OFTEN }  # Quits and continues after every save, and once in the middle of each night

const DT := 1.0 / 60.0
const MOST_NIGHTS := 80
const KOI_CASTS := 6  # A night's worth
const MISSED_WARNINGS := 0.25  # A sloppy player's share, which spoils nearly half its hauls
const MOST_PRESSES := 400  # On one relay visit or one board, so a stuck screen is reported, not waited on
# Keys added to save version 3 after it first shipped, so an older save doesn't have them
const LATER_SAVE_KEYS := ["relay_played_days", "hints_seen", "last_dive_snapped"]

var hands := Hands.STEADY
var purse := Purse.SAVES
var quits := Quits.NEVER
var fish_a_day := 5
var first_site := "canal"  # Before the log has anywhere to point; the canal is the nearest ring to the start
var from_an_older_save := false  # Each save read back has lost LATER_SAVE_KEYS

var nights: Array[Dictionary] = []  # {day, site ("" for one slept through), moved, credits, clean, hauls}
var beats: Array[Dictionary] = []  # {day, what}: jobs opened and told, gear bought, the ending
var short_of: Array[Dictionary] = []  # {day, id, credits, cost}: gear the story asked for and the purse couldn't
var problems: Array[String] = []
var _rng := RandomNumberGenerator.new()
var _seen_jobs: Dictionary = {}

func _init(seed_value: int) -> void:
	_rng.seed = seed_value
	seed(seed_value)  # GameState rolls each night's dive with the global dice

func finished() -> bool:
	return GameState.flag("operator")

## From wherever GameState is to the epilogue, or until it's plainly not getting there
func play() -> void:
	var last := nights.size() + MOST_NIGHTS
	while not finished() and nights.size() < last and problems.is_empty():
		play_a_day()
	if not finished() and problems.is_empty():
		problems.append("not finished after %d nights: %s" % [nights.size(), ShipLog.lead()])

## From dawn, or dusk on the first day, to the next morning
func play_a_day() -> void:
	_run_errands()
	if GameState.phase() == Clock.Phase.DAY:
		_fish_the_day()
		_run_errands()
		GameState.rest()
		_save()
	if not finished():
		_spend_the_night()

## The longest run of nights in a row that moved nothing on
func longest_standstill() -> int:
	var longest := 0
	var run := 0
	for night in nights:
		run = 0 if night.moved else run + 1
		longest = maxi(longest, run)
	return longest

func idle_nights() -> int:
	return nights.filter(func(night: Dictionary) -> bool: return not night.moved).size()

func clean_share() -> float:
	var hauls := 0
	var clean := 0
	for night in nights:
		hauls += night.hauls
		clean += night.clean
	return float(clean) / maxi(hauls, 1)

func day_of(what: String) -> int:
	for beat in beats:
		if beat.what == what:
			return beat.day
	return -1

# --- The night ---

func _spend_the_night() -> void:
	var before := _progress()
	var site := tonights_site()
	var night := {"day": GameState.day, "site": site, "credits": GameState.credits, "clean": 0, "hauls": 0}
	if site != "":
		_dive(site, night)
		if quits == Quits.OFTEN and problems.is_empty():
			_dive(site, night)
		_look_for_the_koi(site)
	_run_errands()
	night["moved"] = _progress() != before
	nights.append(night)
	GameState.rest()
	_save()

## Where the log says something for an open job still lies, the water that serves most jobs first. With nowhere to
# go, anywhere there's still something to sell; "" when the ward's hauled out
func tonights_site() -> String:
	if GameState.flag("koi_released") and not GameState.caught.has("ghost_koi"):
		return "canal"
	var pointers := {}
	for job in ShipLog.jobs():
		if job.state != JobBook.OPEN:
			continue
		for water in ShipLog.leads(job.id):
			if water.reachable:
				pointers[water.site] = int(pointers.get(water.site, 0)) + 1
	var best := ""
	for site: String in pointers:
		if best == "" or pointers[site] > pointers[best]:
			best = site
	if best != "":
		return best
	return first_site if GameState.jobs.is_empty() else _somewhere_with_salvage()

func _somewhere_with_salvage() -> String:
	for site: String in FishDb.SPOTS:
		if not Upgrades.can_moor_at(GameState.upgrades, site):
			continue
		var landed: Dictionary = GameState.dive_found.get(site, {})
		if Upgrades.records_in_reach(DiveSession.site_pool(site), GameState.upgrades).any(func(record: Dictionary) -> bool:
				return record.kind == "salvage" and not landed.has(record.id)):
			return site
	return ""

# The first dive of a night is cut short after a haul when the player quits often: a night isn't saved, so it's dusk again
func _dive(site: String, night: Dictionary) -> void:
	if not Upgrades.can_moor_at(GameState.upgrades, site):
		problems.append("the log sent the barge to %s, which it can't hold" % site)
		return
	var cut_short: bool = quits == Quits.OFTEN and night.hauls == 0
	GameState.start_night(site)
	_save_only()
	var app := TraceApp.new(GameState.dive_at(site))
	app.landed.connect(GameState.record_landing)
	while app.screen != TraceApp.Screen.NIGHT_OVER:
		_haul(app)
		night.hauls += 1
		night.clean += int(app.last_landing.outcome == HaulSim.CLEAN)
		if cut_short:
			_read_back()
			if GameState.phase() != Clock.Phase.DUSK:
				problems.append("a night quit part way came back as %s, not dusk" % GameState.clock_text())
			return

func _haul(app: TraceApp) -> void:
	var memory := {}
	var warned_of := 0.0
	var missed := false
	app.tick(DT, true, true)
	var haul := app.dive.haul
	while app.screen in [TraceApp.Screen.HAULING, TraceApp.Screen.SURFACING]:
		if haul.telling() and haul.next_hit != warned_of:
			warned_of = haul.next_hit
			missed = hands == Hands.SLOPPY and _rng.randf() < MISSED_WARNINGS
		var holding := HaulSim.prompt_play(haul, memory)
		if missed and haul.telling():
			holding = haul.line_load < haul.red_zone
		app.tick(DT, holding, false)
	app.tick(DT, true, true)

func _look_for_the_koi(site: String) -> void:
	if site != "canal" or not GameState.flag("koi_released"):
		return
	for cast in KOI_CASTS:
		if GameState.caught.has("ghost_koi"):
			_beat("koi")
			return
		_cast(site)

# --- The day ---

func _fish_the_day() -> void:
	var spot: String = FishDb.SPOTS[_rng.randi_range(0, FishDb.SPOTS.size() - 1)]
	for cast in fish_a_day:
		_cast(spot)

func _cast(spot: String) -> void:
	var fish := ReelApp.pick_fish(spot, GameState.current_bait, _rng)
	if fish.is_empty():
		return
	var fight := ReelPlayer.fight(fish, GameState.reel_tier, _rng.randi(), ReelPlayer.Profile.SENSIBLE)
	if fight.state == FishingSession.State.CAUGHT:
		GameState.land_catch(fish.id, fight.weight)
		_save_only()

# --- Everything else: the terminal, the locals and the shops, until none of them has more to give ---

func _run_errands() -> void:
	for round_trip in 10:
		var before := JSON.stringify(GameState.to_dict())
		_answer_the_relay()
		_work_the_boards()
		_tell_the_solved()
		_see_the_locals()
		_buy_what_the_log_asks_for()
		if purse == Purse.SPENDS:
			_treat_yourself()
		_note_new_jobs()
		if not problems.is_empty() or JSON.stringify(GameState.to_dict()) == before:
			return
	problems.append("the errands never settle on day %d" % GameState.day)

func _answer_the_relay() -> void:
	var app := RelayApp.new(GameRelayState.new(), RelayScripts.all_scripts(), GameState.relay_flags())
	app.played.connect(GameState.mark_relay_played)
	app.job_offered.connect(func(job_id: String) -> void: GameState.offer_job(job_id))
	if app.queue.is_empty():
		return
	app.start()
	for press in MOST_PRESSES:
		if app.screen == RelayApp.Screen.NOTHING_NEW:
			_save()
			return
		if app.screen == RelayApp.Screen.REPLYING:
			app.move(_rng.randi_range(0, app.options.size() - 1))
		app.press_act()
	problems.append("the relay call %s never ends" % app.current_script_id())

# Fills each board whose words are all in the bank, with the board's own controls
func _work_the_boards() -> void:
	for job in ShipLog.jobs():
		if job.state != JobBook.OPEN or not bank_answers(job.id):
			continue
		var app := BoardApp.new(GameState.jobs, GameState.word_bank)
		app.kept.connect(GameState.keep_board_progress)
		while app.job_id != job.id:
			app.step_job(1)
		app.move(-app.check_row())
		for blank_index in app.board.blank_count():
			while app.row < blank_index:
				app.move(1)
			for press in MOST_PRESSES:
				if app.board.picked_word(blank_index) == app.board.blanks[blank_index].answer:
					break
				app.change_word(1)
		app.move(app.check_row())
		app.press_act()
		if not app.board.solved:
			problems.append("%s's board won't take its own answers: %s" % [job.id, app.board.picked_words])
			return
		_save()

func bank_answers(job_id: String) -> bool:
	return JobBook.board(GameState.jobs, job_id).blanks.all(
		func(blank: DeduceBoard.Blank) -> bool: return WordBank.has_word(GameState.word_bank, blank.answer))

func _tell_the_solved() -> void:
	while JobBook.job_to_tell(GameState.jobs) != "":
		var job_id := JobBook.job_to_tell(GameState.jobs)
		GameState.apply_story_effects(JobBook.telling(GameState.jobs, job_id).effects)
		_beat("told " + job_id)
		_save()

func _see_the_locals() -> void:
	if Story.yuki_awaits_the_letter():
		GameState.apply_story_effects(Story.yuki_visit().effects)
		_save()
	if not JobBook.ready_from("hex", GameState.jobs, GameState.flags).is_empty() or not GameState.talked_to.has("hex"):
		GameState.apply_story_effects(Story.hex_visit().effects)
		_save()
	if not GameState.cooler.is_empty() or Story.rui_awaits_the_finale() or Story.rui_awaits_the_koi():
		var ended := GameState.flag("ending_seen")
		GameState.apply_story_effects(Story.rui_greeting().effects)
		GameState.sell_cooler()
		if GameState.flag("ending_seen") and not ended:
			_beat("ending")
		_save()

func _buy_what_the_log_asks_for() -> void:
	var wanted := _gear_the_log_names()
	for entry: Dictionary in Upgrades.all():
		# A better tier has the ones before it in the way
		while entry.kind != "decor" and _tiers_ahead(entry.id).any(func(tier: Dictionary) -> bool: return tier.name in wanted):
			if not _buy(entry.id):
				short_of.append({"day": GameState.day, "id": entry.id, "credits": GameState.credits,
					"cost": Upgrades.cost(GameState.upgrades, entry.id)})
				break

## The upgrades the log asks for that aren't fitted yet, whatever they cost
func gear_wanted() -> Array[String]:
	var wanted := _gear_the_log_names()
	var ids: Array[String] = []
	for entry: Dictionary in Upgrades.all():
		if entry.kind != "decor" and _tiers_ahead(entry.id).any(func(tier: Dictionary) -> bool: return tier.name in wanted):
			ids.append(entry.id)
	return ids

func _gear_the_log_names() -> Array[String]:
	var wanted: Array[String] = []
	for job in ShipLog.jobs():
		if job.state == JobBook.OPEN:
			for water in ShipLog.leads(job.id):
				if not water.reachable:
					wanted.append(water.gear)
	if Story.seawall_is_out_of_earshot():
		wanted.append(Upgrades.next_tier(GameState.upgrades, "antenna").name)
	return wanted

func _tiers_ahead(id: String) -> Array:
	return Upgrades.get_entry(id).tiers.slice(Upgrades.level(GameState.upgrades, id))

func _treat_yourself() -> void:
	for id: String in ["cooler", "rod", "reel"]:
		_buy(id)

func _buy(id: String) -> bool:
	var tier := Upgrades.next_tier(GameState.upgrades, id)
	if not GameState.buy(id):
		return false
	_beat("bought " + String(tier.name))
	_save()
	return true

# --- Keeping track ---

func _beat(what: String) -> void:
	beats.append({"day": GameState.day, "what": what})

func _note_new_jobs() -> void:
	for job_id: String in GameState.jobs:
		if not _seen_jobs.has(job_id):
			_seen_jobs[job_id] = true
			_beat("opened " + job_id)

# What a night can move on: the jobs, the records and words they're waiting for, and the ending
func _progress() -> String:
	var parts := [GameState.flags.keys(), GameState.caught.has("ghost_koi")]
	for job_id: String in GameState.jobs:
		var answers: Array = JobBook.board(GameState.jobs, job_id).blanks.map(
			func(blank: DeduceBoard.Blank) -> bool: return WordBank.has_word(GameState.word_bank, blank.answer))
		parts.append([job_id, JobBook.state(GameState.jobs, job_id), answers,
			JobBook.records_found(JobBook.load_job(job_id), GameState.dive_found)])
	return JSON.stringify(parts)

func _save_only() -> void:
	GameState.save()

func _save() -> void:
	GameState.save()
	if quits == Quits.OFTEN:
		_read_back()

# Quits without saving again and continues. Nothing may be lost but the night, which isn't saved.
func _read_back() -> void:
	var path := GameState.save_file_path
	if from_an_older_save:
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		for key: String in LATER_SAVE_KEYS:
			data.erase(key)
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string(JSON.stringify(data))
		file.close()
	var before := GameState.to_dict().duplicate(true)
	GameState.load_from_disk()
	if not GameState.can_continue():
		problems.append("the save can't be continued on day %d" % GameState.day)
		return
	var after := GameState.to_dict()
	for key: String in before:
		if key == "hour" or (from_an_older_save and key in LATER_SAVE_KEYS):
			continue
		if JSON.stringify(JSON.parse_string(JSON.stringify(before[key]))) != JSON.stringify(JSON.parse_string(JSON.stringify(after[key]))):
			problems.append("day %d: %s came back as %s, not %s" % [GameState.day, key, after[key], before[key]])
