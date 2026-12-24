class_name ResortLoungeBusiness
extends BusinessBase
## Business #15: Oceanfront Boutique Resort (Coastal) — luxury suites, weather ADR & concierge index.

func _ready() -> void:
	biz_id = "resort_lounge"
	base_lambda_per_hour = 14.0
	wholesale_unit_cost_cents = 11000
	market_retail_cents = 36500
	super._ready()
