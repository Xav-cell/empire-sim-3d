extends Node
## Citywide Regulatory Compliance, Tax Audit, and Underground Heat Manager.

signal heat_changed(new_heat: float)
signal audit_triggered(biz_id: String, fine_cents: int)

var heat_level: float = 0.0 # 0.0 to 100.0
var compliance_score: float = 95.0

func _ready() -> void:
	TimeWeatherManager.day_advanced.connect(_on_daily_compliance_check)

func add_heat(delta_heat: float) -> void:
	heat_level = clampf(heat_level + delta_heat, 0.0, 100.0)
	heat_changed.emit(heat_level)

func cool_heat_with_legal_retainer() -> bool:
	if not EconomyLedger.spend_cash(75000, "Legal Compliance Retainer"):
		return false
	add_heat(-25.0)
	compliance_score = minf(100.0, compliance_score + 5.0)
	return true

func _on_daily_compliance_check(_day: int, _weather: String) -> void:
	if EconomyLedger.owned_businesses.has("botanical_ops"):
		add_heat(3.5)
	else:
		add_heat(-2.0)
	if heat_level >= 80.0 and randf() < 0.35:
		var fine: int = 120000
		EconomyLedger.spend_cash(fine, "Regulatory Inspection Fine")
		add_heat(-30.0)
		audit_triggered.emit("botanical_ops", fine)
