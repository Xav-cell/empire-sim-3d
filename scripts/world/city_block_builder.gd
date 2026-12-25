extends Node3D
## Grounded, dense 360-degree downtown street block surrounding the player's corner market.
## ZERO empty gray void, ZERO elevated concrete roads, ZERO floating props.

var _traffic_cars: Array[Dictionary] = []

func _ready() -> void:
	_build_ground_and_road()
	_build_perimeter_city_buildings()
	_build_street_details()
	_spawn_street_traffic()

func _compute_aabb(node: Node3D) -> AABB:
	var box := AABB()
	var first := true
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi: MeshInstance3D = cur
			if mi.mesh != null:
				var b: AABB = mi.get_aabb()
				var xf: Transform3D = node.global_transform.affine_inverse() * mi.global_transform if mi.is_inside_tree() else mi.transform
				var corners: Array[Vector3] = [
					b.position,
					b.position + Vector3(b.size.x, 0, 0),
					b.position + Vector3(0, b.size.y, 0),
					b.position + Vector3(0, 0, b.size.z),
					b.position + Vector3(b.size.x, b.size.y, 0),
					b.position + Vector3(b.size.x, 0, b.size.z),
					b.position + Vector3(0, b.size.y, b.size.z),
					b.position + b.size,
				]
				for c in corners:
					var wc: Vector3 = xf * c
					if first:
						box = AABB(wc, Vector3.ZERO)
						first = false
					else:
						box = box.expand(wc)
		for ch in cur.get_children():
			stack.append(ch)
	return box

func place_normalized(res_path: String, target_height: float, pos: Vector3, rot_y_deg: float = 0.0, parent_node: Node3D = self) -> Node3D:
	var inst: Node3D = KitLibrary.instantiate_path(res_path)
	if inst == null:
		return null
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	parent_node.add_child(holder)
	holder.add_child(inst)
	var aabb: AABB = _compute_aabb(inst)
	if aabb.size.y > 0.01:
		var s: float = target_height / aabb.size.y
		inst.scale = Vector3(s, s, s)
		inst.position.y = -aabb.position.y * s
	return holder

