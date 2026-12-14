class_name ReelApp
extends RefCounted
# The terminal's REEL app: day fishing at the spot the barge is at (docs/spec.md, Q5: fish by day, data by night,
# both at the terminal). Each cast is a FishingSession, the same reel rules the old overlay played. Rules only, no
# nodes: ReelView draws it and TerminalMode feeds tick() the pad.
#
#   NO_SPOT   the barge isn't at a fishing spot
#   CASTING   a cast in progress: charge with act, let go to cast, hook the bite with act, reel with RT or act
#   LANDED    a catch, shown until act; then the next cast
#
# A cast only charges after a fresh press, so the press that opened the app can't throw one by accident. You can
# leave while charging or waiting, but not with a fish biting or on the line.

signal landed  # A fish went in the log; whoever owns the save saves

static var easy_reel := false  # The Easy reel setting (GameSettings.easy_reel), set by the ward
const IGNORE_PRESSES_SECONDS := 0.4  # On the card, so a tap meant for the lift doesn't dismiss it too
const LIFT_SECONDS := 1.2  # The catch coming up out of the water and onto the deck, before its card
const LIFT_SKIP_AFTER := 0.4  # A press after this much of the lift skips to the card (sooner is a tap meant for the reel)
const COMPACT_AFTER := 10  # After this many of a kind, its card is one row that moves on by itself...
const COMPACT_SECONDS := 1.2  # ...after this long (a record or a new entry always gets the full card)

enum Screen { NO_SPOT, CASTING, LANDED }

var spot := ""
var rng: RandomNumberGenerator
var screen := Screen.NO_SPOT
var session: FishingSession  # This cast, or null at no spot
var cast_bait := Bait.DEFAULT  # The bait on the hook for this cast
var last_catch: Dictionary = {}  # {fish, weight, result, released, is_new, is_record, old_best, count, compact}
var message := ""  # Why the last fish got away, until the next cast goes out
var last_events: Array[String] = []  # What happened on the last tick (cast, plop, nibble, spooked, bite, hook, run, jump, catch, lose), for sounds
var _armed := false  # A fresh act press has been seen since this cast was set up
var _landed_for := 0.0  # Seconds since the catch came out of the water
var _card_for := 0.0  # Seconds its card has been up

func _init(fishing_spot: String, p_rng: RandomNumberGenerator) -> void:
	spot = fishing_spot
	rng = p_rng
	if spot != "":
		_new_cast()

# A fresh cast with the upgrades and the weather applied, and a fish chosen for the bait on the hook
static func new_session(cast_rng: RandomNumberGenerator) -> FishingSession:
	var fresh := FishingSession.new({}, GameState.reel_tier, cast_rng)
	fresh.bite_window = Upgrades.bite_window(GameState.upgrades)
	fresh.tension_scale = Upgrades.tension_scale(GameState.upgrades)
	fresh.wait_scale = Upgrades.wait_scale(GameState.upgrades) * Calendar.BITE_WAIT[GameState.weather()]
	fresh.size_bias = Bait.size_bias(GameState.current_bait)
	fresh.easy = easy_reel
	return fresh

static func pick_fish(fishing_spot: String, bait: String, cast_rng: RandomNumberGenerator) -> Dictionary:
	return FishDb.pick(fishing_spot, GameState.hour, GameState.caught, GameState.flags, cast_rng,
		GameState.conditions(), bait)

func can_leave() -> bool:
	if screen != Screen.CASTING:
		return true
	return session.state in [FishingSession.State.CHARGING, FishingSession.State.FLYING, FishingSession.State.WAITING]

# Left and right change bait while charging. True if the bait changed.
func move_sideways(step: int) -> bool:
	if screen != Screen.CASTING or session.state != FishingSession.State.CHARGING:
		return false
	if GameState.owned_baits().size() <= 1:
		return false
	GameState.cycle_bait(step)
	return true

