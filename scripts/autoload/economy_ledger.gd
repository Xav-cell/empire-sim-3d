extends Node
## int64 cent-precision financial ledger, 16-business empire registry, HR, loans, and vehicle fleet.

signal cash_changed(new_cents: int, delta_cents: int, reason: String)
signal business_unlocked(biz_id: String)
signal business_changed(biz_id: String)
signal vehicle_unlocked(veh_id: String)

var cash_cents: int = 850000 # $8,500.00 starter capital
var total_revenue_cents: int = 0
var total_expenses_cents: int = 0
var loan_balance_cents: int = 0
var credit_score: int = 640
var owned_businesses: Dictionary = {}
var owned_vehicles: Array = ["delivery_wagon"]
var active_vehicle_id: String = "delivery_wagon"

const VEHICLE_CATALOG: Array[Dictionary] = [
	{"id": "delivery_wagon", "name": "Starter Delivery Wagon", "model_key": "car_stationwagon", "cost_cents": 0, "speed": 20.0, "capacity": 8},
	{"id": "city_hatch", "name": "Urban Courier Hatch", "model_key": "car_hatchback", "cost_cents": 1200000, "speed": 25.0, "capacity": 12},
	{"id": "exec_sedan", "name": "Executive Metro Sedan", "model_key": "car_sedan", "cost_cents": 2800000, "speed": 31.0, "capacity": 16},
	{"id": "armored_unit", "name": "Armored Interceptor", "model_key": "car_police", "cost_cents": 6500000, "speed": 36.0, "capacity": 28}
]

# 16 Distinct Businesses mapped across all 8 open-world biomes
const BUSINESS_CATALOG: Array[Dictionary] = [
	{"id": "supermarket", "name": "Corner Grocery & Supermarket", "biome": "downtown", "cost_cents": 0, "base_daily_rent": 18000, "tier_cap": 5},
	{"id": "motel", "name": "Highway Sunset Motel", "biome": "desert_highway", "cost_cents": 2500000, "base_daily_rent": 42000, "tier_cap": 5},
	{"id": "gaming_cafe", "name": "Neon Cyber & Gaming Cafe", "biome": "neon_strip", "cost_cents": 4000000, "base_daily_rent": 55000, "tier_cap": 5},
	{"id": "ghost_kitchen", "name": "Artisan Ghost Kitchen Hub", "biome": "old_town", "cost_cents": 5500000, "base_daily_rent": 60000, "tier_cap": 5},
	{"id": "pharmacy", "name": "24/7 Community Pharmacy", "biome": "downtown", "cost_cents": 7500000, "base_daily_rent": 72000, "tier_cap": 5},
	{"id": "laundromat", "name": "Boardwalk Laundromat & Dry Clean", "biome": "coastal", "cost_cents": 3200000, "base_daily_rent": 38000, "tier_cap": 5},
	{"id": "freight_warehouse", "name": "Harbor Freight Fulfillment Hub", "biome": "industrial_port", "cost_cents": 12000000, "base_daily_rent": 115000, "tier_cap": 5},
	{"id": "scrapyard", "name": "Auto Scrapyard & Parts Salvage", "biome": "desert_highway", "cost_cents": 9500000, "base_daily_rent": 85000, "tier_cap": 5},
	{"id": "nightclub", "name": "Velvet Pulse Nightclub & Bar", "biome": "neon_strip", "cost_cents": 18000000, "base_daily_rent": 165000, "tier_cap": 5},
	{"id": "real_estate", "name": "Metro Real Estate Brokerage", "biome": "downtown", "cost_cents": 22000000, "base_daily_rent": 140000, "tier_cap": 5},
	{"id": "pawn_shop", "name": "Old Town Pawn & Valuation", "biome": "old_town", "cost_cents": 6800000, "base_daily_rent": 58000, "tier_cap": 5},
	{"id": "botanical_ops", "name": "Subterranean Botanical Grow-Op", "biome": "underground", "cost_cents": 14500000, "base_daily_rent": 95000, "tier_cap": 5},
	{"id": "crypto_datacenter", "name": "Alpine Hydro Compute Data Center", "biome": "pine_mountains", "cost_cents": 38000000, "base_daily_rent": 290000, "tier_cap": 5},
	{"id": "armored_logistics", "name": "Vault Armored Security Logistics", "biome": "underground", "cost_cents": 31000000, "base_daily_rent": 210000, "tier_cap": 5},
	{"id": "resort_lounge", "name": "Oceanfront Boutique Resort", "biome": "coastal", "cost_cents": 52000000, "base_daily_rent": 420000, "tier_cap": 5},
	{"id": "harbor_terminal", "name": "Global Import/Export Terminal", "biome": "industrial_port", "cost_cents": 85000000, "base_daily_rent": 650000, "tier_cap": 5}
]

