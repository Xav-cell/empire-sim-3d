class_name PhysicsPropManager
extends RefCounted

## Spawns true RigidBody3D interactive physics props (wholesale cardboard crates,
## tumbling trash cans/cups) with realistic mass, friction, restitution bounce,
## throw velocity impulse, and automatic physics sleeping for 60 FPS mobile performance.


static func spawn_physics_crate(parent: Node3D, world_pos: Vector3, units: int, product_idx: int = 0, throw_impulse: Vector3 = Vector3.ZERO) -> RigidBody3D:
	var rb := RigidBody3D.new()
	rb.name = "PhysCrate_%d" % (randi() % 99999)
	# Real mass physics: empty cardboard = 0.6 kg, each stocked unit adds 0.45 kg
	rb.mass = 0.6 + float(maxi(0, units)) * 0.45
	rb.gravity_scale = 1.0
	rb.linear_damp = 0.18
	rb.angular_damp = 0.35
	rb.can_sleep = true
	rb.contact_monitor = false
	rb.add_to_group("interactable")
	rb.set_meta("interact_kind", "crate")
	rb.set_meta("units", units)
	rb.set_meta("product_idx", product_idx)

	var pmat := PhysicsMaterial.new()
	pmat.friction = 0.72
	pmat.bounce = 0.16
	rb.physics_material_override = pmat

	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.56, 0.40, 0.46)
	col.shape = sh
	rb.add_child(col)

	var mesh_i := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.56, 0.40, 0.46)
	mesh_i.mesh = bm
	mesh_i.material_override = PBRMaterialBank.get_cardboard()
	rb.add_child(mesh_i)

	# Shipping label decal
	var lbl := MeshInstance3D.new()
	var lbm := BoxMesh.new()
	lbm.size = Vector3(0.24, 0.14, 0.02)
	lbl.mesh = lbm
	lbl.position = Vector3(0.0, 0.02, 0.235)
	var lm := StandardMaterial3D.new()
	lm.albedo_color = Color(0.95, 0.94, 0.90)
	lm.roughness = 0.7
	lbl.material_override = lm
	rb.add_child(lbl)

	parent.add_child(rb)
	rb.global_position = world_pos
	if throw_impulse.length() > 0.05:
		rb.apply_central_impulse(throw_impulse)
		rb.apply_torque_impulse(Vector3(randf_range(-0.8, 0.8), randf_range(-0.5, 0.5), randf_range(-0.8, 0.8)))
	return rb
