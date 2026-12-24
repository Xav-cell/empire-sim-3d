class_name ScrapyardBusiness
extends BusinessBase
## Business #8: Auto Scrapyard & Parts Salvage (Desert Highway) — wreck auctions & steel spot pricing.

var scrap_steel_spot_multiplier: float = 1.0

func _ready() -> void:
	biz_id = "scrapyard"
	base_lambda_per_hour = 9.0
	wholesale_unit_cost_cents = 3500
	market_retail_cents = 7800
	super._ready()
	TimeWeatherManager.day_advanced.connect(_roll_spot_price)

func _roll_spot_price(_d: int, _w: String) -> void:
	scrap_steel_spot_multiplier = randf_range(0.82, 1.28)
	market_retail_cents = int(round(7800.0 * scrap_steel_spot_multiplier))
