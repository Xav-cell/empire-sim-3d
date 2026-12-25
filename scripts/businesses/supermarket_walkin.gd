class_name SupermarketWalkIn
extends Node3D

## Full Living Supermarket Simulator Interior & Street Logistics:
## - Warm honey-oak plank floor, baseboard trim, overhead fluorescent troffers
## - 4 Commercial Gondola Shelves with tightly aligned branded product rows + bright yellow Price Tags
## - 2 Glass-Door Refrigerated Beverage Coolers along the back wall
## - 2 Checkout Register Lanes (Lane 1 staffed by Uniformed Cashier; Lane 2 playable Checkout Mini-Game)
## - Labeled STORAGE backroom pallet rack + Uniformed High-Vis Restocker AI carrying 3D crates
## - Outdoor Yellow-Striped Delivery Loading Bay (BAY 1) + Street Dumpster
## - Articulated Customer NPCs in varied outfits browsing, reacting to price, queuing & leaving with grocery bags
## - Floor trash/spill cleaning mechanic

signal store_event(msg: String)
signal status_changed(msg: String)
signal open_checkout_requested(basket: Array)
signal open_haggle_requested()

const PRODUCT_CATALOG := [
	{"name": "Chokipik Cereal", "color": Color(0.54, 0.16, 0.44), "accent": Color(0.96, 0.80, 0.20), "size": Vector3(0.26, 0.34, 0.14), "market_cents": 450},
	{"name": "Alpine Milk 1L", "color": Color(0.92, 0.95, 0.98), "accent": Color(0.18, 0.56, 0.92), "size": Vector3(0.20, 0.32, 0.18), "market_cents": 320},
	{"name": "Roast Coffee Tin", "color": Color(0.24, 0.15, 0.10), "accent": Color(0.86, 0.52, 0.16), "size": Vector3(0.22, 0.28, 0.22), "market_cents": 680},
	{"name": "Golden Pasta", "color": Color(0.88, 0.68, 0.16), "accent": Color(0.76, 0.16, 0.14), "size": Vector3(0.25, 0.30, 0.14), "market_cents": 290},
]

var _shelves: Array[Dictionary] = []
const MAX_ACTIVE_CRATES: int = 18
const MAX_TRASH_SPOTS: int = 6
var _crates: Array[Node3D] = []
var _trash_spots: Array[Node3D] = []
var _customers: Array[Dictionary] = []
var _lane2_queue: Array[Dictionary] = []
var _cashier_rig: HumanoidRig
var _restocker_rig: HumanoidRig
var _restocker_state: String = "to_storage"
var _restocker_target_shelf: int = 0
var _restocker_wait: float = 0.0
var _cashier_timer: float = 0.0
var _spawn_timer: float = 0.0
var _trash_timer: float = 12.0
var _crate_spawn_point: Vector3 = Vector3(-6.2, 0.25, 11.2)
var _storage_point: Vector3 = Vector3(-5.8, 0.0, -5.2)
var _lane1_pos: Vector3 = Vector3(4.8, 0.0, 2.2)
var _lane2_pos: Vector3 = Vector3(1.8, 0.0, 2.2)
var _next_cust_seed: int = 1
var _belt_items_lane2: Node3D
var science: StoreScienceEngine
var entertainment: EntertainmentDirector
var sfx: ArcadeSFXEngine
var delivery_van: DrivableDeliveryVan
var party_mode: bool = false
var _party_phase: float = 0.0
var _fascia_mat_ref: StandardMaterial3D
var _alarm_beacon_mat: StandardMaterial3D
var _alarm_phase: float = 0.0
var _shoplifter: Dictionary = {}
var _vip_critic: Dictionary = {}
var _shoplifter_cooldown: float = 38.0
var _vip_cooldown: float = 55.0
var _hoop_world_pos: Vector3 = Vector3(6.6, 1.35, 10.4)
var _key_light: OmniLight3D
var _open_sign_lbl: Label3D
var _open_sign_mat: StandardMaterial3D
var _belt_phase: float = 0.0


func _ready() -> void:
	science = StoreScienceEngine.new()
	science.name = "StoreScienceEngine"
	add_child(science)
	entertainment = EntertainmentDirector.new()
	entertainment.name = "EntertainmentDirector"
	add_child(entertainment)
	sfx = ArcadeSFXEngine.new()
	sfx.name = "ArcadeSFXEngine"
	add_child(sfx)
	_build_architecture()
	_build_interactive_store_switches()
	_build_shelves()
	_build_beverage_coolers()
	_build_checkout_lanes()
	_build_storage_backroom()
	_build_outdoor_loading_bay()
	_spawn_uniformed_staff()
	# Spawn 4 initial customers already shopping & queuing so the store feels immediately alive
	for i in range(4):
		_spawn_customer(true, i)
	# Spawn 2 initial wholesale crates in Delivery Bay 1
	_spawn_curb_crate(Vector3(-6.4, 0.22, 10.6), 6, 0)
	_spawn_curb_crate(Vector3(-5.2, 0.22, 10.8), 6, 1)


