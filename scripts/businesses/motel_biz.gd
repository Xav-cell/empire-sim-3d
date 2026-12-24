class_name MotelBusiness
extends BusinessBase
## Business #2: Highway Sunset Motel (Desert Highway) — room turnover, housekeeping & plumbing crises.

var total_rooms: int = 6
var occupied_rooms: int = 0
var dirty_rooms: int = 0
var nightly_rate_cents: int = 8900 # $89.00/night

func _ready() -> void:
	biz_id = "motel"
	base_lambda_per_hour = 6.0
	wholesale_unit_cost_cents = 1200 # Linen & toiletries restock
	market_retail_cents = nightly_rate_cents
	super._ready()
	TimeWeatherManager.day_advanced.connect(_on_day_checkout)

func _on_day_checkout(_day: int, _weather: String) -> void:
	var st: Dictionary = get_state()
	if st.is_empty():
		return
	var tier: int = int(st.get("tier", 1))
	total_rooms = 6 + (tier - 1) * 5
	var booked: int = mini(total_rooms - dirty_rooms, maxi(1, int(round(float(total_rooms) * 0.72))))
	occupied_rooms = booked
	EconomyLedger.add_cash(booked * nightly_rate_cents, "Motel Nightly Bookings (%d rooms)" % booked)
	var staff_cnt: int = (st.get("workers", []) as Array).size()
	dirty_rooms = maxi(0, booked - staff_cnt * 4)
