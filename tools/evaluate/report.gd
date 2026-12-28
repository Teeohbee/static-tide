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
	var errors := 0
	var missing := 0
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".log"):
			errors += FileAccess.get_file_as_string(folder.path_join(file)).count("SCRIPT ERROR")
			missing += int(not FileAccess.file_exists(folder.path_join(file.get_basename() + ".json")))
		elif file.ends_with(".json") and file != "results.json":
			games.append(JSON.parse_string(FileAccess.get_file_as_string(folder.path_join(file))))
	Parked.is_on = true
	var findings := Findings.new()
	findings.add("Works", "Games that crashed or ran out of time", missing, "0", missing == 0, Findings.Limit.FIRM)
	findings.judge_the_games(games, errors)
	findings.judge_the_choices(lifts)
	findings.add("Not measured here", "Frame rate on a Steam Deck", null, "40 average, 33 1% low")
	findings.add("Not measured here", "Whether it can be read, heard and understood", null)
	findings.add("Not measured here", "Whether anybody enjoys it", null)
	var version: String = ProjectSettings.get_setting("application/config/version", "?")
	var text := findings.written("Version %s, %d games." % [version, games.size()], last)
	for made: Array in [["report.md", text], ["results.json", JSON.stringify(findings.results(), "\t")]]:
		var file := FileAccess.open(folder.path_join(made[0]), FileAccess.WRITE)
		file.store_string(made[1])
		file.close()
	print(text)
	get_tree().quit(0 if findings._how_many(Findings.FAIL) == 0 else 1)