func _make_mat(col: Color, rough: float = 0.72, metal: float = 0.0, emis: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emis > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emis
	return m


func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, with_col: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	if with_col:
		var sb := StaticBody3D.new()
		sb.position = pos
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = sz
		cs.shape = sh
		sb.add_child(cs)
		parent.add_child(sb)
	return mi



func _spawn_prop(parent: Node3D, res_path: String, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> Node3D:
	if not ResourceLoader.exists(res_path):
		return null
	var ps: PackedScene = load(res_path) as PackedScene
	if ps == null:
		return null
	var inst: Node3D = ps.instantiate() as Node3D
	if inst == null:
		return null
	inst.position = pos
	inst.rotation_degrees = rot_deg
	inst.scale = scl
	parent.add_child(inst)
	return inst


func _build_architecture() -> void:
	# Warm honey-oak wood plank floor (Supermarket Simulator style)
	var floor_mat := _make_mat(Color(0.64, 0.44, 0.24), 0.56)
	_add_box(self, Vector3(16.0, 0.16, 15.0), Vector3(0.0, -0.08, 0.0), floor_mat, true)
	# Subtle plank seam strips
	var seam_mat := _make_mat(Color(0.52, 0.34, 0.17), 0.65)
	for x_i in range(-7, 8, 2):
		_add_box(self, Vector3(0.03, 0.005, 14.8), Vector3(float(x_i), 0.004, 0.0), seam_mat)

	# Warm cream/butter interior walls + grey baseboard molding
	var wall_mat := PBRMaterialBank.get_plaster_wall(Color(0.90, 0.86, 0.76))
	var trim_mat := _make_mat(Color(0.42, 0.46, 0.52), 0.65)
	var ceil_mat := _make_mat(Color(0.92, 0.93, 0.94), 0.90)
	var fascia_mat := _make_mat(Color(0.14, 0.64, 0.40), 0.45)
	_fascia_mat_ref = fascia_mat

	# Back wall, Left wall, Right wall, Ceiling
	_add_box(self, Vector3(16.0, 4.4, 0.30), Vector3(0.0, 2.2, -7.4), wall_mat, true)
	_add_box(self, Vector3(0.30, 4.4, 15.0), Vector3(-7.9, 2.2, 0.0), wall_mat, true)
	_add_box(self, Vector3(0.30, 4.4, 15.0), Vector3(7.9, 2.2, 0.0), wall_mat, true)
	_add_box(self, Vector3(16.4, 0.28, 15.4), Vector3(0.0, 4.45, 0.0), ceil_mat)

	# Grey baseboard trim
	_add_box(self, Vector3(15.6, 0.18, 0.06), Vector3(0.0, 0.09, -7.22), trim_mat)
	_add_box(self, Vector3(0.06, 0.18, 14.6), Vector3(-7.72, 0.09, 0.0), trim_mat)
	_add_box(self, Vector3(0.06, 0.18, 14.6), Vector3(7.72, 0.09, 0.0), trim_mat)

	# Front Glass Storefront Framing + Green Commercial Fascia
	var frame_mat := PBRMaterialBank.get_brushed_metal(Color(0.22, 0.26, 0.32), 0.65)
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.76, 0.88, 0.96, 0.22)
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.roughness = 0.08
	glass_mat.metallic = 0.15
	_add_box(self, Vector3(16.6, 0.95, 0.55), Vector3(0.0, 4.75, 7.5), fascia_mat)
	_add_box(self, Vector3(4.8, 3.8, 0.10), Vector3(-5.4, 1.9, 7.4), glass_mat, true)
	_add_box(self, Vector3(4.8, 3.8, 0.10), Vector3(5.4, 1.9, 7.4), glass_mat, true)
	# Glass entrance door pillars
	_add_box(self, Vector3(0.18, 4.2, 0.24), Vector3(-2.9, 2.1, 7.4), frame_mat)
	_add_box(self, Vector3(0.18, 4.2, 0.24), Vector3(2.9, 2.1, 7.4), frame_mat)
	_add_box(self, Vector3(6.0, 0.20, 0.24), Vector3(0.0, 3.4, 7.4), frame_mat)

	# Storefront Sign
	var sign_lbl := Label3D.new()
	sign_lbl.text = "EMPIRE MARKET  •  OPEN 24/7"
	sign_lbl.position = Vector3(0.0, 4.75, 7.82)
	sign_lbl.font_size = 72
	sign_lbl.pixel_size = 0.009
	sign_lbl.modulate = Color.WHITE
	sign_lbl.outline_size = 10
	sign_lbl.outline_modulate = Color(0.04, 0.16, 0.10)
	add_child(sign_lbl)

	# Architectural Wainscoting Lower Wall Panels + Wood Chair Rail (eliminates thin flat walls)
	var wain_mat := PBRMaterialBank.get_plaster_wall(Color(0.24, 0.32, 0.34))
	var rail_mat := PBRMaterialBank.get_hardwood_floor()
	_add_box(self, Vector3(15.6, 1.15, 0.08), Vector3(0.0, 0.62, -7.21), wain_mat)
	_add_box(self, Vector3(15.6, 0.09, 0.14), Vector3(0.0, 1.22, -7.19), rail_mat)
	_add_box(self, Vector3(0.08, 1.15, 14.6), Vector3(-7.71, 0.62, 0.0), wain_mat)
	_add_box(self, Vector3(0.14, 0.09, 14.6), Vector3(-7.69, 1.22, 0.0), rail_mat)
	_add_box(self, Vector3(0.08, 1.15, 14.6), Vector3(7.71, 0.62, 0.0), wain_mat)
	_add_box(self, Vector3(0.14, 0.09, 14.6), Vector3(7.69, 1.22, 0.0), rail_mat)

	# Framed High-Res Retail Wall Promo Posters
	var p1_mat := PBRMaterialBank.get_promo_poster_mat("FRESH DAILY", "ORGANIC PRODUCE & DAIRY", "#0F5E3C", "#1C9B63", "NEW")
	var p2_mat := PBRMaterialBank.get_promo_poster_mat("MEGA SAVER", "FAMILY CEREAL & COFFEE", "#1E3A7A", "#2E6BE6", "-20%")
	var p3_mat := PBRMaterialBank.get_promo_poster_mat("COLD DRINKS", "ICE CHILLED BEVERAGES", "#6B1D4E", "#B52B65", "$1.99")
	var pframe := PBRMaterialBank.get_brushed_metal(Color(0.18, 0.20, 0.24), 0.7)
	_add_box(self, Vector3(2.48, 1.58, 0.06), Vector3(-1.2, 2.55, -7.20), pframe)
	_add_box(self, Vector3(2.34, 1.44, 0.03), Vector3(-1.2, 2.55, -7.16), p1_mat)
	_add_box(self, Vector3(0.06, 1.58, 2.48), Vector3(7.70, 2.55, -1.2), pframe)
	_add_box(self, Vector3(0.03, 1.44, 2.34), Vector3(7.66, 2.55, -1.2), p2_mat)
	_add_box(self, Vector3(0.06, 1.58, 2.48), Vector3(-7.70, 2.55, 1.8), pframe)
	_add_box(self, Vector3(0.03, 1.44, 2.34), Vector3(-7.66, 2.55, 1.8), p3_mat)

	# Architectural Ceiling Beams + Emissive Fluorescent Troffers
	var beam_mat := PBRMaterialBank.get_brushed_metal(Color(0.26, 0.30, 0.36), 0.55)
	for bz in [-4.5, 0.0, 4.5]:
		_add_box(self, Vector3(15.8, 0.24, 0.28), Vector3(0.0, 4.22, bz), beam_mat)
	var tube_mat := _make_mat(Color(1.0, 0.98, 0.92), 0.15, 0.0, 2.6)
	for lx in [-3.8, 3.2]:
		for lz in [-3.2, 2.0]:
			_add_box(self, Vector3(2.5, 0.09, 0.42), Vector3(lx, 4.26, lz), tube_mat)

	# Hanging Commercial Aisle Signs
	var sign_box := _make_mat(Color(0.08, 0.44, 0.28), 0.40)
	for sdata in [[Vector3(-1.8, 3.55, -1.6), "AISLE 1  •  CEREAL & MILK"], [Vector3(3.3, 3.55, 2.8), "CHECKOUT LANES"]]:
		_add_box(self, Vector3(2.8, 0.34, 0.08), sdata[0], sign_box)
		var al := Label3D.new()
		al.text = str(sdata[1])
		al.position = (sdata[0] as Vector3) + Vector3(0.0, 0.0, 0.06)
		al.font_size = 30
		al.pixel_size = 0.0042
		al.modulate = Color.WHITE
		add_child(al)

	# MOBILE 60 FPS LIGHT BUDGET: Single warm central retail OmniLight3D (4x faster GLES3 shading!)
	var key_light := OmniLight3D.new()
	_key_light = key_light
	key_light.position = Vector3(0.0, 3.85, 0.2)
	key_light.light_color = Color(1.0, 0.97, 0.91)
	key_light.light_energy = 2.45
	key_light.omni_range = 16.0
	key_light.omni_attenuation = 0.85
	key_light.shadow_enabled = false
	add_child(key_light)

	# Real sculpted 3D Bottle Return Machine GLB by entrance
	if ResourceLoader.exists("res://assets/kits/props/bottle-return-machine.glb"):
		var brm_ps: PackedScene = load("res://assets/kits/props/bottle-return-machine.glb") as PackedScene
		if brm_ps != null:
			var brm: Node3D = brm_ps.instantiate() as Node3D
			brm.position = Vector3(-6.8, 0.05, 5.4)
			brm.rotation_degrees = Vector3(0.0, 90.0, 0.0)
			brm.scale = Vector3(1.15, 1.15, 1.15)
			add_child(brm)

	# Interior ReflectionProbe for grounded floor sheen
	var rp := ReflectionProbe.new()
	rp.position = Vector3(0.0, 2.2, 0.0)
	rp.size = Vector3(17.0, 5.5, 16.0)
	rp.update_mode = ReflectionProbe.UPDATE_ONCE
	rp.box_projection = true
	rp.intensity = 0.42
	add_child(rp)


func _build_shelves() -> void:
	var shelf_positions: Array[Vector3] = [
		Vector3(-3.8, 0.0, -1.6),
		Vector3(0.2, 0.0, -1.6),
		Vector3(-3.8, 0.0, -4.6),
		Vector3(0.2, 0.0, -4.6),
	]
	for idx in range(shelf_positions.size()):
		_create_shelf(idx, shelf_positions[idx])


func _create_shelf(idx: int, pos: Vector3) -> void:
	var cat: Dictionary = PRODUCT_CATALOG[idx % PRODUCT_CATALOG.size()]
	var shelf := StaticBody3D.new()
	shelf.name = "Shelf_%d" % idx
	shelf.position = pos
	shelf.add_to_group("interactable")
	shelf.set_meta("interact_kind", "shelf")
	shelf.set_meta("shelf_idx", idx)
	add_child(shelf)

	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(2.4, 2.1, 0.85)
	col.shape = sh
	col.position = Vector3(0.0, 1.05, 0.0)
	shelf.add_child(col)

	var mat_body := _make_mat(Color(0.93, 0.94, 0.96), 0.45)
	var mat_kick := _make_mat(Color(0.14, 0.16, 0.20), 0.60)
	var mat_rail := _make_mat(Color(0.10, 0.58, 0.36), 0.42)
	var mat_tag := _make_mat(Color(0.98, 0.86, 0.16), 0.40) # Bright yellow Supermarket Simulator price tag!

	PBRMaterialBank.add_contact_shadow(shelf, 1.38, 0.62, 0.052)
	# Back panel, kickplate, side walls
	_add_box(shelf, Vector3(2.35, 2.05, 0.08), Vector3(0.0, 1.05, -0.34), mat_body)
	_add_box(shelf, Vector3(2.38, 0.22, 0.78), Vector3(0.0, 0.11, 0.0), mat_kick)
	_add_box(shelf, Vector3(0.07, 2.05, 0.78), Vector3(-1.17, 1.05, 0.0), mat_body)
	_add_box(shelf, Vector3(0.07, 2.05, 0.78), Vector3(1.17, 1.05, 0.0), mat_body)

	# 3 Shelf Decks + Green Front Lip + Bright Yellow Price Tag
	for row_y in [0.45, 1.05, 1.65]:
		_add_box(shelf, Vector3(2.32, 0.05, 0.72), Vector3(0.0, row_y, 0.0), mat_body)
		_add_box(shelf, Vector3(2.34, 0.045, 0.03), Vector3(0.0, row_y - 0.01, 0.37), mat_rail)

	# Yellow Price Tag Plate on middle shelf lip
	_add_box(shelf, Vector3(0.56, 0.16, 0.03), Vector3(0.0, 1.04, 0.39), mat_tag)
	var price_lbl := Label3D.new()
	price_lbl.position = Vector3(0.0, 1.04, 0.415)
	price_lbl.font_size = 34
	price_lbl.pixel_size = 0.0038
	price_lbl.modulate = Color(0.06, 0.07, 0.09)
	price_lbl.text = "$%.2f" % (float(cat["market_cents"]) / 100.0)
	shelf.add_child(price_lbl)

	var item_root := Node3D.new()
	item_root.name = "Items"
	shelf.add_child(item_root)

	_shelves.append({
		"node": shelf,
		"item_root": item_root,
		"price_lbl": price_lbl,
		"product": cat,
		"price_cents": int(cat["market_cents"]),
		"count": 0,
		"max": 18,
	})
	# Pre-stock 9 neat products on each shelf so store looks realistically stocked on Day 1
	for _k in range(15):
		_add_product_visual_to_shelf(idx)


func _add_product_visual_to_shelf(idx: int) -> bool:
	var s: Dictionary = _shelves[idx]
	if int(s["count"]) >= int(s["max"]):
		return false
	var c: int = int(s["count"])
	var cat: Dictionary = s["product"]
	var psize: Vector3 = cat["size"]
	var row: int = c / 6 # 3 rows of 6 chunky items across
	var col_i: int = c % 6
	var row_y: float = 0.48 + float(row) * 0.60

	var pack := Node3D.new()
	pack.position = Vector3(-0.90 + float(col_i) * 0.36, row_y + psize.y * 0.5, 0.05)
	var b_idx: int = idx % 4
	var lbl_mat: StandardMaterial3D
	if b_idx == 0:
		lbl_mat = PBRMaterialBank.get_product_label_mat("CHOKIPIK", "CRUNCH", "#7A205C", "#F6CE36")
	elif b_idx == 1:
		lbl_mat = PBRMaterialBank.get_product_label_mat("ALPINE", "FRESH MILK", "#1E78C8", "#EBF5FF")
	elif b_idx == 2:
		lbl_mat = PBRMaterialBank.get_product_label_mat("ROAST", "COFFEE", "#3D2418", "#DF8A2E")
	else:
		lbl_mat = PBRMaterialBank.get_product_label_mat("BELLA", "PASTA", "#D69A22", "#C42824")
	if b_idx == 2:
		# Cylindrical coffee tin
		var tin := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.10
		cm.bottom_radius = 0.10
		cm.height = 0.26
		cm.radial_segments = 16
		tin.mesh = cm
		tin.material_override = lbl_mat
		pack.add_child(tin)
	else:
		_add_box(pack, psize, Vector3.ZERO, lbl_mat)
	(s["item_root"] as Node3D).add_child(pack)
	s["count"] = c + 1
	return true


func _pop_product_from_shelf(idx: int) -> bool:
	var s: Dictionary = _shelves[idx]
	if int(s["count"]) <= 0:
		return false
	var root: Node3D = s["item_root"]
	if root.get_child_count() > 0:
		root.get_child(root.get_child_count() - 1).queue_free()
	s["count"] = int(s["count"]) - 1
	return true


func _build_beverage_coolers() -> void:
	# 1) Real sculpted 3D Commercial Refrigerators along back-right wall
	var fridges := [
		["res://assets/kits/restaurant/fridge_A_decorated.gltf", Vector3(3.1, 0.0, -6.4), Vector3(0.0, 0.0, 0.0), Vector3(1.25, 1.25, 1.25)],
		["res://assets/kits/restaurant/fridge_B.gltf", Vector3(4.9, 0.0, -6.4), Vector3(0.0, 0.0, 0.0), Vector3(1.25, 1.25, 1.25)],
		["res://assets/kits/restaurant/fridge_A_decorated.gltf", Vector3(6.6, 0.0, -6.4), Vector3(0.0, 0.0, 0.0), Vector3(1.25, 1.25, 1.25)],
	]
	for fr in fridges:
		_spawn_prop(self, str(fr[0]), fr[1] as Vector3, fr[2] as Vector3, fr[3] as Vector3)

	# 2) Fresh Produce & Bakery Display Island (real sculpted 3D table + produce crates!)
	_spawn_prop(self, "res://assets/kits/restaurant/kitchentable_A_large.gltf", Vector3(-3.8, 0.0, 2.2), Vector3(0.0, 90.0, 0.0), Vector3(1.2, 1.0, 1.2))
	_spawn_prop(self, "res://assets/kits/restaurant/crate_tomatoes.gltf", Vector3(-4.0, 0.92, 1.55), Vector3(0.0, 12.0, 0.0), Vector3(0.50, 0.50, 0.50))
	_spawn_prop(self, "res://assets/kits/restaurant/crate_carrots.gltf", Vector3(-4.0, 0.92, 2.25), Vector3(0.0, -8.0, 0.0), Vector3(0.50, 0.50, 0.50))
	_spawn_prop(self, "res://assets/kits/restaurant/crate_lettuce.gltf", Vector3(-4.0, 0.92, 2.95), Vector3(0.0, 6.0, 0.0), Vector3(0.50, 0.50, 0.50))
	_spawn_prop(self, "res://assets/kits/restaurant/crate_buns.gltf", Vector3(-3.45, 0.92, 1.90), Vector3(0.0, 0.0, 0.0), Vector3(0.48, 0.48, 0.48))

	# 3) Interactive 3D Prize Wheel & Arcade Corner (left wall — tap HAND on wheel to spin!)
	var wheel_body := StaticBody3D.new()
	wheel_body.name = "PrizeWheel3D"
	wheel_body.position = Vector3(-6.7, 0.0, 2.6)
	wheel_body.add_to_group("interactable")
	wheel_body.set_meta("interact_kind", "prize_wheel")
	add_child(wheel_body)
	var wcs := CollisionShape3D.new()
	var wbx := BoxShape3D.new()
	wbx.size = Vector3(1.2, 2.2, 1.2)
	wcs.shape = wbx
	wcs.position = Vector3(0.0, 1.1, 0.0)
	wheel_body.add_child(wcs)
	_spawn_prop(wheel_body, "res://assets/kits/props/carnival-prize-wheel.glb", Vector3.ZERO, Vector3(0.0, 90.0, 0.0), Vector3(2.15, 2.15, 2.15))

	# Companion sculpted 3D retail arcade & capsule toy machines
	_spawn_prop(self, "res://assets/kits/props/capsule-toy-machine.glb", Vector3(-6.8, 0.0, 0.4), Vector3(0.0, 90.0, 0.0), Vector3(1.85, 1.85, 1.85))
	_spawn_prop(self, "res://assets/kits/props/arcade-cabinet.glb", Vector3(-6.8, 0.0, -1.4), Vector3(0.0, 90.0, 0.0), Vector3(1.95, 1.95, 1.95))

	# Entrance Shopping Baskets + Self-Checkout Kiosk
	_spawn_prop(self, "res://assets/kits/props/shopping-basket.glb", Vector3(-1.9, 0.0, 5.8), Vector3(0.0, 18.0, 0.0), Vector3(0.95, 0.95, 0.95))
	_spawn_prop(self, "res://assets/kits/props/shopping-basket.glb", Vector3(-1.9, 0.24, 5.8), Vector3(0.0, 10.0, 0.0), Vector3(0.95, 0.95, 0.95))
	_spawn_prop(self, "res://assets/kits/props/self-checkout-machine.glb", Vector3(6.8, 0.0, 2.8), Vector3(0.0, -90.0, 0.0), Vector3(1.15, 1.15, 1.15))


func _build_checkout_lanes() -> void:
	for lane_idx in range(2):
		var lx: float = 4.6 if lane_idx == 0 else 1.8
		var counter := StaticBody3D.new()
		counter.name = "CheckoutLane_%d" % (lane_idx + 1)
		counter.position = Vector3(lx, 0.0, 2.8)
		if lane_idx == 1:
			counter.add_to_group("interactable")
			counter.set_meta("interact_kind", "checkout")
		add_child(counter)

		var col := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(1.35, 1.1, 2.5)
		col.shape = sh
		col.position = Vector3(0.0, 0.55, 0.0)
		counter.add_child(col)

		PBRMaterialBank.add_contact_shadow(counter, 0.88, 1.45, 0.052)
		var model := _spawn_prop(counter, "res://assets/kits/props/checkout-counter.glb", Vector3.ZERO, Vector3(0.0, 90.0, 0.0), Vector3(2.45, 2.40, 2.45))
		if model == null:
			_add_box(counter, Vector3(1.18, 0.90, 2.45), Vector3(0.0, 0.45, 0.0), PBRMaterialBank.get_plaster_wall(Color(0.92, 0.93, 0.96)))

		if lane_idx == 1:
			_belt_items_lane2 = Node3D.new()
			_belt_items_lane2.position = Vector3(-0.14, 1.02, -0.15)
			counter.add_child(_belt_items_lane2)
			_spawn_prop(_belt_items_lane2, "res://assets/kits/props/cooking-oil-bottle.glb", Vector3(0.0, 0.0, -0.25), Vector3.ZERO, Vector3(0.55, 0.55, 0.55))
			_spawn_prop(_belt_items_lane2, "res://assets/kits/props/iced-coffee-frappe.glb", Vector3(0.06, 0.0, 0.14), Vector3.ZERO, Vector3(0.55, 0.55, 0.55))


func _build_storage_backroom() -> void:
	# Labeled STORAGE industrial pallet rack in back-left corner
	var rack := Node3D.new()
	rack.position = Vector3(-6.2, 0.0, -5.6)
	add_child(rack)
	var mat_steel := PBRMaterialBank.get_brushed_metal(Color(0.32, 0.38, 0.48), 0.72)
	var mat_card := PBRMaterialBank.get_cardboard()
	var mat_sign := _make_mat(Color(0.14, 0.22, 0.34), 0.50)

	# Steel uprights + 3 rack tiers
	for ux in [-1.1, 1.1]:
		for uz in [-0.45, 0.45]:
			_add_box(rack, Vector3(0.08, 2.6, 0.08), Vector3(ux, 1.3, uz), mat_steel)
	for ry in [0.35, 1.20, 2.05]:
		_add_box(rack, Vector3(2.3, 0.06, 0.96), Vector3(0.0, ry, 0.0), mat_steel)
		for bx in [-0.65, 0.0, 0.65]:
			_add_box(rack, Vector3(0.52, 0.38, 0.46), Vector3(bx, ry + 0.22, 0.0), mat_card)

	# "STORAGE" Signboard above rack
	_add_box(rack, Vector3(1.8, 0.36, 0.08), Vector3(0.0, 2.82, 0.42), mat_sign)
	var st_lbl := Label3D.new()
	st_lbl.text = "STORAGE"
	st_lbl.position = Vector3(0.0, 2.82, 0.48)
	st_lbl.font_size = 44
	st_lbl.pixel_size = 0.0055
	st_lbl.modulate = Color.WHITE
	rack.add_child(st_lbl)


func _build_outdoor_loading_bay() -> void:
	# Yellow-Striped Delivery Loading Bay (Schedule I style) + Street Dumpster outside store
	var mat_yel := _make_mat(Color(0.95, 0.78, 0.14), 0.65)
	var bay_z: float = 10.6
	var bay_x: float = -5.8
	# Border rectangle
	_add_box(self, Vector3(3.6, 0.02, 0.14), Vector3(bay_x, 0.02, bay_z - 1.3), mat_yel)
	_add_box(self, Vector3(3.6, 0.02, 0.14), Vector3(bay_x, 0.02, bay_z + 1.3), mat_yel)
	_add_box(self, Vector3(0.14, 0.02, 2.7), Vector3(bay_x - 1.8, 0.02, bay_z), mat_yel)
	_add_box(self, Vector3(0.14, 0.02, 2.7), Vector3(bay_x + 1.8, 0.02, bay_z), mat_yel)

	var bay_lbl := Label3D.new()
	bay_lbl.text = "DELIVERY BAY 1"
	bay_lbl.position = Vector3(bay_x, 0.05, bay_z)
	bay_lbl.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	bay_lbl.font_size = 44
	bay_lbl.pixel_size = 0.007
	bay_lbl.modulate = Color(0.96, 0.80, 0.18)
	add_child(bay_lbl)

	# Real Sculpted 3D Commercial Dumpster + Real 3D Streetscape
	var dump := StaticBody3D.new()
	dump.name = "Dumpster"
	dump.position = Vector3(6.6, 0.0, 10.4)
	dump.add_to_group("interactable")
	dump.set_meta("interact_kind", "dumpster")
	add_child(dump)
	var dcol := CollisionShape3D.new()
	var dbx := BoxShape3D.new()
	dbx.size = Vector3(1.6, 1.2, 1.2)
	dcol.shape = dbx
	dcol.position = Vector3(0.0, 0.6, 0.0)
	dump.add_child(dcol)
	_spawn_prop(dump, "res://assets/kits/city/dumpster.gltf", Vector3.ZERO, Vector3(0.0, 180.0, 0.0), Vector3(1.15, 1.15, 1.15))
	_spawn_prop(self, "res://assets/kits/props/basketball-arcade-machine.glb", Vector3(8.5, 0.0, 9.8), Vector3(0.0, -25.0, 0.0), Vector3(1.25, 1.25, 1.25))
	_spawn_prop(self, "res://assets/kits/props/hot-dog-stand.glb", Vector3(-9.2, 0.0, 10.5), Vector3(0.0, 22.0, 0.0), Vector3(1.18, 1.18, 1.18))
	_spawn_prop(self, "res://assets/kits/city/bench.gltf", Vector3(3.4, 0.0, 9.4), Vector3(0.0, 180.0, 0.0), Vector3(1.1, 1.1, 1.1))
	_spawn_prop(self, "res://assets/kits/city/streetlight.gltf", Vector3(9.6, 0.0, 11.4), Vector3(0.0, -90.0, 0.0), Vector3(1.2, 1.2, 1.2))
	_spawn_prop(self, "res://assets/kits/city/bush.gltf", Vector3(-8.4, 0.0, 8.0), Vector3.ZERO, Vector3(1.2, 1.2, 1.2))
	_spawn_prop(self, "res://assets/kits/city/bush.gltf", Vector3(8.2, 0.0, 8.0), Vector3.ZERO, Vector3(1.2, 1.2, 1.2))

	# --- v9.0 ENTERTAINMENT PROPS: Dumpster Basketball Hoop + Security Alarm Beacon ---
	# 1) Dumpster Trick-Shot Basketball Hoop (throw RigidBody3D crates for +$25 SWISH!)
	var pole_mat := PBRMaterialBank.get_brushed_metal(Color(0.22, 0.24, 0.28), 0.6)
	_add_box(dump, Vector3(0.10, 2.75, 0.10), Vector3(0.0, 1.38, -0.62), pole_mat)
	# White backboard with red shooter's square
	_add_box(dump, Vector3(1.25, 0.85, 0.06), Vector3(0.0, 2.55, -0.54), _make_mat(Color(0.95, 0.96, 0.98), 0.28))
	_add_box(dump, Vector3(0.46, 0.34, 0.07), Vector3(0.0, 2.42, -0.52), _make_mat(Color(0.88, 0.18, 0.16), 0.35, 0.0, 0.25))
	# Glowing Orange Basketball Rim (4 segments around the hoop opening)
	var rim_mat := _make_mat(Color(0.98, 0.42, 0.08), 0.30, 0.25, 0.35)
	_add_box(dump, Vector3(0.58, 0.05, 0.05), Vector3(0.0, 2.22, -0.02), rim_mat)
	_add_box(dump, Vector3(0.05, 0.05, 0.52), Vector3(-0.28, 2.22, -0.26), rim_mat)
	_add_box(dump, Vector3(0.05, 0.05, 0.52), Vector3(0.28, 2.22, -0.26), rim_mat)
	var hoop_lbl := Label3D.new()
	hoop_lbl.text = ""
	hoop_lbl.position = Vector3(0.0, 3.16, -0.50)
	hoop_lbl.font_size = 30
	hoop_lbl.pixel_size = 0.0045
	hoop_lbl.modulate = Color(1.0, 0.76, 0.18)
	hoop_lbl.outline_size = 8
	dump.add_child(hoop_lbl)

	# 2) Storefront Security Alarm Beacon (glows emerald normally, flashes red/blue during Shoplifter Chase!)
	_alarm_beacon_mat = _make_mat(Color(0.12, 0.82, 0.46), 0.22, 0.1, 0.8)
	_add_box(self, Vector3(0.28, 0.22, 0.28), Vector3(0.0, 3.05, 7.28), _alarm_beacon_mat)

	# --- v10.0 STREET CHAOS: Drivable Delivery Van + Street Stunt Ramp + Shady Bulk Broker ---
	# 1) Real 3D Drivable Delivery Van parked outside Delivery Bay 1
	delivery_van = DrivableDeliveryVan.new()
	delivery_van.position = Vector3(-4.2, 0.0, 14.5)
	delivery_van.rotation_degrees = Vector3(0.0, -90.0, 0.0)
	delivery_van.sfx_ref = sfx
	delivery_van.stunt_scored.connect(func(air_s: float, bonus: int):
		EconomyLedger.add_cash(bonus, "Delivery Van Stunt Jump")
		if sfx != null:
			sfx.play_sfx("combo")
		if entertainment != null:
			entertainment.event_banner.emit("🚀 STUNT JUMP! %.1fs AIRTIME!" % air_s, "+%s Delivery Van Stunt Bonus!" % EconomyLedger.format_money(bonus), Color(0.18, 0.88, 1.0))
			entertainment.register_action("stunt", 1200)
	)
	add_child(delivery_van)

	# 2) Street Stunt Ramp (sloped launch ramp down the road for Van Airtime stunts!)
	var ramp := StaticBody3D.new()
	ramp.name = "StreetStuntRamp"
	ramp.position = Vector3(8.5, 0.0, 14.5)
	add_child(ramp)
	var ramp_col := CollisionShape3D.new()
	var rbx := BoxShape3D.new()
	rbx.size = Vector3(4.6, 0.35, 3.6)
	ramp_col.shape = rbx
	ramp_col.position = Vector3(0.0, 0.55, 0.0)
	ramp_col.rotation_degrees = Vector3(0.0, 0.0, 15.0)
	ramp.add_child(ramp_col)
	_spawn_prop(ramp, "res://assets/kits/props/skateboard-pyramid-ramp.glb", Vector3(0.0, -0.35, 0.0), Vector3(0.0, 90.0, 0.0), Vector3(2.2, 1.35, 2.0))
	var rlbl := Label3D.new()
	rlbl.text = ""
	rlbl.position = Vector3(0.0, 2.35, 0.0)
	rlbl.font_size = 34
	rlbl.pixel_size = 0.005
	rlbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rlbl.modulate = Color(1.0, 0.82, 0.16)
	rlbl.outline_size = 8
	ramp.add_child(rlbl)

	# 3) Shady Street Bulk Broker NPC (Tap HAND to open Live Haggling Mini-Game!)
	var broker := HumanoidRig.create_humanoid("cashier", 13)
	broker.name = "ShadyBroker"
	broker.position = Vector3(-7.6, 0.0, 8.8)
	broker.rotation_degrees = Vector3(0.0, 35.0, 0.0)
	broker.set_emote("HAGGLE", Color(1.0, 0.82, 0.22))
	add_child(broker)
	var bsb := StaticBody3D.new()
	bsb.add_to_group("interactable")
	bsb.set_meta("interact_kind", "shady_broker")
	var bcs := CollisionShape3D.new()
	var bcap := CapsuleShape3D.new()
	bcap.radius = 0.55
	bcap.height = 1.85
	bcs.shape = bcap
	bcs.position = Vector3(0.0, 0.95, 0.0)
	bsb.add_child(bcs)
	broker.add_child(bsb)


func _spawn_uniformed_staff() -> void:
	# 1) Uniformed Cashier behind Lane 1 (white collared shirt, emerald apron, visor, gold name badge)
	_cashier_rig = HumanoidRig.create_humanoid("cashier", 2)
	_cashier_rig.position = Vector3(5.65, 0.0, 3.25)
	_cashier_rig.rotation_degrees = Vector3(0.0, -90.0, 0.0)
	_cashier_rig.is_scanning = true
	add_child(_cashier_rig)

	# 2) Uniformed High-Vis Restocker carrying a 3D cardboard box from Storage to shelves
	_restocker_rig = HumanoidRig.create_humanoid("restocker", 4)
	_restocker_rig.position = Vector3(-4.4, 0.0, -3.2)
	_restocker_rig.set_carrying_box(true)
	_restocker_rig.is_walking = true
	add_child(_restocker_rig)


func _spawn_customer(immediate: bool = false, preset_idx: int = 0) -> void:
	var rig := HumanoidRig.create_humanoid("customer", _next_cust_seed)
	_next_cust_seed += 1
	add_child(rig)

	var target_shelf: int = preset_idx % _shelves.size()
	var shelf_pos: Vector3 = (_shelves[target_shelf]["node"] as Node3D).position + Vector3(0.0, 0.0, 1.05)

	var state := "to_shelf"
	if immediate:
		if preset_idx == 0:
			# Already standing at Lane 1 being served by Cashier
			rig.position = Vector3(4.0, 0.0, 3.25)
			rig.rotation_degrees = Vector3(0.0, 90.0, 0.0)
			rig.set_carrying_bag(true)
			state = "at_lane1"
		elif preset_idx == 1:
			# Already standing at Lane 2 waiting for Player checkout!
			rig.position = Vector3(1.0, 0.0, 3.15)
			rig.rotation_degrees = Vector3(0.0, 90.0, 0.0)
			rig.set_emote("READY", Color(0.98, 0.86, 0.24))
			state = "at_lane2"
		elif preset_idx == 2:
			rig.position = shelf_pos + Vector3(0.3, 0.0, 0.2)
			rig.rotation_degrees = Vector3(0.0, 180.0, 0.0)
			rig.set_carrying_bag(true)
			state = "browsing"
		else:
			rig.position = Vector3(-1.8, 0.0, 1.2)
			rig.set_carrying_bag(true)
			state = "to_shelf"
	else:
		rig.position = Vector3(randf_range(-1.4, 1.4), 0.0, 8.8)

	var cust := {
		"rig": rig,
		"state": state,
		"shelf_idx": target_shelf,
		"target": shelf_pos,
		"timer": randf_range(2.0, 4.5),
		"basket": _generate_basket(),
	}
	_customers.append(cust)
	if state == "at_lane2":
		_lane2_queue.append(cust)


func _generate_basket() -> Array[Dictionary]:
	var b: Array[Dictionary] = []
	var n: int = randi_range(2, 4)
	for i in range(n):
		var s: Dictionary = _shelves[(i + randi()) % _shelves.size()]
		b.append({"name": str(s["product"]["name"]), "price_cents": int(s["price_cents"])})
	return b


func _process(delta: float) -> void:
	if TimeWeatherManager.is_paused:
		return
	_update_restocker(delta)
	_update_customers(delta)
	# Live conveyor belt item glide physics on Lane 2
	if _belt_items_lane2 != null:
		_belt_phase = fmod(_belt_phase + delta * 0.22, 1.0)
		_belt_items_lane2.position.z = lerpf(-0.45, 0.15, _belt_phase)
	# Update Store Science Engine (Thermodynamics, kWh, Elasticity, Star Rating)
	if science != null:
		var tot_c: int = 0
		var tot_m: int = 0
		var pr_sum: float = 0.0
		for s in _shelves:
			tot_c += int(s["count"])
			tot_m += int(s["max"])
			pr_sum += float(s["price_cents"]) / maxf(1.0, float(s["product"]["market_cents"]))
		var sr: float = float(tot_c) / maxf(1.0, float(tot_m))
		var apr: float = pr_sum / maxf(1.0, float(_shelves.size()))
		science.update_science(delta, sr, apr, _trash_spots.size(), _lane2_queue.size())
	_update_entertainment_events(delta)
	_update_party_mode(delta)
	var rush_mult: float = 2.4 if (entertainment != null and (entertainment.rush_hour_timer > 0.0 or entertainment.viral_boost_timer > 0.0)) else 1.0
	_spawn_timer += delta * rush_mult
	var spawn_interval: float = 9.0
	if science != null:
		spawn_interval = clampf(12.0 - science.store_rating * 1.1, 4.5, 11.0)
	if science != null and science.is_store_open and _spawn_timer > spawn_interval and _customers.size() < 7:
		_spawn_timer = 0.0
		_spawn_customer(false, _next_cust_seed)
	_trash_timer -= delta
	if _trash_timer <= 0.0 and _trash_spots.size() < 3:
		_trash_timer = 26.0
		_spawn_trash_spot()


func _update_restocker(delta: float) -> void:
	if _restocker_rig == null:
		return
	if _restocker_wait > 0.0:
		_restocker_wait -= delta
		_restocker_rig.is_walking = false
		return

	var target: Vector3 = _storage_point if _restocker_state == "to_storage" else ((_shelves[_restocker_target_shelf]["node"] as Node3D).position + Vector3(0.0, 0.0, 1.1))
	var diff: Vector3 = target - _restocker_rig.position
	diff.y = 0.0
	if diff.length() > 0.35:
		var dir: Vector3 = diff.normalized()
		_restocker_rig.position += dir * delta * 1.9
		_restocker_rig.look_at(_restocker_rig.position - dir, Vector3.UP)
		_restocker_rig.is_walking = true
	else:
		_restocker_rig.is_walking = false
		if _restocker_state == "to_storage":
			_restocker_rig.set_carrying_box(true)
			_restocker_rig.set_emote("RESTOCKER • CARRYING", Color(0.98, 0.88, 0.28))
			# Pick lowest stock shelf
			var best_i: int = 0
			var best_c: int = 999
			for i in range(_shelves.size()):
				if int(_shelves[i]["count"]) < best_c:
					best_c = int(_shelves[i]["count"])
					best_i = i
			_restocker_target_shelf = best_i
			_restocker_state = "to_shelf"
			_restocker_wait = 1.4
		else:
			_add_product_visual_to_shelf(_restocker_target_shelf)
			_add_product_visual_to_shelf(_restocker_target_shelf)
			_restocker_rig.set_carrying_box(false)
			_restocker_rig.set_emote("RESTOCKED +2 ✓", Color(0.32, 0.96, 0.64))
			_restocker_state = "to_storage"
			_restocker_wait = 2.0


func _update_customers(delta: float) -> void:
	for i in range(_customers.size() - 1, -1, -1):
		var c: Dictionary = _customers[i]
		var rig: HumanoidRig = c["rig"]
		var st: String = str(c["state"])

		if st == "to_shelf":
			var tgt: Vector3 = c["target"]
			var diff: Vector3 = tgt - rig.position
			diff.y = 0.0
			if diff.length() > 0.35:
				var dir: Vector3 = diff.normalized()
				rig.position += dir * delta * 1.65
				rig.look_at(rig.position - dir, Vector3.UP)
				rig.is_walking = true
			else:
				rig.is_walking = false
				c["state"] = "browsing"
				c["timer"] = 2.6
		elif st == "browsing":
			c["timer"] = float(c["timer"]) - delta
			if float(c["timer"]) <= 0.0:
				var s_idx: int = int(c["shelf_idx"])
				var s_ref: Dictionary = _shelves[s_idx]
				var dem_mult: float = StoreScienceEngine.compute_demand_multiplier(int(s_ref["price_cents"]), int(s_ref["product"]["market_cents"]))
				if randf() > clampf(dem_mult, 0.15, 1.0):
					rig.set_emote("TOO EXPENSIVE!", Color(0.98, 0.36, 0.28))
					c["state"] = "leaving"
					c["target"] = Vector3(0.0, 0.0, 11.0)
				elif _pop_product_from_shelf(s_idx):
					rig.set_carrying_bag(true)
					rig.set_emote("FAIR PRICE ✓" if dem_mult >= 0.95 else "PRICEY...", Color(0.32, 0.96, 0.64) if dem_mult >= 0.95 else Color(0.98, 0.78, 0.26))
					# Send to Lane 1 (Cashier) or Lane 2 (Player)
					if _lane2_queue.is_empty():
						c["state"] = "to_lane2"
						c["target"] = Vector3(1.0, 0.0, 3.15)
					else:
						c["state"] = "to_lane1"
						c["target"] = Vector3(4.0, 0.0, 3.25)
				else:
					rig.set_emote("OUT OF STOCK!", Color(0.98, 0.34, 0.34))
					c["state"] = "leaving"
					c["target"] = Vector3(0.0, 0.0, 11.0)
		elif st == "to_lane1" or st == "to_lane2":
			var tgt2: Vector3 = c["target"]
			var diff2: Vector3 = tgt2 - rig.position
			diff2.y = 0.0
			if diff2.length() > 0.35:
				var dir2: Vector3 = diff2.normalized()
				rig.position += dir2 * delta * 1.65
				rig.look_at(rig.position - dir2, Vector3.UP)
				rig.is_walking = true
			else:
				rig.is_walking = false
				rig.rotation_degrees = Vector3(0.0, 90.0, 0.0)
				if st == "to_lane1":
					c["state"] = "at_lane1"
					c["timer"] = 3.2
				else:
					c["state"] = "at_lane2"
					rig.set_emote("READY", Color(0.98, 0.86, 0.24))
					if not _lane2_queue.has(c):
						_lane2_queue.append(c)
		elif st == "at_lane1":
			c["timer"] = float(c["timer"]) - delta
			if float(c["timer"]) <= 0.0:
				var sale_cents: int = 0
				for it in c["basket"]:
					sale_cents += int(it["price_cents"])
				EconomyLedger.add_cash(sale_cents, "Cashier Lane 1 Sale")
				if _cashier_rig != null:
					_cashier_rig.set_emote("+$%.2f ✓" % (float(sale_cents) / 100.0), Color(0.32, 0.96, 0.64))
				rig.set_emote("THANKS!", Color(0.75, 0.95, 1.0))
				c["state"] = "leaving"
				c["target"] = Vector3(0.0, 0.0, 11.0)
		elif st == "leaving":
			var tgt3: Vector3 = c["target"]
			var diff3: Vector3 = tgt3 - rig.position
			diff3.y = 0.0
			if diff3.length() > 0.45:
				var dir3: Vector3 = diff3.normalized()
				rig.position += dir3 * delta * 1.75
				rig.look_at(rig.position - dir3, Vector3.UP)
				rig.is_walking = true
			else:
				rig.queue_free()
				_customers.remove_at(i)


func _spawn_trash_spot() -> void:
	var t := StaticBody3D.new()
	t.position = Vector3(randf_range(-3.0, 2.5), 0.06, randf_range(-0.5, 4.5))
	t.add_to_group("interactable")
	t.set_meta("interact_kind", "trash")
	add_child(t)
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.5, 0.25, 0.5)
	col.shape = sh
	t.add_child(col)
	_add_box(t, Vector3(0.22, 0.06, 0.28), Vector3.ZERO, _make_mat(Color(0.84, 0.78, 0.68), 0.90))
	_add_box(t, Vector3(0.10, 0.14, 0.10), Vector3(0.08, 0.04, 0.05), _make_mat(Color(0.88, 0.24, 0.22), 0.70))
	_trash_spots.append(t)


