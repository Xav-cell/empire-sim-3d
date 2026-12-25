class_name EmpireVehicle
extends CharacterBody3D
## Drivable 3D vehicle using real KayKit car models, touchscreen driving link, and model swap.

signal occupancy_changed(is_occupied: bool)

@export var vehicle_name: String = "Starter Delivery Wagon"
@export var model_key: String = "car_stationwagon"
@export var max_speed: float = 22.0
@export var turn_speed: float = 2.4
@export var pallet_capacity: int = 8

var is_driven: bool = false
var loaded_pallets: int = 0
var throttle_input: float = 0.0
var steer_input: float = 0.0
var _driver: Node3D = null
var _model_holder: Node3D

func _ready() -> void:
	add_to_group("interactable")
	_model_holder = Node3D.new()
	add_child(_model_holder)
	_rebuild_mesh()

	var col: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(2.3, 1.9, 4.8)
	col.shape = shape
	col.position = Vector3(0.0, 0.95, 0.0)
	add_child(col)

func configure_vehicle(entry: Dictionary) -> void:
	vehicle_name = str(entry.get("name", "Delivery Wagon"))
	model_key = str(entry.get("model_key", "car_stationwagon"))
	max_speed = float(entry.get("speed", 22.0))
	pallet_capacity = int(entry.get("capacity", 8))
	_rebuild_mesh()

func _rebuild_mesh() -> void:
	if _model_holder == null:
		return
	for c in _model_holder.get_children():
		c.queue_free()
	var car_model: Node3D = KitLibrary.instantiate_matching("cars", model_key)
	if car_model != null:
		car_model.scale = Vector3(2.5, 2.5, 2.5)
		_model_holder.add_child(car_model)

func get_interact_prompt() -> String:
	return "EXIT " + vehicle_name.to_upper() if is_driven else "DRIVE " + vehicle_name.to_upper()

func interact(player: Node3D) -> void:
	if is_driven:
		exit_vehicle()
	else:
		enter_vehicle(player)

func enter_vehicle(player: Node3D) -> void:
	if is_driven:
		return
	_driver = player
	is_driven = true
	if player.has_method("set_driving_vehicle"):
		player.set_driving_vehicle(self)
	occupancy_changed.emit(true)

func exit_vehicle() -> void:
	if not is_driven or _driver == null:
		return
	var drv: Node3D = _driver
	_driver = null
	is_driven = false
	throttle_input = 0.0
	steer_input = 0.0
	velocity = Vector3.ZERO
	if drv.has_method("set_driving_vehicle"):
		drv.set_driving_vehicle(null)
	drv.global_position = global_position + transform.basis.x * 2.8 + Vector3(0.0, 0.6, 0.0)
	occupancy_changed.emit(false)

func _physics_process(delta: float) -> void:
	if not is_driven:
		return
	var fwd: float = throttle_input
	var turn: float = steer_input
	if fwd == 0.0 and turn == 0.0:
		fwd = Input.get_axis("ui_down", "ui_up")
		turn = Input.get_axis("ui_right", "ui_left")
	if absf(fwd) > 0.05:
		rotate_y(turn * turn_speed * delta * (1.0 if fwd >= 0.0 else -1.0))
	var dir: Vector3 = -transform.basis.z * fwd
	velocity.x = move_toward(velocity.x, dir.x * max_speed, 22.0 * delta)
	velocity.z = move_toward(velocity.z, dir.z * max_speed, 22.0 * delta)
	move_and_slide()
	if _driver != null:
		_driver.global_position = global_position + Vector3(0.0, 1.85, 0.0)
		_driver.rotation.y = rotation.y
