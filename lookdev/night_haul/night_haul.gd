extends "res://lookdev/night/night_sail.gd"
# Throwaway: a night's salvage. Sail out, spot still water, haul what's under it with the steering winch, and go home.

var deck: HaulDeck

func _init() -> void:
	look.free()
	look = HaulLook.new()
	barge.free()
	barge = HaulBarge.new()
	deck = HaulDeck.new(barge as HaulBarge, look as HaulLook)

func _ready() -> void:
	super()
	add_child(deck)
	deck.power(false)
	rig.camera.near = 0.1
