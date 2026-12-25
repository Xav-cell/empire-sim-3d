extends Node3D
## Streams a 3x3 ring of 60m x 60m high-craft city/biome chunks using real KayKit 3D GLTF
## buildings, roads, crosswalks, streetlamps, trees, and Poly Haven 1K PBR ground materials.

signal biome_changed(biome_id: String, display_name: String)

@export var player_path: NodePath
@export var active_radius: int = 1

var _loaded_chunks: Dictionary = {}
var _material_cache: Dictionary = {}
var _current_chunk: Vector2i = Vector2i(9999, 9999)
var _current_biome: String = ""
var _ambient_player: AudioStreamPlayer

func _ready() -> void:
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

func _update_chunks(center: Vector2i) -> void:
	var needed: Dictionary = {}
	for dx in range(-active_radius, active_radius + 1):
		for dz in range(-active_radius, active_radius + 1):
			var c: Vector2i = Vector2i(center.x + dx, center.y + dz)
			needed[c] = true
			if not _loaded_chunks.has(c):
				_spawn_chunk(c)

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
	var mat: StandardMaterial3D = KitLibrary.build_pbr_material(biome_id, info["ground_color"], 10.0, 0)
	_material_cache[biome_id] = mat
	return mat

func _spawn_chunk(coord: Vector2i) -> void:
	var biome_id: String = BiomeRegistry.get_biome_for_chunk(coord.x, coord.y)
	var chunk_root: Node3D = Node3D.new()
	chunk_root.name = "Chunk_%d_%d_%s" % [coord.x, coord.y, biome_id]
	chunk_root.position = Vector3(float(coord.x) * BiomeRegistry.CHUNK_SIZE, 0.0, float(coord.y) * BiomeRegistry.CHUNK_SIZE)

	# Textured PBR Ground + Static Collision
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

	# Real 3D Modular Road Strip along Z = +20m (front avenue)
	for rx in range(-24, 28, 12):
		var road_tile: Node3D = KitLibrary.instantiate_matching("roads", "road_straight_crossing" if rx == 0 else "road_straight")
		if road_tile != null:
			road_tile.position = Vector3(float(rx), 0.04, 20.0)
			road_tile.scale = Vector3(6.0, 6.0, 6.0)
			road_tile.rotation_degrees.y = 90.0
			chunk_root.add_child(road_tile)

	# Real 3D Streetlamps & Sidewalk Props along the avenue
	for sx in [-20.0, -6.0, 8.0, 22.0]:
		var lamp: Node3D = KitLibrary.instantiate_matching("street_props", "streetlight")
		if lamp != null:
			lamp.position = Vector3(sx, 0.0, 12.5)
			lamp.scale = Vector3(2.8, 2.8, 2.8)
			chunk_root.add_child(lamp)

	# Real 3D Parked Cars on street edge
	var parked: Node3D = KitLibrary.instantiate_random("cars", hash(coord) + 17)
	if parked != null:
		parked.position = Vector3(-16.0, 0.05, 16.5)
		parked.scale = Vector3(2.4, 2.4, 2.4)
		parked.rotation_degrees.y = 90.0
		chunk_root.add_child(parked)

	# Real 3D City Buildings around the block (leave starter plaza 0,0 front clear for Walk-In Supermarket)
	var slots: Array[Vector3] = [
		Vector3(-22.0, 0.0, -18.0),
		Vector3(22.0, 0.0, -18.0),
		Vector3(-22.0, 0.0, -2.0),
		Vector3(22.0, 0.0, -2.0)
	]
	if coord != Vector2i(0, 0):
		slots.append(Vector3(0.0, 0.0, -18.0))

	for i in range(slots.size()):
		var bld: Node3D = KitLibrary.instantiate_random("buildings", hash(coord) + i * 31)
		if bld != null:
			bld.position = slots[i]
			bld.scale = Vector3(4.5, 4.5, 4.5)
			bld.rotation_degrees.y = 0.0 if slots[i].z < -10.0 else (90.0 if slots[i].x < 0.0 else -90.0)
			chunk_root.add_child(bld)

	# Sidewalk benches, bushes, hydrants, dumpsters
	var prop_pos: Array[Vector3] = [Vector3(-12.0, 0.0, 11.0), Vector3(14.0, 0.0, 11.0), Vector3(-14.0, 0.0, -8.0)]
	for j in range(prop_pos.size()):
		var pr: Node3D = KitLibrary.instantiate_random("street_props", hash(coord) + j * 13)
		if pr != null:
			pr.position = prop_pos[j]
			pr.scale = Vector3(2.4, 2.4, 2.4)
			chunk_root.add_child(pr)

	add_child(chunk_root)
	_loaded_chunks[coord] = chunk_root

func _play_biome_ambience(biome_id: String) -> void:
	var audio_path: String = "res://assets/audio/generated/biomes/%s_ambience.wav" % biome_id
	if ResourceLoader.exists(audio_path):
		var stream: AudioStream = load(audio_path)
		if stream != null and _ambient_player.stream != stream:
			_ambient_player.stream = stream
			_ambient_player.play()
