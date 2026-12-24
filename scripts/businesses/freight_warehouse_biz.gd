class_name FreightWarehouseBusiness
extends BusinessBase
## Business #7: Harbor Freight Fulfillment Hub (Industrial Port) — pallet bays & B2B SLA contracts.

var active_b2b_contracts: int = 2

func _ready() -> void:
	biz_id = "freight_warehouse"
	base_lambda_per_hour = 10.0
	wholesale_unit_cost_cents = 2400
	market_retail_cents = 4900
	super._ready()
