extends Node3D
## Streams a 3x3 ring of 60m x 60m chunks around the player, loading real Poly Haven PBR
## textures and CC0 biome ambient audio on demand while keeping mobile RAM < 450 MB.

signal biome_changed(biome_id: String, display_name: String)

@export var player_path: NodePath
@export var active_radius: int = 1 # 3x3 chunks (180m x 180m live)

var _loaded_chunks: Dictionary = {} # Vector2i -> Node3D
var _asset_manifest: Dictionary = {}
var _material_cache: Dictionary = {} # biome_id -> StandardMaterial3D
var _current_chunk: Vector2i = Vector2i(9999, 9999)
var _current_biome: String = ""
var _ambient_player: AudioStreamPlayer

func _ready() -> void:
	_load_asset_manifest()
	_ambient_player = AudioStreamPlayer.new()
	_ambient_player.volume_db = -14.0
	add_child(_ambient_player)
	_update_chunks(Vector2i(0, 0))

func _process(_delta: float) -> void:
	var player: Node3D = get_node_or_null(player_path)
	if player == null:
		return
	var cx: int = int(floor(player.global_position.x / BiomeRegistry.CHUNK_SIZE))
	var cz: int = int(floor(player.global_position.z / BiomeRegistry.CHUNK_SIZE))
	var coord: Vector2i = Vector2i(cx, cz)
	if coord != _current_chunk:
		_current_chunk = coord
		_update_chunks(coord)

func _load_asset_manifest() -> void:
	var path: String = "res://assets/downloaded/biome_asset_manifest.json"
	if not FileAccess.file_exists(path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) == TYPE_DICTIONARY:
		_asset_manifest = parsed

func _update_chunks(center: Vector2i) -> void:
	var needed: Dictionary = {}
	for dx in range(-active_radius, active_radius + 1):
		for dz in range(-active_radius, active_radius + 1):
			var c: Vector2i = Vector2i(center.x + dx, center.y + dz)
			needed[c] = true
			if not _loaded_chunks.has(c):
				_spawn_chunk(c)

	# Unload out-of-range chunks immediately to keep RAM flat
	for existing in _loaded_chunks.keys():
		if not needed.has(existing):
			var node: Node3D = _loaded_chunks[existing]
			node.queue_free()
			_loaded_chunks.erase(existing)

	var biome_id: String = BiomeRegistry.get_biome_for_chunk(center.x, center.y)
	if biome_id != _current_biome:
		_current_biome = biome_id
		var info: Dictionary = BiomeRegistry.BIOMES[biome_id]
		biome_changed.emit(biome_id, info["display_name"])
		_play_biome_ambience(biome_id)

func _get_biome_ground_material(biome_id: String) -> StandardMaterial3D:
	if _material_cache.has(biome_id):
		return _material_cache[biome_id]
	var info: Dictionary = BiomeRegistry.BIOMES[biome_id]
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = info["ground_color"]
	mat.roughness = 0.85
	mat.uv1_scale = Vector3(8.0, 8.0, 8.0)

	# Bind real Poly Haven CC0 PBR maps if downloaded by CI
	var tex_dict: Dictionary = _asset_manifest.get("textures", {})
	var biome_list: Array = tex_dict.get(biome_id, [])
	if not biome_list.is_empty():
		var maps: Dictionary = biome_list[0].get("maps", {})
		if maps.has("diffuse") and ResourceLoader.exists(maps["diffuse"]):
			mat.albedo_texture = load(maps["diffuse"])
			mat.albedo_color = Color.WHITE
		if maps.has("nor_gl") and ResourceLoader.exists(maps["nor_gl"]):
			mat.normal_enabled = true
			mat.normal_texture = load(maps["nor_gl"])
		if maps.has("rough") and ResourceLoader.exists(maps["rough"]):
			mat.roughness_texture = load(maps["rough"])

	_material_cache[biome_id] = mat
	return mat

func _spawn_chunk(coord: Vector2i) -> void:
	var biome_id: String = BiomeRegistry.get_biome_for_chunk(coord.x, coord.y)
	var info: Dictionary = BiomeRegistry.BIOMES[biome_id]
	var chunk_root: Node3D = Node3D.new()
	chunk_root.name = "Chunk_%d_%d_%s" % [coord.x, coord.y, biome_id]
	chunk_root.position = Vector3(
		float(coord.x) * BiomeRegistry.CHUNK_SIZE,
		0.0,
		float(coord.y) * BiomeRegistry.CHUNK_SIZE
	)

	# Ground plane with static collision
	var ground_body: StaticBody3D = StaticBody3D.new()
	var ground_mesh: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(BiomeRegistry.CHUNK_SIZE, BiomeRegistry.CHUNK_SIZE)
	ground_mesh.mesh = plane
	ground_mesh.material_override = _get_biome_ground_material(biome_id)
	ground_body.add_child(ground_mesh)

	var col: CollisionShape3D = CollisionShape3D.new()
	var box_shape: BoxShape3D = BoxShape3D.new()
	box_shape.size = Vector3(BiomeRegistry.CHUNK_SIZE, 0.5, BiomeRegistry.CHUNK_SIZE)
	col.shape = box_shape
	col.position = Vector3(0.0, -0.25, 0.0)
	ground_body.add_child(col)
	chunk_root.add_child(ground_body)

	# Skip procedural filler buildings on starter plaza chunk (0, 0) where Supermarket stands
	if coord != Vector2i(0, 0):
		_populate_biome_landmarks(chunk_root, coord, biome_id, info)

	add_child(chunk_root)
	_loaded_chunks[coord] = chunk_root

func _populate_biome_landmarks(parent: Node3D, coord: Vector2i, biome_id: String, info: Dictionary) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(str(coord.x) + "_" + str(coord.y))
	var h_range: Vector2 = info["building_height_range"]

	# 4 stylized perimeter landmarks per chunk keeping draw calls < 150
	var offsets: Array[Vector3] = [
		Vector3(-18.0, 0.0, -18.0),
		Vector3(18.0, 0.0, -18.0),
		Vector3(-18.0, 0.0, 18.0),
		Vector3(18.0, 0.0, 18.0)
	]
	for pos in offsets:
		var h: float = rng.randf_range(h_range.x, h_range.y)
		var w: float = rng.randf_range(9.0, 14.0)
		var b_mesh: MeshInstance3D = MeshInstance3D.new()
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(w, h, w)
		b_mesh.mesh = box
		var b_mat: StandardMaterial3D = StandardMaterial3D.new()
		b_mat.albedo_color = info["accent_color"].lerp(info["ground_color"], rng.randf_range(0.35, 0.72))
		b_mat.roughness = 0.75
		if biome_id == "neon_strip":
			b_mat.emission_enabled = true
			b_mat.emission = info["accent_color"] * 0.35
		b_mesh.material_override = b_mat
		b_mesh.position = Vector3(pos.x, h * 0.5, pos.z)
		parent.add_child(b_mesh)

func _play_biome_ambience(biome_id: String) -> void:
	var audio_path: String = "res://assets/audio/generated/biomes/%s_ambience.wav" % biome_id
	if ResourceLoader.exists(audio_path):
		var stream: AudioStream = load(audio_path)
		if stream != null and _ambient_player.stream != stream:
			_ambient_player.stream = stream
			_ambient_player.play()
