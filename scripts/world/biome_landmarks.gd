class_name BiomeLandmarks
extends RefCounted
## Spawns distinct low-draw-call architectural & environmental landmarks for all 8 biomes,
## binding downloaded Poly Haven CC0 glTF models when present on disk.

static func spawn_biome_props(parent: Node3D, biome_id: String, coord: Vector2i, manifest: Dictionary) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash("lm_%s_%d_%d" % [biome_id, coord.x, coord.y])

	match biome_id:
		"downtown":
			_spawn_streetlamp_row(parent, Color(0.95, 0.92, 0.78), 4)
		"neon_strip":
			_spawn_neon_billboard(parent, Color(0.98, 0.22, 0.65), Vector3(0.0, 12.0, -24.0))
			_spawn_neon_billboard(parent, Color(0.18, 0.88, 0.98), Vector3(24.0, 10.0, 0.0))
		"coastal":
			_spawn_boardwalk_pier(parent)
			_spawn_palm_cluster(parent, rng, 5)
		"industrial_port":
			_spawn_shipping_containers(parent, rng, 4)
		"desert_highway":
			_spawn_desert_mesas(parent, rng, 3)
		"pine_mountains":
			_spawn_pine_trees(parent, rng, 8)
		"old_town":
			_spawn_brick_arches(parent, 2)
		"underground":
			_spawn_vault_pillars(parent, 4)

	# Optionally drop 1 real Poly Haven CC0 glTF prop if present in manifest
	var models: Array = manifest.get("models", [])
	if not models.is_empty():
		var pick: Dictionary = models[abs(hash(coord)) % models.size()]
		var gltf_path: String = str(pick.get("gltf", ""))
		if ResourceLoader.exists(gltf_path):
			var packed: Variant = load(gltf_path)
			if packed is PackedScene:
				var inst: Node3D = packed.instantiate()
				inst.position = Vector3(rng.randf_range(-10.0, 10.0), 0.0, rng.randf_range(-10.0, 10.0))
				parent.add_child(inst)

static func _spawn_streetlamp_row(parent: Node3D, glow: Color, count: int) -> void:
	for i in range(count):
		var pole: MeshInstance3D = MeshInstance3D.new()
		var cyl: CylinderMesh = CylinderMesh.new()
		cyl.top_radius = 0.08
		cyl.bottom_radius = 0.12
		cyl.height = 5.5
		pole.mesh = cyl
		pole.position = Vector3(-22.0 + float(i) * 14.0, 2.75, 22.0)
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.albedo_color = Color(0.18, 0.20, 0.24)
		pole.material_override = mat
		parent.add_child(pole)

		var bulb: MeshInstance3D = MeshInstance3D.new()
		var sph: SphereMesh = SphereMesh.new()
		sph.radius = 0.22
		bulb.mesh = sph
		bulb.position = Vector3(-22.0 + float(i) * 14.0, 5.6, 22.0)
		var bmat: StandardMaterial3D = StandardMaterial3D.new()
		bmat.emission_enabled = true
		bmat.emission = glow
		bulb.material_override = bmat
		parent.add_child(bulb)

static func _spawn_neon_billboard(parent: Node3D, col: Color, pos: Vector3) -> void:
	var m: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(12.0, 4.0, 0.4)
	m.mesh = box
	m.position = pos
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col * 1.4
	m.material_override = mat
	parent.add_child(m)

static func _spawn_boardwalk_pier(parent: Node3D) -> void:
	var deck: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(56.0, 0.4, 8.0)
	deck.mesh = box
	deck.position = Vector3(0.0, 0.35, -20.0)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.40, 0.26)
	deck.material_override = mat
	parent.add_child(deck)

