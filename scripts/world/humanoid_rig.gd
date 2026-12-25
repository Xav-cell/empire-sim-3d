class_name HumanoidRig
extends Node3D

## Realistic 3D Character Rig for Empire Sim 3D v6.0:
## - Customers load 7 distinct sculpted 3D GLB character models (businessman, hoodie,
##   punk-rocker woman/man, beach, gamer, farmer) normalized to varied human heights
##   (1.66m–1.84m) with grounded soft contact shadows and subtle walk bob.
## - Staff (Cashier, Restocker, Janitor) use smooth anatomically proportioned
##   Capsule/Sphere/Cylinder meshes (ZERO square Roblox cubes!) with realistic
##   work uniforms (emerald apron + gold badge + visor, neon high-vis reflective vest).

const CUSTOMER_GLBS := [
	"res://assets/kits/props/low-poly-businessman-character.glb",
	"res://assets/kits/props/low-poly-hoodie-character.glb",
	"res://assets/kits/props/punk-rocker-woman.glb",
	"res://assets/kits/props/punk-rocker-man.glb",
	"res://assets/kits/props/low-poly-beach-character.glb",
	"res://assets/kits/props/arcade-gamer-character.glb",
	"res://assets/kits/props/low-poly-farmer-character.glb",
]

const SKIN_TONES := [
	Color(0.94, 0.77, 0.65),
	Color(0.84, 0.64, 0.49),
	Color(0.68, 0.46, 0.32),
	Color(0.46, 0.30, 0.20),
	Color(0.91, 0.74, 0.60),
]

const HAIR_COLORS := [
	Color(0.09, 0.08, 0.08),
	Color(0.28, 0.17, 0.10),
	Color(0.56, 0.36, 0.16),
	Color(0.76, 0.62, 0.36),
	Color(0.42, 0.14, 0.11),
]

var _glb_visual: Node3D
var left_arm: Node3D
var right_arm: Node3D
var left_leg: Node3D
var right_leg: Node3D
var head_pivot: Node3D
var held_box: Node3D
var held_bag: Node3D
var status_label: Label3D
var _walk_phase: float = 0.0
var is_walking: bool = false
var is_scanning: bool = false
var _scan_phase: float = 0.0
var _base_y: float = 0.0