func tick(delta: float, act_down: bool, act_pressed: bool, reel := 0.0, steer := 0.0) -> void:
	last_events = []
	match screen:
		Screen.CASTING:
			_tick_cast(delta, act_down, act_pressed, reel, steer)
		Screen.LANDED:
			_tick_landed(delta, act_pressed)

func _tick_cast(delta: float, act_down: bool, act_pressed: bool, reel: float, steer: float) -> void:
	if act_pressed:
		_armed = true
	if session.state == FishingSession.State.CHARGING and not _armed:
		return
	var before := session.state
	session.update(delta, act_down, act_pressed, reel, steer)
	if before == FishingSession.State.CHARGING and session.state == FishingSession.State.FLYING:
		if GameState.current_bait != cast_bait:
			cast_bait = GameState.current_bait
			session.fish = pick_fish(spot, cast_bait, rng)
			session.size_bias = Bait.size_bias(cast_bait)
		GameState.use_bait()
		message = ""
		last_events.append("cast")
	if "landed" in session.events:
		last_events.append("plop")
	if "nibble" in session.events:
		last_events.append("nibble")
	if "spooked" in session.events:
		session.fish = pick_fish(spot, cast_bait, rng)  # That one's gone; something else may come
		session.schedule_nibbles()
		last_events.append("spooked")
	if "bite" in session.events:
		last_events.append("bite")
	if "hooked" in session.events:
		last_events.append("hook")
	if "run" in session.events:
		last_events.append("run")
	if "jump" in session.events:
		last_events.append("jump")
	if session.state == FishingSession.State.CAUGHT:
		_land()
	elif session.state == FishingSession.State.LOST:
		var heavy: bool = session.fish.get("heavy", false) and GameState.reel_tier < 2
		message = FishingSession.lost_message(session.lost_reason, heavy)
		last_events.append("lose")
		_new_cast()

# The catch is up: first the lift, then its card. A press skips the lift; another dismisses the card. A compact
# card goes by itself.
func _tick_landed(delta: float, act_pressed: bool) -> void:
	var was_lifting := not showing_card()
	_landed_for += delta
	if was_lifting:
		if act_pressed and _landed_for >= LIFT_SKIP_AFTER:
			_landed_for = LIFT_SECONDS
		if showing_card():
			_card_for = 0.0
			last_events.append("card")
		return
	_card_for += delta
	if act_pressed and _card_for >= IGNORE_PRESSES_SECONDS:
		_new_cast()
	elif last_catch.get("compact", false) and _card_for >= COMPACT_SECONDS:
		_new_cast()

func showing_card() -> bool:
	return screen == Screen.LANDED and _landed_for >= LIFT_SECONDS

# Seconds the card has been up
func card_seconds() -> float:
	return _card_for if showing_card() else 0.0

func _land() -> void:
	var fish := session.fish
	# Rolled at the hook, so the fight pulled like the fish it was
	var weight := session.weight if session.weight > 0.0 else FishDb.roll_weight(fish, rng, Bait.size_bias(cast_bait))
	var result := GameState.land_catch(fish.id, weight)
	var count := int(GameState.caught.get(fish.id, {}).get("count", 1))
	var is_new: bool = result.get("is_new", false)
	var is_record: bool = result.get("record", false)
	last_catch = {"fish": fish, "weight": weight, "result": result, "released": GameState.released_last,
		"is_new": is_new, "is_record": is_record, "old_best": float(result.get("old_best", 0.0)), "count": count,
		"compact": count > COMPACT_AFTER and not is_new and not is_record}
	screen = Screen.LANDED
	_landed_for = 0.0
	_card_for = 0.0
	last_events.append("catch")
	landed.emit()

func _new_cast() -> void:
	session = new_session(rng)
	cast_bait = GameState.current_bait
	session.fish = pick_fish(spot, cast_bait, rng)
	screen = Screen.CASTING
	_armed = false
