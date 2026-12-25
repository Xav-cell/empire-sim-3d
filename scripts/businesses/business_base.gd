class_name BusinessBase
extends Node3D
## Base controller for all 16 distinct businesses: real 3D KayKit storefronts,
## glowing neon/emissive status signage, interactive front-desk terminals,
## 5-tier physical expansion, wholesale pallets, NHPP demand, and Lv1-Lv5 workers.

signal state_updated(biz_id: String, summary: Dictionary)
signal manage_requested(biz_id: String)

@export var biz_id: String = "supermarket"
@export var base_lambda_per_hour: float = 18.0
@export var wholesale_unit_cost_cents: int = 450
@export var market_retail_cents: int = 800

var _accum_customer_timer: float = 0.0
var _accum_worker_timer: float = 0.0
var _model_root: Node3D
var _sign_label: Label3D
var _status_label: Label3D
var _neon_bar: MeshInstance3D
var _terminal_body: StaticBody3D
var _last_tier_built: int = -1

func _ready() -> void:
	_build_3d_property()
	_refresh_visuals()
	EconomyLedger.business_unlocked.connect(_on_biz_event)
	EconomyLedger.business_changed.connect(_on_biz_event)

func _on_biz_event(changed_id: String) -> void:
	if changed_id == biz_id:
		_refresh_visuals()

func get_state() -> Dictionary:
	return EconomyLedger.owned_businesses.get(biz_id, {})

func _process(delta: float) -> void:
	var st: Dictionary = get_state()
	if st.is_empty():
		return

	var tier: int = int(st.get("tier", 1))
	var rep: float = float(st.get("reputation", 2.4))
	var stock: int = int(st.get("stock_units", 0))
	var markup: float = float(st.get("markup_ratio", 1.07))
	var workers: Array = st.get("workers", [])

	var arrival_rate_per_hour: float = NPCSimMath.compute_arrival_rate(
		base_lambda_per_hour * float(tier),
		1.35,
		rep,
		1.0,
		TimeWeatherManager.get_weather_foot_traffic_multiplier(),
		TimeWeatherManager.get_hour_float()
	)
	var arrivals_per_real_sec: float = arrival_rate_per_hour / 60.0
	_accum_customer_timer += delta * arrivals_per_real_sec

	if _accum_customer_timer >= 1.0:
		_accum_customer_timer -= 1.0
		if stock > 0:
			var p_buy: float = NPCSimMath.compute_purchase_probability(markup)
			if randf() <= p_buy:
				var sale_cents: int = int(round(float(market_retail_cents) * markup))
				st["stock_units"] = stock - 1
				st["reputation"] = minf(5.0, rep + 0.005)
				EconomyLedger.add_cash(sale_cents, "Sale: " + biz_id)
				state_updated.emit(biz_id, st)
				_refresh_status_label()
		else:
			st["reputation"] = maxf(0.5, rep - 0.01)

	if not workers.is_empty():
		var avg_lvl_mult: float = 0.0
		for w in workers:
			avg_lvl_mult += NPCSimMath.get_worker_level_multiplier(int(w.get("level", 1)))
		avg_lvl_mult /= float(workers.size())
		var throughput: float = NPCSimMath.compute_team_throughput(workers.size(), 0.25 * avg_lvl_mult, tier)
		_accum_worker_timer += delta * throughput
		if _accum_worker_timer >= 1.0:
			_accum_worker_timer -= 1.0
			if int(st["stock_units"]) < int(st["max_stock"]):
				if EconomyLedger.spend_cash(wholesale_unit_cost_cents, "Auto-Restock"):
					st["stock_units"] = int(st["stock_units"]) + 1
					state_updated.emit(biz_id, st)
					_refresh_status_label()

func order_wholesale_pallet(units: int = 24) -> bool:
	var st: Dictionary = get_state()
	if st.is_empty():
		return false
	var max_s: int = int(st.get("max_stock", 80))
	var cur_s: int = int(st.get("stock_units", 0))
	var room: int = maxi(0, max_s - cur_s)
	var to_buy: int = mini(units, room)
	if to_buy <= 0:
		return false
	var total_cost: int = to_buy * wholesale_unit_cost_cents
	if not EconomyLedger.spend_cash(total_cost, "Wholesale Pallet (%d units)" % to_buy):
		return false
	st["stock_units"] = cur_s + to_buy
	RadioAudioManager.play_sfx("pallet_drop")
	state_updated.emit(biz_id, st)
	_refresh_status_label()
	return true

