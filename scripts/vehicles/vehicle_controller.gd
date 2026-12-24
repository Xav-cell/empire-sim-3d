class_name EmpireVehicle
extends CharacterBody3D
## Drivable mobile delivery vehicle with pallet cargo bay and seamless player enter/exit.

signal occupancy_changed(is_occupied: bool)

@export var vehicle_name: String = "Cargo Delivery Van"
@export var max_speed: float = 22.0
@export var turn_speed: float = 2.1
@export var pallet_capacity: int = 8

var is_driven: bool = false
var loaded_pallets: int = 0
var throttle_input: float = 0.0
var steer_input: float = 0.0
var _driver: Node3D = null

func _ready() -> void:
	var body_mesh: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(2.3, 2.2, 5.2)
	body_mesh.mesh = box
	body_mesh.position = Vector3(0.0, 1.2, 0.0)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.92, 0.94, 0.96)
	mat.roughness = 0.35
	body_mesh.material_override = mat
	add_child(body_mesh)

	var col: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(2.3, 2.2, 5.2)
	col.shape = shape
	col.position = Vector3(0.0, 1.2, 0.0)
	add_child(col)

func enter_vehicle(player: Node3D) -> void:
	if is_driven:
		return
	_driver = player
	is_driven = true
	player.visible = false
	occupancy_changed.emit(true)

func exit_vehicle() -> void:
	if not is_driven or _driver == null:
		return
	_driver.global_position = global_position + transform.basis.x * 2.5 + Vector3(0.0, 0.5, 0.0)
	_driver.visible = true
	_driver = null
	is_driven = false
	velocity = Vector3.ZERO
	occupancy_changed.emit(false)

func _physics_process(delta: float) -> void:
	if not is_driven:
		return
	var fwd: float = throttle_input
	var turn: float = steer_input
	if fwd == 0.0 and turn == 0.0:
		fwd = Input.get_axis("ui_down", "ui_up")
		turn = Input.get_axis("ui_right", "ui_left")
	rotate_y(turn * turn_speed * delta)
	var dir: Vector3 = -transform.basis.z * fwd
	velocity.x = move_toward(velocity.x, dir.x * max_speed, 18.0 * delta)
	velocity.z = move_toward(velocity.z, dir.z * max_speed, 18.0 * delta)
	move_and_slide()
	if _driver != null:
		_driver.global_position = global_position + Vector3(0.0, 1.8, 0.0)
