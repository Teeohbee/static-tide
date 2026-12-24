extends SceneTree
# Ten nights of finds as a player would meet them, then what choosing with care is worth.
#   godot --headless --path . -s res://lookdev/finds/nights_trial.gd [-- read]

const NIGHTS := 10
const RUNS := 60

func _init() -> void:
	var places := Spots.new(NightMap.new()).places
	if "read" in OS.get_cmdline_user_args():
		_read(places)
		quit()
		return
	for follows: String in ["nearest first", "one home at a time"]:
		var joins: Array[int] = []
		var homes := 0
		for run in RUNS:
			var book := FindsBook.new(run)
			var dry := 0
			for night in NIGHTS:
				_haul(book, book.deal(places), follows)
				dry += int(book.carry_in().is_empty())
			joins.append(dry)
			homes += book.data.homes.filter(func(home: Dictionary) -> bool: return home.things.all(func(t: Dictionary) -> bool: return t.id in book.found)).size()
		print("%-20s nights that joined nothing up: %.1f of 10, whole homes: %.1f of 3" % [follows, joins.reduce(func(a: int, b: int) -> int: return a + b) / float(RUNS), homes / float(RUNS)])
	for picks: String in ["the newest", "from their street", "what they know"]:
		var stops := 0
		for run in RUNS:
			var book := FindsBook.new(run)
			for night in NIGHTS:
				_haul(book, book.deal(places), "one home at a time")
				book.carry_in()
				var out := book.things_to_put_out()
				if out.is_empty():
					continue
				var newest := out[0]
				for thing in out:
					if book.found.find(thing.id) > book.found.find(newest.id):
						newest = thing
				var known := out.filter(func(thing: Dictionary) -> bool: return book.passing().knows.has(thing.id))
				var street := out.filter(func(thing: Dictionary) -> bool: return _home_of(book, thing) == {"ferry": "wharf", "seamstress": "ropewalk", "driver": "kiosk"}[book.passing().id])
				var pick := newest
				if picks == "what they know" and not known.is_empty():
					pick = known[0]
				elif picks == "from their street" and not street.is_empty():
					pick = street[0]
				stops += int(book.put_out(pick) != "")
		print("Putting out %-18s somebody stops on %.1f nights of 10" % [picks, stops / float(RUNS)])
	quit()

# Four or so a night, as the hold allows
func _haul(book: FindsBook, dealt: Array[Dictionary], follows: String) -> void:
	var order := dealt.duplicate()
	if follows == "nearest first":
		order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at.length() < b.at.length())
	else:  # The home with most found comes first, then whatever's nearest
		var share := func(find: Dictionary) -> int:
			for home: Dictionary in book.data.homes:
				if home.id == find.get("home_id", ""):
					return 1 + home.things.filter(func(t: Dictionary) -> bool: return t.id in book.found).size()
			return 0
		order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var x: int = share.call(a)
			var y: int = share.call(b)
			return a.at.length() < b.at.length() if x == y else x > y)
	for find: Dictionary in order:
		if book.aboard.size() < 4 and book.fits(find):
			book.aboard.append(find)

func _home_of(book: FindsBook, thing: Dictionary) -> String:
	for home: Dictionary in book.data.homes:
		if home.things.has(thing):
			return home.id
	return ""

func _read(places: Array[Vector2]) -> void:
	var book := FindsBook.new(3)
	for night in NIGHTS:
		_haul(book, book.deal(places), "nearest first")
		print("\nNight %d" % book.night)
		for find in book.aboard:
			print("  [%s] %s. %s" % [find.kind, find.name, find.surface])
			if find.has("home"):
				print("      at home: ", find.home)
		for line in book.carry_in():
			print("    + ", line)
		for thing in book.things_to_put_out():
			var says := book.put_out(thing)
			if says != "":
				print("    on the rail, %s stops: %s" % [book.passing().name, says])
				break
	print("\nMoney: ", book.money)
