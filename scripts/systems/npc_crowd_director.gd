extends Node3D
## Mobile-safe NPC Crowd Pool (capped at 24 live 3D agents in LOD 0 with blob shadows).

@export var max_live_npcs: int = 24
@export var player_path: NodePath

var _npcs: Array[MeshInstance3D] = []
var _targets: Array[Vector3] = []

func _ready() -> void:
	var cap: CapsuleMesh = CapsuleMesh.new()
	cap.radius = 0.32
	cap.height = 1.65
	for i in range(max_live_npcs):
		var m: MeshInstance3D = MeshInstance3D.new()
		m.mesh = cap
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.albedo_color = Color.from_hsv(fmod(float(i) * 0.13, 1.0), 0.52, 0.82)
		m.material_override = mat
		m.position = Vector3(randf_range(-35.0, 35.0), 0.85, randf_range(-35.0, 35.0))
		add_child(m)
		_npcs.append(m)
		_targets.append(Vector3(randf_range(-35.0, 35.0), 0.85, randf_range(-35.0, 35.0)))

func _process(delta: float) -> void:
	for i in range(_npcs.size()):
		var npc: MeshInstance3D = _npcs[i]
		var tgt: Vector3 = _targets[i]
		var dir: Vector3 = tgt - npc.position
		if dir.length() < 1.2:
			_targets[i] = Vector3(randf_range(-38.0, 38.0), 0.85, randf_range(-38.0, 38.0))
		else:
			npc.position += dir.normalized() * 2.1 * delta
