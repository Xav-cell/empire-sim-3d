extends Node
## Core game economy, product catalog, pricing, guided tutorial/objectives, upgrades & save/load.

signal cash_changed(new_cash: float)
signal xp_changed(level: int, xp: int, xp_next: int)
signal clock_changed(day: int, hour: int, minute: int, is_open: bool)
signal quest_changed(quest_text: String, target_key: String)
signal toast_emitted(title: String, msg: String, accent: Color)
signal day_ended(summary: Dictionary)
signal upgrade_purchased(upgrade_id: String)
signal price_updated(product_id: String, new_price: float)

const SAVE_PATH := "user://empire_market_v13.json"

var products: Dictionary = {
	"milk": {
		"id": "milk", "name": "Fresh Milk", "box_qty": 8, "box_cost": 18.0,
		"market_price": 4.00, "player_price": 4.00, "unlock_level": 1,
		"color": Color(0.92, 0.95, 1.0), "accent": Color(0.18, 0.52, 0.90),
		"model": "res://assets/kits/props/glass-condiment-bottle.glb"
	},
	"cereal": {
		"id": "cereal", "name": "Honey Cereal", "box_qty": 8, "box_cost": 22.0,
		"market_price": 5.00, "player_price": 5.00, "unlock_level": 1,
		"color": Color(0.95, 0.72, 0.16), "accent": Color(0.84, 0.24, 0.16),
		"model": "res://assets/kits/props/chinese-takeout-box.glb"
	},
	"bread": {
		"id": "bread", "name": "Artisan Bread", "box_qty": 8, "box_cost": 16.0,
		"market_price": 3.50, "player_price": 3.50, "unlock_level": 1,
		"color": Color(0.82, 0.56, 0.28), "accent": Color(0.54, 0.30, 0.12),
		"model": "res://assets/kits/restaurant/food_ingredient_bun.gltf"
	},
	"coffee": {
		"id": "coffee", "name": "Iced Coffee", "box_qty": 8, "box_cost": 26.0,
		"market_price": 5.50, "player_price": 5.50, "unlock_level": 1,
		"color": Color(0.45, 0.28, 0.18), "accent": Color(0.92, 0.80, 0.62),
		"model": "res://assets/kits/props/iced-coffee-frappe.glb"
	},
	"oil": {
		"id": "oil", "name": "Olive Oil", "box_qty": 6, "box_cost": 30.0,
		"market_price": 8.00, "player_price": 8.00, "unlock_level": 2,
		"color": Color(0.68, 0.78, 0.22), "accent": Color(0.28, 0.44, 0.14),
		"model": "res://assets/kits/props/cooking-oil-bottle.glb"
	},
	"cheese": {
		"id": "cheese", "name": "Aged Cheese", "box_qty": 6, "box_cost": 34.0,
		"market_price": 9.00, "player_price": 9.00, "unlock_level": 2,
		"color": Color(0.98, 0.82, 0.24), "accent": Color(0.85, 0.48, 0.10),
		"model": "res://assets/kits/restaurant/food_ingredient_cheese.gltf"
	},
}

var upgrades: Dictionary = {
	"cashier": {"id": "cashier", "name": "Hire Cashier (Lane 2)", "cost": 260.0, "owned": false, "desc": "Auto-checks out customers at Lane 2"},
	"restocker": {"id": "restocker", "name": "Hire Restocker", "cost": 340.0, "owned": false, "desc": "Auto-stocks shelves from curb delivery boxes"},
	"license_2": {"id": "license_2", "name": "Gourmet License", "cost": 200.0, "owned": false, "desc": "Unlocks Olive Oil & Aged Cheese ($8-$9/unit)"},
	"fast_scan": {"id": "fast_scan", "name": "Turbo Scanner", "cost": 180.0, "owned": false, "desc": "+25% tip bonus & happier customers"},
}

var cash: float = 500.0
var store_level: int = 1
var store_xp: int = 0
var day_number: int = 1
var time_minutes: float = 9.0 * 60.0
var is_store_open: bool = false
var is_paused: bool = true

var day_revenue: float = 0.0
var day_stock_spent: float = 0.0
var day_customers: int = 0
var day_items_sold: int = 0