func expand_building_tier() -> bool:
	var st: Dictionary = get_state()
	if st.is_empty():
		return false
	var tier: int = int(st.get("tier", 1))
	if tier >= 5:
		return false
	var upgrade_cost: int = 450000 * tier
	if not EconomyLedger.spend_cash(upgrade_cost, "Expand %s to Tier %d" % [biz_id, tier + 1]):
		return false
	st["tier"] = tier + 1
	st["max_stock"] = int(st.get("max_stock", 80)) + 60
	_refresh_visuals()
	EconomyLedger.business_changed.emit(biz_id)
	state_updated.emit(biz_id, st)
	return true

func _build_3d_property() -> void:
	var entry: Dictionary = EconomyLedger.get_catalog_entry(biz_id)
	var biome_id: String = str(entry.get("biome", "downtown"))
	var bdata: Dictionary = BiomeRegistry.BIOMES.get(biome_id, BiomeRegistry.BIOMES["downtown"])
	var accent: Color = bdata.get("accent_color", Color(0.2, 0.7, 0.9))

	# PBR Concrete / Asphalt Lot Pad
	var pad: MeshInstance3D = MeshInstance3D.new()
	var pm: BoxMesh = BoxMesh.new()
	pm.size = Vector3(16.0, 0.25, 16.0)
	pad.mesh = pm
	pad.position = Vector3(0.0, 0.125, 0.0)
	pad.material_override = KitLibrary.build_pbr_material(biome_id, Color(0.28, 0.30, 0.34), 4.0, 0)
	add_child(pad)

	_model_root = Node3D.new()
	_model_root.name = "ModelRoot"
	add_child(_model_root)

	# Glowing Neon Fascia Strip
	_neon_bar = MeshInstance3D.new()
	var nbm: BoxMesh = BoxMesh.new()
	nbm.size = Vector3(10.5, 0.38, 0.3)
	_neon_bar.mesh = nbm
	_neon_bar.position = Vector3(0.0, 6.2, 6.2)
	var nmat: StandardMaterial3D = StandardMaterial3D.new()
	nmat.albedo_color = accent
	nmat.emission_enabled = true
	nmat.emission = accent
	nmat.emission_energy_multiplier = 2.6
	_neon_bar.material_override = nmat
	add_child(_neon_bar)

	# Business Title Sign
	_sign_label = Label3D.new()
	_sign_label.text = str(entry.get("name", biz_id)).to_upper()
	_sign_label.font_size = 44
	_sign_label.modulate = Color(0.98, 0.99, 1.0)
	_sign_label.outline_size = 10
	_sign_label.outline_modulate = Color(0.05, 0.07, 0.11)
	_sign_label.position = Vector3(0.0, 7.2, 6.35)
	add_child(_sign_label)

	# Live Status / Price Label
	_status_label = Label3D.new()
	_status_label.font_size = 32
	_status_label.outline_size = 8
	_status_label.position = Vector3(0.0, 5.4, 6.35)
	add_child(_status_label)

	# Interactive 3D Front-Desk / Property Terminal
	_terminal_body = StaticBody3D.new()
	_terminal_body.name = "PropertyTerminal"
	_terminal_body.position = Vector3(0.0, 0.9, 7.2)
	_terminal_body.add_to_group("interactable")
	_terminal_body.set_meta("owner_business", self)
	add_child(_terminal_body)

	var tcol: CollisionShape3D = CollisionShape3D.new()
	var ts: BoxShape3D = BoxShape3D.new()
	ts.size = Vector3(1.6, 1.8, 1.0)
	tcol.shape = ts
	_terminal_body.add_child(tcol)

	var kiosk: MeshInstance3D = MeshInstance3D.new()
	var km: BoxMesh = BoxMesh.new()
	km.size = Vector3(1.2, 1.65, 0.55)
	kiosk.mesh = km
	var kmat: StandardMaterial3D = StandardMaterial3D.new()
	kmat.albedo_color = Color(0.10, 0.14, 0.20)
	kmat.metallic = 0.6
	kmat.roughness = 0.3
	kiosk.material_override = kmat
	_terminal_body.add_child(kiosk)

	var screen: MeshInstance3D = MeshInstance3D.new()
	var sm: BoxMesh = BoxMesh.new()
	sm.size = Vector3(0.95, 0.65, 0.08)
	screen.mesh = sm
	screen.position = Vector3(0.0, 0.25, 0.28)
	var smat: StandardMaterial3D = StandardMaterial3D.new()
	smat.albedo_color = accent
	smat.emission_enabled = true
	smat.emission = accent
	smat.emission_energy_multiplier = 2.0
	screen.material_override = smat
	_terminal_body.add_child(screen)

	# Streetlamp beside entrance
	var lamp: Node3D = KitLibrary.instantiate_matching("props", "streetlight")
	if lamp != null:
		lamp.position = Vector3(6.8, 0.2, 6.8)
		lamp.scale = Vector3(2.4, 2.4, 2.4)
		add_child(lamp)

