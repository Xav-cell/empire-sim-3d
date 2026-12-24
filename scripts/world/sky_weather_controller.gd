extends Node
## Drives real-time 24-hour sun rotation, biome sky blending, and mobile-safe weather visuals.

@export var sun_path: NodePath
@export var world_env_path: NodePath

var _active_biome: String = "downtown"

func _ready() -> void:
	TimeWeatherManager.time_updated.connect(_on_time_updated)
	TimeWeatherManager.weather_changed.connect(_on_weather_changed)

func set_biome(biome_id: String) -> void:
	if BiomeRegistry.BIOMES.has(biome_id):
		_active_biome = biome_id
		_refresh_sky()

func _on_time_updated(_d: int, _h: int, _m: int) -> void:
	var sun: DirectionalLight3D = get_node_or_null(sun_path)
	if sun == null:
		return
	var hr: float = TimeWeatherManager.get_hour_float()
	var sun_pitch: float = lerpf(-15.0, -165.0, clampf((hr - 6.0) / 12.0, 0.0, 1.0))
	sun.rotation_degrees.x = sun_pitch
	var is_day: bool = hr >= 6.0 and hr <= 19.5
	sun.light_energy = 1.15 if is_day else 0.25

func _on_weather_changed(_w: String) -> void:
	_refresh_sky()

func _refresh_sky() -> void:
	var env_node: WorldEnvironment = get_node_or_null(world_env_path)
	if env_node == null or env_node.environment == null or env_node.environment.sky == null:
		return
	var mat: Material = env_node.environment.sky.sky_material
	if mat is ProceduralSkyMaterial:
		var info: Dictionary = BiomeRegistry.BIOMES[_active_biome]
		var weather_dim: float = 0.72 if TimeWeatherManager.current_weather == "Rainstorm" else 1.0
		mat.sky_top_color = info["sky_top"] * weather_dim
		mat.sky_horizon_color = info["sky_horizon"] * weather_dim
