extends Node
## Drives NPC Smartphone Messages, Guided Empire Contracts, and Daily Financial Summary stats.

signal contracts_updated()
signal toast_requested(title: String, body: String, accent: Color)
signal day_summary_ready(summary: Dictionary)

var unread_count: int = 2
var shelves_stocked_total: int = 0
var customers_rung_total: int = 0
var pallets_ordered_total: int = 0

# Daily summary accumulators (reset every morning after report)
var daily_sales_cents: int = 0
var daily_contracts_cents: int = 0
var daily_expenses_cents: int = 0
var daily_customers_served: int = 0

var contracts: Array[Dictionary] = [
	{
		"id": "c_stock_4",
		"sender": "Marcus (Wholesale Broker)",
		"title": "Stock 4 Shelf Units",
		"desc": "Pick up a curbside crate at Empire Market and stock 4 items onto the aisles.",
		"reward_cents": 120000,
		"progress": 0,
		"target": 4,
		"claimed": false
	},
	{
		"id": "c_ring_3",
		"sender": "Elena (District Inspector)",
		"title": "Serve 3 Checkout Customers",
		"desc": "Walk behind the checkout counter and ring up 3 waiting shoppers.",
		"reward_cents": 95000,
		"progress": 0,
		"target": 3,
		"claimed": false
	},
	{
		"id": "c_hire_1",
		"sender": "Metro Staffing Agency",
		"title": "Hire Your First Employee",
		"desc": "Open the Staff App on your phone and hire a Stocker or Cashier.",
		"reward_cents": 150000,
		"progress": 0,
		"target": 1,
		"claimed": false
	},
	{
		"id": "c_tier_2",
		"sender": "City Commercial Bank",
		"title": "Expand Any Business to Tier 2",
		"desc": "Upgrade your Corner Supermarket (or another property) in the Empire App.",
		"reward_cents": 350000,
		"progress": 0,
		"target": 1,
		"claimed": false
	},
	{
		"id": "c_buy_2nd",
		"sender": "Victor (Real Estate Mogul)",
		"title": "Acquire a 2nd Empire Property",
		"desc": "Grow your capital and buy any second business across the 8 biomes.",
		"reward_cents": 800000,
		"progress": 0,
		"target": 1,
		"claimed": false
	}
]

func _ready() -> void:
	EconomyLedger.cash_changed.connect(_on_cash_changed)
	EconomyLedger.business_unlocked.connect(_on_business_unlocked)
	EconomyLedger.business_changed.connect(_on_business_changed)
	TimeWeatherManager.day_advanced.connect(_on_day_advanced)

func _on_cash_changed(_new_c: int, delta_c: int, reason: String) -> void:
	if delta_c > 0:
		if reason.begins_with("Contract:"):
			daily_contracts_cents += delta_c
		elif not reason.begins_with("Business Loan"):
			daily_sales_cents += delta_c
	elif delta_c < 0:
		daily_expenses_cents += abs(delta_c)

func record_shelf_stocked() -> void:
	shelves_stocked_total += 1
	_advance_contract("c_stock_4", 1)

func record_customer_served() -> void:
	customers_rung_total += 1
	daily_customers_served += 1
	_advance_contract("c_ring_3", 1)

func _on_business_unlocked(_biz_id: String) -> void:
	if EconomyLedger.owned_businesses.size() >= 2:
		_set_contract_progress("c_buy_2nd", 1)

func _on_business_changed(_biz_id: String) -> void:
	var total_workers: int = 0
	var any_tier2: bool = false
	for st in EconomyLedger.owned_businesses.values():
		total_workers += (st.get("workers", []) as Array).size()
		if int(st.get("tier", 1)) >= 2:
			any_tier2 = true
	if total_workers >= 1:
		_set_contract_progress("c_hire_1", 1)
	if any_tier2:
		_set_contract_progress("c_tier_2", 1)

func _advance_contract(cid: String, amount: int) -> void:
	for c in contracts:
		if c["id"] == cid and not c["claimed"]:
			var before: int = int(c["progress"])
			c["progress"] = mini(int(c["target"]), before + amount)
			if before < int(c["target"]) and int(c["progress"]) >= int(c["target"]):
				unread_count += 1
				toast_requested.emit("CONTRACT READY!", str(c["title"]) + " — Claim in Phone > Messages", UIThemeFactory.COL_GOLD)
			contracts_updated.emit()
			return

func _set_contract_progress(cid: String, val: int) -> void:
	for c in contracts:
		if c["id"] == cid and not c["claimed"]:
			var before: int = int(c["progress"])
			c["progress"] = mini(int(c["target"]), maxi(before, val))
			if before < int(c["target"]) and int(c["progress"]) >= int(c["target"]):
				unread_count += 1
				toast_requested.emit("CONTRACT READY!", str(c["title"]) + " — Claim in Phone > Messages", UIThemeFactory.COL_GOLD)
			contracts_updated.emit()
			return

func claim_contract(cid: String) -> bool:
	for c in contracts:
		if c["id"] == cid and not c["claimed"] and int(c["progress"]) >= int(c["target"]):
			c["claimed"] = true
			EconomyLedger.add_cash(int(c["reward_cents"]), "Contract: " + str(c["title"]))
			unread_count = maxi(0, unread_count - 1)
			contracts_updated.emit()
			return true
	return false

func get_active_objective_text() -> String:
	for c in contracts:
		if not c["claimed"]:
			if int(c["progress"]) >= int(c["target"]):
				return "CLAIM REWARD in Phone > Messages: %s (+%s)" % [str(c["title"]), EconomyLedger.format_money(int(c["reward_cents"]))]
			return "OBJECTIVE: %s (%d/%d)" % [str(c["title"]), int(c["progress"]), int(c["target"])]
	return "EMPIRE GOAL: Expand all 16 businesses to Tier 5 (%d%%)" % int(round(MilestoneProgression.get_completion_percent()))

func _on_day_advanced(new_day: int, weather: String) -> void:
	# Apply 4% daily interest if player holds an active bank loan
	var interest_cents: int = 0
	if EconomyLedger.loan_balance_cents > 0:
		interest_cents = int(round(float(EconomyLedger.loan_balance_cents) * 0.04))
		EconomyLedger.spend_cash(interest_cents, "Daily Loan Interest")

	var summary: Dictionary = {
		"day_completed": new_day - 1,
		"new_day": new_day,
		"weather": weather,
		"sales_cents": daily_sales_cents,
		"contracts_cents": daily_contracts_cents,
		"expenses_cents": daily_expenses_cents + interest_cents,
		"net_cents": (daily_sales_cents + daily_contracts_cents) - (daily_expenses_cents + interest_cents),
		"customers": daily_customers_served,
		"rank": MilestoneProgression.evaluate_rank(),
		"completion": MilestoneProgression.get_completion_percent()
	}
	daily_sales_cents = 0
	daily_contracts_cents = 0
	daily_expenses_cents = 0
	daily_customers_served = 0
	day_summary_ready.emit(summary)
