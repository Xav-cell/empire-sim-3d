class_name CryptoDataCenterBusiness
extends BusinessBase
## Business #13: Alpine Hydro Compute Data Center (Pine Mountains) — server racks & cooling efficiency.

var rack_count: int = 12
var cooling_efficiency: float = 0.94

func _ready() -> void:
	biz_id = "crypto_datacenter"
	base_lambda_per_hour = 12.0
	wholesale_unit_cost_cents = 6500
	market_retail_cents = 22500
	super._ready()
