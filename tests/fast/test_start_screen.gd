extends GdUnitTestSuite

const STORM := "proto-storm\tStatic Tide - Storm\t2026-12-24T07:32:19Z\t12\n"
const FINDS := "proto-finds\tStatic Tide - Finds\t2026-12-23T10:00:00Z\t13\n"

var folder: String
var went: Array[String] = []

func before_test() -> void:
	went.clear()
	folder = create_temp_dir("prototypes")
	DirAccess.remove_absolute(folder.path_join("next"))

func after_test() -> void:
	for action: String in ["move_up", "move_down", "act"]:
		Input.action_release(action)
	clean_temp_dir()

func open_with(list: String) -> StartScreen:
	var file := FileAccess.open(folder.path_join("list"), FileAccess.WRITE)
	file.store_string(list)
	file.close()
	return open()

func open() -> StartScreen:
	var screen: StartScreen = (load("res://start/start_screen.tscn") as PackedScene).instantiate()
	screen.folder = folder
	screen.open_main_game = func() -> void: went.append("main")
	screen.quit_to_launcher = func() -> void: went.append("launcher")
	add_child(auto_free(screen) as Node)
	return screen

func press(action: String) -> void:
	await get_tree().process_frame
	Input.action_press(action)
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release(action)
	await get_tree().process_frame

func test_goes_straight_to_the_game_without_a_launcher() -> void:
	folder = ""
	open()
	await get_tree().process_frame
	assert_array(went).is_equal(["main"])

func test_goes_straight_to_the_game_with_no_prototypes() -> void:
	open_with("")
	await get_tree().process_frame
	assert_array(went).is_equal(["main"])

func test_opens_on_the_main_game() -> void:
	open_with(STORM)
	await press("act")
	assert_array(went).is_equal(["main"])
	assert_bool(FileAccess.file_exists(folder.path_join("next"))).is_false()

func test_asks_the_launcher_for_the_chosen_prototype() -> void:
	open_with(STORM + FINDS)
	await press("move_down")
	await press("move_down")
	await press("act")
	assert_array(went).is_equal(["launcher"])
	assert_str(FileAccess.get_file_as_string(folder.path_join("next")).strip_edges()).is_equal("proto-finds")

func test_the_list_wraps_round() -> void:
	var screen := open_with(STORM + FINDS)
	await press("move_up")
	assert_int(screen.chosen).is_equal(2)
	await press("move_down")
	assert_int(screen.chosen).is_equal(0)

func test_names_prototypes_without_the_games_own_name() -> void:
	open_with(STORM)
	assert_str(str(StartScreen.read_prototypes(folder)[0].title)).is_equal("Storm")