func order_and_drop_crate(units: int = 6, product_idx: int = 0) -> bool:
	var cost: int = units * 450
	if not EconomyLedger.spend_cash(cost, "Wholesale Delivery (%d units)" % units):
		return false
	var off := Vector3(randf_range(-1.1, 1.1), 0.0, randf_range(-0.6, 0.6))
	_spawn_curb_crate(_crate_spawn_point + off, units, product_idx)
	store_event.emit("Delivery arrived in BAY 1 (%d units)" % units)
	return true


func _spawn_curb_crate(pos: Vector3, units: int, product_idx: int = 0, throw_imp: Vector3 = Vector3.ZERO) -> void:
	var world_p: Vector3 = global_position + pos
	var rb: RigidBody3D = PhysicsPropManager.spawn_physics_crate(self, world_p, units, product_idx, throw_imp)
	while _crates.size() >= MAX_ACTIVE_CRATES:
		var old_c: Node3D = _crates.pop_front()
		if old_c != null and is_instance_valid(old_c):
			old_c.queue_free()
	_crates.append(rb)


func spawn_thrown_crate(world_pos: Vector3, impulse: Vector3, units: int) -> void:
	var rb: RigidBody3D = PhysicsPropManager.spawn_physics_crate(self, world_pos, units, 0, impulse)
	while _crates.size() >= MAX_ACTIVE_CRATES:
		var old_c: Node3D = _crates.pop_front()
		if old_c != null and is_instance_valid(old_c):
			old_c.queue_free()
	_crates.append(rb)


