extends "res://lookdev/night/night_sail.gd"
# Throwaway: a night's salvage. Sail out, spot still water, haul what's under it with the steering winch, and go home.

const LAMP_TURNS := 1.5  # Radians a second
const LAMP_SWING := 2.4

var deck: HaulDeck
var lamp := 0.0  # Which way the lamp points off the bow, to port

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
	var pilot := HaulPilot.asked_for(self)
	if pilot != null:
		add_child(pilot)

func _pilot() -> NightPilot:
	return null

func haul_look() -> HaulLook:
	return look as HaulLook

# The stick sweeps the lamp, and the camera follows it half as far
func _look(push: Vector2, delta: float) -> void:
	lamp = clampf(lamp - push.x * LAMP_TURNS * delta, -LAMP_SWING, LAMP_SWING)
	var way := barge.heading + lamp
	haul_look().beam_way = Vector2(-sin(way), -cos(way))
	rig.swing = lerp_angle(rig.swing, lamp * 0.5, 1.0 - exp(-4.0 * delta))
	super(Vector2(0.0, push.y), delta)

func _switches(input: WardInput) -> void:
	if input.just_pressed("next_target"):
		weather.turn_to("swell" if weather.name == "calm" else "calm")
		_say("A light swell" if weather.name == "swell" else "Calm")
	if input.just_pressed("fish_log"):
		haul_look().signs = (HaulLook.Signs.LAMP_ONLY if haul_look().signs == HaulLook.Signs.FROM_AFAR else HaulLook.Signs.FROM_AFAR)
		_say(HaulLook.NAMES[haul_look().signs])
	if input.just_pressed("rest"):
		cast_off()
