extends Node3D
## Fully playable architectural corner supermarket:
## - Glass storefront + animated sliding entrance doors
## - 4 clean shelving gondolas (real 3D products + clickable price tags + live aim highlight)
## - 2 properly scaled wall coolers + Store PC desk + 2 clean checkout counters
## - Sidewalk Delivery Zone + physical boxes + Trash Bin + 3D Objective Beacon
## - Zero-clipping Customer & Hired Staff AI (strict corridor & queue waypoints)

signal open_register_requested(customer_data: Dictionary)
signal open_price_editor_requested(product_id: String)
signal open_computer_requested()

const SHOPPER_MODELS: Array[String] = [
	"res://assets/kits/props/low-poly-hoodie-character.glb",
	"res://assets/kits/props/low-poly-farmer-character.glb",
	"res://assets/kits/props/low-poly-beach-character.glb",
	"res://assets/kits/props/low-poly-businessman-character.glb",
]

var shelves: Array[Dictionary] = []
var delivery_boxes: Array[Dictionary] = []
var customers: Array[Dictionary] = []
var lane1_queue: Array[Dictionary] = []
var lane2_queue: Array[Dictionary] = []

var _door_left: MeshInstance3D
var _door_right: MeshInstance3D
var _door_open_t: float = 0.0
var _sign_label: Label3D
var _sign_mat: StandardMaterial3D
var _beacon: Node3D
var _beacon_target_key: String = "delivery"
var _beacon_time: float = 0.0

var _cashier_npc: Node3D = null
var _cashier_timer: float = 0.0
var _restocker_npc: Node3D = null
var _restocker_timer: float = 0.0
var _spawn_timer: float = 2.0

var _highlight_box: MeshInstance3D
var _player_ref: Node3D = null

# World-space anchor positions (store center x=0, front wall z=-2.0, back wall z=-15.0)
const DOOR_POS := Vector3(0.0, 0.0, -2.0)
const DELIVERY_ANCHOR := Vector3(-4.6, 0.14, 0.65)
const TRASH_POS := Vector3(5.6, 0.14, 0.65)
const PC_POS := Vector3(-5.6, 0.14, -13.4)
const DOOR_SIGN_POS := Vector3(2.2, 1.55, -1.85)
const LANE1_POS := Vector3(3.1, 0.14, -5.0)
const LANE2_POS := Vector3(5.5, 0.14, -5.0)

func _ready() -> void:
	_build_architecture()
	_build_shelves()
	_build_wall_coolers()
	_build_checkout_lanes()
	_build_computer_desk()
	_build_delivery_zone_and_trash()
	_build_door_sign()
	_build_highlight_and_beacon()

	GameState.price_updated.connect(_on_price_updated)
	GameState.quest_changed.connect(_on_quest_changed)
	GameState.upgrade_purchased.connect(_on_upgrade_purchased)
	GameState.clock_changed.connect(_on_clock_changed)

	# Starter Day 1 delivery boxes waiting right outside the door
	spawn_delivery_box("milk")
	spawn_delivery_box("cereal")

func set_player_ref(p: Node3D) -> void:
	_player_ref = p

func _make_mat(col: Color, rough: float = 0.75, metal: float = 0.0, emit: Color = Color.BLACK, emit_e: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_e
	return m

func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, add_col: bool = false, interact_meta: Dictionary = {}) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	if add_col or not interact_meta.is_empty():
		var sb := StaticBody3D.new()
		sb.position = pos
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = sz
		cs.shape = sh
		sb.add_child(cs)
		if not interact_meta.is_empty():
			sb.set_meta("owner_store", self)
			for k in interact_meta.keys():
				sb.set_meta(k, interact_meta[k])
		parent.add_child(sb)
	return mi

func _place_model_scaled(parent: Node3D, res_path: String, target_h: float, pos: Vector3, rot_y_deg: float = 0.0) -> Node3D:
	var inst: Node3D = KitLibrary.instantiate_path(res_path)
	if inst == null:
		return null
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	parent.add_child(holder)
	holder.add_child(inst)
	var aabb := _get_aabb(inst)
	if aabb.size.y > 0.01:
		var s: float = target_h / aabb.size.y
		inst.scale = Vector3(s, s, s)
		inst.position.y = -aabb.position.y * s
	return holder

func _get_aabb(node: Node3D) -> AABB:
	var box := AABB()
	var first := true
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D and cur.mesh != null:
			var b: AABB = cur.get_aabb()
			var xf: Transform3D = cur.transform
			for dx in [0.0, b.size.x]:
				for dy in [0.0, b.size.y]:
					for dz in [0.0, b.size.z]:
						var c: Vector3 = xf * (b.position + Vector3(dx, dy, dz))
						if first:
							box = AABB(c, Vector3.ZERO)
							first = false
						else:
							box = box.expand(c)
		for ch in cur.get_children():
			stack.append(ch)
	return box