static func _make_mat(col: Color, rough: float = 0.68, metal: float = 0.0, emis: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emis > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emis
	return m


static func _add_capsule(parent: Node3D, rad: float, ht: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = rad
	cm.height = ht
	cm.radial_segments = 16
	cm.rings = 6
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


static func _add_sphere(parent: Node3D, rad: float, pos: Vector3, mat: Material, scale_v: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = rad
	sm.height = rad * 2.0
	sm.radial_segments = 18
	sm.rings = 10
	mi.mesh = sm
	mi.material_override = mat
	mi.position = pos
	mi.scale = scale_v
	parent.add_child(mi)
	return mi


static func _add_cyl(parent: Node3D, r_top: float, r_bot: float, ht: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = ht
	cm.radial_segments = 18
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


static func _compute_aabb(node: Node3D) -> AABB:
	var has_box := false
	var combined := AABB()
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D and (cur as MeshInstance3D).mesh != null:
			var mi: MeshInstance3D = cur as MeshInstance3D
			var b: AABB = mi.mesh.get_aabb()
			if not has_box:
				combined = b
				has_box = true
			else:
				combined = combined.merge(b)
		for ch in cur.get_children():
			stack.append(ch)
	return combined


static func create_humanoid(role: String, variant_seed: int = 0) -> HumanoidRig:
	var rig := HumanoidRig.new()
	rig.name = "Humanoid_%s_%d" % [role, variant_seed]

	# Soft grounded contact shadow under every NPC
	PBRMaterialBank.add_contact_shadow(rig, 0.42, 0.42, 0.054)

	# Use 100% real sculpted 3D GLB characters for BOTH Staff and Customers (zero primitive shapes!)
	var glb_path: String = ""
	if role == "cashier":
		glb_path = "res://assets/kits/props/low-poly-businessman-character.glb"
	elif role == "restocker":
		glb_path = "res://assets/kits/props/low-poly-farmer-character.glb"
	elif role == "janitor":
		glb_path = "res://assets/kits/props/hazmat-suit-worker.glb"
	else:
		glb_path = CUSTOMER_GLBS[abs(variant_seed) % CUSTOMER_GLBS.size()]
	if glb_path != "":
		if ResourceLoader.exists(glb_path):
			var ps: PackedScene = load(glb_path) as PackedScene
			if ps != null:
				var inst: Node3D = ps.instantiate() as Node3D
				if inst != null:
					var ab: AABB = _compute_aabb(inst)
					var target_h: float = 1.68 + float(abs(variant_seed * 17) % 16) * 0.01 # 1.68m - 1.83m
					var sc: float = target_h / maxf(ab.size.y, 0.5)
					sc = clampf(sc, 0.25, 2.5)
					inst.scale = Vector3(sc, sc, sc)
					inst.position = Vector3(0.0, -ab.position.y * sc, 0.0)
					rig.add_child(inst)
					rig._glb_visual = inst
					rig._base_y = inst.position.y

					# Paper grocery bag held at side
					rig.held_bag = Node3D.new()
					rig.held_bag.position = Vector3(0.32, 0.62, 0.14)
					rig.held_bag.visible = false
					rig.add_child(rig.held_bag)
					var bag_mi := MeshInstance3D.new()
					var bbm := BoxMesh.new()
					bbm.size = Vector3(0.18, 0.28, 0.12)
					bag_mi.mesh = bbm
					bag_mi.material_override = PBRMaterialBank.get_cardboard()
					rig.held_bag.add_child(bag_mi)

					rig.held_box = Node3D.new()
					rig.held_box.position = Vector3(0.0, 1.06, 0.36)
					rig.held_box.visible = false
					rig.add_child(rig.held_box)
					var hb_m := MeshInstance3D.new()
					var hb_b := BoxMesh.new()
					hb_b.size = Vector3(0.42, 0.28, 0.34)
					hb_m.mesh = hb_b
					hb_m.material_override = PBRMaterialBank.get_cardboard()
					rig.held_box.add_child(hb_m)
					rig._attach_status_label(role, target_h + 0.18)
					return rig

	# Smooth Sculpted Capsule/Sphere Uniformed Staff (Cashier, Restocker, Janitor — ZERO Roblox cubes!)
	var skin: Color = SKIN_TONES[abs(variant_seed) % SKIN_TONES.size()]
	var hair: Color = HAIR_COLORS[abs(variant_seed * 3 + 1) % HAIR_COLORS.size()]
	var mat_skin := _make_mat(skin, 0.58)
	var mat_hair := _make_mat(hair, 0.72)
	var mat_shoe := _make_mat(Color(0.10, 0.11, 0.13), 0.42)
	var mat_eye := _make_mat(Color(0.05, 0.06, 0.08), 0.15)

	var top_col := Color(0.95, 0.96, 0.98)
	var pant_col := Color(0.12, 0.14, 0.18)
	if role == "restocker":
		top_col = Color(0.14, 0.34, 0.62)
		pant_col = Color(0.16, 0.19, 0.24)
	elif role == "janitor":
		top_col = Color(0.12, 0.44, 0.44)
		pant_col = Color(0.10, 0.36, 0.38)
	var mat_top := _make_mat(top_col, 0.72)
	var mat_pant := _make_mat(pant_col, 0.78)

	# Smooth sculpted legs
	rig.left_leg = Node3D.new()
	rig.left_leg.position = Vector3(-0.11, 0.86, 0.0)
	rig.add_child(rig.left_leg)
	_add_capsule(rig.left_leg, 0.082, 0.78, Vector3(0.0, -0.39, 0.0), mat_pant)
	_add_capsule(rig.left_leg, 0.068, 0.24, Vector3(0.0, -0.80, 0.045), mat_shoe, Vector3(90.0, 0.0, 0.0))

	rig.right_leg = Node3D.new()
	rig.right_leg.position = Vector3(0.11, 0.86, 0.0)
	rig.add_child(rig.right_leg)
	_add_capsule(rig.right_leg, 0.082, 0.78, Vector3(0.0, -0.39, 0.0), mat_pant)
	_add_capsule(rig.right_leg, 0.068, 0.24, Vector3(0.0, -0.80, 0.045), mat_shoe, Vector3(90.0, 0.0, 0.0))

	# Smooth tapered torso (chest + waist)
	var torso := Node3D.new()
	torso.position = Vector3(0.0, 1.15, 0.0)
	rig.add_child(torso)
	_add_cyl(torso, 0.20, 0.165, 0.54, Vector3.ZERO, mat_top)
	_add_sphere(torso, 0.20, Vector3(0.0, 0.22, 0.0), mat_top, Vector3(1.12, 0.58, 0.75))

	if role == "cashier":
		var mat_apron := _make_mat(Color(0.07, 0.38, 0.24), 0.66)
		var mat_badge := _make_mat(Color(0.96, 0.80, 0.24), 0.28, 0.55)
		_add_cyl(torso, 0.205, 0.19, 0.44, Vector3(0.0, -0.08, 0.025), mat_apron)
		_add_cyl(torso, 0.18, 0.21, 0.24, Vector3(0.0, -0.36, 0.02), mat_apron)
		_add_sphere(torso, 0.04, Vector3(-0.10, 0.14, 0.19), mat_badge, Vector3(1.2, 0.65, 0.3))
	elif role == "restocker":
		var mat_hivis := _make_mat(Color(0.92, 0.96, 0.14), 0.50, 0.0, 0.22)
		var mat_refl := PBRMaterialBank.get_brushed_metal(Color(0.90, 0.94, 0.98), 0.75)
		_add_cyl(torso, 0.212, 0.18, 0.46, Vector3(0.0, 0.01, 0.0), mat_hivis)
		_add_cyl(torso, 0.216, 0.212, 0.055, Vector3(0.0, 0.08, 0.0), mat_refl)
		_add_cyl(torso, 0.202, 0.198, 0.055, Vector3(0.0, -0.09, 0.0), mat_refl)

	# Smooth sculpted arms
	rig.left_arm = Node3D.new()
	rig.left_arm.position = Vector3(-0.25, 1.38, 0.0)
	rig.add_child(rig.left_arm)
	_add_capsule(rig.left_arm, 0.062, 0.32, Vector3(0.0, -0.14, 0.0), mat_top)
	_add_capsule(rig.left_arm, 0.050, 0.30, Vector3(0.0, -0.38, 0.0), mat_skin)

	rig.right_arm = Node3D.new()
	rig.right_arm.position = Vector3(0.25, 1.38, 0.0)
	rig.add_child(rig.right_arm)
	_add_capsule(rig.right_arm, 0.062, 0.32, Vector3(0.0, -0.14, 0.0), mat_top)
	_add_capsule(rig.right_arm, 0.050, 0.30, Vector3(0.0, -0.38, 0.0), mat_skin)

	# Sculpted rounded head, neck, eyes, nose & hair/cap
	rig.head_pivot = Node3D.new()
	rig.head_pivot.position = Vector3(0.0, 1.47, 0.0)
	rig.add_child(rig.head_pivot)
	_add_cyl(rig.head_pivot, 0.055, 0.062, 0.10, Vector3(0.0, 0.03, 0.0), mat_skin)
	_add_sphere(rig.head_pivot, 0.125, Vector3(0.0, 0.18, 0.0), mat_skin, Vector3(0.95, 1.08, 1.0))
	_add_sphere(rig.head_pivot, 0.016, Vector3(-0.044, 0.195, 0.112), mat_eye)
	_add_sphere(rig.head_pivot, 0.016, Vector3(0.044, 0.195, 0.112), mat_eye)
	_add_sphere(rig.head_pivot, 0.018, Vector3(0.0, 0.17, 0.125), mat_skin, Vector3(0.75, 1.1, 0.9))
	# Rounded hair dome + Staff visor cap
	_add_sphere(rig.head_pivot, 0.132, Vector3(0.0, 0.22, -0.015), mat_hair, Vector3(0.98, 0.85, 1.02))
	if role == "cashier" or role == "restocker":
		var cap_col := Color(0.07, 0.38, 0.24) if role == "cashier" else Color(0.14, 0.34, 0.62)
		var mat_cap := _make_mat(cap_col, 0.60)
		_add_sphere(rig.head_pivot, 0.134, Vector3(0.0, 0.24, 0.0), mat_cap, Vector3(1.0, 0.65, 1.05))
		_add_cyl(rig.head_pivot, 0.11, 0.12, 0.02, Vector3(0.0, 0.22, 0.11), mat_cap, Vector3(10.0, 0.0, 0.0))

	# Held PBR Corrugated Cardboard Box (Restocker)
	rig.held_box = Node3D.new()
	rig.held_box.position = Vector3(0.0, 1.12, 0.36)
	rig.held_box.visible = false
	rig.add_child(rig.held_box)
	var hb := MeshInstance3D.new()
	var hbm := BoxMesh.new()
	hbm.size = Vector3(0.42, 0.28, 0.34)
	hb.mesh = hbm
	hb.material_override = PBRMaterialBank.get_cardboard()
	rig.held_box.add_child(hb)

	rig._attach_status_label(role, 1.98)
	return rig


func _attach_status_label(role: String, y_pos: float) -> void:
	status_label = Label3D.new()
	status_label.position = Vector3(0.0, y_pos, 0.0)
	status_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	status_label.font_size = 24
	status_label.pixel_size = 0.0048
	status_label.outline_size = 6
	status_label.outline_modulate = Color(0.04, 0.06, 0.09, 0.92)
	if role == "cashier":
		status_label.text = "CASHIER"
		status_label.modulate = Color(0.32, 0.96, 0.64)
	elif role == "restocker":
		status_label.text = "RESTOCKER"
		status_label.modulate = Color(0.98, 0.88, 0.28)
	else:
		status_label.text = ""
		status_label.visible = false
	add_child(status_label)


func set_carrying_box(carrying: bool) -> void:
	if held_box != null:
		held_box.visible = carrying
	if left_arm != null and right_arm != null:
		if carrying:
			left_arm.rotation_degrees = Vector3(-66.0, 0.0, -8.0)
			right_arm.rotation_degrees = Vector3(-66.0, 0.0, 8.0)
		else:
			left_arm.rotation_degrees = Vector3.ZERO
			right_arm.rotation_degrees = Vector3.ZERO


func set_carrying_bag(carrying: bool) -> void:
	if held_bag != null:
		held_bag.visible = carrying


func set_emote(msg: String, col: Color = Color.WHITE) -> void:
	if status_label == null:
		return
	status_label.text = msg
	status_label.modulate = col
	status_label.visible = (msg != "")


func _process(delta: float) -> void:
	if _glb_visual != null:
		if is_walking:
			_walk_phase += delta * 8.0
			_glb_visual.position.y = _base_y + abs(sin(_walk_phase)) * 0.055
			_glb_visual.rotation_degrees.z = sin(_walk_phase) * 2.4
		else:
			_glb_visual.position.y = lerpf(_glb_visual.position.y, _base_y, delta * 10.0)
			_glb_visual.rotation_degrees.z = lerpf(_glb_visual.rotation_degrees.z, 0.0, delta * 10.0)
		return

	if left_leg == null or right_leg == null:
		return
	if is_walking:
		_walk_phase += delta * 7.5
		var swing: float = sin(_walk_phase) * 24.0
		left_leg.rotation_degrees.x = swing
		right_leg.rotation_degrees.x = -swing
		if held_box == null or not held_box.visible:
			left_arm.rotation_degrees.x = -swing * 0.7
			right_arm.rotation_degrees.x = swing * 0.7
	else:
		left_leg.rotation_degrees.x = lerpf(left_leg.rotation_degrees.x, 0.0, delta * 10.0)
		right_leg.rotation_degrees.x = lerpf(right_leg.rotation_degrees.x, 0.0, delta * 10.0)
		if is_scanning:
			_scan_phase += delta * 4.5
			right_arm.rotation_degrees.x = -46.0 + sin(_scan_phase) * 16.0
			left_arm.rotation_degrees.x = -24.0
