class_name LaundromatBusiness
extends BusinessBase
## Business #6: Boardwalk Laundromat & Dry Clean (Coastal) — washer/dryer cycles & detergent supply.

var washer_count: int = 10
var jammed_machines: int = 0

func _ready() -> void:
	biz_id = "laundromat"
	base_lambda_per_hour = 15.0
	wholesale_unit_cost_cents = 120 # Detergent/water per load
	market_retail_cents = 650
	super._ready()

func repair_jammed_machines() -> void:
	if jammed_machines <= 0:
		return
	if EconomyLedger.spend_cash(jammed_machines * 8000, "Washer/Dryer Repair"):
		jammed_machines = 0