func _build_architecture() -> void:
	var floor_mat := _make_mat(Color(0.86, 0.83, 0.77), 0.55)
	var wall_upper := _make_mat(Color(0.95, 0.93, 0.88), 0.85)
	var wall_dado := _make_mat(Color(0.18, 0.30, 0.28), 0.65)
	var ext_brick := _make_mat(Color(0.74, 0.42, 0.32), 0.88)
	var frame_dark := _make_mat(Color(0.14, 0.16, 0.19), 0.45, 0.4)
	var roof_mat := _make_mat(Color(0.24, 0.26, 0.30), 0.9)
	var ceil_mat := _make_mat(Color(0.94, 0.95, 0.96), 0.9)
	var led_mat := _make_mat(Color(1.0, 0.99, 0.95), 0.2, 0.0, Color(1.0, 0.98, 0.90), 1.6)
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.72, 0.88, 0.96, 0.24)
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.roughness = 0.08
	glass_mat.metallic = 0.2

	# Warm tiled interior floor (x: -7.5..7.5, z: -15.0..-2.0, top at y=0.14)
	_add_box(self, Vector3(15.2, 0.16, 13.2), Vector3(0.0, 0.06, -8.5), floor_mat, true)
	# Subtle floor tile grid lines for crisp depth perception
	var grout_mat := _make_mat(Color(0.75, 0.72, 0.66), 0.8)
	for gx in range(-6, 7, 2):
		_add_box(self, Vector3(0.03, 0.005, 12.8), Vector3(float(gx), 0.142, -8.5), grout_mat)
	for gz in range(-14, -2, 2):
		_add_box(self, Vector3(14.8, 0.005, 0.03), Vector3(0.0, 0.142, float(gz)), grout_mat)

	# Back wall (z=-15.0), Left wall (x=-7.5), Right wall (x=+7.5)
	_add_box(self, Vector3(15.4, 3.8, 0.3), Vector3(0.0, 2.0, -15.0), wall_upper, true)
	_add_box(self, Vector3(15.0, 1.15, 0.06), Vector3(0.0, 0.72, -14.83), wall_dado)
	_add_box(self, Vector3(0.3, 3.8, 13.2), Vector3(-7.5, 2.0, -8.5), wall_upper, true)
	_add_box(self, Vector3(0.06, 1.15, 13.0), Vector3(-7.33, 0.72, -8.5), wall_dado)
	_add_box(self, Vector3(0.3, 3.8, 13.2), Vector3(7.5, 2.0, -8.5), wall_upper, true)
	_add_box(self, Vector3(0.06, 1.15, 13.0), Vector3(7.33, 0.72, -8.5), wall_dado)

	# Exterior brick facade cladding on sides & upper parapet
	_add_box(self, Vector3(15.8, 0.35, 13.8), Vector3(0.0, 4.05, -8.5), roof_mat, true)
	_add_box(self, Vector3(15.4, 0.08, 13.0), Vector3(0.0, 3.86, -8.5), ceil_mat)
	_add_box(self, Vector3(15.8, 1.1, 0.4), Vector3(0.0, 4.6, -1.8), ext_brick)

	# Front glass storefront with 2.8m wide center entrance (x = -1.4..1.4)
	_add_box(self, Vector3(5.8, 0.7, 0.25), Vector3(-4.6, 0.48, -2.0), ext_brick, true)
	_add_box(self, Vector3(5.8, 0.7, 0.25), Vector3(4.6, 0.48, -2.0), ext_brick, true)
	_add_box(self, Vector3(5.6, 2.6, 0.08), Vector3(-4.6, 2.15, -2.0), glass_mat, true)
	_add_box(self, Vector3(5.6, 2.6, 0.08), Vector3(4.6, 2.15, -2.0), glass_mat, true)
	# Aluminum mullions & entrance header
	for mx in [-7.4, -4.6, -1.65, 1.65, 4.6, 7.4]:
		_add_box(self, Vector3(0.14, 3.7, 0.22), Vector3(mx, 2.0, -2.0), frame_dark)
	_add_box(self, Vector3(3.4, 0.55, 0.24), Vector3(0.0, 3.55, -2.0), frame_dark)

	# Animated sliding glass entrance doors
	_door_left = _add_box(self, Vector3(1.5, 2.95, 0.07), Vector3(-0.78, 1.62, -2.0), glass_mat)
	_door_right = _add_box(self, Vector3(1.5, 2.95, 0.07), Vector3(0.78, 1.62, -2.0), glass_mat)
	# Door handle strips
	_add_box(_door_left, Vector3(0.06, 0.7, 0.10), Vector3(0.60, -0.1, 0.0), frame_dark)
	_add_box(_door_right, Vector3(0.06, 0.7, 0.10), Vector3(-0.60, -0.1, 0.0), frame_dark)

	# Clean emerald & white awning + crisp "EMPIRE MARKET" exterior sign
	var awning_mat := _make_mat(Color(0.08, 0.48, 0.34), 0.55)
	_add_box(self, Vector3(15.6, 0.82, 0.65), Vector3(0.0, 4.08, -1.62), awning_mat)
	var title_3d := Label3D.new()
	title_3d.text = "EMPIRE MARKET"
	title_3d.font_size = 76
	title_3d.pixel_size = 0.0085
	title_3d.modulate = Color(1.0, 0.99, 0.92)
	title_3d.outline_size = 10
	title_3d.outline_modulate = Color(0.04, 0.16, 0.12)
	title_3d.position = Vector3(0.0, 4.10, -1.27)
	add_child(title_3d)

	# Recessed ceiling LED light panels + 2 warm OmniLights for bright, inviting interior
	for lx in [-3.8, 0.0, 3.8]:
		for lz in [-5.2, -9.2, -12.8]:
			_add_box(self, Vector3(1.5, 0.06, 0.45), Vector3(lx, 3.80, lz), led_mat)
	for pos in [Vector3(-2.6, 3.4, -8.5), Vector3(3.2, 3.4, -8.5)]:
		var ol := OmniLight3D.new()
		ol.position = pos
		ol.light_color = Color(1.0, 0.97, 0.90)
		ol.light_energy = 1.45
		ol.omni_range = 13.0
		ol.shadow_enabled = false
		add_child(ol)