func _ready() -> void:
	if owned_businesses.is_empty():
		owned_businesses["supermarket"] = {
			"tier": 1,
			"reputation": 2.4,
			"stock_units": 48,
			"max_stock": 80,
			"markup_ratio": 1.07,
			"workers": []
		}

func add_cash(amount_cents: int, reason: String = "Revenue") -> void:
	if amount_cents <= 0:
		return
	cash_cents += amount_cents
	total_revenue_cents += amount_cents
	cash_changed.emit(cash_cents, amount_cents, reason)

func spend_cash(amount_cents: int, reason: String = "Expense") -> bool:
	if amount_cents < 0 or cash_cents < amount_cents:
		return false
	cash_cents -= amount_cents
	total_expenses_cents += amount_cents
	cash_changed.emit(cash_cents, -amount_cents, reason)
	return true

func get_net_worth_cents() -> int:
	var worth: int = cash_cents - loan_balance_cents
	for biz_id in owned_businesses.keys():
		var entry: Dictionary = get_catalog_entry(biz_id)
		var st: Dictionary = owned_businesses[biz_id]
		var tier: int = int(st.get("tier", 1))
		worth += int(entry.get("cost_cents", 500000)) + (tier - 1) * 450000
	return worth

func take_loan(amount_cents: int) -> bool:
	var max_credit: int = 15000000
	if amount_cents <= 0 or loan_balance_cents + amount_cents > max_credit:
		return false
	loan_balance_cents += amount_cents
	cash_cents += amount_cents
	credit_score = maxi(500, credit_score - 12)
	cash_changed.emit(cash_cents, amount_cents, "Business Loan Disbursed")
	return true

func repay_loan(amount_cents: int) -> bool:
	var pay: int = mini(amount_cents, loan_balance_cents)
	if pay <= 0 or cash_cents < pay:
		return false
	cash_cents -= pay
	loan_balance_cents -= pay
	credit_score = mini(850, credit_score + 10)
	cash_changed.emit(cash_cents, -pay, "Loan Repayment")
	return true

func hire_worker(biz_id: String, role: String = "Stocker") -> bool:
	if not owned_businesses.has(biz_id):
		return false
	var st: Dictionary = owned_businesses[biz_id]
	var workers: Array = st.get("workers", [])
	var max_w: int = int(st.get("tier", 1)) * 3
	if workers.size() >= max_w:
		return false
	var hire_cost: int = 85000
	if not spend_cash(hire_cost, "Hire %s (%s)" % [role, biz_id]):
		return false
	workers.append({"name": "%s #%d" % [role, workers.size() + 1], "role": role, "level": 1, "shift": "Day"})
	st["workers"] = workers
	business_changed.emit(biz_id)
	return true

