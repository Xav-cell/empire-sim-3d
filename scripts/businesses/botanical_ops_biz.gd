class_name BotanicalOpsBusiness
extends BusinessBase
## Business #12: Subterranean Botanical Grow-Op (Underground) — grow cycles, scrubbers & heat management.

var air_scrubber_health: float = 100.0

func _ready() -> void:
	biz_id = "botanical_ops"
	base_lambda_per_hour = 8.0
	wholesale_unit_cost_cents = 4200
	market_retail_cents = 14800
	super._ready()