func _build_shelves() -> void:
	# 4 cleanly spaced shelving gondolas with wide walkable aisles (zero crowding)
	var specs: Array[Dictionary] = [
		{"pos": Vector3(-4.2, 0.14, -6.2), "pid": "milk", "rot": 0.0},
		{"pos": Vector3(-4.2, 0.14, -10.2), "pid": "cereal", "rot": 0.0},
		{"pos": Vector3(-0.6, 0.14, -6.2), "pid": "bread", "rot": 0.0},
		{"pos": Vector3(-0.6, 0.14, -10.2), "pid": "coffee", "rot": 0.0},
	]
	var metal_mat := _make_mat(Color(0.22, 0.25, 0.30), 0.42, 0.55)
	var board_mat := _make_mat(Color(0.92, 0.93, 0.95), 0.55)
	var tag_mat := _make_mat(Color(0.98, 0.82, 0.18), 0.45)

	for idx in range(specs.size()):
		var sp: Dictionary = specs[idx]
		var pid: String = sp["pid"]
		var prod: Dictionary = GameState.get_product(pid)
		var root := Node3D.new()
		root.position = sp["pos"]
		root.rotation_degrees = Vector3(0.0, float(sp["rot"]), 0.0)
		add_child(root)

		# Sleek modern supermarket gondola (2.4m wide x 1.75m tall x 0.72m deep)
		_add_box(root, Vector3(2.4, 0.14, 0.74), Vector3(0.0, 0.07, 0.0), metal_mat, true)
		_add_box(root, Vector3(2.4, 1.75, 0.06), Vector3(0.0, 0.88, -0.32), metal_mat)
		_add_box(root, Vector3(0.08, 1.75, 0.72), Vector3(-1.18, 0.88, 0.0), metal_mat)
		_add_box(root, Vector3(0.08, 1.75, 0.72), Vector3(1.18, 0.88, 0.0), metal_mat)
		for ty in [0.55, 1.05, 1.55]:
			_add_box(root, Vector3(2.32, 0.05, 0.64), Vector3(0.0, ty, 0.02), board_mat)

		# Interactive Shelf Body (for stocking!)
		var sb := StaticBody3D.new()
		sb.position = Vector3(0.0, 0.9, 0.0)
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(2.45, 1.8, 0.82)
		cs.shape = sh
		sb.add_child(cs)
		sb.set_meta("owner_store", self)
		sb.set_meta("interact_type", "shelf")
		sb.set_meta("shelf_index", idx)
		root.add_child(sb)

		# Clickable Yellow Price Tag right on the front lip of tier 2
		var tag_mesh := _add_box(root, Vector3(0.46, 0.16, 0.05), Vector3(0.0, 1.05, 0.36), tag_mat, false, {
			"interact_type": "price_tag", "shelf_index": idx, "product_id": pid
		})
		var price_lbl := Label3D.new()
		price_lbl.text = "$%.2f" % float(prod["player_price"])
		price_lbl.font_size = 38
		price_lbl.pixel_size = 0.0032
		price_lbl.modulate = Color(0.08, 0.10, 0.12)
		price_lbl.position = Vector3(0.0, 0.0, 0.032)
		tag_mesh.add_child(price_lbl)

		var name_lbl := Label3D.new()
		name_lbl.text = str(prod["name"]).to_upper()
		name_lbl.font_size = 28
		name_lbl.pixel_size = 0.0034
		name_lbl.modulate = Color(0.95, 0.97, 1.0)
		name_lbl.outline_size = 6
		name_lbl.outline_modulate = Color(0.08, 0.12, 0.16)
		name_lbl.position = Vector3(0.0, 1.88, 0.0)
		root.add_child(name_lbl)

		var items_holder := Node3D.new()
		root.add_child(items_holder)

		shelves.append({
			"index": idx,
			"root": root,
			"product_id": pid,
			"stock": 0,
			"capacity": 12,
			"items_holder": items_holder,
			"price_lbl": price_lbl,
			"name_lbl": name_lbl,
			"shop_spot": Vector3(sp["pos"].x, 0.14, sp["pos"].z + 1.05),
		})
		# Start Bread & Coffee with 4 units each so store looks alive immediately, Milk & Cereal empty for Day 1 stocking quest!
		if pid == "bread" or pid == "coffee":
			for _u in range(4):
				_add_visual_item_to_shelf(shelves[idx])

func _add_visual_item_to_shelf(shelf: Dictionary) -> void:
	if int(shelf["stock"]) >= int(shelf["capacity"]):
		return
	var slot: int = int(shelf["stock"])
	shelf["stock"] = slot + 1
	var row: int = slot / 4
	var col: int = slot % 4
	var y_levels: Array[float] = [0.58, 1.08, 1.58]
	var local_pos := Vector3(-0.78 + float(col) * 0.52, y_levels[row % 3], 0.06)
	var prod: Dictionary = GameState.get_product(str(shelf["product_id"]))
	var holder: Node3D = shelf["items_holder"]

	var visual := _place_model_scaled(holder, str(prod["model"]), 0.30, local_pos, 0.0)
	if visual == null:
		var m := _make_mat(prod["color"], 0.45)
		visual = _add_box(holder, Vector3(0.24, 0.28, 0.20), local_pos + Vector3(0, 0.14, 0), m)
	visual.name = "Item_%d" % slot

