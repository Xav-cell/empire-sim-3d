class_name EntertainmentDirector
extends Node
## Live Entertainment, Chaos & Arcade Feedback Engine for Empire Sim 3D (v9.0).
## Drives: Shoplifter Chases, VIP Food Critic Visits, Flash Rush Hours,
## Checkout/Stock Combo Fever Streaks, Dumpster Trick-Shot Scoring, Mystery Spin,
## and lightweight 3D rising juice popups (60 FPS mobile-safe).

signal event_banner(title: String, detail: String, color: Color)
signal combo_changed(streak: int, multiplier: float, label_text: String)
signal scoreboard_changed(stats: Dictionary)

var combo_count: int = 0
var combo_timer: float = 0.0
var combo_window: float = 10.0

var rush_hour_timer: float = 0.0
var viral_boost_timer: float = 0.0
var free_power_day: bool = false

# Persistent arcade fun stats
var shoplifters_busted: int = 0
var trick_shots_scored: int = 0
var best_combo: int = 0
var vips_impressed: int = 0
var spins_played: int = 0
var last_spin_result: String = "Tap Spin ($50) to try your luck!"

# Lightweight auto-expiring 3D floating popups
const MAX_POPUPS: int = 16
var _popups: Array[Dictionary] = []


func _process(delta: float) -> void:
	if combo_timer > 0.0:
		combo_timer = maxf(0.0, combo_timer - delta)
		if combo_timer <= 0.0 and combo_count > 0:
			combo_count = 0
			combo_changed.emit(0, 1.0, "")

	if rush_hour_timer > 0.0:
		rush_hour_timer = maxf(0.0, rush_hour_timer - delta)
		if rush_hour_timer <= 0.0:
			event_banner.emit("RUSH HOUR COMPLETE", "Great hustle! Customers returning to normal.", Color(0.24, 0.86, 0.56))

	if viral_boost_timer > 0.0:
		viral_boost_timer = maxf(0.0, viral_boost_timer - delta)

	# Animate & auto-free 3D popups
	for i in range(_popups.size() - 1, -1, -1):
		var p: Dictionary = _popups[i]
		var lbl: Label3D = p["lbl"] as Label3D
		if lbl == null or not is_instance_valid(lbl):
			_popups.remove_at(i)
			continue
		p["t"] = float(p["t"]) + delta
		var t: float = float(p["t"])
		lbl.position.y += delta * 1.15
		var alpha: float = clampf(1.0 - (t / 1.45), 0.0, 1.0)
		lbl.modulate.a = alpha
		lbl.outline_modulate.a = alpha
		if t >= 1.45:
			lbl.queue_free()
			_popups.remove_at(i)


func get_combo_multiplier() -> float:
	if combo_count >= 5:
		return 5.0
	elif combo_count >= 3:
		return 3.0
	elif combo_count >= 2:
		return 2.0
	return 1.0


func register_action(kind: String, base_bonus_cents: int, world_parent: Node3D = null, world_pos: Vector3 = Vector3.ZERO) -> int:
	combo_count += 1
	combo_timer = combo_window
	if combo_count > best_combo:
		best_combo = combo_count

	var mult: float = get_combo_multiplier()
	if rush_hour_timer > 0.0 or viral_boost_timer > 0.0:
		mult *= 1.5
	var bonus_cents: int = int(round(float(base_bonus_cents) * mult))
	if bonus_cents > 0:
		EconomyLedger.add_cash(bonus_cents, "Arcade Combo (%s)" % kind)

	var tag: String = ""
	if combo_count >= 5:
		tag = "🔥 %dx FEVER! (+%s)" % [combo_count, EconomyLedger.format_money(bonus_cents)]
	elif combo_count >= 2:
		tag = "⚡ %dx COMBO! (+%s)" % [combo_count, EconomyLedger.format_money(bonus_cents)]
	combo_changed.emit(combo_count, mult, tag)

	if world_parent != null and bonus_cents > 0:
		var pop_txt: String = "+%s" % EconomyLedger.format_money(bonus_cents)
		if combo_count >= 2:
			pop_txt += " 🔥%dx" % combo_count
		spawn_floating_popup(world_parent, world_pos, pop_txt, Color(0.98, 0.86, 0.24) if combo_count >= 3 else Color(0.28, 0.96, 0.62))

	scoreboard_changed.emit(get_stats())
	return bonus_cents


func trigger_rush_hour(duration_sec: float = 45.0) -> void:
	rush_hour_timer = maxf(rush_hour_timer, duration_sec)
	event_banner.emit("⚡ FLASH SALE RUSH HOUR!", "Shoppers swarming in! 1.5x Arcade Tips for %ds!" % int(duration_sec), Color(0.18, 0.88, 0.54))


func record_shoplifter_busted(by_crate: bool, world_parent: Node3D, world_pos: Vector3) -> int:
	shoplifters_busted += 1
	var reward: int = 9000 if by_crate else 7500
	EconomyLedger.add_cash(reward, "Shoplifter Busted Bonus")
	var msg: String = "💥 CRATE KO! BUSTED +$90" if by_crate else "🚨 BUSTED! +$75 JUSTICE"
	spawn_floating_popup(world_parent, world_pos + Vector3(0.0, 2.2, 0.0), msg, Color(0.98, 0.36, 0.28))
	event_banner.emit("🚨 SHOPLIFTER BUSTED!", "%s — Store Rating boosted!" % msg, Color(0.22, 0.90, 0.56))
	register_action("bust", 1500)
	scoreboard_changed.emit(get_stats())
	return reward


