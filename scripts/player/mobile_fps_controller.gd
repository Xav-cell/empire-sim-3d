extends CharacterBody3D
## First-person mobile controller with isolated multi-touch drag look (right half)
## and virtual joystick movement (left half), plus desktop keyboard fallback.

@export var walk_speed: float = 7.5
@export var jump_velocity: float = 5.2
@export var look_sensitivity: float = 0.0045

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var move_vector: Vector2 = Vector2.ZERO
var _look_touch_index: int = -1
var _pitch: float = 0.0

@onready var camera: Camera3D = $Camera3D

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var vp_w: float = get_viewport().get_visible_rect().size.x
		if event.pressed and event.position.x >= vp_w * 0.45 and _look_touch_index == -1:
			_look_touch_index = event.index
		elif not event.pressed and event.index == _look_touch_index:
			_look_touch_index = -1
	elif event is InputEventScreenDrag and event.index == _look_touch_index:
		rotate_y(-event.relative.x * look_sensitivity)
		_pitch = clampf(_pitch - event.relative.y * look_sensitivity, deg_to_rad(-75.0), deg_to_rad(75.0))
		camera.rotation.x = _pitch

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta

	var input_dir: Vector2 = move_vector
	if input_dir == Vector2.ZERO:
		input_dir = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")

	var direction: Vector3 = (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	if direction:
		velocity.x = direction.x * walk_speed
		velocity.z = direction.z * walk_speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, walk_speed * 6.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, walk_speed * 6.0 * delta)

	move_and_slide()

func teleport_to(pos: Vector3) -> void:
	global_position = pos
	velocity = Vector3.ZERO