func _remove_visual_item_from_shelf(shelf: Dictionary) -> bool:
	var st: int = int(shelf["stock"])
	if st <= 0:
		return false
	shelf["stock"] = st - 1
	var holder: Node3D = shelf["items_holder"]
	if holder.get_child_count() > 0:
		holder.get_child(holder.get_child_count() - 1).queue_free()
	return true

func _build_wall_coolers() -> void:
	# 2 properly proportioned glass-door supermarket coolers flush against the back wall (z=-14.3)
	var body_mat := _make_mat(Color(0.18, 0.22, 0.28), 0.4, 0.3)
	var trim_mat := _make_mat(Color(0.88, 0.92, 0.96), 0.35, 0.4)
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.68, 0.90, 1.0, 0.28)
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.roughness = 0.06
	var glow_mat := _make_mat(Color(0.86, 0.96, 1.0), 0.3, 0.0, Color(0.65, 0.88, 1.0), 0.9)

	for cx in [-1.5, 1.5]:
		var cooler := Node3D.new()
		cooler.position = Vector3(cx, 0.14, -14.35)
		add_child(cooler)
		_add_box(cooler, Vector3(2.2, 2.15, 0.78), Vector3(0.0, 1.075, 0.0), body_mat, true)
		_add_box(cooler, Vector3(2.0, 1.65, 0.05), Vector3(0.0, 1.05, 0.38), glow_mat)
		_add_box(cooler, Vector3(2.05, 1.72, 0.06), Vector3(0.0, 1.05, 0.41), glass_mat)
		_add_box(cooler, Vector3(0.08, 1.72, 0.08), Vector3(0.0, 1.05, 0.42), trim_mat)

func _build_checkout_lanes() -> void:
	var counter_mat := _make_mat(Color(0.20, 0.24, 0.30), 0.45, 0.25)
	var belt_mat := _make_mat(Color(0.11, 0.12, 0.14), 0.72)
	var trim_mat := _make_mat(Color(0.14, 0.76, 0.48), 0.35)
	var screen_mat := _make_mat(Color(0.18, 0.62, 0.92), 0.2, 0.0, Color(0.14, 0.56, 0.88), 1.1)

	for lane_idx in [1, 2]:
		var pos: Vector3 = LANE1_POS if lane_idx == 1 else LANE2_POS
		var lane := Node3D.new()
		lane.position = pos
		add_child(lane)

		# Sleek L-shaped checkout counter (1.05m wide x 0.90m tall x 2.1m long)
		_add_box(lane, Vector3(1.05, 0.90, 2.10), Vector3(0.0, 0.45, 0.0), counter_mat, true)
		# Conveyor belt on customer half (z = -0.95..+0.25)
		_add_box(lane, Vector3(0.64, 0.04, 1.25), Vector3(0.0, 0.92, -0.35), belt_mat)
		# Emerald accent stripe
		_add_box(lane, Vector3(1.08, 0.09, 2.12), Vector3(0.0, 0.14, 0.0), trim_mat)
		# POS Monitor & Barcode Scanner at cashier end (z = +0.55)
		_add_box(lane, Vector3(0.42, 0.32, 0.08), Vector3(0.22, 1.15, 0.52), screen_mat)
		_add_box(lane, Vector3(0.08, 0.24, 0.08), Vector3(0.22, 0.98, 0.52), counter_mat)
		# Red scanner glass strip
		_add_box(lane, Vector3(0.26, 0.02, 0.22), Vector3(-0.18, 0.92, 0.38), _make_mat(Color(0.95, 0.18, 0.18), 0.1, 0.0, Color(0.95, 0.15, 0.15), 1.4))

		# Lane number sign
		var l_lbl := Label3D.new()
		l_lbl.text = "LANE %d" % lane_idx
		l_lbl.font_size = 34
		l_lbl.pixel_size = 0.0038
		l_lbl.modulate = Color(0.92, 0.98, 0.95)
		l_lbl.position = Vector3(0.0, 1.65, 0.52)
		lane.add_child(l_lbl)

		if lane_idx == 1:
			# Interactive Register trigger zone on Lane 1
			var sb := StaticBody3D.new()
			sb.position = Vector3(0.0, 1.1, 0.45)
			var cs := CollisionShape3D.new()
			var sh := BoxShape3D.new()
			sh.size = Vector3(1.3, 1.2, 1.2)
			cs.shape = sh
			sb.add_child(cs)
			sb.set_meta("owner_store", self)
			sb.set_meta("interact_type", "register")
			lane.add_child(sb)

func _build_computer_desk() -> void:
	var desk_mat := _make_mat(Color(0.46, 0.32, 0.20), 0.65)
	var body_mat := _make_mat(Color(0.14, 0.16, 0.20), 0.4)
	var scr_mat := _make_mat(Color(0.16, 0.72, 0.52), 0.15, 0.0, Color(0.14, 0.68, 0.48), 1.2)

	var desk := Node3D.new()
	desk.position = PC_POS
	add_child(desk)
	_add_box(desk, Vector3(1.5, 0.78, 0.78), Vector3(0.0, 0.39, 0.0), desk_mat, true)
	_add_box(desk, Vector3(0.72, 0.46, 0.06), Vector3(0.0, 1.12, -0.10), body_mat)
	_add_box(desk, Vector3(0.66, 0.40, 0.07), Vector3(0.0, 1.12, -0.09), scr_mat)
	_add_box(desk, Vector3(0.46, 0.04, 0.20), Vector3(0.0, 0.80, 0.16), body_mat)

	var pc_lbl := Label3D.new()
	pc_lbl.text = "MARKET OS PC"
	pc_lbl.font_size = 30
	pc_lbl.pixel_size = 0.0034
	pc_lbl.modulate = Color(0.95, 1.0, 0.96)
	pc_lbl.position = Vector3(0.0, 1.56, 0.0)
	desk.add_child(pc_lbl)

	var sb := StaticBody3D.new()
	sb.position = Vector3(0.0, 1.0, 0.0)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(1.5, 1.3, 0.9)
	cs.shape = sh
	sb.add_child(cs)
	sb.set_meta("owner_store", self)
	sb.set_meta("interact_type", "computer")
	desk.add_child(sb)