func record_trick_shot(world_parent: Node3D, world_pos: Vector3) -> int:
	trick_shots_scored += 1
	var reward: int = 2500
	EconomyLedger.add_cash(reward, "Dumpster Basketball Trick Shot")
	spawn_floating_popup(world_parent, world_pos + Vector3(0.0, 1.8, 0.0), "🏀 SWISH! +$25.00", Color(1.0, 0.68, 0.16))
	event_banner.emit("🏀 DUMPSTER TRICK SHOT!", "SWISH from downtown! +$25.00 Arcade Bonus!", Color(1.0, 0.68, 0.16))
	register_action("trick_shot", 1000)
	scoreboard_changed.emit(get_stats())
	return reward


func record_vip_impressed(world_parent: Node3D, world_pos: Vector3) -> int:
	vips_impressed += 1
	viral_boost_timer = 45.0
	var reward: int = 15000
	EconomyLedger.add_cash(reward, "VIP Food Critic Viral Feature")
	spawn_floating_popup(world_parent, world_pos + Vector3(0.0, 2.3, 0.0), "⭐ VIRAL 5★! +$150", Color(1.0, 0.86, 0.20))
	event_banner.emit("⭐ VIP CRITIC LOVED IT!", "+$150 Viral Bonus & 2x Traffic for 45s!", Color(1.0, 0.84, 0.18))
	scoreboard_changed.emit(get_stats())
	return reward


func spin_mystery_wheel(market_ref: Node = null) -> Dictionary:
	var cost: int = 5000
	if EconomyLedger.cash_cents < cost:
		last_spin_result = "Need $50.00 to spin the Mystery Wheel!"
		return {"ok": false, "title": "Not Enough Cash", "detail": last_spin_result}
	EconomyLedger.add_cash(-cost, "Mystery Crate Spin Entry")
	spins_played += 1

	var roll: int = randi() % 100
	var title: String = ""
	var detail: String = ""
	var col: Color = Color(1.0, 0.84, 0.18)

	if roll < 25:
		EconomyLedger.add_cash(25000, "Golden Mystery Crate Jackpot")
		title = "🏆 GOLDEN JACKPOT!"
		detail = "Won $250.00 Golden Mystery Crate + 2 Free Delivery Boxes!"
		if market_ref != null and market_ref.has_method("order_wholesale_crate"):
			market_ref.order_wholesale_crate(0, 6)
			market_ref.order_wholesale_crate(1, 6)
	elif roll < 50:
		trigger_rush_hour(45.0)
		title = "⚡ INSTANT RUSH HOUR!"
		detail = "45s Flash Sale Rush triggered — shoppers flooding in!"
		col = Color(0.18, 0.88, 0.54)
	elif roll < 72:
		title = "⭐ VIP CRITIC SUMMONED!"
		detail = "A famous Food Critic is walking into your store right now!"
		if market_ref != null and market_ref.has_method("spawn_vip_critic"):
			market_ref.spawn_vip_critic()
	elif roll < 88:
		free_power_day = true
		title = "🔌 FREE ELECTRICITY DAY!"
		detail = "Solar Rebate! Today's store kWh utility bill is $0.00!"
		col = Color(0.32, 0.78, 1.0)
	else:
		EconomyLedger.add_cash(1000, "Empty Box Consolation")
		title = "😂 1 EMPTY CARDBOARD BOX"
		detail = "Hilarious dud! Here's a $10.00 recycling refund."
		col = Color(0.92, 0.52, 0.24)

	last_spin_result = "%s — %s" % [title, detail]
	event_banner.emit(title, detail, col)
	scoreboard_changed.emit(get_stats())
	return {"ok": true, "title": title, "detail": detail}


func spawn_floating_popup(parent: Node3D, local_pos: Vector3, text: String, col: Color) -> void:
	if parent == null:
		return
	var lbl := Label3D.new()
	lbl.text = text
	lbl.position = local_pos
	lbl.font_size = 38
	lbl.pixel_size = 0.0045
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.modulate = col
	lbl.outline_size = 8
	lbl.outline_modulate = Color(0.05, 0.06, 0.08, 0.92)
	while _popups.size() >= MAX_POPUPS:
		var old_p: Dictionary = _popups.pop_front()
		var old_l: Label3D = old_p.get("lbl") as Label3D
		if old_l != null and is_instance_valid(old_l):
			old_l.queue_free()
	parent.add_child(lbl)
	_popups.append({"lbl": lbl, "t": 0.0})


func get_stats() -> Dictionary:
	return {
		"shoplifters_busted": shoplifters_busted,
		"trick_shots_scored": trick_shots_scored,
		"best_combo": best_combo,
		"vips_impressed": vips_impressed,
		"spins_played": spins_played,
		"combo_count": combo_count,
		"rush_active": rush_hour_timer > 0.0,
		"viral_active": viral_boost_timer > 0.0,
		"last_spin": last_spin_result,
	}
