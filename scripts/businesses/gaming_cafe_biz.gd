class_name GamingCafeBusiness
extends BusinessBase
## Business #3: Neon Cyber & Gaming Cafe (Neon Strip) — rig bays, hourly billing & tournament surges.

var active_rigs: int = 8
var hourly_seat_cents: int = 950 # $9.50/hr per rig
var thermal_faults: int = 0

func _ready() -> void:
	biz_id = "gaming_cafe"
	base_lambda_per_hour = 14.0
	wholesale_unit_cost_cents = 180 # Snack/drink + power cost
	market_retail_cents = hourly_seat_cents
	super._ready()

func trigger_esports_tournament() -> bool:
	var st: Dictionary = get_state()
	if st.is_empty():
		return false
	if not EconomyLedger.spend_cash(50000, "Host Neon eSports Tournament"):
		return false
	var prize_pool_rev: int = 125000 * int(st.get("tier", 1))
	EconomyLedger.add_cash(prize_pool_rev, "eSports Entry & Merch Revenue")
	st["reputation"] = minf(5.0, float(st.get("reputation", 2.0)) + 0.15)
	return true
