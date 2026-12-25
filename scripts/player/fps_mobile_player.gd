extends CharacterBody3D
## Silky first-person mobile controller with zero-jitter touch look, raycast targeting,
## live shelf highlight, and visible first-person held 3D product box.

signal target_changed(label_text: String, btn_text: String, can_interact: bool)
signal box_changed(product_id: String, qty: int)

@export var walk_speed: float = 5.4
@export var sprint_speed: float = 8.4
@export var jump_velocity: float = 5.4
@export var look_sensitivity: float = 0.0045

var move_input: Vector2 = Vector2.ZERO
var is_sprinting: bool = false
var ui_locked: bool = true

var held_product_id: String = ""
var held_qty: int = 0

var _look_touch_id: int = -1
var _pitch: float = 0.0
var _current_target: Node = null
var _store_ref: Node = null
var _bob_t: float = 0.0
var _hand_kick: float = 0.0

@onready var camera: Camera3D = $Camera3D
var _ray: RayCast3D
var _hand_pivot: Node3D
var _box_visual: Node3D = null

func _ready() -> void:
	_ray = RayCast3D.new()
	_ray.target_position = Vector3(0.0, 0.0, -4.0)
	_ray.enabled = true
	camera.add_child(_ray)

	_hand_pivot = Node3D.new()
	_hand_pivot.position = Vector3(0.0, -0.38, -0.68)
	camera.add_child(_hand_pivot)

func set_store_ref(s: Node) -> void:
	_store_ref = s

func trigger_jump() -> void:
	if not ui_locked and is_on_floor():
		velocity.y = jump_velocity

func toggle_sprint() -> bool:
	is_sprinting = not is_sprinting
	return is_sprinting

func pick_up_box(product_id: String, qty: int) -> void:
	held_product_id = product_id
	held_qty = qty
	_rebuild_held_box()
	box_changed.emit(held_product_id, held_qty)

func consume_one_unit() -> void:
	held_qty = maxi(0, held_qty - 1)
	_hand_kick = 1.0
	_rebuild_held_box()
	box_changed.emit(held_product_id, held_qty)

func discard_box() -> void:
	held_product_id = ""
	held_qty = 0
	if _box_visual != null:
		_box_visual.queue_free()
		_box_visual = null
	box_changed.emit("", 0)

func drop_box_to_ground() -> void:
	if held_product_id == "":
		return
	if held_qty > 0 and _store_ref != null and _store_ref.has_method("spawn_delivery_box"):
		_store_ref.spawn_delivery_box(held_product_id)
	discard_box()
	SFXEngine.play("pickup")

func _rebuild_held_box() -> void:
	if _box_visual != null:
		_box_visual.queue_free()
		_box_visual = null
	if held_product_id == "":
		return
	var prod: Dictionary = GameState.get_product(held_product_id)
	_box_visual = Node3D.new()
	var card := StandardMaterial3D.new()
	card.albedo_color = Color(0.74, 0.56, 0.36)
	card.roughness = 0.82
	# Open cardboard box walls
	for spec in [
		[Vector3(0.46, 0.03, 0.34), Vector3(0, 0, 0)],
		[Vector3(0.46, 0.22, 0.025), Vector3(0, 0.11, 0.16)],
		[Vector3(0.46, 0.22, 0.025), Vector3(0, 0.11, -0.16)],
		[Vector3(0.025, 0.22, 0.34), Vector3(-0.22, 0.11, 0)],
		[Vector3(0.025, 0.22, 0.34), Vector3(0.22, 0.11, 0)],
	]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = spec[0]
		mi.mesh = bm
		mi.position = spec[1]
		mi.material_override = card
		_box_visual.add_child(mi)

	# Visible product units inside the open box
	var item_mat := StandardMaterial3D.new()
	item_mat.albedo_color = prod["accent"]
	item_mat.roughness = 0.45
	var show_n: int = mini(held_qty, 8)
	for i in range(show_n):
		var r: int = i / 4
		var c: int = i % 4
		var u := MeshInstance3D.new()
		var ub := BoxMesh.new()
		ub.size = Vector3(0.08, 0.14, 0.10)
		u.mesh = ub
		u.position = Vector3(-0.14 + float(c) * 0.095, 0.09, -0.06 + float(r) * 0.12)
		u.material_override = item_mat
		_box_visual.add_child(u)
	_hand_pivot.add_child(_box_visual)

func trigger_interact() -> void:
	if ui_locked or _current_target == null:
		return
	if _current_target.has_meta("owner_store"):
		var st: Node = _current_target.get_meta("owner_store")
		if is_instance_valid(st) and st.has_method("handle_interact"):
			st.handle_interact(_current_target, self)

func _unhandled_input(event: InputEvent) -> void:
	if ui_locked:
		_look_touch_id = -1
		return
	if event is InputEventScreenTouch:
		var vw: float = get_viewport().get_visible_rect().size.x
		if event.pressed and event.position.x >= vw * 0.38 and _look_touch_id == -1:
			_look_touch_id = event.index
		elif not event.pressed and event.index == _look_touch_id:
			_look_touch_id = -1
	elif event is InputEventScreenDrag and event.index == _look_touch_id:
		rotate_y(-event.relative.x * look_sensitivity)
		_pitch = clampf(_pitch - event.relative.y * look_sensitivity, -1.25, 1.25)
		camera.rotation.x = _pitch

func _physics_process(delta: float) -> void:
	if ui_locked:
		return
	if not is_on_floor():
		velocity.y -= 18.0 * delta

	var kb := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var inp: Vector2 = move_input if move_input.length() > 0.05 else kb
	var spd: float = sprint_speed if is_sprinting else walk_speed
	var dir: Vector3 = (transform.basis * Vector3(inp.x, 0.0, inp.y))
	if dir.length() > 0.01:
		dir = dir.normalized()
		velocity.x = dir.x * spd
		velocity.z = dir.z * spd
		_bob_t += delta * (11.0 if is_sprinting else 7.5)
	else:
		velocity.x = move_toward(velocity.x, 0.0, spd * 10.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, spd * 10.0 * delta)
	move_and_slide()

	# Subtle camera & held-box bob + tactile stocking kick
	camera.position.y = 0.62 + sin(_bob_t) * (0.03 if dir.length() > 0.1 else 0.0)
	_hand_kick = move_toward(_hand_kick, 0.0, delta * 5.0)
	_hand_pivot.position.z = -0.68 - _hand_kick * 0.12
	_hand_pivot.position.y = -0.38 + sin(_bob_t) * 0.012

	# Update raycast target & contextual prompt
	if _store_ref != null and _store_ref.has_method("clear_highlight"):
		_store_ref.clear_highlight()
	_ray.force_raycast_update()
	if _ray.is_colliding():
		var col: Object = _ray.get_collider()
		if col is Node and col.has_meta("owner_store"):
			_current_target = col
			var st: Node = col.get_meta("owner_store")
			var info: Dictionary = st.get_prompt_for_target(col, self)
			target_changed.emit(str(info["label"]), str(info["btn"]), bool(info["enabled"]))
			return
	_current_target = null
	target_changed.emit("", "", false)
