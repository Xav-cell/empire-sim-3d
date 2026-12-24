class_name InteriorPortal
extends Area3D
## Streams a business interior on player proximity and frees it on exit to protect mobile RAM.

signal interior_entered(biz_id: String)
signal interior_exited(biz_id: String)

@export var biz_id: String = "supermarket"
var _interior_root: Node3D = null

func _ready() -> void:
	var col: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(8.0, 4.0, 8.0)
	col.shape = shape
	add_child(col)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node3D) -> void:
	if body.name != "Player":
		return
	if _interior_root == null:
		_interior_root = Node3D.new()
		_interior_root.name = "Interior_" + biz_id
		var counter: MeshInstance3D = MeshInstance3D.new()
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(3.2, 1.0, 1.0)
		counter.mesh = box
		counter.position = Vector3(0.0, 0.5, -2.5)
		_interior_root.add_child(counter)
		add_child(_interior_root)
	interior_entered.emit(biz_id)

func _on_body_exited(body: Node3D) -> void:
	if body.name != "Player":
		return
	if _interior_root != null:
		_interior_root.queue_free()
		_interior_root = null
	interior_exited.emit(biz_id)
