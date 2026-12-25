extends CharacterBody3D
## First-person mobile controller with aiming raycast, jump, sprint, carried 3D crate,
## vehicle driving link, and isolated multi-touch look.

signal interact_target_changed(prompt_text: String, has_target: bool)
signal crate_count_changed(count: int)
signal stamina_changed(stamina_pct: float)
signal crate_thrown(world_pos: Vector3, impulse: Vector3, units: int)
signal driving_state_changed(is_driving: bool, vehicle_ref: Node)

@export var walk_speed: float = 6.8
@export var sprint_speed: float = 11.2
@export var jump_velocity: float = 6.4
@export var look_sensitivity: float = 0.0048

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var move_vector: Vector2 = Vector2.ZERO
var is_sprinting: bool = false
var held_crate_items: int = 0
var stamina: float = 100.0
var active_vehicle: Node = null
var ui_blocks_input: bool = false

var _look_touch_index: int = -1
var _pitch: float = 0.0
var _current_target: Node = null
var _held_visual: Node3D = null
var _bob_time: float = 0.0

@onready var camera: Camera3D = $Camera3D
var _ray: RayCast3D
var _hand_pivot: Node3D

func _ready() -> void:
	_ray = RayCast3D.new()
	_ray.target_position = Vector3(0.0, 0.0, -4.8)
	_ray.enabled = true
	camera.add_child(_ray)

	_hand_pivot = Node3D.new()
	_hand_pivot.position = Vector3(0.0, -0.44, -0.74)
	camera.add_child(_hand_pivot)

func set_driving_vehicle(veh: Node) -> void:
	active_vehicle = veh
	var driving: bool = (veh != null)
	visible = not driving
	$CollisionShape3D.disabled = driving
	driving_state_changed.emit(driving, veh)

func trigger_jump() -> void:
	if active_vehicle == null and is_on_floor():
		velocity.y = jump_velocity

func toggle_sprint() -> bool:
	is_sprinting = not is_sprinting
	return is_sprinting

func drop_crate() -> void:
	if held_crate_items <= 0:
		return
	held_crate_items = 0
	if _held_visual != null:
		_held_visual.queue_free()
		_held_visual = null
	RadioAudioManager.play_sfx("pallet_drop")
	crate_count_changed.emit(0)

func pick_up_crate(items: int) -> void:
	held_crate_items = items
	if _held_visual != null:
		_held_visual.queue_free()
	_held_visual = _build_open_product_box()
	_hand_pivot.add_child(_held_visual)
	crate_count_changed.emit(held_crate_items)

func consume_crate_item() -> void:
	held_crate_items = maxi(0, held_crate_items - 1)
	if held_crate_items == 0 and _held_visual != null:
		_held_visual.queue_free()
		_held_visual = null
	crate_count_changed.emit(held_crate_items)

func trigger_interact() -> void:
	if active_vehicle != null and active_vehicle.has_method("exit_vehicle"):
		active_vehicle.exit_vehicle()
		return
	if _current_target == null:
		return
	if _current_target.has_method("interact"):
		_current_target.interact(self)
	elif _current_target.has_meta("owner_market"):
		var mkt: Node = _current_target.get_meta("owner_market")
		if is_instance_valid(mkt) and mkt.has_method("handle_interact"):
			mkt.handle_interact(_current_target, self)
	elif _current_target.has_meta("owner_business"):
		var biz: Node = _current_target.get_meta("owner_business")
		if is_instance_valid(biz) and biz.has_method("handle_terminal_interact"):
			biz.handle_terminal_interact(self)

func _unhandled_input(event: InputEvent) -> void:
	if ui_blocks_input:
		_look_touch_index = -1
		return
	if event is InputEventScreenTouch:
		var vp_w: float = get_viewport().get_visible_rect().size.x
		if event.pressed and event.position.x >= vp_w * 0.40 and _look_touch_index == -1:
			_look_touch_index = event.index
		elif not event.pressed and event.index == _look_touch_index:
			_look_touch_index = -1
	elif event is InputEventScreenDrag and event.index == _look_touch_index:
		rotate_y(-event.relative.x * look_sensitivity)
		_pitch = clampf(_pitch - event.relative.y * look_sensitivity, deg_to_rad(-72.0), deg_to_rad(72.0))
		camera.rotation.x = _pitch