func upgrade_worker(biz_id: String, worker_idx: int) -> bool:
	if not owned_businesses.has(biz_id):
		return false
	var workers: Array = owned_businesses[biz_id].get("workers", [])
	if worker_idx < 0 or worker_idx >= workers.size():
		return false
	var w: Dictionary = workers[worker_idx]
	var lvl: int = int(w.get("level", 1))
	if lvl >= 5:
		return false
	var cost: int = 65000 * lvl
	if not spend_cash(cost, "Train %s to Lv.%d" % [w.get("name", "Staff"), lvl + 1]):
		return false
	w["level"] = lvl + 1
	business_changed.emit(biz_id)
	return true

func fire_worker(biz_id: String, worker_idx: int) -> bool:
	if not owned_businesses.has(biz_id):
		return false
	var workers: Array = owned_businesses[biz_id].get("workers", [])
	if worker_idx < 0 or worker_idx >= workers.size():
		return false
	workers.remove_at(worker_idx)
	business_changed.emit(biz_id)
	return true

func unlock_vehicle(veh_id: String) -> bool:
	if owned_vehicles.has(veh_id):
		active_vehicle_id = veh_id
		return true
	for v in VEHICLE_CATALOG:
		if v["id"] == veh_id:
			if not spend_cash(int(v["cost_cents"]), "Buy " + str(v["name"])):
				return false
			owned_vehicles.append(veh_id)
			active_vehicle_id = veh_id
			vehicle_unlocked.emit(veh_id)
			return true
	return false

func get_vehicle_entry(veh_id: String) -> Dictionary:
	for v in VEHICLE_CATALOG:
		if v["id"] == veh_id:
			return v
	return VEHICLE_CATALOG[0]

func format_money(cents: int) -> String:
	var neg: bool = cents < 0
	var abs_c: int = abs(cents)
	var dollars: int = abs_c / 100
	var rem: int = abs_c % 100
	var s: String = str(dollars)
	var grouped: String = ""
	var count: int = 0
	for i in range(s.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			grouped = "," + grouped
		grouped = s[i] + grouped
		count += 1
	return ("-$" if neg else "$") + grouped + "." + ("%02d" % rem)

func get_catalog_entry(biz_id: String) -> Dictionary:
	for entry in BUSINESS_CATALOG:
		if entry["id"] == biz_id:
			return entry
	return {}

func unlock_business(biz_id: String) -> bool:
	if owned_businesses.has(biz_id):
		return false
	var entry: Dictionary = get_catalog_entry(biz_id)
	if entry.is_empty():
		return false
	if not spend_cash(entry["cost_cents"], "Acquire " + entry["name"]):
		return false
	owned_businesses[biz_id] = {
		"tier": 1,
		"reputation": 2.0,
		"stock_units": 30,
		"max_stock": 80,
		"markup_ratio": 1.07,
		"workers": []
	}
	business_unlocked.emit(biz_id)
	business_changed.emit(biz_id)
	return true

func serialize() -> Dictionary:
	return {
		"cash_cents": cash_cents,
		"total_revenue_cents": total_revenue_cents,
		"total_expenses_cents": total_expenses_cents,
		"loan_balance_cents": loan_balance_cents,
		"credit_score": credit_score,
		"owned_businesses": owned_businesses,
		"owned_vehicles": owned_vehicles,
		"active_vehicle_id": active_vehicle_id
	}

func deserialize(data: Dictionary) -> void:
	cash_cents = int(data.get("cash_cents", 850000))
	total_revenue_cents = int(data.get("total_revenue_cents", 0))
	total_expenses_cents = int(data.get("total_expenses_cents", 0))
	loan_balance_cents = int(data.get("loan_balance_cents", 0))
	credit_score = int(data.get("credit_score", 640))
	var loaded: Variant = data.get("owned_businesses", {})
	if typeof(loaded) == TYPE_DICTIONARY and not loaded.is_empty():
		owned_businesses = loaded
	var vehs: Variant = data.get("owned_vehicles", ["delivery_wagon"])
	if typeof(vehs) == TYPE_ARRAY and not vehs.is_empty():
		owned_vehicles = vehs
	active_vehicle_id = str(data.get("active_vehicle_id", "delivery_wagon"))