func _make_box(sz: Vector3, pos: Vector3, col: Color, rough: float = 0.85, add_col: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = rough
	mi.material_override = mat
	add_child(mi)
	if add_col:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = sz
		cs.shape = sh
		sb.position = pos
		sb.add_child(cs)
		add_child(sb)
	return mi

func _build_ground_and_road() -> void:
	_make_box(Vector3(160.0, 0.4, 160.0), Vector3(0.0, -0.22, 0.0), Color(0.24, 0.26, 0.28), 0.92, true)

	var road_mat := KitLibrary.build_pbr_material("downtown", Color(0.20, 0.21, 0.23), 12.0, 0)
	road_mat.roughness = 0.88
	var road := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(130.0, 0.04, 11.0)
	road.mesh = rm
	road.position = Vector3(0.0, 0.0, 9.5)
	road.material_override = road_mat
	add_child(road)

	for i in range(-14, 15):
		_make_box(Vector3(2.4, 0.01, 0.16), Vector3(float(i) * 4.5, 0.025, 9.5), Color(0.94, 0.76, 0.22), 0.65)
	_make_box(Vector3(130.0, 0.01, 0.14), Vector3(0.0, 0.025, 4.3), Color(0.88, 0.90, 0.92), 0.7)
	_make_box(Vector3(130.0, 0.01, 0.14), Vector3(0.0, 0.025, 14.7), Color(0.88, 0.90, 0.92), 0.7)

	for s in range(6):
		_make_box(Vector3(3.0, 0.012, 0.65), Vector3(-9.5, 0.026, 5.2 + float(s) * 1.65), Color(0.92, 0.93, 0.95), 0.7)

	_make_box(Vector3(130.0, 0.14, 6.0), Vector3(0.0, 0.05, 1.0), Color(0.48, 0.50, 0.53), 0.94, true)
	_make_box(Vector3(130.0, 0.14, 8.0), Vector3(0.0, 0.05, 19.0), Color(0.48, 0.50, 0.53), 0.94, true)
	_make_box(Vector3(130.0, 0.15, 0.22), Vector3(0.0, 0.06, 3.95), Color(0.56, 0.57, 0.59), 0.9)
	_make_box(Vector3(130.0, 0.15, 0.22), Vector3(0.0, 0.06, 15.05), Color(0.56, 0.57, 0.59), 0.9)

	_make_box(Vector3(130.0, 0.08, 40.0), Vector3(0.0, 0.02, 43.0), Color(0.30, 0.48, 0.26), 0.95)
	_make_box(Vector3(130.0, 0.08, 40.0), Vector3(0.0, 0.02, -36.0), Color(0.30, 0.48, 0.26), 0.95)

func _build_perimeter_city_buildings() -> void:
	var b_paths: Array[String] = [
		"res://assets/kits/city/building_A.gltf",
		"res://assets/kits/city/building_B.gltf",
		"res://assets/kits/city/building_C.gltf",
		"res://assets/kits/city/building_D.gltf",
		"res://assets/kits/city/building_E.gltf",
		"res://assets/kits/city/building_F.gltf",
		"res://assets/kits/city/building_G.gltf",
		"res://assets/kits/city/building_H.gltf",
	]
	var across_xs: Array[float] = [-38.0, -27.0, -16.0, -5.0, 6.0, 17.0, 28.0, 39.0]
	for i in range(across_xs.size()):
		var h: float = 11.0 + float((i * 3) % 5) * 2.2
		place_normalized(b_paths[i % b_paths.size()], h, Vector3(across_xs[i], 0.10, 23.5), 180.0)

	var side_xs: Array[float] = [-34.0, -22.5, -13.5, 13.5, 22.5, 34.0]
	for i in range(side_xs.size()):
		var h: float = 10.5 + float((i * 2) % 4) * 2.4
		place_normalized(b_paths[(i + 3) % b_paths.size()], h, Vector3(side_xs[i], 0.10, -7.5), 0.0)

	var back_xs: Array[float] = [-36.0, -20.0, -4.0, 12.0, 28.0, 42.0]
	for i in range(back_xs.size()):
		place_normalized(b_paths[(i + 5) % b_paths.size()], 17.0 + float(i % 3) * 3.0, Vector3(back_xs[i], 0.05, 38.0), 180.0)
		place_normalized(b_paths[(i + 1) % b_paths.size()], 16.0 + float((i + 1) % 3) * 3.0, Vector3(back_xs[i], 0.05, -28.0), 0.0)

	_make_box(Vector3(1.0, 6.0, 40.0), Vector3(-28.0, 3.0, 5.0), Color(0, 0, 0, 0), 1.0, true).visible = false
	_make_box(Vector3(1.0, 6.0, 40.0), Vector3(28.0, 3.0, 5.0), Color(0, 0, 0, 0), 1.0, true).visible = false
	_make_box(Vector3(60.0, 6.0, 1.0), Vector3(0.0, 3.0, 18.5), Color(0, 0, 0, 0), 1.0, true).visible = false

func _build_street_details() -> void:
	for x in [-22.0, -10.5, 10.5, 22.0]:
		place_normalized("res://assets/kits/city/streetlight.gltf", 4.6, Vector3(x, 0.12, 3.45), 0.0)
		place_normalized("res://assets/kits/city/streetlight.gltf", 4.6, Vector3(x, 0.12, 15.55), 180.0)

	for x in [-16.5, 16.5, -26.0, 26.0]:
		place_normalized("res://assets/kits/props/low-poly-game-oak-tree.glb", 5.2, Vector3(x, 0.12, 2.8), float(int(x) * 37))
		place_normalized("res://assets/kits/props/low-poly-game-oak-tree.glb", 5.5, Vector3(x + 3.0, 0.12, 16.6), float(int(x) * 53))

	place_normalized("res://assets/kits/city/bench.gltf", 0.95, Vector3(-12.2, 0.12, 2.6), 0.0)
	place_normalized("res://assets/kits/city/firehydrant.gltf", 0.78, Vector3(11.8, 0.12, 3.4), 0.0)
	place_normalized("res://assets/kits/city/bush.gltf", 0.90, Vector3(-7.6, 0.12, -1.2), 0.0)
	place_normalized("res://assets/kits/city/bush.gltf", 0.90, Vector3(7.6, 0.12, -1.2), 0.0)

	place_normalized("res://assets/kits/city/car_hatchback.gltf", 1.55, Vector3(-16.0, 0.02, 13.5), 90.0)
	place_normalized("res://assets/kits/city/car_sedan.gltf", 1.50, Vector3(16.5, 0.02, 13.5), 90.0)
	place_normalized("res://assets/kits/city/car_taxi.gltf", 1.55, Vector3(19.0, 0.02, 5.5), -90.0)

func _spawn_street_traffic() -> void:
	var car_models: Array[String] = [
		"res://assets/kits/city/car_sedan.gltf",
		"res://assets/kits/city/car_hatchback.gltf",
		"res://assets/kits/city/car_stationwagon.gltf",
		"res://assets/kits/city/car_taxi.gltf",
		"res://assets/kits/city/car_police.gltf",
	]
	for i in range(6):
		var dir: float = 1.0 if (i % 2 == 0) else -1.0
		var z_lane: float = 11.4 if dir > 0.0 else 7.6
		var start_x: float = -45.0 + float(i) * 16.5
		var rot_y: float = 90.0 if dir > 0.0 else -90.0
		var car := place_normalized(car_models[i % car_models.size()], 1.55, Vector3(start_x, 0.02, z_lane), rot_y)
		if car != null:
			_traffic_cars.append({"node": car, "dir": dir, "speed": 6.5 + float(i % 3) * 1.4})

func _process(delta: float) -> void:
	for c in _traffic_cars:
		var n: Node3D = c["node"]
		n.position.x += float(c["dir"]) * float(c["speed"]) * delta
		if float(c["dir"]) > 0.0 and n.position.x > 55.0:
			n.position.x = -55.0
		elif float(c["dir"]) < 0.0 and n.position.x < -55.0:
			n.position.x = 55.0
