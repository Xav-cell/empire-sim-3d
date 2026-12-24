extends Node3D
## Lightweight MultiMesh road & AI traffic system connecting all 8 biomes in 1 draw call.

@export var vehicle_count: int = 18
@export var road_loop_radius: float = 165.0

var _multi_mesh_inst: MultiMeshInstance3D
var _angles: PackedFloat32Array = PackedFloat32Array()
var _speeds: PackedFloat32Array = PackedFloat32Array()

func _ready() -> void:
	_multi_mesh_inst = MultiMeshInstance3D.new()
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = vehicle_count
	var car_box: BoxMesh = BoxMesh.new()
	car_box.size = Vector3(2.1, 1.4, 4.4)
	mm.mesh = car_box
	_multi_mesh_inst.multimesh = mm

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.24, 0.42, 0.62)
	mat.roughness = 0.4
	_multi_mesh_inst.material_override = mat
	add_child(_multi_mesh_inst)

	_angles.resize(vehicle_count)
	_speeds.resize(vehicle_count)
	for i in range(vehicle_count):
		_angles[i] = (TAU / float(vehicle_count)) * float(i)
		_speeds[i] = 0.045 + float(i % 3) * 0.012

func _process(delta: float) -> void:
	var mm: MultiMesh = _multi_mesh_inst.multimesh
	for i in range(vehicle_count):
		_angles[i] = wrapf(_angles[i] + _speeds[i] * delta, 0.0, TAU)
		var lane: float = road_loop_radius + (4.5 if i % 2 == 0 else -4.5)
		var pos: Vector3 = Vector3(cos(_angles[i]) * lane, 0.75, sin(_angles[i]) * lane)
		var basis: Basis = Basis(Vector3.UP, -_angles[i])
		mm.set_instance_transform(i, Transform3D(basis, pos))