func _build_interactive_store_switches() -> void:
	# 1) Interactive Front-Door OPEN / CLOSED Flip Sign
	var sign_body := StaticBody3D.new()
	sign_body.name = "OpenClosedSign"
	sign_body.position = Vector3(-2.4, 2.05, 7.25)
	sign_body.add_to_group("interactable")
	sign_body.set_meta("interact_kind", "open_sign")
	add_child(sign_body)
	var sc := CollisionShape3D.new()
	var sb := BoxShape3D.new()
	sb.size = Vector3(0.95, 0.45, 0.20)
	sc.shape = sb
	sign_body.add_child(sc)
	_open_sign_mat = _make_mat(Color(0.08, 0.68, 0.36), 0.35, 0.0, 0.55)
	_add_box(sign_body, Vector3(0.90, 0.38, 0.06), Vector3.ZERO, _open_sign_mat)
	_open_sign_lbl = Label3D.new()
	_open_sign_lbl.text = "OPEN"
	_open_sign_lbl.position = Vector3(0.0, 0.0, 0.045)
	_open_sign_lbl.font_size = 44
	_open_sign_lbl.pixel_size = 0.005
	_open_sign_lbl.modulate = Color.WHITE
	sign_body.add_child(_open_sign_lbl)

	# 2) Interactive Wall Light Switch (saves real kWh utility cost!)
	var sw := StaticBody3D.new()
	sw.name = "LightSwitch"
	sw.position = Vector3(7.62, 1.45, 5.2)
	sw.add_to_group("interactable")
	sw.set_meta("interact_kind", "light_switch")
	add_child(sw)
	var swc := CollisionShape3D.new()
	var swb := BoxShape3D.new()
	swb.size = Vector3(0.25, 0.45, 0.35)
	swc.shape = swb
	sw.add_child(swc)
	_add_box(sw, Vector3(0.06, 0.24, 0.16), Vector3.ZERO, _make_mat(Color(0.92, 0.94, 0.96), 0.3))
	var sw_lbl := Label3D.new()
	sw_lbl.text = "LIGHTS"
	sw_lbl.position = Vector3(-0.05, 0.22, 0.0)
	sw_lbl.rotation_degrees = Vector3(0.0, -90.0, 0.0)
	sw_lbl.font_size = 24
	sw_lbl.pixel_size = 0.004
	sw.add_child(sw_lbl)


