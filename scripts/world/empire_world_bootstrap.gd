extends Node3D
## Mounts all 16 distinct businesses at their biome coordinates, links audio/sky/HUD,
## and provides lookup, fast-travel, and vehicle summoning APIs for the Smartphone OS.

signal open_business_in_phone(biz_id: String)

@export var player_path: NodePath
@export var streamer_path: NodePath
@export var sky_controller_path: NodePath

const BUSINESS_COORDS: Dictionary = {
	"supermarket": Vector3(0.0, 0.0, -14.0),
	"motel": Vector3(180.0, 0.0, 162.0),
	"gaming_cafe": Vector3(180.0, 0.0, -8.0),
	"ghost_kitchen": Vector3(180.0, 0.0, -194.0),
	"pharmacy": Vector3(24.0, 0.0, -14.0),
	"laundromat": Vector3(-180.0, 0.0, -8.0),
	"freight_warehouse": Vector3(-180.0, 0.0, 162.0),
	"scrapyard": Vector3(210.0, 0.0, 162.0),
	"nightclub": Vector3(210.0, 0.0, -8.0),
	"real_estate": Vector3(-24.0, 0.0, -14.0),
	"pawn_shop": Vector3(210.0, 0.0, -194.0),
	"botanical_ops": Vector3(-180.0, 0.0, -194.0),
	"crypto_datacenter": Vector3(0.0, 0.0, -194.0),
	"armored_logistics": Vector3(-210.0, 0.0, -194.0),
	"resort_lounge": Vector3(-210.0, 0.0, -8.0),
	"harbor_terminal": Vector3(-210.0, 0.0, 162.0)
}

const BUSINESS_SCRIPTS: Dictionary = {
	"motel": "res://scripts/businesses/motel_biz.gd",
	"gaming_cafe": "res://scripts/businesses/gaming_cafe_biz.gd",
	"ghost_kitchen": "res://scripts/businesses/ghost_kitchen_biz.gd",
	"pharmacy": "res://scripts/businesses/pharmacy_biz.gd",
	"laundromat": "res://scripts/businesses/laundromat_biz.gd",
	"freight_warehouse": "res://scripts/businesses/freight_warehouse_biz.gd",
	"scrapyard": "res://scripts/businesses/scrapyard_biz.gd",
	"nightclub": "res://scripts/businesses/nightclub_biz.gd",
	"real_estate": "res://scripts/businesses/real_estate_biz.gd",
	"pawn_shop": "res://scripts/businesses/pawn_shop_biz.gd",
	"botanical_ops": "res://scripts/businesses/botanical_ops_biz.gd",
	"crypto_datacenter": "res://scripts/businesses/crypto_datacenter_biz.gd",
	"armored_logistics": "res://scripts/businesses/armored_logistics_biz.gd",
	"resort_lounge": "res://scripts/businesses/resort_lounge_biz.gd",
	"harbor_terminal": "res://scripts/businesses/harbor_terminal_biz.gd"
}

var business_nodes: Dictionary = {}
var active_vehicle: EmpireVehicle = null

func _ready() -> void:
	var player: Node3D = get_node_or_null(player_path)
	SimLODManager.player_ref = player

	var streamer: Node = get_node_or_null(streamer_path)
	var sky_ctrl: Node = get_node_or_null(sky_controller_path)
	if streamer != null:
		streamer.biome_changed.connect(func(b_id: String, _disp: String):
			if sky_ctrl != null:
				sky_ctrl.set_biome(b_id)
			RadioAudioManager.set_biome_ambience(b_id)
		)

	for biz_id in BUSINESS_SCRIPTS.keys():
		var script_res: Variant = load(str(BUSINESS_SCRIPTS[biz_id]))
		if script_res is GDScript:
			var node: BusinessBase = script_res.new()
			node.name = "Biz_" + biz_id
			node.position = BUSINESS_COORDS[biz_id]
			node.manage_requested.connect(func(id_s: String): open_business_in_phone.emit(id_s))
			add_child(node)
			business_nodes[biz_id] = node
			SimLODManager.register_business(node)

	var van_script: Variant = load("res://scripts/vehicles/vehicle_controller.gd")
	if van_script is GDScript:
		active_vehicle = van_script.new()
		active_vehicle.name = "PlayerVehicle"
		active_vehicle.position = Vector3(12.0, 0.5, 4.0)
		add_child(active_vehicle)
		active_vehicle.configure_vehicle(EconomyLedger.get_vehicle_entry(EconomyLedger.active_vehicle_id))

func get_business_pos(biz_id: String) -> Vector3:
	return BUSINESS_COORDS.get(biz_id, Vector3.ZERO)

func get_business_node(biz_id: String) -> BusinessBase:
	return business_nodes.get(biz_id, null)

func summon_vehicle_near_player(veh_id: String) -> void:
	var player: Node3D = get_node_or_null(player_path)
	if player == null or active_vehicle == null:
		return
	var entry: Dictionary = EconomyLedger.get_vehicle_entry(veh_id)
	active_vehicle.configure_vehicle(entry)
	var fwd: Vector3 = -player.global_transform.basis.z
	fwd.y = 0.0
	if fwd.length() < 0.01:
		fwd = Vector3(0.0, 0.0, -1.0)
	var spawn_p: Vector3 = player.global_position + fwd.normalized() * 6.5
	spawn_p.y = 0.5
	active_vehicle.global_position = spawn_p
	active_vehicle.rotation.y = player.rotation.y
	RadioAudioManager.play_sfx("pallet_drop")
