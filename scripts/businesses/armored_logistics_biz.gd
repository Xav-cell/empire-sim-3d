class_name ArmoredLogisticsBusiness
extends BusinessBase
## Business #14: Vault Armored Security Logistics (Underground) — high-value transit & vault retainers.

func _ready() -> void:
	biz_id = "armored_logistics"
	base_lambda_per_hour = 6.0
	wholesale_unit_cost_cents = 7500
	market_retail_cents = 26000
	super._ready()
