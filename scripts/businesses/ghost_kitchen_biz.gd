class_name GhostKitchenBusiness
extends BusinessBase
## Business #4: Artisan Ghost Kitchen Hub (Old Town) — delivery tickets, perishable spoilage & SLA timers.

var perishable_spoilage_rate: float = 0.08
var active_brands: int = 2

func _ready() -> void:
	biz_id = "ghost_kitchen"
	base_lambda_per_hour = 22.0
	wholesale_unit_cost_cents = 520 # Fresh ingredients
	market_retail_cents = 1650 # Delivery order basket
	super._ready()
	TimeWeatherManager.day_advanced.connect(_apply_daily_spoilage)

func _apply_daily_spoilage(_day: int, _weather: String) -> void:
	var st: Dictionary = get_state()
	if st.is_empty():
		return
	var cur_stock: int = int(st.get("stock_units", 0))
	var spoiled: int = int(floor(float(cur_stock) * perishable_spoilage_rate))
	if spoiled > 0:
		st["stock_units"] = maxi(0, cur_stock - spoiled)
