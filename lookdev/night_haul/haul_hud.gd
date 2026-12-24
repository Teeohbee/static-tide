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
