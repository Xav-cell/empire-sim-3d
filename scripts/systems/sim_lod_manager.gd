extends Node
## 3-Tier Hybrid Simulation LOD (<85m full 3D, 105-350m simplified, >350m DES).

const LOD0_DIST: float = 85.0
const LOD1_DIST: float = 350.0

var tracked_businesses: Array[BusinessBase] = []
var player_ref: Node3D = null

func register_business(biz: BusinessBase) -> void:
	if not tracked_businesses.has(biz):
		tracked_businesses.append(biz)

func _process(_delta: float) -> void:
	if player_ref == null:
		return
	for biz in tracked_businesses:
		if not is_instance_valid(biz):
			continue
		var d: float = player_ref.global_position.distance_to(biz.global_position)
		if d <= LOD0_DIST:
			biz.visible = true
		elif d <= LOD1_DIST:
			biz.visible = true
		else:
			# Distant businesses stay hidden visually while DES math keeps running cleanly
			biz.visible = false