func _build_delivery_zone_and_trash() -> void:
	# Clean painted yellow delivery pad on the sidewalk
	var pad_mat := _make_mat(Color(0.94, 0.76, 0.18), 0.75)
	_add_box(self, Vector3(2.8, 0.015, 0.10), DELIVERY_ANCHOR + Vector3(0, 0.005, -0.95), pad_mat)
	_add_box(self, Vector3(2.8, 0.015, 0.10), DELIVERY_ANCHOR + Vector3(0, 0.005, 0.95), pad_mat)
	_add_box(self, Vector3(0.10, 0.015, 1.9), DELIVERY_ANCHOR + Vector3(-1.35, 0.005, 0.0), pad_mat)
	_add_box(self, Vector3(0.10, 0.015, 1.9), DELIVERY_ANCHOR + Vector3(1.35, 0.005, 0.0), pad_mat)

	# Sidewalk Trash Bin (for empty cardboard boxes!)
	var bin := _place_model_scaled(self, "res://assets/kits/city/dumpster.gltf", 1.15, TRASH_POS, 0.0)
	if bin == null:
		_add_box(self, Vector3(1.1, 1.0, 0.8), TRASH_POS + Vector3(0, 0.5, 0), _make_mat(Color(0.18, 0.44, 0.28), 0.7), true)
	var sb := StaticBody3D.new()
	sb.position = TRASH_POS + Vector3(0.0, 0.6, 0.0)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(1.4, 1.3, 1.1)
	cs.shape = sh
	sb.add_child(cs)
	sb.set_meta("owner_store", self)
	sb.set_meta("interact_type", "trash")
	add_child(sb)

func _build_door_sign() -> void:
	_sign_mat = _make_mat(Color(0.84, 0.22, 0.22), 0.35, 0.0, Color(0.84, 0.18, 0.18), 0.75)
	var board := _add_box(self, Vector3(0.72, 0.36, 0.08), DOOR_SIGN_POS, _sign_mat, false, {
		"interact_type": "door_sign"
	})
	_sign_label = Label3D.new()
	_sign_label.text = "CLOSED"
	_sign_label.font_size = 44
	_sign_label.pixel_size = 0.004
	_sign_label.modulate = Color.WHITE
	_sign_label.position = Vector3(0.0, 0.0, 0.05)
	board.add_child(_sign_label)

func _build_highlight_and_beacon() -> void:
	_highlight_box = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(2.5, 1.85, 0.88)
	_highlight_box.mesh = bm
	var hm := StandardMaterial3D.new()
	hm.albedo_color = Color(0.18, 0.92, 0.55, 0.22)
	hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hm.emission_enabled = true
	hm.emission = Color(0.18, 0.92, 0.55)
	hm.emission_energy_multiplier = 0.8
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_highlight_box.material_override = hm
	_highlight_box.visible = false
	add_child(_highlight_box)

	# Glowing pulsing 3D objective beacon diamond
	_beacon = Node3D.new()
	var dm := MeshInstance3D.new()
	var pris := CylinderMesh.new()
	pris.top_radius = 0.0
	pris.bottom_radius = 0.24
	pris.height = 0.48
	dm.mesh = pris
	dm.rotation_degrees.x = 180.0
	dm.material_override = _make_mat(Color(1.0, 0.82, 0.22), 0.2, 0.0, Color(1.0, 0.82, 0.18), 2.0)
	_beacon.add_child(dm)
	add_child(_beacon)
	_update_beacon_position()

func spawn_delivery_box(product_id: String) -> void:
	var prod: Dictionary = GameState.get_product(product_id)
	var idx: int = delivery_boxes.size()
	var col: int = idx % 3
	var row: int = idx / 3
	var pos: Vector3 = DELIVERY_ANCHOR + Vector3(-0.75 + float(col) * 0.75, 0.0, -0.45 + float(row) * 0.70)

	var root := Node3D.new()
	root.position = pos
	add_child(root)

	var card_mat := _make_mat(Color(0.72, 0.54, 0.34), 0.82)
	var stripe_mat := _make_mat(prod["accent"], 0.5)
	_add_box(root, Vector3(0.56, 0.40, 0.44), Vector3(0.0, 0.20, 0.0), card_mat, true)
	_add_box(root, Vector3(0.57, 0.08, 0.45), Vector3(0.0, 0.22, 0.0), stripe_mat)

	var lbl := Label3D.new()
	lbl.text = "%s
(%dx)" % [str(prod["name"]), int(prod["box_qty"])]
	lbl.font_size = 24
	lbl.pixel_size = 0.0032
	lbl.modulate = Color.WHITE
	lbl.outline_size = 6
	lbl.outline_modulate = Color(0.12, 0.08, 0.04)
	lbl.position = Vector3(0.0, 0.54, 0.0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	root.add_child(lbl)

	var sb := StaticBody3D.new()
	sb.position = Vector3(0.0, 0.24, 0.0)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.68, 0.56, 0.56)
	cs.shape = sh
	sb.add_child(cs)
	sb.set_meta("owner_store", self)
	sb.set_meta("interact_type", "delivery_box")
	sb.set_meta("box_root", root)
	root.add_child(sb)

	delivery_boxes.append({
		"root": root, "product_id": product_id, "qty": int(prod["box_qty"])
	})

