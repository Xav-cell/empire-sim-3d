extends Node
## Binds real Poly Haven 1K HDRI skyboxes into WorldEnvironment + drives warm golden-hour/night lighting.

@export var sun_path: NodePath
@export var world_env_path: NodePath

var _active_biome: String = "downtown"
var _hdri_cache: Dictionary = {}

func _ready() -> void:
	TimeWeatherManager.time_updated.connect(_on_time_updated)
	TimeWeatherManager.weather_changed.connect(_on_weather_changed)
	var perf := MobilePerfOptimizer.new()
	add_child(perf)
	var sun: DirectionalLight3D = get_node_or_null(sun_path)
	if sun != null:
		# Eliminate GLES3 16-bit shadow acne striping on indoor hardwood & optimize mobile shadow range
		sun.shadow_bias = 0.18
		sun.shadow_normal_bias = 2.8
		sun.directional_shadow_max_distance = 48.0
		sun.directional_shadow_blend_splits = true
	call_deferred("_refresh_sky")

func set_biome(biome_id: String) -> void:
	if BiomeRegistry.BIOMES.has(biome_id):
		_active_biome = biome_id
		_refresh_sky()

func _on_time_updated(_d: int, _h: int, _m: int) -> void:
	var sun: DirectionalLight3D = get_node_or_null(sun_path)
	if sun == null:
		return
	var hr: float = TimeWeatherManager.get_hour_float()
	var sun_pitch: float = lerpf(-18.0, -162.0, clampf((hr - 6.0) / 13.0, 0.0, 1.0))
	sun.rotation_degrees.x = sun_pitch
	if hr >= 17.0 and hr <= 20.0:
		sun.light_color = Color(1.0, 0.78, 0.56) # Warm golden hour
		sun.light_energy = 1.25
	elif hr >= 6.0 and hr < 17.0:
		sun.light_color = Color(1.0, 0.96, 0.88) # Crisp daylight
		sun.light_energy = 1.30
	else:
		sun.light_color = Color(0.42, 0.54, 0.82) # Moonlight
		sun.light_energy = 0.35

func _on_weather_changed(_w: String) -> void:
	_refresh_sky()

func _refresh_sky() -> void:
	var env_node: WorldEnvironment = get_node_or_null(world_env_path)
	if env_node == null or env_node.environment == null:
		return
	var env: Environment = env_node.environment
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.08

	var hdri_path: String = KitLibrary.get_biome_hdri_path(_active_biome)
	if not hdri_path.is_empty():
		if not _hdri_cache.has(hdri_path):
			_hdri_cache[hdri_path] = load(hdri_path)
		var pano_tex: Variant = _hdri_cache[hdri_path]
		if pano_tex is Texture2D:
			var pano_mat: PanoramaSkyMaterial = PanoramaSkyMaterial.new()
			pano_mat.panorama = pano_tex
			var sky: Sky = Sky.new()
			sky.sky_material = pano_mat
			env.sky = sky
			env.background_mode = Environment.BG_SKY
			env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
			env.ambient_light_sky_contribution = 0.75