func _physics_process(delta: float) -> void:
	if active_vehicle != null:
		return
	if not is_on_floor():
		velocity.y -= gravity * delta

	var input_dir: Vector2 = move_vector
	if input_dir == Vector2.ZERO:
		input_dir = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")

	# Real carry-weight physics + aerobic stamina
	var carry_mass: float = 0.0 if held_crate_items <= 0 else (0.6 + float(held_crate_items) * 0.45)
	var weight_factor: float = clampf(1.0 - carry_mass * 0.045, 0.72, 1.0)
	if is_sprinting and move_vector.length() > 0.2 and stamina > 4.0:
		stamina = maxf(0.0, stamina - (18.0 + carry_mass * 2.5) * delta)
		if stamina <= 1.0:
			is_sprinting = false
	else:
		stamina = minf(100.0, stamina + 14.0 * delta)
	stamina_changed.emit(stamina)
	var spd: float = (sprint_speed if is_sprinting else walk_speed) * weight_factor
	var direction: Vector3 = (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	if direction:
		velocity.x = direction.x * spd
		velocity.z = direction.z * spd
		_bob_time += delta * (12.0 if is_sprinting else 9.0)
		_hand_pivot.position.y = -0.34 + sin(_bob_time) * 0.028
	else:
		velocity.x = move_toward(velocity.x, 0.0, spd * 6.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, spd * 6.0 * delta)

	move_and_slide()
	for ci in range(get_slide_collision_count()):
		var coll := get_slide_collision(ci)
		var body := coll.get_collider()
		if body is RigidBody3D:
			(body as RigidBody3D).apply_central_impulse(-coll.get_normal() * 1.8)
	_update_raycast_target()

func _update_raycast_target() -> void:
	var hit: Object = _ray.get_collider() if _ray.is_colliding() else null
	var found: Node = null
	if hit is Node and hit.is_in_group("interactable"):
		found = hit
	_current_target = found
	if found != null:
		var prompt: String = "INTERACT"
		if found.has_method("get_interact_prompt"):
			prompt = found.get_interact_prompt()
		elif found.has_meta("owner_market"):
			var mkt: Node = found.get_meta("owner_market")
			if is_instance_valid(mkt) and mkt.has_method("get_prompt_for"):
				prompt = mkt.get_prompt_for(found, self)
		elif found.has_meta("owner_business"):
			var biz: Node = found.get_meta("owner_business")
			if is_instance_valid(biz) and biz.has_method("get_terminal_prompt"):
				prompt = biz.get_terminal_prompt(self)
		interact_target_changed.emit(prompt, true)
	else:
		interact_target_changed.emit("", false)

func teleport_to(pos: Vector3) -> void:
	if active_vehicle != null and active_vehicle.has_method("exit_vehicle"):
		active_vehicle.exit_vehicle()
	global_position = pos
	velocity = Vector3.ZERO


func _build_open_product_box() -> Node3D:
	var box_root := Node3D.new()
	box_root.rotation_degrees = Vector3(10.0, 0.0, 0.0)
	var mat_card := PBRMaterialBank.get_cardboard()
	var mat_in := StandardMaterial3D.new()
	mat_in.albedo_color = Color(0.54, 0.40, 0.24)
	mat_in.roughness = 0.92
	var mat_pack := PBRMaterialBank.get_product_label_mat("CHOKIPIK", "CRUNCH", "#7A205C", "#F6CE36")
	var mat_acc := StandardMaterial3D.new()
	mat_acc.albedo_color = Color(0.96, 0.80, 0.20)
	mat_acc.roughness = 0.35

	var walls := [
		[Vector3(0.58, 0.03, 0.44), Vector3(0.0, -0.14, 0.0), mat_in],
		[Vector3(0.58, 0.26, 0.03), Vector3(0.0, 0.0, 0.21), mat_card],
		[Vector3(0.58, 0.26, 0.03), Vector3(0.0, 0.0, -0.21), mat_card],
		[Vector3(0.03, 0.26, 0.44), Vector3(-0.28, 0.0, 0.0), mat_card],
		[Vector3(0.03, 0.26, 0.44), Vector3(0.28, 0.0, 0.0), mat_card],
	]
	for w in walls:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = w[0]
		mi.mesh = bm
		mi.position = w[1]
		mi.material_override = w[2]
		box_root.add_child(mi)

	for r in range(2):
		for c in range(3):
			var pk := MeshInstance3D.new()
			var bm2 := BoxMesh.new()
			bm2.size = Vector3(0.14, 0.21, 0.14)
			pk.mesh = bm2
			pk.position = Vector3(-0.17 + float(c) * 0.17, -0.01, -0.09 + float(r) * 0.18)
			pk.material_override = mat_pack
			box_root.add_child(pk)
			var band := MeshInstance3D.new()
			var bm3 := BoxMesh.new()
			bm3.size = Vector3(0.144, 0.06, 0.144)
			band.mesh = bm3
			band.position = Vector3(0.0, 0.02, 0.0)
			band.material_override = mat_acc
			pk.add_child(band)
	return box_root
