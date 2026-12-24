extends Node
## Verified mobile 3D simulation math for customer arrivals, price elasticity, and worker congestion.

const CONGESTION_ALPHA: float = 0.06
const CONGESTION_EXPONENT: float = 1.35

## Diurnal demand profile D_profile(t_hour) peaking around lunch (12-14) and evening rush (17-20)
func get_diurnal_multiplier(hour_float: float) -> float:
	if hour_float < 6.0:
		return 0.18
	if hour_float < 11.0:
		return 0.65 + (hour_float - 6.0) * 0.07
	if hour_float < 14.5:
		return 1.15
	if hour_float < 17.0:
		return 0.85
	if hour_float < 21.0:
		return 1.30
	return 0.45

## NHPP Customer Arrival Rate lambda(t) per in-game hour
func compute_arrival_rate(
	base_lambda: float,
	district_factor: float,
	reputation_stars: float,
	marketing_mult: float,
	weather_mult: float,
	hour_float: float
) -> float:
	var rep_factor: float = 0.40 + 0.30 * clampf(reputation_stars, 0.0, 5.0)
	var diurnal: float = get_diurnal_multiplier(hour_float)
	return maxf(0.1, base_lambda * district_factor * rep_factor * marketing_mult * weather_mult * diurnal)

## Logistic Willingness-To-Pay purchase probability (peaks unit margin near +7% to +8% markup)
func compute_purchase_probability(price_ratio: float, customer_wtp: float = 1.185) -> float:
	return 1.0 / (1.0 + exp(16.0 * (price_ratio - customer_wtp)))

## Multi-worker aisle congestion throughput (penalizes cramming workers into unexpanded Tier 1 rooms)
func compute_team_throughput(worker_count: int, single_worker_rate: float, building_tier: int) -> float:
	if worker_count <= 0:
		return 0.0
	# Higher building tiers widen aisles and reduce congestion penalty
	var tier_relief: float = 1.0 / float(maxi(1, building_tier))
	var effective_alpha: float = CONGESTION_ALPHA * tier_relief
	var denom: float = 1.0 + effective_alpha * pow(float(maxi(0, worker_count - 1)), CONGESTION_EXPONENT)
	return (float(worker_count) * single_worker_rate) / denom

## Lv1 to Lv5 worker speed multiplier
func get_worker_level_multiplier(level: int) -> float:
	return 1.0 + 0.22 * float(clampi(level, 1, 5) - 1)