func interact_with(target: Node, player: Node) -> String:
	var kind: String = str(target.get_meta("interact_kind", ""))
	if kind == "crate":
		if player.held_crate_items > 0:
			return "Hands full — stock a shelf or drop box first."
		var u: int = int(target.get_meta("units", 6))
		player.pick_up_crate(u)
		_crates.erase(target)
		target.queue_free()
		return "Picked up wholesale crate (%d items)" % u
	elif kind == "shelf":
		var idx: int = int(target.get_meta("shelf_idx", 0))
		if player.held_crate_items > 0:
			if _add_product_visual_to_shelf(idx):
				player.consume_crate_item()
				ContractSystem.record_stock_progress(1)
				if entertainment != null:
					entertainment.register_action("stock", 300, self, (_shelves[idx]["node"] as Node3D).position + Vector3(0.0, 2.0, 0.0))
				return "Stocked %s (%d/%d)" % [str(_shelves[idx]["product"]["name"]), int(_shelves[idx]["count"]), int(_shelves[idx]["max"])]
			return "Shelf is full!"
		else:
			# Cycle price tier on shelf price tag (+10% -> +20% -> -10% -> MKT)
			var s: Dictionary = _shelves[idx]
			var mkt: int = int(s["product"]["market_cents"])
			var cur: int = int(s["price_cents"])
			var next_p: int = int(round(mkt * 1.1)) if cur == mkt else (int(round(mkt * 0.9)) if cur > mkt else mkt)
			s["price_cents"] = next_p
			(s["price_lbl"] as Label3D).text = "$%.2f" % (float(next_p) / 100.0)
			return "Updated %s tag to $%.2f" % [str(s["product"]["name"]), float(next_p) / 100.0]
	elif kind == "checkout":
		var basket: Array[Dictionary] = _generate_basket()
		if not _lane2_queue.is_empty():
			basket = _lane2_queue[0]["basket"]
		open_checkout_requested.emit(basket)
		return "Opening POS Register (Lane 2)..."
	elif kind == "trash":
		_trash_spots.erase(target)
		target.queue_free()
		EconomyLedger.add_cash(1500, "Store Cleanliness Bonus")
		if entertainment != null:
			entertainment.register_action("clean", 500, self, target.position + Vector3(0.0, 1.4, 0.0))
		return "Swept floor trash (+$15.00)"
	elif kind == "open_sign":
		if science != null:
			science.is_store_open = not science.is_store_open
			_open_sign_lbl.text = "OPEN" if science.is_store_open else "CLOSED"
			var col := Color(0.08, 0.68, 0.36) if science.is_store_open else Color(0.82, 0.18, 0.20)
			_open_sign_mat.albedo_color = col
			_open_sign_mat.emission = col
			return "Store is now " + _open_sign_lbl.text
	elif kind == "light_switch":
		if science != null:
			science.lights_on = not science.lights_on
			if _key_light != null:
				_key_light.visible = science.lights_on
			return "Store Lights " + ("ON (%.1f kW)" % science.power_kw if science.lights_on else "OFF (Saving kWh)")
	elif kind == "delivery_van":
		if delivery_van != null:
			return delivery_van.enter_vehicle(player)
		return "Van unavailable."
	elif kind == "prize_wheel":
		if entertainment != null:
			var sr: Dictionary = entertainment.spin_mystery_wheel(self)
			if sfx != null:
				sfx.play_sfx("combo")
			return str(sr.get("title", "Spun Prize Wheel!"))
		return "Prize Wheel"
	elif kind == "shady_broker":
		open_haggle_requested.emit()
		return "Haggling with Shady Broker..."
	elif kind == "shoplifter":
		return bust_active_shoplifter(false)
	elif kind == "dumpster":
		if player.held_crate_items > 0:
			player.drop_crate()
			return "Tossed box in dumpster."
		return "Street Dumpster (throw empty boxes here)"
	return ""


