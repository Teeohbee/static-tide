class_name GiftMenu
extends WardMenu

const ACCENT := UiKit.AMBER
# The cooler as a list of gifts for Rui or Hex, the ones they'll like most first

var local: String

func _init(menu_ward: Ward, gift_for: String) -> void:
	super(menu_ward)
	local = gift_for

func open(keep_row := 0) -> void:
	var rank := {"love": 0, "like": 1, "neutral": 2}
	var cooler_indexes := []
	for i in GameState.cooler.size():
		cooler_indexes.append(i)
	cooler_indexes.sort_custom(func(a: int, b: int) -> bool:
		var taste_a: int = rank[Locals.taste(local, GameState.cooler[a].id)]
		var taste_b: int = rank[Locals.taste(local, GameState.cooler[b].id)]
		return taste_a < taste_b or (taste_a == taste_b and GameState.cooler[a].weight > GameState.cooler[b].weight))
	var rows := []
	var seen := {}
	for i: int in cooler_indexes:
		var item: Dictionary = GameState.cooler[i]
		var key := "%s_%d" % [item.id, FishDb.stars(FishDb.get_fish(item.id), item.weight)]
		if seen.has(key) or rows.size() >= 6:
			continue
		seen[key] = true
		var fish := FishDb.get_fish(item.id)
		var known: bool = GameState.flag("taste_%s_%s" % [local, item.id])
		rows.append({"id": "give_%d" % i, "text": fish.name, "value": "%.1f KG" % item.weight, "meter": ["star", FishDb.stars(fish, item.weight), 3],
			"desc": ("%s %s" % [Locals.NAMES[local], {"love": "loves these.", "like": "likes these.", "neutral": "is polite about these."}[Locals.taste(local, item.id)]]) if known else "You don't know yet how %s feels about these." % Locals.NAMES[local]})
	rows.append({"id": "back", "text": "Back"})
	show_rows("Give a gift", rows, ACCENT, "%s  //  %s HEARTS" % [Locals.NAMES[local].to_upper(), Locals.heart_text(GameState.friendship.get(local, 0))], keep_row)

func choose(id: String) -> void:
	if id.begins_with("give_"):
		_give(int(id.trim_prefix("give_")))
	elif id == "back":
		ward.open_menu(for_local(local, ward))

func back() -> void:
	choose("back")

func _give(cooler_index: int) -> void:
	var fish := FishDb.get_fish(GameState.cooler[cooler_index].id)
	var result := GameState.give_gift(local, cooler_index)
	if result.is_empty():
		return
	GameState.set_flag("taste_%s_%s" % [local, fish.id])
	GameState.save()
	Audio.play_cue("gift")
	var who: String = Locals.NAMES[local]
	var lines := [{"who": who, "text": Locals.GIFT_LINES[local][result.taste]}]
	for reward: Dictionary in result.rewards:
		lines.append({"who": who, "text": reward.text})
	ward.play_dialogue(lines, ward.open_menu.bind(for_local(local, ward)))
	ward.hud.toast("%s  %s hearts" % [who, Locals.heart_text(GameState.friendship.get(local, 0))], 3.0)
