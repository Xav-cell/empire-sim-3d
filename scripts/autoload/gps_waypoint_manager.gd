extends Node3D
## Manages the active GPS waypoint and renders a glowing 3D vertical sky beacon in the world.

signal waypoint_changed(active: bool, label: String, target_pos: Vector3)

var active: bool = false
var target_label: String = ""
var target_pos: Vector3 = Vector3.ZERO
var target_color: Color = Color(0.18, 0.86, 0.56, 1.0)

var _beacon_root: Node3D
var _ring_mesh: MeshInstance3D
var _beam_mesh: MeshInstance3D
var _spin_t: float = 0.0

func _ready() -> void:
	_beacon_root = Node3D.new()
	_beacon_root.visible = false
	add_child(_beacon_root)

	_beam_mesh = MeshInstance3D.new()
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.45
	cyl.bottom_radius = 0.85
	cyl.height = 65.0
	_beam_mesh.mesh = cyl
	_beam_mesh.position = Vector3(0.0, 32.5, 0.0)
	_beacon_root.add_child(_beam_mesh)

	_ring_mesh = MeshInstance3D.new()
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 1.6
	torus.outer_radius = 2.1
	_ring_mesh.mesh = torus
	_ring_mesh.position = Vector3(0.0, 0.4, 0.0)
	_beacon_root.add_child(_ring_mesh)

	_apply_beacon_color()

func _apply_beacon_color() -> void:
	var beam_mat: StandardMaterial3D = StandardMaterial3D.new()
	beam_mat.albedo_color = Color(target_color.r, target_color.g, target_color.b, 0.28)
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.emission_enabled = true
	beam_mat.emission = target_color
	beam_mat.emission_energy_multiplier = 2.4
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beam_mesh.material_override = beam_mat

	var ring_mat: StandardMaterial3D = StandardMaterial3D.new()
	ring_mat.albedo_color = target_color
	ring_mat.emission_enabled = true
	ring_mat.emission = target_color
	ring_mat.emission_energy_multiplier = 3.0
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mesh.material_override = ring_mat

func set_waypoint(label: String, world_pos: Vector3, col: Color = Color(0.18, 0.86, 0.56)) -> void:
	active = true
	target_label = label
	target_pos = world_pos
	target_color = col
	_beacon_root.global_position = Vector3(world_pos.x, 0.0, world_pos.z)
	_beacon_root.visible = true
	_apply_beacon_color()
	waypoint_changed.emit(true, label, world_pos)

func clear_waypoint() -> void:
	active = false
	target_label = ""
	_beacon_root.visible = false
	waypoint_changed.emit(false, "", Vector3.ZERO)

func _process(delta: float) -> void:
	if not active:
		return
	_spin_t += delta
	_ring_mesh.rotation.y = _spin_t * 2.2
	_ring_mesh.position.y = 0.5 + sin(_spin_t * 3.0) * 0.25
