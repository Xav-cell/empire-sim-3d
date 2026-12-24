class_name PharmacyBusiness
extends BusinessBase
## Business #5: 24/7 Community Pharmacy (Downtown) — OTC retail + cold-chain prescription fulfillment.

var cold_chain_integrity: float = 100.0

func _ready() -> void:
	biz_id = "pharmacy"
	base_lambda_per_hour = 16.0
	wholesale_unit_cost_cents = 900
	market_retail_cents = 2100
	super._ready()

func service_cold_chain_fridge() -> bool:
	if not EconomyLedger.spend_cash(15000, "Pharmacy Cold-Chain Calibration"):
		return false
	cold_chain_integrity = 100.0
	return true
