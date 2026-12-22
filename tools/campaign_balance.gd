extends SceneTree
# Prints whole campaigns played by CampaignPlayer: nights to each beat, nights that moved nothing on, and gear the
# purse couldn't cover. Seeds and one player's detail can be picked:
#   godot --headless --path . -s res://tools/campaign_balance.gd -- --runs=10 --first=1 --detail

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var report: GDScript = load("res://tools/campaign_report.gd")
	report.call("print_all", OS.get_cmdline_user_args())
	quit()
