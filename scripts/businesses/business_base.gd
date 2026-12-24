class_name BusinessBase
extends Node3D
## Base controller for all 16 distinct businesses: 5-tier physical expansion,
## wholesale pallet ordering, NHPP customer demand, and multi-shift Lv1-Lv5 workers.

signal state_updated(biz_id: String, summary: Dictionary)

@export var biz_id: String = "supermarket"
@export var base_lambda_per_hour: float = 18.0
@export var wholesale_unit_cost_cents: int = 450 # $4.50 wholesale
@export var market_retail_cents: int = 800 # $8.00 fair market retail

var _accum_customer_timer: float = 0.0
var _accum_worker_timer: float = 0.0
var _building_shell: MeshInstance3D
var _sign_label: Label3D

func _ready() -> void:
	_build_physical_shell()
	_refresh_tier_geometry()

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

	# NHPP Customer Arrival Tick (scaled to 1 real sec = 1 game min)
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
		else:
			st["reputation"] = maxf(0.5, rep - 0.01)

	# Automated Worker Restock Tick (uses congestion penalty math)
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
	state_updated.emit(biz_id, st)
	return true

func expand_building_tier() -> bool:
	var st: Dictionary = get_state()
	if st.is_empty():
		return false
	var tier: int = int(st.get("tier", 1))
	if tier >= 5:
		return false
	var upgrade_cost: int = 450000 * tier * tier # $4,500 -> $18,000 -> $40,500 -> $72,000
	if not EconomyLedger.spend_cash(upgrade_cost, "Expand %s to Tier %d" % [biz_id, tier + 1]):
		return false
	st["tier"] = tier + 1
	st["max_stock"] = int(st.get("max_stock", 80)) + 80 * tier
	_refresh_tier_geometry()
	state_updated.emit(biz_id, st)
	return true

func hire_worker(role: String = "Restocker", shift: String = "Day") -> bool:
	var st: Dictionary = get_state()
	if st.is_empty():
		return false
	var hire_fee: int = 120000 # $1,200 hiring fee
	if not EconomyLedger.spend_cash(hire_fee, "Hire " + role):
		return false
	var workers: Array = st.get("workers", [])
	workers.append({"role": role, "shift": shift, "level": 1})
	st["workers"] = workers
	state_updated.emit(biz_id, st)
	return true

func _build_physical_shell() -> void:
	_building_shell = MeshInstance3D.new()
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.88, 0.86, 0.80)
	mat.roughness = 0.7
	_building_shell.material_override = mat
	add_child(_building_shell)

	_sign_label = Label3D.new()
	_sign_label.text = "CORNER GROCERY — TIER 1"
	_sign_label.font_size = 72
	_sign_label.modulate = Color(0.18, 0.85, 0.68)
	_sign_label.position = Vector3(0.0, 5.2, 6.2)
	add_child(_sign_label)

func _refresh_tier_geometry() -> void:
	var tier: int = int(get_state().get("tier", 1))
	var box: BoxMesh = BoxMesh.new()
	var width: float = 10.0 + float(tier - 1) * 3.5
	var height: float = 4.6 + float(tier - 1) * 1.4
	var depth: float = 10.0 + float(tier - 1) * 2.5
	box.size = Vector3(width, height, depth)
	_building_shell.mesh = box
	_building_shell.position = Vector3(0.0, height * 0.5, 0.0)
	_sign_label.text = "CORNER GROCERY — TIER %d" % tier
	_sign_label.position = Vector3(0.0, height + 0.6, depth * 0.5 + 0.2)