static func _spawn_palm_cluster(parent: Node3D, rng: RandomNumberGenerator, count: int) -> void:
	for i in range(count):
		var x: float = rng.randf_range(-24.0, 24.0)
		var z: float = rng.randf_range(-10.0, 24.0)
		var trunk: MeshInstance3D = MeshInstance3D.new()
		var cyl: CylinderMesh = CylinderMesh.new()
		cyl.top_radius = 0.18
		cyl.bottom_radius = 0.28
		cyl.height = 6.5
		trunk.mesh = cyl
		trunk.position = Vector3(x, 3.25, z)
		var tmat: StandardMaterial3D = StandardMaterial3D.new()
		tmat.albedo_color = Color(0.46, 0.34, 0.22)
		trunk.material_override = tmat
		parent.add_child(trunk)

		var crown: MeshInstance3D = MeshInstance3D.new()
		var sph: SphereMesh = SphereMesh.new()
		sph.radius = 1.8
		crown.mesh = sph
		crown.position = Vector3(x, 6.8, z)
		var cmat: StandardMaterial3D = StandardMaterial3D.new()
		cmat.albedo_color = Color(0.18, 0.56, 0.24)
		crown.material_override = cmat
		parent.add_child(crown)

static func _spawn_shipping_containers(parent: Node3D, rng: RandomNumberGenerator, count: int) -> void:
	var palette: Array[Color] = [
		Color(0.76, 0.22, 0.18), Color(0.16, 0.42, 0.68),
		Color(0.84, 0.56, 0.14), Color(0.22, 0.54, 0.32)
	]
	for i in range(count):
		var c: MeshInstance3D = MeshInstance3D.new()
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(12.0, 2.9, 2.6)
		c.mesh = box
		c.position = Vector3(-16.0 + float(i) * 10.0, 1.45, -14.0)
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.albedo_color = palette[rng.randi() % palette.size()]
		mat.roughness = 0.65
		c.material_override = mat
		parent.add_child(c)

static func _spawn_desert_mesas(parent: Node3D, rng: RandomNumberGenerator, count: int) -> void:
	for i in range(count):
		var m: MeshInstance3D = MeshInstance3D.new()
		var cyl: CylinderMesh = CylinderMesh.new()
		cyl.top_radius = rng.randf_range(3.5, 6.0)
		cyl.bottom_radius = cyl.top_radius + 3.0
		cyl.height = rng.randf_range(5.0, 11.0)
		m.mesh = cyl
		m.position = Vector3(rng.randf_range(-22.0, 22.0), cyl.height * 0.5, rng.randf_range(-22.0, 22.0))
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.albedo_color = Color(0.68, 0.36, 0.22)
		m.material_override = mat
		parent.add_child(m)

static func _spawn_pine_trees(parent: Node3D, rng: RandomNumberGenerator, count: int) -> void:
	for i in range(count):
		var x: float = rng.randf_range(-25.0, 25.0)
		var z: float = rng.randf_range(-25.0, 25.0)
		var cone: MeshInstance3D = MeshInstance3D.new()
		var cyl: CylinderMesh = CylinderMesh.new()
		cyl.top_radius = 0.05
		cyl.bottom_radius = 2.2
		cyl.height = rng.randf_range(7.0, 12.0)
		cone.mesh = cyl
		cone.position = Vector3(x, cyl.height * 0.5 + 1.2, z)
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.albedo_color = Color(0.10, 0.30, 0.16)
		cone.material_override = mat
		parent.add_child(cone)

static func _spawn_brick_arches(parent: Node3D, count: int) -> void:
	for i in range(count):
		var arch: MeshInstance3D = MeshInstance3D.new()
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(8.0, 5.0, 1.4)
		arch.mesh = box
		arch.position = Vector3(-12.0 + float(i) * 24.0, 2.5, -22.0)
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.albedo_color = Color(0.58, 0.26, 0.20)
		arch.material_override = mat
		parent.add_child(arch)

static func _spawn_vault_pillars(parent: Node3D, count: int) -> void:
	for i in range(count):
		var p: MeshInstance3D = MeshInstance3D.new()
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(2.2, 9.0, 2.2)
		p.mesh = box
		p.position = Vector3(-18.0 + float(i) * 12.0, 4.5, -18.0)
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.albedo_color = Color(0.24, 0.27, 0.26)
		p.material_override = mat
		parent.add_child(p)
