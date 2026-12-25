class_name StoreScienceEngine
extends Node

## Deterministic Simulation Science Engine for Empire Sim 3D:
## - Thermodynamics: Diurnal ambient temperature curve + Newton cooling Delta-T for coolers
## - Electrical Physics: Live kW load (Coolers + HVAC + Lights) integrating into daily kWh utility bill
## - Food Science: Q10 temperature-dependent freshness/spoilage rate for perishable milk
## - Microeconomics: Constant-elasticity demand curve D(P) = (P_mkt / P)^epsilon
## - Queueing & Store Rating: Composite 1.0 - 5.0 Star Rating updated live

signal science_updated(snapshot: Dictionary)

var is_store_open: bool = true
var lights_on: bool = true
var ambient_temp_c: float = 24.0
var cooler_temp_c: float = 3.5
var power_kw: float = 2.4
var daily_kwh: float = 0.0
var milk_freshness_pct: float = 100.0
var cleanliness_pct: float = 100.0
var avg_wait_sec: float = 4.0
var store_rating: float = 4.6
var kwh_rate_cents: int = 18 # $0.18 / kWh commercial tariff

var _accum: float = 0.0


static func compute_demand_multiplier(price_cents: int, market_cents: int, elasticity: float = 2.1) -> float:
	if price_cents <= 0 or market_cents <= 0:
		return 1.0
	var ratio: float = float(market_cents) / float(price_cents)
	return clampf(pow(ratio, elasticity), 0.10, 2.20)


static func compute_ambient_temp(hour_float: float) -> float:
	# Realistic sinusoidal diurnal outdoor temperature (min 17 C at 05:00, max 31 C at 15:00)
	var phase: float = (hour_float - 9.0) * PI / 12.0
	return 24.0 + 7.0 * sin(phase)


func update_science(delta: float, stock_ratio: float, avg_price_ratio: float, trash_count: int, queue_len: int) -> void:
	var hr: float = TimeWeatherManager.get_hour_float()
	ambient_temp_c = compute_ambient_temp(hr)

	# Cooler thermodynamic load: P_cool = 0.85 kW base + 0.075 kW per degree Delta-T
	var delta_t: float = maxf(0.0, ambient_temp_c - cooler_temp_c)
	var cooler_kw: float = 0.85 + delta_t * 0.075
	var lighting_kw: float = 1.15 if lights_on else 0.08
	var hvac_kw: float = maxf(0.0, (ambient_temp_c - 22.0) * 0.18) if is_store_open else 0.15
	power_kw = cooler_kw + lighting_kw + hvac_kw

	# Integrate energy in kWh (scaled to in-game time acceleration: 1 real sec ~ 1.5 game min)
	var game_hours: float = (delta * 1.5) / 60.0
	daily_kwh += power_kw * game_hours

	# Perishable food science (Q10 spoilage accelerates if cooler warms up)
	var spoil_rate: float = 0.04 * pow(2.0, maxf(0.0, cooler_temp_c - 4.0) / 10.0)
	milk_freshness_pct = clampf(milk_freshness_pct - spoil_rate * delta, 40.0, 100.0)

	# Cleanliness & Wait Time
	cleanliness_pct = clampf(100.0 - float(trash_count) * 14.0, 25.0, 100.0)
	avg_wait_sec = lerpf(avg_wait_sec, 3.0 + float(queue_len) * 4.5, clampf(delta * 0.5, 0.0, 1.0))

	# Composite 1.0 - 5.0 Star Store Rating
	var stock_score: float = clampf(stock_ratio, 0.0, 1.0)
	var price_score: float = clampf(1.35 - absf(avg_price_ratio - 1.0) * 2.2, 0.2, 1.0)
	var wait_score: float = clampf(1.0 - maxf(0.0, avg_wait_sec - 5.0) / 25.0, 0.2, 1.0)
	var clean_score: float = cleanliness_pct / 100.0
	var light_pen: float = 0.82 if ((hr < 6.5 or hr > 18.5) and not lights_on) else 1.0
	var target_rating: float = (1.0 + 4.0 * (stock_score * 0.30 + price_score * 0.25 + wait_score * 0.25 + clean_score * 0.20)) * light_pen
	store_rating = clampf(lerpf(store_rating, target_rating, clampf(delta * 0.8, 0.0, 1.0)), 1.0, 5.0)

	_accum += delta
	if _accum >= 0.5:
		_accum = 0.0
		science_updated.emit(get_snapshot())


func get_utility_bill_cents() -> int:
	return int(round(daily_kwh * float(kwh_rate_cents)))


func get_snapshot() -> Dictionary:
	return {
		"open": is_store_open,
		"lights": lights_on,
		"ambient_c": ambient_temp_c,
		"cooler_c": cooler_temp_c,
		"power_kw": power_kw,
		"daily_kwh": daily_kwh,
		"bill_cents": get_utility_bill_cents(),
		"freshness": milk_freshness_pct,
		"cleanliness": cleanliness_pct,
		"rating": store_rating,
	}
