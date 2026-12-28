extends Node
# Reads a folder of played games and writes report.md and results.json there. tools/evaluate.sh runs it.

func _ready() -> void:
	var folder := ""
	var last := {}
	var lifts := 6
	for arg in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		match arg.get_slice("=", 0):
			"--in":
				folder = value
			"--last":
				last = JSON.parse_string(FileAccess.get_file_as_string(value))
			"--lifts":
				lifts = int(value)
	var games := []
	var screen := {}
	var newcomers := []
	var errors := 0
	var missing := 0
	for file in DirAccess.get_files_at(folder):
		if file.begins_with("screen-") and file.ends_with(".json"):
			_add_to(screen, JSON.parse_string(FileAccess.get_file_as_string(folder.path_join(file))))
		elif file.begins_with("newcomer-") and file.ends_with(".json"):
			newcomers.append(JSON.parse_string(FileAccess.get_file_as_string(folder.path_join(file))))
		elif file.ends_with(".log"):
			errors += FileAccess.get_file_as_string(folder.path_join(file)).count("SCRIPT ERROR")
			missing += int(not FileAccess.file_exists(folder.path_join(file.get_basename() + ".json")))
		elif file.ends_with(".json") and file != "results.json":
			games.append(JSON.parse_string(FileAccess.get_file_as_string(folder.path_join(file))))
	Parked.is_on = true
	var findings := Findings.new()
	findings.add("Works", "Runs that crashed or ran out of time", missing, "0", missing == 0, Findings.Limit.FIRM)
	if not newcomers.is_empty():
		findings.add("Works", "Script errors", errors, "0", errors == 0, Findings.Limit.FIRM)
		findings.judge_the_newcomers(newcomers)
	elif games.is_empty():
		findings.add("Works", "Script errors", errors, "0", errors == 0, Findings.Limit.FIRM)
		findings.add("Works", "Everything about whole games and choices", null)
	else:
		findings.judge_the_games(games, errors)
		findings.judge_the_choices(lifts)
	if newcomers.is_empty():
		findings.judge_the_screen(screen)
	findings.add("Not measured here", "Frame rate on a Steam Deck", null, "40 average, 33 1% low")
	if newcomers.is_empty():
		findings.add("Not measured here", "Whether it can be understood", null)
	findings.add("Not measured here", "Whether anybody enjoys it", null)
	var version: String = ProjectSettings.get_setting("application/config/version", "?")
	var text := findings.written("Version %s, %d games." % [version, games.size() + newcomers.size()], last)
	for made: Array in [["report.md", text], ["results.json", JSON.stringify(findings.results(), "\t")]]:
		var file := FileAccess.open(folder.path_join(made[0]), FileAccess.WRITE)
		file.store_string(made[1])
		file.close()
	print(text)
	get_tree().quit(0 if findings._how_many(Findings.FAIL) == 0 else 1)

# Home's half and the sea's half make one
func _add_to(screen: Dictionary, part: Dictionary) -> void:
	for told: String in part:
		if part[told] is Array:
			screen[told] = screen.get(told, []) + part[told]
		elif told == "finds_faults":
			screen[told] = screen.get(told, true) and part[told]
		else:
			screen[told] = part[told]