func get_prompt_for_target(target: Node, player: Node) -> Dictionary:
	var itype: String = str(target.get_meta("interact_type", ""))
	var held_pid: String = str(player.held_product_id)
	var held_qty: int = int(player.held_qty)

	match itype:
		"delivery_box":
			var box_root: Node = target.get_meta("box_root")
			for b in delivery_boxes:
				if b["root"] == box_root:
					var p: Dictionary = GameState.get_product(str(b["product_id"]))
					if held_pid != "":
						return {"label": "Hands Full — Drop or Stock Box First", "btn": "FULL", "enabled": false}
					return {"label": "%s Box (%dx)" % [p["name"], b["qty"]], "btn": "GRAB", "enabled": true}
		"shelf":
			var sidx: int = int(target.get_meta("shelf_index", 0))
			var sh: Dictionary = shelves[sidx]
			var p: Dictionary = GameState.get_product(str(sh["product_id"]))
			_show_highlight(sh["root"].global_position + Vector3(0, 0.9, 0), Vector3(2.48, 1.82, 0.84))
			if held_pid != "" and held_qty > 0:
				if int(sh["stock"]) >= int(sh["capacity"]):
					return {"label": "%s Shelf Full (%d/%d)" % [p["name"], sh["stock"], sh["capacity"]], "btn": "FULL", "enabled": false}
				return {"label": "Stock %s (%d/%d)" % [GameState.get_product(held_pid)["name"], sh["stock"], sh["capacity"]], "btn": "STOCK", "enabled": true}
			return {"label": "%s Shelf (%d/%d) — Grab a Box to Stock" % [p["name"], sh["stock"], sh["capacity"]], "btn": "INFO", "enabled": false}
		"price_tag":
			var pid: String = str(target.get_meta("product_id", "milk"))
			var p: Dictionary = GameState.get_product(pid)
			return {"label": "Set Price: %s ($%.2f)" % [p["name"], p["player_price"]], "btn": "PRICE", "enabled": true}
		"door_sign":
			if GameState.is_store_open:
				return {"label": "Store is OPEN — Flip to Close", "btn": "CLOSE", "enabled": true}
			return {"label": "Store is CLOSED — Flip to OPEN!", "btn": "OPEN", "enabled": true}
		"register":
			if lane1_queue.is_empty():
				return {"label": "Lane 1 Register (Waiting for Customer)", "btn": "WAIT", "enabled": false}
			var front: Dictionary = lane1_queue[0]
			if not bool(front.get("at_counter", false)):
				return {"label": "Customer Walking to Belt...", "btn": "WAIT", "enabled": false}
			return {"label": "Checkout Customer (%d items)" % front["basket"].size(), "btn": "SCAN", "enabled": true}
		"computer":
			return {"label": "Market OS Computer (Order Stock & Staff)", "btn": "PC", "enabled": true}
		"trash":
			if held_pid != "" and held_qty == 0:
				return {"label": "Recycle Empty Box (+$2.00)", "btn": "TRASH", "enabled": true}
			elif held_pid != "":
				return {"label": "Empty Box First Before Trashing", "btn": "HOLD", "enabled": false}
			return {"label": "Recycling Dumpster", "btn": "BIN", "enabled": false}
	return {"label": "", "btn": "", "enabled": false}

func clear_highlight() -> void:
	if _highlight_box != null:
		_highlight_box.visible = false

func _show_highlight(world_pos: Vector3, sz: Vector3) -> void:
	_highlight_box.global_position = world_pos
	(_highlight_box.mesh as BoxMesh).size = sz
	_highlight_box.visible = true

func handle_interact(target: Node, player: Node) -> void:
	var itype: String = str(target.get_meta("interact_type", ""))
	match itype:
		"delivery_box":
			if str(player.held_product_id) != "":
				return
			var box_root: Node = target.get_meta("box_root")
			for i in range(delivery_boxes.size()):
				if delivery_boxes[i]["root"] == box_root:
					var b: Dictionary = delivery_boxes[i]
					player.pick_up_box(str(b["product_id"]), int(b["qty"]))
					delivery_boxes.remove_at(i)
					box_root.queue_free()
					SFXEngine.play("pickup")
					GameState.notify_box_picked_up()
					return
		"shelf":
			var sidx: int = int(target.get_meta("shelf_index", 0))
			var sh: Dictionary = shelves[sidx]
			if str(player.held_product_id) != "" and int(player.held_qty) > 0:
				if int(sh["stock"]) < int(sh["capacity"]):
					# If shelf was empty, reassign it to the held product!
					if int(sh["stock"]) == 0 and str(sh["product_id"]) != str(player.held_product_id):
						sh["product_id"] = str(player.held_product_id)
						var np: Dictionary = GameState.get_product(str(sh["product_id"]))
						(sh["name_lbl"] as Label3D).text = str(np["name"]).to_upper()
						(sh["price_lbl"] as Label3D).text = "$%.2f" % float(np["player_price"])
					_add_visual_item_to_shelf(sh)
					player.consume_one_unit()
					SFXEngine.play("pop")
					GameState.notify_item_stocked()
		"price_tag":
			open_price_editor_requested.emit(str(target.get_meta("product_id", "milk")))
		"door_sign":
			GameState.set_store_open(not GameState.is_store_open)
		"register":
			if not lane1_queue.is_empty() and bool(lane1_queue[0].get("at_counter", false)):
				open_register_requested.emit(lane1_queue[0])
		"computer":
			open_computer_requested.emit()
		"trash":
			if str(player.held_product_id) != "" and int(player.held_qty) == 0:
				player.discard_box()
				SFXEngine.play("trash")
				GameState.add_cash(2.0, true)
				GameState.toast_emitted.emit("Box Recycled", "+$2.00 Clean Store Bonus!", UITheme.COL_EMERALD)

