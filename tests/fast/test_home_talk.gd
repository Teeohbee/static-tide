extends GameSuite
# What people say at Home, and that nothing there still talks about the old game

const OLD_GAME := "(?i)\\b(fish\\w*|bait|bites?|reel|rod|cooler|canal|drain|estuary|floodgate|arcade|terminal|jobs?|ship log|relay|gifts?|hearts?)\\b"

var _old_game := RegEx.create_from_string(OLD_GAME)

func _assert_current(text: String) -> void:
	var found := _old_game.search(text)
	assert_str(found.get_string() if found != null else "").override_failure_message("\"%s\"" % text).is_empty()

func test_a_neighbour_says_hello_once_then_goes_round_their_everyday_lines() -> void:
	var talk := HomeTalk.new()
	for id: String in RooftopPlan.PEOPLE:
		var person: Dictionary = HomeTalk.data().people[id]
		assert_int(talk.next(id).size()).is_equal(person.meets.size())
		var heard := {}
		for i: int in person.says.size():
			heard[talk.next(id)[0].text] = true
		assert_int(heard.size()).is_equal(person.says.size())

func test_a_hello_isnt_said_again_after_loading() -> void:
	HomeTalk.new().next("bo")
	GameState.save()
	GameState.load_from_disk()
	assert_str(HomeTalk.new().next("bo")[0].text).is_not_equal(HomeTalk.data().people.bo.meets[0])

func test_everyone_has_a_portrait() -> void:
	for id: String in RooftopPlan.PEOPLE:
		assert_str(UiKit.portrait_for(HomeTalk.name_of(id))).override_failure_message(id).is_not_empty()

func test_nobody_mentions_the_old_game() -> void:
	var said := HomeTalk.hail()
	for id: String in RooftopPlan.PEOPLE:
		for texts: Array in [HomeTalk.data().people[id].meets] + HomeTalk.data().people[id].says:
			said.append_array(HomeTalk._spoken(id, texts))
	for line: Dictionary in said:
		_assert_current(line.text)

func test_no_menu_mentions_the_old_game() -> void:
	var home: Home = auto_free((load(Home.SCENE) as PackedScene).instantiate())
	add_child(home)
	home._start_game(true)
	for credits: int in [0, 100000]:
		GameState.credits = credits
		_read_every_menu(home)
	for tier in 2:
		GameState.buy("engine")
	_read_every_menu(home)
	for text: String in [Home.WELCOME, Zone.START_OVER_NOTE, home._wake_line("dusk"), home._wake_line("morning")]:
		_assert_current(text)

func _read_every_menu(home: Home) -> void:
	var menus: Array[ZoneMenu] = [home.cabin_menu(), home.local_menu("hex"), ShopMenu.new(home, "hex"), ShopMenu.new(home, "catalogue"),
		PauseMenu.new(home), RemapMenu.new(home)]
	for group in SettingsMenu.Group.size():
		var settings := SettingsMenu.new(home)
		settings.group = group as SettingsMenu.Group
		menus.append(settings)
	for menu in menus:
		home.open_menu(menu)
		for row: Dictionary in home.menu.options:
			for key: String in ["text", "value", "desc", "why"]:
				_assert_current(str(row.get(key, "")))
