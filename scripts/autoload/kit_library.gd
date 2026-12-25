extends Node
## Central registry loading real CC0 3D GLB/GLTF models (KayKit + Kenney) and Poly Haven PBR/HDRI maps.

var kit_manifest: Dictionary = {}
var polyhaven_manifest: Dictionary = {}
var _scene_cache: Dictionary = {}

func _ready() -> void:
	_load_json("res://assets/kits/kit_manifest.json", true)
	_load_json("res://assets/downloaded/biome_asset_manifest.json", false)

func _load_json(path: String, is_kit: bool) -> void:
	if not FileAccess.file_exists(path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) == TYPE_DICTIONARY:
		if is_kit:
			kit_manifest = parsed
		else:
			polyhaven_manifest = parsed

func _resolve_bucket(bucket: String) -> Array:
	if kit_manifest.has(bucket):
		return kit_manifest[bucket]
	if bucket == "food":
		return kit_manifest.get("products", [])
	if bucket == "props":
		return kit_manifest.get("street_props", [])
	return []

func instantiate_random(bucket: String, seed_val: int = -1) -> Node3D:
	var arr: Array = _resolve_bucket(bucket)
	if arr.is_empty():
		return null
	var idx: int = (abs(seed_val) % arr.size()) if seed_val >= 0 else (randi() % arr.size())
	return instantiate_path(str(arr[idx]))

func instantiate_matching(bucket: String, keyword: String) -> Node3D:
	var arr: Array = _resolve_bucket(bucket)
	for p in arr:
		if str(p).to_lower().find(keyword.to_lower()) != -1:
			return instantiate_path(str(p))
	return instantiate_random(bucket)

func instantiate_path(res_path: String) -> Node3D:
	if res_path.is_empty() or not ResourceLoader.exists(res_path):
		return null
	if not _scene_cache.has(res_path):
		_scene_cache[res_path] = load(res_path)
	var res: Variant = _scene_cache[res_path]
	if res is PackedScene:
		var inst: Node = res.instantiate()
		if inst is Node3D:
			return inst
	return null

func get_biome_hdri_path(biome_id: String) -> String:
	var hdris: Dictionary = polyhaven_manifest.get("hdris", {})
	var arr: Array = hdris.get(biome_id, [])
	if arr.is_empty():
		return ""
	var p: String = str(arr[0].get("path", ""))
	return p if ResourceLoader.exists(p) else ""

func build_pbr_material(biome_id: String, fallback_col: Color, uv_scale: float = 8.0, index: int = 0) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = fallback_col
	mat.roughness = 0.82
	mat.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
	var tex_dict: Dictionary = polyhaven_manifest.get("textures", {})
	var arr: Array = tex_dict.get(biome_id, [])
	if not arr.is_empty():
		var entry: Dictionary = arr[index % arr.size()]
		var maps: Dictionary = entry.get("maps", {})
		if maps.has("diffuse") and ResourceLoader.exists(maps["diffuse"]):
			mat.albedo_texture = load(maps["diffuse"])
			mat.albedo_color = Color(0.55, 0.57, 0.60) if biome_id == "downtown" else Color(0.82, 0.82, 0.82)
		if maps.has("nor_gl") and ResourceLoader.exists(maps["nor_gl"]):
			mat.normal_enabled = true
			mat.normal_texture = load(maps["nor_gl"])
		if maps.has("rough") and ResourceLoader.exists(maps["rough"]):
			mat.roughness_texture = load(maps["rough"])
	return mat
