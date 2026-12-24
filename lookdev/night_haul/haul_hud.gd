class_name HaulHud
extends DeckHud
# The deck's buttons and cards, with what's in the hold

var hold := UiKit.outline(UiKit.mono("", 30, Color.WHITE))

func _ready() -> void:
	super()
	hold.position = Vector2(40, 32)
	add_child(hold)

func show_hold(night: HaulNight) -> void:
	hold.text = "HOLD %d/%d" % [night.results.size(), HaulNight.HOLD]
	hold.modulate = UiKit.AMBER if night.is_full() else UiKit.BONE

func show_night(night: HaulNight) -> void:
	var lines := _fresh(tally, 760)
	lines.add_child(UiKit.display("Home" if not night.results.is_empty() else "Home, with nothing", 44))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 34)
	grid.add_theme_constant_override("v_separation", 6)
	lines.add_child(grid)
	for result in night.results:
		var first := UiKit.label(result.name, 28)
		first.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(first)
		for cell: Array in [["%d%%" % roundi(result.condition * 100.0), UiKit.BONE], ["%d CR" % result.fetched, UiKit.AMBER]]:
			var number := UiKit.mono(cell[0], 26, cell[1])
			number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			grid.add_child(number)
	lines.add_child(UiKit.mono("%d CR" % night.total(), 48, UiKit.AMBER))
	tally.visible = true
