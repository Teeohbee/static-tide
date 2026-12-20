@tool
class_name NightRainEnvironment
extends Node3D
## Reusable night + rain setup for Static Tide's districts:
## WorldEnvironment (sky, fog, glow, SSR), moonlight, rain, and the weather
## values (weather_rain, weather_wetness) that every wet material reads.
##
## Instance night_rain_environment.tscn in a district and tweak the exports.

enum Quality { STEAM_DECK, HIGH }

@export var quality: Quality = Quality.HIGH:
	set(value):
		quality = value
		_apply_quality()
@export_range(0.0, 1.0) var rain: float = 1.0:
	set(value):
		rain = value
		if is_node_ready():
			$Rain.intensity = rain
## Seconds for surfaces to go fully wet / fully dry.
@export var wet_time: float = 20.0
@export var dry_time: float = 120.0
## Start already soaked instead of drying in over wet_time.
@export var start_wet: bool = true

## Extra materials to keep in sync. Materials on MeshInstance3D nodes in the
## current scene are found automatically when this node is ready.
@export var wet_materials: Array[ShaderMaterial] = []

var wetness: float = 0.0
var _materials: Array[ShaderMaterial] = []
var _pushed := Vector2(-1, -1)

@onready var _world_env: WorldEnvironment = $WorldEnvironment
@onready var _moon: DirectionalLight3D = $Moon


func _ready() -> void:
	wetness = rain if start_wet else 0.0
	$Rain.intensity = rain
	_apply_quality()
	refresh_materials.call_deferred()


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return # don't write runtime weather into the saved materials
	var rate := 1.0 / maxf(wet_time if rain > wetness else dry_time, 0.01)
	wetness = move_toward(wetness, rain, rate * delta)
	_push_weather()


## Re-scan the scene for weather-aware materials (call after spawning new geometry).
func refresh_materials() -> void:
	if Engine.is_editor_hint():
		return
	_materials.clear()
	for m in wet_materials:
		_track(m)
	var scene_root := get_tree().current_scene
	if scene_root:
		for node in scene_root.find_children("*", "GeometryInstance3D", true, false):
			var gi := node as GeometryInstance3D
			_track(gi.material_override)
			if gi is MeshInstance3D and (gi as MeshInstance3D).mesh:
				var mesh := (gi as MeshInstance3D).mesh
				for i in mesh.get_surface_count():
					_track(mesh.surface_get_material(i))
	_pushed = Vector2(-1, -1)
	_push_weather()


func _track(m: Material) -> void:
	var sm := m as ShaderMaterial
	if sm == null or sm.shader == null or sm in _materials:
		return
	for u: Dictionary in sm.shader.get_shader_uniform_list():
		if u.name == "weather_wetness":
			_materials.append(sm)
			return


func _push_weather() -> void:
	var now := Vector2(rain, wetness)
	if now.is_equal_approx(_pushed):
		return
	_pushed = now
	for sm in _materials:
		sm.set_shader_parameter(&"weather_rain", rain)
		sm.set_shader_parameter(&"weather_wetness", wetness)


func _apply_quality() -> void:
	if not is_node_ready():
		return
	var env := _world_env.environment
	var deck := quality == Quality.STEAM_DECK
	# Volumetric fog gives the neon halos; on Deck keep it but at a coarse grid.
	env.volumetric_fog_enabled = true
	if deck:
		RenderingServer.environment_set_volumetric_fog_volume_size(48, 32)
		env.volumetric_fog_length = 40.0
		env.ssr_max_steps = 32
		env.ssao_enabled = false
		env.set_glow_level(5, 0.0)
		_moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		_moon.directional_shadow_max_distance = 40.0
		$Rain.max_streaks = 4500
	else:
		RenderingServer.environment_set_volumetric_fog_volume_size(96, 64)
		env.volumetric_fog_length = 64.0
		env.ssr_max_steps = 64
		env.ssao_enabled = true
		env.set_glow_level(5, 0.6)
		_moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		_moon.directional_shadow_max_distance = 80.0
		$Rain.max_streaks = 9000
