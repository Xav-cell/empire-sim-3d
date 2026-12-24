extends Node
## 242-Hour Real-Growth Empire Rank & Completion Tracker across all 16 businesses.

signal rank_promoted(new_rank: String)

var current_rank: String = "Corner Founder"

func get_completion_percent() -> float:
	var total_tiers: int = 0
	for biz_id in EconomyLedger.owned_businesses.keys():
		total_tiers += int(EconomyLedger.owned_businesses[biz_id].get("tier", 1))
	# 16 businesses x 5 tiers = 80 tier points for 100% physical empire completion
	return clampf((float(total_tiers) / 80.0) * 100.0, 0.0, 100.0)

func evaluate_rank() -> String:
	var owned: int = EconomyLedger.owned_businesses.size()
	var next_rank: String = "Corner Founder"
	if owned >= 16 and get_completion_percent() >= 95.0:
		next_rank = "Global Conglomerate"
	elif owned >= 10:
		next_rank = "Regional Mogul"
	elif owned >= 5:
		next_rank = "District Tycoon"
	elif owned >= 2:
		next_rank = "Multi-Unit Operator"
	if next_rank != current_rank:
		current_rank = next_rank
		rank_promoted.emit(current_rank)
	return current_rank