func complete_lane2_checkout(earned_cents: int) -> void:
	EconomyLedger.add_cash(earned_cents, "Player Checkout Lane 2")
	if entertainment != null:
		entertainment.register_action("checkout", 800, self, _lane2_pos + Vector3(0.0, 2.2, 0.0))
	if sfx != null:
		sfx.play_sfx("kaching")
	if not _lane2_queue.is_empty():
		var c: Dictionary = _lane2_queue.pop_front()
		var rig: HumanoidRig = c["rig"]
		rig.set_carrying_bag(true)
		rig.set_emote("+$%.2f ✓" % (float(earned_cents) / 100.0), Color(0.32, 0.96, 0.64))
		c["state"] = "leaving"
		c["target"] = Vector3(0.0, 0.0, 11.0)


func get_stocked_shelf_count() -> int:
	var n: int = 0
	for s in _shelves:
		if int(s["count"]) >= 6:
			n += 1
	return n


func spawn_shoplifter() -> void:
	if not _shoplifter.is_empty():
		return
	var rig := HumanoidRig.create_humanoid("customer", 99)
	rig.name = "ActiveShoplifter"
	rig.position = Vector3(-1.8, 0.0, 1.5)
	rig.set_carrying_bag(true)
	rig.set_emote("🚨 SHOPLIFTER! BUST ME!", Color(1.0, 0.24, 0.20))
	add_child(rig)

	# Add interactable tackle body so player can tap Hand OR throw a RigidBody3D crate to bust!
	var sb := StaticBody3D.new()
	sb.name = "ShoplifterHitbox"
	sb.add_to_group("interactable")
	sb.set_meta("interact_kind", "shoplifter")
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.55
	cap.height = 1.85
	cs.shape = cap
	cs.position = Vector3(0.0, 0.95, 0.0)
	sb.add_child(cs)
	rig.add_child(sb)

	_shoplifter = {
		"rig": rig,
		"stolen_cents": randi_range(6500, 11500),
		"speed": 2.35,
	}
	if entertainment != null:
		if sfx != null:
			sfx.play_sfx("siren")
		entertainment.event_banner.emit("🚨 SHOPLIFTER ALERT!", "Tap HAND or THROW A CRATE to bust before the street!", Color(0.96, 0.22, 0.20))