var quest_stage: int = 0
var quest_stocked_count: int = 0
var quest_checkouts_done: int = 0
var quest_ordered_box: bool = false

var _clock_accum: float = 0.0

func _process(delta: float) -> void:
	if is_paused:
		return
	_clock_accum += delta
	if _clock_accum >= 0.5:
		_clock_accum -= 0.5
		if is_store_open:
			time_minutes += 1.0
		var h: int = int(time_minutes / 60.0) % 24
		var m: int = int(time_minutes) % 60
		clock_changed.emit(day_number, h, m, is_store_open)
		if is_store_open and time_minutes >= 21.0 * 60.0:
			end_current_day()

func xp_for_next_level() -> int:
	return 80 + (store_level - 1) * 60

func add_cash(amount: float, is_sale: bool = true) -> void:
	cash = snappedf(cash + amount, 0.01)
	if is_sale and amount > 0.0:
		day_revenue += amount
	cash_changed.emit(cash)

func spend_cash(amount: float, is_stock: bool = false) -> bool:
	if cash + 0.001 < amount:
		toast_emitted.emit("Not Enough Cash", "Need $%.2f (You have $%.2f)" % [amount, cash], Color(0.95, 0.34, 0.34))
		return false
	cash = snappedf(cash - amount, 0.01)
	if is_stock:
		day_stock_spent += amount
	cash_changed.emit(cash)
	return true

func add_xp(pts: int) -> void:
	store_xp += pts
	while store_xp >= xp_for_next_level():
		store_xp -= xp_for_next_level()
		store_level += 1
		SFXEngine.play("levelup")
		toast_emitted.emit("STORE LEVEL %d!" % store_level, "More customers & store perks unlocked!", Color(0.98, 0.78, 0.22))
	xp_changed.emit(store_level, store_xp, xp_for_next_level())

func get_product(pid: String) -> Dictionary:
	return products.get(pid, products["milk"])

func set_product_price(pid: String, new_p: float) -> void:
	if not products.has(pid):
		return
	products[pid]["player_price"] = clampf(snappedf(new_p, 0.10), 0.50, 50.0)
	price_updated.emit(pid, products[pid]["player_price"])

func get_price_fairness(pid: String) -> Dictionary:
	var p: Dictionary = get_product(pid)
	var ratio: float = float(p["player_price"]) / maxf(0.1, float(p["market_price"]))
	if ratio <= 0.92:
		return {"label": "GREAT DEAL (+Demand)", "color": Color(0.22, 0.88, 0.54), "buy_chance": 1.0}
	elif ratio <= 1.12:
		return {"label": "FAIR PRICE", "color": Color(0.32, 0.78, 0.96), "buy_chance": 0.92}
	elif ratio <= 1.30:
		return {"label": "HIGH (Slower Sales)", "color": Color(0.98, 0.72, 0.22), "buy_chance": 0.55}
	return {"label": "TOO EXPENSIVE!", "color": Color(0.96, 0.32, 0.32), "buy_chance": 0.12}

func buy_upgrade(uid: String) -> bool:
	if not upgrades.has(uid):
		return false
	var u: Dictionary = upgrades[uid]
	if u["owned"]:
		return false
	if not spend_cash(float(u["cost"]), false):
		return false
	u["owned"] = true
	if uid == "license_2":
		products["oil"]["unlock_level"] = 1
		products["cheese"]["unlock_level"] = 1
	SFXEngine.play("levelup")
	upgrade_purchased.emit(uid)
	toast_emitted.emit("Upgrade Unlocked", str(u["name"]), Color(0.22, 0.88, 0.54))
	return true

func is_product_unlocked(pid: String) -> bool:
	var p: Dictionary = get_product(pid)
	if int(p["unlock_level"]) <= 1:
		return true
	return upgrades["license_2"]["owned"] or store_level >= int(p["unlock_level"])

func notify_box_picked_up() -> void:
	if quest_stage == 0:
		quest_stage = 1
		_emit_quest()

func notify_item_stocked() -> void:
	quest_stocked_count += 1
	add_xp(4)
	if quest_stage <= 1 and quest_stocked_count >= 4:
		quest_stage = 2
		SFXEngine.play("levelup")
	_emit_quest()

