class_name DrivableDeliveryVan
extends CharacterBody3D
## Drivable 3D Empire Express Delivery Van (uses real flatbed-delivery-van.glb)
## Features: arcade drift steering, Nitro Turbo Boost with glowing exhaust flame,
## chase camera, horn SFX, and Street Stunt Ramp Airtime scoring!

signal speed_updated(kmh: int, nitro_pct: float)
signal stunt_scored(airtime_sec: float, bonus_cents: int)

var throttle_input: float = 0.0
var steer_input: float = 0.0
var nitro_active: bool = false
var nitro_fuel: float = 100.0

var _driver: Node = null
var _chase_cam: Camera3D
var _flame_mesh: MeshInstance3D
var _speed: float = 0.0
var _air_timer: float = 0.0
var _was_airborne: bool = false
var _stunt_cooldown: float = 0.0
var sfx_ref: ArcadeSFXEngine = null


func _ready() -> void:
	name = "EmpireDeliveryVan"
	add_to_group("interactable")
	set_meta("interact_kind", "delivery_van")

	var col := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(2.2, 1.8, 4.6)
	col.shape = bx
	col.position = Vector3(0.0, 0.95, 0.0)
	add_child(col)

	# Load real sculpted 3D flatbed-delivery-van.glb
	var van_path := "res://assets/kits/props/flatbed-delivery-van.glb"
	if ResourceLoader.exists(van_path):
		var ps: PackedScene = load(van_path) as PackedScene
		if ps != null:
			var model: Node3D = ps.instantiate() as Node3D
			model.scale = Vector3(1.15, 1.15, 1.15)
			model.rotation_degrees = Vector3(0.0, 180.0, 0.0)
			add_child(model)

	# Overhead glowing prompt label
	var lbl := Label3D.new()
	lbl.text = "🚐 EMPIRE VAN • DRIVE"
	lbl.position = Vector3(0.0, 2.55, 0.0)
	lbl.font_size = 32
	lbl.pixel_size = 0.0045
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.modulate = Color(0.24, 0.96, 0.64)
	lbl.outline_size = 8
	add_child(lbl)

	# Glowing cyan Nitro Exhaust Flame (visible during Nitro Turbo!)
	_flame_mesh = MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.02
	cone.bottom_radius = 0.24
	cone.height = 1.25
	_flame_mesh.mesh = cone
	_flame_mesh.position = Vector3(0.0, 0.45, 2.55)
	_flame_mesh.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.15, 0.85, 1.0)
	fm.emission_enabled = true
	fm.emission = Color(0.15, 0.85, 1.0)
	fm.emission_energy_multiplier = 3.2
	_flame_mesh.material_override = fm
	_flame_mesh.visible = false
	add_child(_flame_mesh)

	# Third-person chase camera
	_chase_cam = Camera3D.new()
	_chase_cam.position = Vector3(0.0, 3.3, 6.8)
	_chase_cam.rotation_degrees = Vector3(-14.0, 0.0, 0.0)
	_chase_cam.fov = 76.0
	_chase_cam.far = 280.0
	add_child(_chase_cam)


func enter_vehicle(player: Node) -> String:
	if _driver != null:
		return "Already driving."
	_driver = player
	if _driver.has_method("set_driving_vehicle"):
		_driver.set_driving_vehicle(self)
	_chase_cam.current = true
	if sfx_ref != null:
		sfx_ref.play_sfx("honk")
	return "Driving Empire Delivery Van! Hit NITRO & jump the Street Stunt Ramp!"


func exit_vehicle() -> void:
	if _driver == null:
		return
	var p: Node3D = _driver as Node3D
	_driver = null
	throttle_input = 0.0
	steer_input = 0.0
	nitro_active = false
	_flame_mesh.visible = false
	if p != null:
		p.global_position = global_position + global_transform.basis.x * 2.4 + Vector3(0.0, 0.5, 0.0)
		var pcam: Camera3D = p.get_node_or_null("Camera3D") as Camera3D
		if pcam != null:
			pcam.current = true
		if p.has_method("set_driving_vehicle"):
			p.set_driving_vehicle(null)


func trigger_nitro(active: bool) -> void:
	nitro_active = active and nitro_fuel > 5.0
	if nitro_active and sfx_ref != null:
		sfx_ref.play_sfx("nitro")


func honk_horn() -> void:
	if sfx_ref != null:
		sfx_ref.play_sfx("honk")


func _physics_process(delta: float) -> void:
	if _stunt_cooldown > 0.0:
		_stunt_cooldown = maxf(0.0, _stunt_cooldown - delta)

	if _driver == null:
		velocity.x = lerpf(velocity.x, 0.0, delta * 4.0)
		velocity.z = lerpf(velocity.z, 0.0, delta * 4.0)
		if not is_on_floor():
			velocity.y -= 18.0 * delta
		move_and_slide()
		return

	# Arcade acceleration + Nitro boost
	var boosting: bool = nitro_active and nitro_fuel > 1.0
	if boosting:
		nitro_fuel = maxf(0.0, nitro_fuel - 28.0 * delta)
	else:
		nitro_fuel = minf(100.0, nitro_fuel + 12.0 * delta)
	_flame_mesh.visible = boosting

	var max_spd: float = 24.5 if boosting else 16.5
	var accel: float = 24.0 if boosting else 13.5
	var target_spd: float = throttle_input * max_spd
	if absf(throttle_input) > 0.05:
		_speed = move_toward(_speed, target_spd, accel * delta)
	else:
		_speed = move_toward(_speed, 0.0, 8.5 * delta)

	# Responsive arcade drift steering
	if absf(_speed) > 0.35:
		var dir_sign: float = 1.0 if _speed >= 0.0 else -1.0
		rotate_y(steer_input * 2.15 * dir_sign * delta)

	var fwd: Vector3 = -global_transform.basis.z
	velocity.x = fwd.x * _speed
	velocity.z = fwd.z * _speed

	if not is_on_floor():
		velocity.y -= 18.0 * delta
		_air_timer += delta
		if _air_timer > 0.35:
			_was_airborne = true
	else:
		if _was_airborne and _stunt_cooldown <= 0.0:
			_stunt_cooldown = 3.0
			var bonus: int = int(round(clampf(_air_timer, 0.4, 3.0) * 6500.0))
			stunt_scored.emit(_air_timer, bonus)
		_air_timer = 0.0
		_was_airborne = false
		velocity.y = -0.5

	move_and_slide()
	if _driver is Node3D:
		(_driver as Node3D).global_position = global_position + Vector3(0.0, 1.2, 0.0)
	speed_updated.emit(int(round(absf(_speed) * 3.6)), nitro_fuel)