func bust_active_shoplifter(by_crate: bool = false) -> String:
	if _shoplifter.is_empty():
		return "No active shoplifter."
	var rig: HumanoidRig = _shoplifter["rig"] as HumanoidRig
	var pos: Vector3 = rig.position if (rig != null and is_instance_valid(rig)) else Vector3(0.0, 0.0, 6.0)
	if rig != null and is_instance_valid(rig):
		rig.queue_free()
	_shoplifter.clear()
	if science != null:
		science.store_rating = minf(5.0, science.store_rating + 0.2)
	if entertainment != null:
		entertainment.record_shoplifter_busted(by_crate, self, pos)
	if sfx != null:
		sfx.play_sfx("ko")
	return "🚨 BUSTED SHOPLIFTER! (+$90 Crate KO)" if by_crate else "🚨 BUSTED SHOPLIFTER! (+$75 Bonus)"


func spawn_vip_critic() -> void:
	if not _vip_critic.is_empty():
		return
	var rig := HumanoidRig.create_humanoid("customer", 77)
	rig.name = "VIPCritic"
	rig.position = Vector3(0.4, 0.0, 5.4)
	rig.set_carrying_bag(true)
	rig.set_emote("⭐ VIP FOOD CRITIC • 2x TIPS", Color(1.0, 0.86, 0.18))
	add_child(rig)
	_vip_critic = {
		"rig": rig,
		"timer": 40.0,
		"served": false,
	}
	if entertainment != null:
		entertainment.event_banner.emit("⭐ VIP FOOD CRITIC ARRIVED!", "Keep shelves stocked & serve fast for +$150 Viral Rush!", Color(1.0, 0.84, 0.18))


