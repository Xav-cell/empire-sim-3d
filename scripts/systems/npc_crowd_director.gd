extends Node3D
## Sidewalk pedestrian crowd using real 3D CC0 character GLB models (zero capsules).

@export var max_live_npcs: int = 10
@export var player_path: NodePath

var _npcs: Array[Node3D] = []
var _dirs: PackedFloat32Array = PackedFloat32Array()

func _ready() -> void:
	_dirs.resize(max_live_npcs)
	for i in range(max_live_npcs):
		var ch: Node3D = KitLibrary.instantiate_random("characters", i * 5 + 1)
		if ch == null:
			continue
		var dir: float = 1.0 if i % 2 == 0 else -1.0
		ch.position = Vector3(-40.0 + float(i) * 9.0, 0.0, 11.2 if dir > 0.0 else 13.8)
		ch.scale = Vector3(1.15, 1.15, 1.15)
		ch.rotation_degrees.y = 90.0 if dir > 0.0 else -90.0
		add_child(ch)
		_npcs.append(ch)
		_dirs[i] = dir

func _process(delta: float) -> void:
	for i in range(_npcs.size()):
		var npc: Node3D = _npcs[i]
		npc.position.x += _dirs[i] * 1.65 * delta
		if npc.position.x > 55.0:
			npc.position.x = -55.0
		elif npc.position.x < -55.0:
			npc.position.x = 55.0