func set_store_open(open_now: bool) -> void:
	if is_store_open == open_now:
		return
	is_store_open = open_now
	SFXEngine.play("door")
	var h: int = int(time_minutes / 60.0) % 24
	var m: int = int(time_minutes) % 60
	clock_changed.emit(day_number, h, m, is_store_open)
	if is_store_open and quest_stage == 2:
		quest_stage = 3
		_emit_quest()

func notify_checkout_completed(sale_total: float, items_count: int) -> void:
	day_customers += 1
	day_items_sold += items_count
	quest_checkouts_done += 1
	var tip: float = snappedf(sale_total * 0.25, 0.01) if upgrades["fast_scan"]["owned"] else 0.0
	add_cash(sale_total + tip, true)
	add_xp(18 + items_count * 3)
	if quest_stage == 3:
		quest_stage = 4
		SFXEngine.play("levelup")
		_emit_quest()

func notify_stock_ordered() -> void:
	quest_ordered_box = true
	if quest_stage == 4:
		quest_stage = 5
		_emit_quest()

func _emit_quest() -> void:
	var txt: String = ""
	var tgt: String = ""
	match quest_stage:
		0:
			txt = "Grab a Delivery Box outside the door"
			tgt = "delivery"
		1:
			txt = "Stock a store shelf (%d/4 items)" % mini(quest_stocked_count, 4)
			tgt = "shelf"
		2:
			txt = "Flip the Door Sign to OPEN"
			tgt = "door_sign"
		3:
			txt = "Check out your first customer at Lane 1"
			tgt = "register"
		4:
			txt = "Use the Store PC to order new stock"
			tgt = "computer"
		_:
			txt = "Grow your store! Serve customers & hire staff"
			tgt = ""
	quest_changed.emit(txt, tgt)

func refresh_all_signals() -> void:
	cash_changed.emit(cash)
	xp_changed.emit(store_level, store_xp, xp_for_next_level())
	var h: int = int(time_minutes / 60.0) % 24
	var m: int = int(time_minutes) % 60
	clock_changed.emit(day_number, h, m, is_store_open)
	_emit_quest()

func end_current_day() -> void:
	is_store_open = false
	is_paused = true
	var bills: float = 35.0 + (20.0 if upgrades["cashier"]["owned"] else 0.0) + (25.0 if upgrades["restocker"]["owned"] else 0.0)
	cash = maxf(0.0, snappedf(cash - bills, 0.01))
	cash_changed.emit(cash)
	var summary := {
		"day": day_number,
		"customers": day_customers,
		"items_sold": day_items_sold,
		"revenue": day_revenue,
		"stock_cost": day_stock_spent,
		"bills": bills,
		"net": day_revenue - day_stock_spent - bills,
		"cash_after": cash
	}
	save_game()
	day_ended.emit(summary)

func start_next_day() -> void:
	day_number += 1
	time_minutes = 9.0 * 60.0
	day_revenue = 0.0
	day_stock_spent = 0.0
	day_customers = 0
	day_items_sold = 0
	is_store_open = false
	is_paused = false
	refresh_all_signals()

func save_game() -> void:
	var prices_save: Dictionary = {}
	for k in products.keys():
		prices_save[k] = products[k]["player_price"]
	var upg_save: Dictionary = {}
	for k in upgrades.keys():
		upg_save[k] = upgrades[k]["owned"]
	var payload := {
		"cash": cash, "level": store_level, "xp": store_xp, "day": day_number,
		"quest_stage": quest_stage, "prices": prices_save, "upgrades": upg_save
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(payload))
		f.close()

func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	cash = float(parsed.get("cash", 500.0))
	store_level = int(parsed.get("level", 1))
	store_xp = int(parsed.get("xp", 0))
	day_number = int(parsed.get("day", 1))
	quest_stage = int(parsed.get("quest_stage", 0))
	var ps: Dictionary = parsed.get("prices", {})
	for k in ps.keys():
		if products.has(k):
			products[k]["player_price"] = float(ps[k])
	var us: Dictionary = parsed.get("upgrades", {})
	for k in us.keys():
		if upgrades.has(k):
			upgrades[k]["owned"] = bool(us[k])
	return true