func _refresh_visuals() -> void:
	var st: Dictionary = get_state()
	var tier: int = int(st.get("tier", 1)) if not st.is_empty() else 1
	if tier != _last_tier_built:
		_last_tier_built = tier
		for c in _model_root.get_children():
			c.queue_free()

		var seed_v: int = abs(biz_id.hash())
		var main_bldg: Node3D = KitLibrary.instantiate_random("buildings", seed_v)
		if main_bldg != null:
			var s: float = 3.2 + float(tier - 1) * 0.45
			main_bldg.scale = Vector3(s, s * (1.0 + float(tier - 1) * 0.14), s)
			main_bldg.position = Vector3(0.0, 0.25, -0.5)
			_model_root.add_child(main_bldg)

		# Add side annex / parked car / crates for Tier 2+
		if tier >= 2:
			var annex: Node3D = KitLibrary.instantiate_random("buildings", seed_v + 3)
			if annex != null:
				annex.scale = Vector3(2.0, 2.0, 2.0)
				annex.position = Vector3(-5.5, 0.25, -1.5)
				_model_root.add_child(annex)
		if tier >= 3:
			var car: Node3D = KitLibrary.instantiate_random("cars", seed_v + 7)
			if car != null:
				car.scale = Vector3(2.2, 2.2, 2.2)
				car.position = Vector3(5.8, 0.25, 2.5)
				car.rotation.y = deg_to_rad(-25.0)
				_model_root.add_child(car)

	_refresh_status_label()

func _refresh_status_label() -> void:
	var entry: Dictionary = EconomyLedger.get_catalog_entry(biz_id)
	var st: Dictionary = get_state()
	if st.is_empty():
		_status_label.text = "FOR SALE  •  " + EconomyLedger.format_money(int(entry.get("cost_cents", 0)))
		_status_label.modulate = Color(1.0, 0.82, 0.26)
	else:
		_status_label.text = "OWNED • TIER %d • STOCK %d/%d" % [int(st.get("tier", 1)), int(st.get("stock_units", 0)), int(st.get("max_stock", 80))]
		_status_label.modulate = Color(0.24, 0.94, 0.56)

func get_terminal_prompt(player: Node) -> String:
	var entry: Dictionary = EconomyLedger.get_catalog_entry(biz_id)
	var st: Dictionary = get_state()
	if st.is_empty():
		return "BUY %s (%s)" % [str(entry.get("name", biz_id)).to_upper(), EconomyLedger.format_money(int(entry.get("cost_cents", 0)))]
	if player.get("held_crate_items") != null and int(player.held_crate_items) > 0:
		return "DELIVER CRATE TO %s" % str(entry.get("name", biz_id)).to_upper()
	return "MANAGE %s" % str(entry.get("name", biz_id)).to_upper()

func handle_terminal_interact(player: Node) -> void:
	var st: Dictionary = get_state()
	if st.is_empty():
		if EconomyLedger.unlock_business(biz_id):
			ContractSystem.toast_requested.emit("PROPERTY ACQUIRED!", str(EconomyLedger.get_catalog_entry(biz_id).get("name", biz_id)), UIThemeFactory.COL_EMERALD)
		else:
			ContractSystem.toast_requested.emit("INSUFFICIENT FUNDS", "Need " + EconomyLedger.format_money(int(EconomyLedger.get_catalog_entry(biz_id).get("cost_cents", 0))), UIThemeFactory.COL_CRIMSON)
		return
	if player.get("held_crate_items") != null and int(player.held_crate_items) > 0:
		var add_u: int = int(player.held_crate_items)
		st["stock_units"] = mini(int(st.get("max_stock", 80)), int(st.get("stock_units", 0)) + add_u)
		for _i in range(add_u):
			player.consume_crate_item()
		RadioAudioManager.play_sfx("pallet_drop")
		_refresh_status_label()
		ContractSystem.toast_requested.emit("DELIVERED!", "+%d stock delivered" % add_u, UIThemeFactory.COL_EMERALD)
		return
	manage_requested.emit(biz_id)
