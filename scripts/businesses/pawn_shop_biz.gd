class_name PawnShopBusiness
extends BusinessBase
## Business #11: Old Town Pawn & Valuation (Old Town) — appraisal spreads & forfeited collateral resale.

func _ready() -> void:
	biz_id = "pawn_shop"
	base_lambda_per_hour = 11.0
	wholesale_unit_cost_cents = 2800
	market_retail_cents = 6900
	super._ready()
