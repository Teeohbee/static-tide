class_name SpotMarkers
extends Node3D
# What tells you a fishing spot from the rest of the water: its landmark, fish rising there, and the outline for
# anyone who turns that on. The ward advances it each frame.

const MOVES_WITHIN := 70.0
const SEEN_FROM := 120.0  # The arcade look's fog has closed over them by here
const AFLOAT := {"canal": {"rock": 0.035, "rate": 0.9}, "estuary": {"rock": 0.09, "rate": 1.2}}
const OUTLINE_BREATH := 0.06

var by_spot: Dictionary = {}
var rises: FishRises
var show_outlines := false
var _time := 0.0

func build() -> void:
	for spot: String in WardPlaces.SPOTS:
		var marker := Node3D.new()
		marker.name = "Spot_" + spot
		marker.position = WardPlaces.SPOTS[spot]
		add_child(marker)
		var landmark: Node3D = (load("res://world_v2/parts/baked/mark_%s.tscn" % spot) as PackedScene).instantiate()
		landmark.name = "Landmark"
		landmark.position = WardPlaces.LANDMARKS[spot] - WardPlaces.SPOTS[spot]
		landmark.rotation.y = WardPlaces.LANDMARK_TURNS.get(spot, 0.0)
		marker.add_child(landmark)
		marker.add_child(_outline())
		by_spot[spot] = marker
	rises = FishRises.new()
	rises.name = "FishRises"
	add_child(rises)

# present is false in the past, before anyone marked the spots; the koi have the shrine's water to themselves
func advance(delta: float, barge_at: Vector3, fishing_at: String, present: bool, koi_on_show: bool) -> void:
	_time += delta
	for spot: String in by_spot:
		var marker: Node3D = by_spot[spot]
		marker.visible = present
		var outline: Node3D = marker.get_node("Outline")
		outline.visible = show_outlines and spot != fishing_at and not koi_on_show
		if outline.visible:
			outline.scale = Vector3.ONE * (1.0 + sin(_time * 2.0) * OUTLINE_BREATH)
		if AFLOAT.has(spot) and barge_at.distance_to(marker.position) < MOVES_WITHIN:
			_rock(marker.get_node("Landmark"), AFLOAT[spot])
	rises.advance(delta, barge_at, fishing_at, present and not koi_on_show)

func _rock(buoy: Node3D, swell: Dictionary) -> void:
	var t: float = _time * swell.rate
	buoy.rotation = Vector3(sin(t) * swell.rock, 0.0, sin(t * 0.77 + 1.3) * swell.rock)
	buoy.position.y = sin(t * 1.3 + 0.6) * 0.05

func _outline() -> MeshInstance3D:
	var torus := TorusMesh.new()
	torus.inner_radius = 1.6
	torus.outer_radius = 1.75
	torus.rings = 32
	torus.ring_segments = 4
	var ring := MeshInstance3D.new()
	ring.name = "Outline"
	ring.mesh = torus
	ring.material_override = WardBuilder.glow_material(WardBuilder.NEON.cyan, WardBuilder.EMISSION_ACCENT)
	ring.position.y = 0.05
	ring.visible = false
	return ring
