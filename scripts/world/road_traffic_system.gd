extends Node3D
## Real 3D KayKit cars (sedans, taxis, police cruisers, hatchbacks) cruising along the main avenues.

@export var vehicle_count: int = 10
var _cars: Array[Node3D] = []
var _positions_x: PackedFloat32Array = PackedFloat32Array()
var _lanes_z: PackedFloat32Array = PackedFloat32Array()
var _dirs: PackedFloat32Array = PackedFloat32Array()
var _speeds: PackedFloat32Array = PackedFloat32Array()

func _ready() -> void:
	_positions_x.resize(vehicle_count)
	_lanes_z.resize(vehicle_count)
	_dirs.resize(vehicle_count)
	_speeds.resize(vehicle_count)

	for i in range(vehicle_count):
		var car: Node3D = KitLibrary.instantiate_random("cars", i * 7 + 3)
		if car == null:
			continue
		var dir: float = 1.0 if i % 2 == 0 else -1.0
		var lane_z: float = 18.2 if dir > 0.0 else 22.0
		var start_x: float = -80.0 + float(i) * 18.0
		car.scale = Vector3(2.4, 2.4, 2.4)
		car.position = Vector3(start_x, 0.08, lane_z)
		car.rotation_degrees.y = 90.0 if dir > 0.0 else -90.0
		add_child(car)
		_cars.append(car)
		_positions_x[i] = start_x
		_lanes_z[i] = lane_z
		_dirs[i] = dir
		_speeds[i] = randf_range(7.5, 11.5)

func _process(delta: float) -> void:
	for i in range(_cars.size()):
		_positions_x[i] += _dirs[i] * _speeds[i] * delta
		if _positions_x[i] > 95.0:
			_positions_x[i] = -95.0
		elif _positions_x[i] < -95.0:
			_positions_x[i] = 95.0
		_cars[i].position.x = _positions_x[i]
