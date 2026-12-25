class_name HaggleDealUI
extends Control
## Car For Sale / Pawn Shop style Live Haggling Mini-Game with the Shady Street Broker.
## Counter-offer with Patience Meter risk-reward to score cheap bulk wholesale pallets!

signal deal_completed(success: bool, crates_won: int, paid_cents: int, summary_text: String)

var _panel: PanelContainer
var _title_lbl: Label
var _offer_lbl: Label
var _quote_lbl: Label
var _patience_bar: ProgressBar
var _accept_btn: Button
var _counter_smart_btn: Button
var _counter_risky_btn: Button

var _retail_cents: int = 24000
var _ask_cents: int = 15000
var _floor_cents: int = 9500
var _crates_count: int = 3
var _patience: float = 100.0
var _item_name: String = "18x Specialty Espresso Tins"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.03, 0.06, 0.62)
	add_child(dim)

	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(460.0, 320.0)
	_panel.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(Color(0.08, 0.10, 0.16, 0.96), Color(1.0, 0.78, 0.20, 0.85), 18, 2, 18))
	cc.add_child(_panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_panel.add_child(v)

	_title_lbl = UIThemeFactory.make_label("🕶️ SHADY STREET BROKER — BULK HAGGLE", 16, Color(1.0, 0.84, 0.22), HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(_title_lbl)

	_offer_lbl = UIThemeFactory.make_label("", 14, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(_offer_lbl)

	_quote_lbl = UIThemeFactory.make_label("", 12, Color(0.74, 0.92, 0.84), HORIZONTAL_ALIGNMENT_CENTER)
	_quote_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_quote_lbl)

	var pat_h := HBoxContainer.new()
	pat_h.add_theme_constant_override("separation", 8)
	v.add_child(pat_h)
	pat_h.add_child(UIThemeFactory.make_label("Broker Patience:", 12, Color(0.85, 0.88, 0.92)))
	_patience_bar = ProgressBar.new()
	_patience_bar.min_value = 0.0
	_patience_bar.max_value = 100.0
	_patience_bar.value = 100.0
	_patience_bar.show_percentage = true
	_patience_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_patience_bar.custom_minimum_size = Vector2(200.0, 18.0)
	pat_h.add_child(_patience_bar)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	v.add_child(btn_row)

	_counter_smart_btn = Button.new()
	_counter_smart_btn.text = "🤝 COUNTER -10%"
	_counter_smart_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_counter_smart_btn.custom_minimum_size = Vector2(0.0, 42.0)
	_counter_smart_btn.pressed.connect(func(): _on_counter(0.10, 24.0))
	btn_row.add_child(_counter_smart_btn)

	_counter_risky_btn = Button.new()
	_counter_risky_btn.text = "🔥 LOWBALL -22%"
	_counter_risky_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_counter_risky_btn.custom_minimum_size = Vector2(0.0, 42.0)
	_counter_risky_btn.pressed.connect(func(): _on_counter(0.22, 48.0))
	btn_row.add_child(_counter_risky_btn)

	_accept_btn = Button.new()
	_accept_btn.text = "✅ ACCEPT DEAL"
	_accept_btn.custom_minimum_size = Vector2(0.0, 44.0)
	_accept_btn.pressed.connect(_on_accept)
	v.add_child(_accept_btn)

	var walk_btn := Button.new()
	walk_btn.text = "Walk Away"
	walk_btn.custom_minimum_size = Vector2(0.0, 32.0)
	walk_btn.pressed.connect(func():
		visible = false
		deal_completed.emit(false, 0, 0, "Walked away from Broker.")
	)
	v.add_child(walk_btn)


func open_haggle() -> void:
	var deals: Array[Dictionary] = [
		{"name": "18x Specialty Espresso Tins (3 Crates)", "retail": 24000, "ask": 14500, "floor": 9500, "crates": 3},
		{"name": "18x Artisan ChokiPik Mega Boxes (3 Crates)", "retail": 21000, "ask": 13000, "floor": 8500, "crates": 3},
		{"name": "12x Imported Alpine Milk Cases (2 Crates)", "retail": 16500, "ask": 10500, "floor": 7000, "crates": 2},
	]
	var d: Dictionary = deals[randi() % deals.size()]
	_item_name = str(d["name"])
	_retail_cents = int(d["retail"])
	_ask_cents = int(d["ask"])
	_floor_cents = int(d["floor"])
	_crates_count = int(d["crates"])
	_patience = 100.0
	_quote_lbl.text = "\"Psst... fell off a distributor truck. Worth %s retail — yours today for %s.\"" % [EconomyLedger.format_money(_retail_cents), EconomyLedger.format_money(_ask_cents)]
	_refresh_labels()
	visible = true


func _refresh_labels() -> void:
	_offer_lbl.text = "%s\nBroker Asking: %s  (Retail: %s)" % [_item_name, EconomyLedger.format_money(_ask_cents), EconomyLedger.format_money(_retail_cents)]
	_patience_bar.value = _patience
	_accept_btn.text = "✅ ACCEPT DEAL (%s)" % EconomyLedger.format_money(_ask_cents)


func _on_counter(cut_pct: float, pat_drop: float) -> void:
	var proposed: int = int(round(float(_ask_cents) * (1.0 - cut_pct)))
	_patience = maxf(0.0, _patience - pat_drop)
	if _patience <= 0.0:
		visible = false
		deal_completed.emit(false, 0, 0, "😤 Broker lost patience and walked off!")
		return
	if proposed >= _floor_cents:
		_ask_cents = proposed
		_quote_lbl.text = "\"Alright, alright — you drive a hard bargain! %s, final offer?\"" % EconomyLedger.format_money(_ask_cents)
	else:
		_ask_cents = maxi(_floor_cents, int(round(float(_ask_cents) * 0.94)))
		_quote_lbl.text = "\"Too low! Best I can drop to is %s before I walk!\"" % EconomyLedger.format_money(_ask_cents)
	_refresh_labels()


func _on_accept() -> void:
	if EconomyLedger.cash_cents < _ask_cents:
		_quote_lbl.text = "\"You don't even have %s on you! Come back with cash.\"" % EconomyLedger.format_money(_ask_cents)
		return
	EconomyLedger.add_cash(-_ask_cents, "Shady Broker Bulk Deal")
	var saved: int = _retail_cents - _ask_cents
	visible = false
	deal_completed.emit(true, _crates_count, _ask_cents, "🤝 STEAL OF THE DAY! Got %d crates (saved %s vs retail)!" % [_crates_count, EconomyLedger.format_money(saved)])
