class_name RealEstateBusiness
extends BusinessBase
## Business #10: Metro Real Estate Brokerage (Downtown) — closing commissions & tenant rent-roll.

var managed_units: int = 4

func _ready() -> void:
	biz_id = "real_estate"
	base_lambda_per_hour = 4.0
	wholesale_unit_cost_cents = 4500
	market_retail_cents = 18500
	super._ready()
	TimeWeatherManager.day_advanced.connect(_collect_rent_roll)

func _collect_rent_roll(_d: int, _w: String) -> void:
	var st: Dictionary = get_state()
	if st.is_empty():
		return
	var tier: int = int(st.get("tier", 1))
	managed_units = 4 * tier
	EconomyLedger.add_cash(managed_units * 14500, "Tenant Rent Roll (%d units)" % managed_units)
