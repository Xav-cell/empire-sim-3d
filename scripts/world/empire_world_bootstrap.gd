extends Node3D
## Mounts all 16 distinct businesses at their biome coordinates and links all 6 blocks cleanly.

@export var player_path: NodePath
@export var streamer_path: NodePath
@export var sky_controller_path: NodePath

const BUSINESS_SCRIPTS: Dictionary = {
	"motel": ["res://scripts/businesses/motel_biz.gd", Vector3(180.0, 0.0, 162.0)],
	"gaming_cafe": ["res://scripts/businesses/gaming_cafe_biz.gd", Vector3(180.0, 0.0, -8.0)],
	"ghost_kitchen": ["res://scripts/businesses/ghost_kitchen_biz.gd", Vector3(180.0, 0.0, -194.0)],
	"pharmacy": ["res://scripts/businesses/pharmacy_biz.gd", Vector3(24.0, 0.0, -14.0)],
	"laundromat": ["res://scripts/businesses/laundromat_biz.gd", Vector3(-180.0, 0.0, -8.0)],
	"freight_warehouse": ["res://scripts/businesses/freight_warehouse_biz.gd", Vector3(-180.0, 0.0, 162.0)],
	"scrapyard": ["res://scripts/businesses/scrapyard_biz.gd", Vector3(210.0, 0.0, 162.0)],
	"nightclub": ["res://scripts/businesses/nightclub_biz.gd", Vector3(210.0, 0.0, -8.0)],
	"real_estate": ["res://scripts/businesses/real_estate_biz.gd", Vector3(-24.0, 0.0, -14.0)],
	"pawn_shop": ["res://scripts/businesses/pawn_shop_biz.gd", Vector3(210.0, 0.0, -194.0)],
	"botanical_ops": ["res://scripts/businesses/botanical_ops_biz.gd", Vector3(-180.0, 0.0, -194.0)],
	"crypto_datacenter": ["res://scripts/businesses/crypto_datacenter_biz.gd", Vector3(0.0, 0.0, -194.0)],
	"armored_logistics": ["res://scripts/businesses/armored_logistics_biz.gd", Vector3(-210.0, 0.0, -194.0)],
	"resort_lounge": ["res://scripts/businesses/resort_lounge_biz.gd", Vector3(-210.0, 0.0, -8.0)],
	"harbor_terminal": ["res://scripts/businesses/harbor_terminal_biz.gd", Vector3(-210.0, 0.0, 162.0)]
}

func _ready() -> void:
	var player: Node3D = get_node_or_null(player_path)
	SimLODManager.player_ref = player

	var streamer: Node = get_node_or_null(streamer_path)
	var sky_ctrl: Node = get_node_or_null(sky_controller_path)
	if streamer != null and sky_ctrl != null:
		streamer.biome_changed.connect(func(b_id: String, _disp: String): sky_ctrl.set_biome(b_id))

	# Instantiate Businesses #2 through #16 at their biome coordinates
	for biz_id in BUSINESS_SCRIPTS.keys():
		var cfg: Array = BUSINESS_SCRIPTS[biz_id]
		var script_res: Variant = load(cfg[0])
		if script_res is GDScript:
			var node: BusinessBase = script_res.new()
			node.name = "Biz_" + biz_id
			node.position = cfg[1]
			add_child(node)
			SimLODManager.register_business(node)

	# Spawn starter delivery van beside Corner Grocery
	var van_script: Variant = load("res://scripts/vehicles/vehicle_controller.gd")
	if van_script is GDScript:
		var van: Node3D = van_script.new()
		van.name = "StarterDeliveryVan"
		van.position = Vector3(12.0, 0.5, 4.0)
		add_child(van)
