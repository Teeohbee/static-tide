extends SceneTree
# Prints a light player's run through the story (EconomyModel): what each source earns and when each access
# upgrade is bought.
#   godot --headless --path . -s res://tools/economy_balance.gd

func _init() -> void:
	var run := EconomyModel.story_run()
	for job_id in JobBook.job_ids():
		var sites := EconomyModel.job_sites(job_id)
		print("%-6s pays %4d  sites %-28s a day's catch %4d" % [job_id, int(JobBook.load_job(job_id).pay), ", ".join(sites),
			int(EconomyModel.LIGHT_DAY_CATCH * EconomyModel.day_catch_price(sites))])
	for gate: Dictionary in run.gates:
		print("%-6s needs %-18s %4d   cash in hand %5d" % [gate.job, gate.upgrade, gate.cost, gate.cash_before])
	print("a night out hauling, hold full: %d" % EconomyModel.full_hold_pay())
	print("jobs %d  fish %d  salvage %d  earned %d  everything costs %d" % [run.job_pay, run.fish, run.salvage,
		run.earned, EconomyModel.everything_costs()])
	quit()