func complete_front_customer_checkout(sale_total: float) -> void:
	if lane1_queue.is_empty():
		return
	var c: Dictionary = lane1_queue.pop_front()
	var count: int = c["basket"].size()
	c["state"] = "exit"
	c["at_counter"] = false
	c["target"] = Vector3(0.0, 0.14, -1.2)
	SFXEngine.play("kaching")
	GameState.notify_checkout_completed(sale_total, count)
	_realign_queue(lane1_queue, LANE1_POS)

func _realign_queue(q: Array[Dictionary], lane_pos: Vector3) -> void:
	for i in range(q.size()):
		# Strict non-overlapping queue spots strictly IN FRONT of the counter (-Z side, 1.35m clear!)
		q[i]["target"] = Vector3(lane_pos.x, 0.14, lane_pos.z - 1.45 - float(i) * 1.25)

func _on_price_updated(pid: String, new_p: float) -> void:
	for sh in shelves:
		if str(sh["product_id"]) == pid:
			(sh["price_lbl"] as Label3D).text = "$%.2f" % new_p

func _on_clock_changed(_d: int, _h: int, _m: int, is_open: bool) -> void:
	if _sign_label != null:
		_sign_label.text = "OPEN" if is_open else "CLOSED"
		var col := Color(0.12, 0.72, 0.42) if is_open else Color(0.84, 0.22, 0.22)
		_sign_mat.albedo_color = col
		_sign_mat.emission = col

func _on_quest_changed(_txt: String, target_key: String) -> void:
	_beacon_target_key = target_key
	_update_beacon_position()

func _update_beacon_position() -> void:
	if _beacon == null:
		return
	if _beacon_target_key.is_empty():
		_beacon.visible = false
		return
	_beacon.visible = true
	match _beacon_target_key:
		"delivery":
			_beacon.position = DELIVERY_ANCHOR + Vector3(0.0, 1.4, 0.0)
		"shelf":
			_beacon.position = shelves[0]["root"].position + Vector3(0.0, 2.55, 0.0)
		"door_sign":
			_beacon.position = DOOR_SIGN_POS + Vector3(0.0, 0.75, 0.0)
		"register":
			_beacon.position = LANE1_POS + Vector3(0.0, 2.25, 0.4)
		"computer":
			_beacon.position = PC_POS + Vector3(0.0, 2.15, 0.0)
		_:
			_beacon.visible = false

func _on_upgrade_purchased(uid: String) -> void:
	if uid == "cashier" and _cashier_npc == null:
		# Stand cleanly BEHIND Lane 2 (+Z side at z = -3.65, facing -Z toward shoppers)
		_cashier_npc = _place_model_scaled(self, "res://assets/kits/props/low-poly-businessman-character.glb", 1.72, LANE2_POS + Vector3(0.0, 0.0, 1.35), 180.0)
	elif uid == "restocker" and _restocker_npc == null:
		_restocker_npc = _place_model_scaled(self, "res://assets/kits/props/low-poly-hoodie-character.glb", 1.70, Vector3(-6.0, 0.14, -8.0), 90.0)

func _process(delta: float) -> void:
	# Animate beacon bob
	if _beacon != null and _beacon.visible:
		_beacon_time += delta
		_beacon.rotation.y += delta * 2.2
		_beacon.get_child(0).position.y = sin(_beacon_time * 4.0) * 0.14

	# Animate automatic sliding glass front doors
	var someone_near_door := false
	if _player_ref != null and _player_ref.global_position.distance_to(DOOR_POS) < 3.0:
		someone_near_door = true
	if not someone_near_door:
		for c in customers:
			if (c["node"] as Node3D).position.distance_to(DOOR_POS) < 2.6:
				someone_near_door = true
				break
	_door_open_t = move_toward(_door_open_t, 1.0 if someone_near_door else 0.0, delta * 3.2)
	_door_left.position.x = lerpf(-0.78, -2.05, _door_open_t)
	_door_right.position.x = lerpf(0.78, 2.05, _door_open_t)

	if GameState.is_paused:
		return

	# Spawn shoppers when store is OPEN and shelves have stock
	if GameState.is_store_open and customers.size() < 4 + GameState.store_level:
		_spawn_timer -= delta
		if _spawn_timer <= 0.0:
			_spawn_timer = maxf(3.2, 6.5 - float(GameState.store_level) * 0.5)
			if _any_shelf_has_stock():
				_spawn_customer()

	_update_customers(delta)
	_update_hired_staff(delta)

func _any_shelf_has_stock() -> bool:
	for sh in shelves:
		if int(sh["stock"]) > 0:
			return true
	return false