func _update_entertainment_events(delta: float) -> void:
	# 1) Periodic autonomous Shoplifter & VIP Critic spawns when store is OPEN
	if science != null and science.is_store_open:
		_shoplifter_cooldown -= delta
		if _shoplifter_cooldown <= 0.0 and _shoplifter.is_empty():
			_shoplifter_cooldown = randf_range(55.0, 85.0)
			spawn_shoplifter()
		_vip_cooldown -= delta
		if _vip_cooldown <= 0.0 and _vip_critic.is_empty():
			_vip_cooldown = randf_range(75.0, 110.0)
			spawn_vip_critic()

	# 2) Animate active Shoplifter sprinting toward street + flashing red/blue security beacon
	if not _shoplifter.is_empty():
		var rig: HumanoidRig = _shoplifter["rig"] as HumanoidRig
		if rig != null and is_instance_valid(rig):
			var exit_target := Vector3(0.2, 0.0, 13.5)
			var dir: Vector3 = exit_target - rig.position
			if dir.length() < 0.65:
				var lost: int = int(_shoplifter.get("stolen_cents", 7500))
				EconomyLedger.add_cash(-lost, "Shoplifter Escaped Loss")
				rig.queue_free()
				_shoplifter.clear()
				if entertainment != null:
					entertainment.event_banner.emit("😱 SHOPLIFTER ESCAPED!", "Lost %s in stolen snacks! Catch them next time!" % EconomyLedger.format_money(lost), Color(0.92, 0.36, 0.18))
			else:
				rig.position += dir.normalized() * float(_shoplifter["speed"]) * delta
				rig.look_at(to_global(exit_target), Vector3.UP)
				rig.rotate_y(PI)
		_alarm_phase += delta * 9.0
		if _alarm_beacon_mat != null:
			var is_red: bool = sin(_alarm_phase) > 0.0
			var c := Color(1.0, 0.12, 0.12) if is_red else Color(0.12, 0.45, 1.0)
			_alarm_beacon_mat.albedo_color = c
			_alarm_beacon_mat.emission = c
			_alarm_beacon_mat.emission_energy_multiplier = 2.8
	elif _alarm_beacon_mat != null:
		_alarm_beacon_mat.albedo_color = Color(0.12, 0.82, 0.46)
		_alarm_beacon_mat.emission = Color(0.12, 0.82, 0.46)
		_alarm_beacon_mat.emission_energy_multiplier = 0.7

	# 3) Animate VIP Food Critic strolling and awarding Viral 5★ Bonus when store looks great
	if not _vip_critic.is_empty():
		var vrig: HumanoidRig = _vip_critic["rig"] as HumanoidRig
		if vrig != null and is_instance_valid(vrig):
			_vip_critic["timer"] = float(_vip_critic["timer"]) - delta
			var inspect_pos := Vector3(-1.2, 0.0, 2.2)
			var vdir: Vector3 = inspect_pos - vrig.position
			if vdir.length() > 0.4:
				vrig.position += vdir.normalized() * 1.15 * delta
			if float(_vip_critic["timer"]) <= 34.0 and not bool(_vip_critic["served"]):
				_vip_critic["served"] = true
				if science != null and science.store_rating >= 4.0 and entertainment != null:
					entertainment.record_vip_impressed(self, vrig.position)
					vrig.set_emote("⭐⭐⭐⭐⭐ VIRAL HIT!", Color(1.0, 0.86, 0.20))
			if float(_vip_critic["timer"]) <= 0.0:
				vrig.queue_free()
				_vip_critic.clear()

	# 4) Physics Crate Trick-Shot & Shoplifter Crate-KO Collision Detection!
	for i in range(_crates.size() - 1, -1, -1):
		var cr: Node3D = _crates[i]
		if cr == null or not is_instance_valid(cr):
			_crates.remove_at(i)
			continue
		if cr is RigidBody3D:
			var rb := cr as RigidBody3D
			# Check Shoplifter Crate KO!
			if not _shoplifter.is_empty() and rb.linear_velocity.length() > 1.2:
				var srig: HumanoidRig = _shoplifter["rig"] as HumanoidRig
				if srig != null and is_instance_valid(srig) and cr.position.distance_to(srig.position + Vector3(0.0, 1.0, 0.0)) < 1.35:
					bust_active_shoplifter(true)
			# Check Dumpster Basketball Trick Shot!
			if not bool(cr.get_meta("scored_hoop", false)) and cr.position.distance_to(_hoop_world_pos) < 1.35:
				cr.set_meta("scored_hoop", true)
				if entertainment != null:
					entertainment.record_trick_shot(self, _hoop_world_pos)


func toggle_party_mode() -> bool:
	party_mode = not party_mode
	if entertainment != null:
		if party_mode:
			entertainment.event_banner.emit("🎉 NEON PARTY MODE ON!", "Store lights pumping! Vibes at 100%!", Color(0.95, 0.28, 0.92))
			if sfx != null:
				sfx.play_sfx("combo")
		else:
			entertainment.event_banner.emit("PARTY MODE OFF", "Store lighting returned to normal.", Color(0.75, 0.85, 0.95))
	if not party_mode:
		if _key_light != null:
			_key_light.light_color = Color(1.0, 0.97, 0.91)
		if _fascia_mat_ref != null:
			_fascia_mat_ref.albedo_color = Color(0.14, 0.64, 0.40)
			_fascia_mat_ref.emission_enabled = false
	return party_mode


func _update_party_mode(delta: float) -> void:
	if not party_mode:
		return
	_party_phase += delta * 2.4
	var col := Color.from_hsv(fmod(_party_phase * 0.25, 1.0), 0.78, 1.0)
	if _key_light != null:
		_key_light.light_color = col
	if _fascia_mat_ref != null:
		_fascia_mat_ref.albedo_color = col
		_fascia_mat_ref.emission_enabled = true
		_fascia_mat_ref.emission = col
		_fascia_mat_ref.emission_energy_multiplier = 1.4


func deliver_haggle_crates(count: int) -> void:
	for i in range(count):
		_spawn_curb_crate(Vector3(-6.2 + float(i) * 0.85, 0.35, 10.6), 6, i % 4)
	if sfx != null:
		sfx.play_sfx("kaching")


func _exit_tree() -> void:
	PBRMaterialBank.clear_cache()
