class_name HarborTerminalBusiness
extends BusinessBase
## Business #16: Global Import/Export Terminal (Industrial Port) — container berths & commodity arbitrage.

func _ready() -> void:
	biz_id = "harbor_terminal"
	base_lambda_per_hour = 16.0
	wholesale_unit_cost_cents = 19500
	market_retail_cents = 54000
	super._ready()
