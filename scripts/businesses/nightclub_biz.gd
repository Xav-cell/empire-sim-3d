class_name NightclubBusiness
extends BusinessBase
## Business #9: Velvet Pulse Nightclub & Bar (Neon Strip) — night-peak demand & VIP bottle tables.

func _ready() -> void:
	biz_id = "nightclub"
	base_lambda_per_hour = 26.0
	wholesale_unit_cost_cents = 1400
	market_retail_cents = 5200
	super._ready()

func _process(delta: float) -> void:
	var hr: float = TimeWeatherManager.get_hour_float()
	if hr >= 20.0 or hr <= 4.0:
		super._process(delta)
