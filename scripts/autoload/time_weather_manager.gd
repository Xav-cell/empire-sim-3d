extends Node
## 24-real-minute in-game day cycle, sleep-to-advance-day, and 5 dynamic weather states.

signal time_updated(day: int, hour: int, minute: int)
signal day_advanced(new_day: int, weather: String)
signal weather_changed(new_weather: String)

const REAL_SECONDS_PER_GAME_DAY: float = 1440.0 # 24 real minutes = 24 in-game hours (1 real sec = 1 game min)
const WEATHER_STATES: PackedStringArray = ["Sunny", "Golden Hour", "Overcast", "Rainstorm", "Mountain Fog"]

var current_day: int = 1
var game_minutes: float = 480.0 # Start at 08:00 AM
var current_weather: String = "Sunny"
var time_scale: float = 1.0
var is_paused: bool = false

var _last_emitted_minute: int = -1

func _process(delta: float) -> void:
	if is_paused:
		return
	game_minutes += delta * time_scale
	if game_minutes >= 1440.0:
		game_minutes -= 1440.0
		_advance_day_internal()
	var cur_min: int = int(game_minutes)
	if cur_min != _last_emitted_minute:
		_last_emitted_minute = cur_min
		time_updated.emit(current_day, get_hour(), get_minute())

func get_hour() -> int:
	return int(game_minutes / 60.0) % 24

func get_minute() -> int:
	return int(game_minutes) % 60

func get_hour_float() -> float:
	return game_minutes / 60.0

func get_clock_string() -> String:
	return "Day %d  %02d:%02d" % [current_day, get_hour(), get_minute()]

func sleep_until_morning() -> void:
	game_minutes = 420.0 # 07:00 AM next day
	_advance_day_internal()
	_last_emitted_minute = int(game_minutes)
	time_updated.emit(current_day, get_hour(), get_minute())

func _advance_day_internal() -> void:
	current_day += 1
	# Deduct daily rent across owned businesses
	for biz_id in EconomyLedger.owned_businesses.keys():
		var entry: Dictionary = EconomyLedger.get_catalog_entry(biz_id)
		if not entry.is_empty():
			var tier: int = int(EconomyLedger.owned_businesses[biz_id].get("tier", 1))
			var rent: int = int(entry["base_daily_rent"]) * tier
			EconomyLedger.spend_cash(rent, "Daily Rent: " + entry["name"])
	# Roll next weather state
	current_weather = WEATHER_STATES[randi() % WEATHER_STATES.size()]
	weather_changed.emit(current_weather)
	day_advanced.emit(current_day, current_weather)
	SaveManager.save_game()

func get_weather_foot_traffic_multiplier() -> float:
	match current_weather:
		"Sunny": return 1.05
		"Golden Hour": return 1.12
		"Overcast": return 0.96
		"Rainstorm": return 0.78
		"Mountain Fog": return 0.85
	return 1.0

func serialize() -> Dictionary:
	return {
		"current_day": current_day,
		"game_minutes": game_minutes,
		"current_weather": current_weather
	}

func deserialize(data: Dictionary) -> void:
	current_day = int(data.get("current_day", 1))
	game_minutes = float(data.get("game_minutes", 480.0))
	current_weather = str(data.get("current_weather", "Sunny"))