func _spawn_customer() -> void:
	var model_path: String = SHOPPER_MODELS[randi() % SHOPPER_MODELS.size()]
	var side_x: float = -12.0 if (randi() % 2 == 0) else 12.0
	var npc := _place_model_scaled(self, model_path, 1.70, Vector3(side_x, 0.14, 1.6), 0.0)
	if npc == null:
		return
	# Pick 1-2 stocked shelves to visit
	var stocked: Array[Dictionary] = []
	for sh in shelves:
		if int(sh["stock"]) > 0:
			stocked.append(sh)
	if stocked.is_empty():
		npc.queue_free()
		return
	var target_shelf: Dictionary = stocked[randi() % stocked.size()]
	customers.append({
		"node": npc,
		"state": "enter_door",
		"target": Vector3(0.0, 0.14, -2.8),
		"shelf": target_shelf,
		"basket": [],
		"wait_timer": 0.0,
		"at_counter": false,
		"lane": 1,
		"bob_t": randf() * 6.0,
	})

func _update_customers(delta: float) -> void:
	var to_remove: Array[int] = []
	for i in range(customers.size()):
		var c: Dictionary = customers[i]
		var n: Node3D = c["node"]
		var tgt: Vector3 = c["target"]
		var diff: Vector3 = tgt - n.position
		diff.y = 0.0
		var dist: float = diff.length()
		if dist > 0.14:
			var step: Vector3 = diff.normalized() * minf(dist, 2.35 * delta)
			n.position += step
			var target_yaw: float = atan2(diff.x, diff.z)
			n.rotation.y = lerp_angle(n.rotation.y, target_yaw, delta * 8.0)
			c["bob_t"] = float(c["bob_t"]) + delta * 9.0
			n.position.y = 0.14 + absf(sin(float(c["bob_t"]))) * 0.04
			continue
		n.position.y = 0.14

		match str(c["state"]):
			"enter_door":
				c["state"] = "to_shelf"
				c["target"] = (c["shelf"] as Dictionary)["shop_spot"]
			"to_shelf":
				c["wait_timer"] = float(c["wait_timer"]) + delta
				if float(c["wait_timer"]) >= 1.1:
					c["wait_timer"] = 0.0
					var sh: Dictionary = c["shelf"]
					var pid: String = str(sh["product_id"])
					var fair: Dictionary = GameState.get_price_fairness(pid)
					var want: int = mini(int(sh["stock"]), 1 + (randi() % 3))
					if randf() <= float(fair["buy_chance"]) and want > 0:
						for _k in range(want):
							if _remove_visual_item_from_shelf(sh):
								c["basket"].append(pid)
					if c["basket"].is_empty():
						c["state"] = "exit"
						c["target"] = Vector3(0.0, 0.14, -1.2)
					else:
						# Route to Lane 2 if AI Cashier is hired & shorter queue, else Lane 1
						var use_lane2: bool = GameState.upgrades["cashier"]["owned"] and lane2_queue.size() <= lane1_queue.size()
						c["lane"] = 2 if use_lane2 else 1
						c["state"] = "to_queue"
						if use_lane2:
							lane2_queue.append(c)
							_realign_queue(lane2_queue, LANE2_POS)
						else:
							lane1_queue.append(c)
							_realign_queue(lane1_queue, LANE1_POS)
			"to_queue":
				# Face the checkout counter (+Z) cleanly without ever touching the counter mesh
				n.rotation.y = lerp_angle(n.rotation.y, 0.0, delta * 8.0)
				c["at_counter"] = true
			"exit":
				c["state"] = "leave_street"
				c["target"] = Vector3(14.0 if (i % 2 == 0) else -14.0, 0.14, 1.8)
			"leave_street":
				to_remove.append(i)

	for idx in range(to_remove.size() - 1, -1, -1):
		var ci: int = to_remove[idx]
		(customers[ci]["node"] as Node3D).queue_free()
		customers.remove_at(ci)

func _update_hired_staff(delta: float) -> void:
	# Hired AI Cashier processes Lane 2 automatically
	if GameState.upgrades["cashier"]["owned"] and not lane2_queue.is_empty():
		var front: Dictionary = lane2_queue[0]
		if bool(front.get("at_counter", false)):
			_cashier_timer += delta
			if _cashier_timer >= 2.4:
				_cashier_timer = 0.0
				lane2_queue.pop_front()
				var total: float = 0.0
				for pid in front["basket"]:
					total += float(GameState.get_product(str(pid))["player_price"])
				front["state"] = "exit"
				front["at_counter"] = false
				front["target"] = Vector3(0.0, 0.14, -1.2)
				SFXEngine.play("kaching")
				GameState.notify_checkout_completed(total, front["basket"].size())
				_realign_queue(lane2_queue, LANE2_POS)

	# Hired AI Restocker moves curb delivery boxes onto shelves automatically
	if GameState.upgrades["restocker"]["owned"] and not delivery_boxes.is_empty():
		_restocker_timer += delta
		if _restocker_timer >= 3.5:
			_restocker_timer = 0.0
			var box: Dictionary = delivery_boxes[0]
			var pid: String = str(box["product_id"])
			for sh in shelves:
				if (str(sh["product_id"]) == pid or int(sh["stock"]) == 0) and int(sh["stock"]) < int(sh["capacity"]):
					if int(sh["stock"]) == 0:
						sh["product_id"] = pid
						var np: Dictionary = GameState.get_product(pid)
						(sh["name_lbl"] as Label3D).text = str(np["name"]).to_upper()
						(sh["price_lbl"] as Label3D).text = "$%.2f" % float(np["player_price"])
					_add_visual_item_to_shelf(sh)
					box["qty"] = int(box["qty"]) - 1
					if int(box["qty"]) <= 0:
						(box["root"] as Node3D).queue_free()
						delivery_boxes.remove_at(0)
					break
