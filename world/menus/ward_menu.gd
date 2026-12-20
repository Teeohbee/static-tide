class_name WardMenu
extends RefCounted
# One of the ward's menus: it builds its rows on the shared ChoiceMenu and handles what's picked. The ward keeps
# whichever menu is open (Ward.current_menu) and hands it every pick and every press of back.

var ward: Ward

func _init(menu_ward: Ward) -> void:
	ward = menu_ward

# Builds the rows and shows them. keep_row puts the highlight back where it was when a menu reopens (row 0 isn't
# kept: the highlight goes to the first row you can pick, as it always has).
func open(_keep_row := 0) -> void:
	pass

func choose(_id: String) -> void:
	pass

# Left and right: a menu with tabs turns them
func tab(_step: int) -> void:
	pass

# What back (B) does: by default the menu closes and you're back on the water or the quay
func back() -> void:
	ward.close_menu_and_resume()

# --- Helpers the menus share ---

func show_rows(title: String, rows: Array, accent: Color, subtitle: String, keep_row := 0) -> void:
	ward.menu.open(title, rows, accent, subtitle)
	if keep_row > 0:
		ward.menu.select(keep_row)
	ward._set_mode(Ward.Mode.MENU)

# How many things a shop has left that you can afford, for its row in a menu
static func shop_value(shop: String) -> String:
	var left := 0
	for row: Dictionary in Upgrades.offers(GameState.upgrades, shop, GameState.credits):
		if row.id.begins_with("buy:"):
			left += 1
	return "%d LEFT" % left if left > 0 else "ALL BOUGHT"

static func gift_row(local: String) -> Dictionary:
	var can_give := GameState.can_gift(local) and not GameState.cooler.is_empty()
	var description := "Give a fish from your cooler. One gift a day."
	if not GameState.can_gift(local):
		description = "You've already given %s something today." % Locals.NAMES[local]
	elif GameState.cooler.is_empty():
		description = "Your cooler is empty. Catch something first."
	return {"id": "gift", "text": "Give a gift", "meter": Locals.heart_meter(GameState.friendship.get(local, 0)),
		"enabled": can_give, "desc": description}

# Chatting: once a local likes you, now and then they say something only a friend hears
static func friend_chat(local: String, usual: Array) -> Array:
	var hearts := GameState.hearts(local)
	var lines: Dictionary = Locals.FRIEND_CHATS[local]
	var best := 0
	for level: int in lines:
		if hearts >= level and level > best:
			best = level
	if best > 0 and (GameState.day + GameState.species_caught()) % 2 == 0:
		return [{"who": Locals.NAMES[local], "text": lines[best]}]
	return usual

# The menu belonging to whoever runs this stall or workshop, for gifts and shops to go back to
static func for_local(local: String, menu_ward: Ward) -> WardMenu:
	return RuiMenu.new(menu_ward) if local == "rui" else HexMenu.new(menu_ward)
