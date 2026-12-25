class_name CheckoutRegisterUI
extends Control

## Authentic Supermarket Simulator Checkout Register POS Mini-Game:
## 1) Tap items on the conveyor belt to scan them (live running total)
## 2) Customer pays Cash (hand back exact change with $10/$5/$1/$0.50 bills/coins)
##    or Credit Card (enter exact total on POS keypad).

signal checkout_completed(earned_cents: int)
signal checkout_closed()

var _card: PanelContainer
var _item_list_box: VBoxContainer
var _total_lbl: Label
var _paid_lbl: Label
var _change_due_lbl: Label
var _given_lbl: Label
var _status_lbl: Label
var _cash_panel: VBoxContainer
var _scan_btn: Button
var _finish_btn: Button

var _items_to_scan: Array[Dictionary] = []
var _scanned_count: int = 0
var _running_total_cents: int = 0
var _customer_paid_cents: int = 0
var _change_given_cents: int = 0
var _is_card_payment: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.04, 0.07, 0.56)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_card = PanelContainer.new()
	_card.custom_minimum_size = Vector2(560.0, 440.0)
	_card.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(Color(0.07, 0.09, 0.13, 0.97), Color(0.22, 0.82, 0.54, 0.65), 18, 2, 18))
	center.add_child(_card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_card.add_child(v)

	# Header
	var hdr := HBoxContainer.new()
	v.add_child(hdr)
	var title := UIThemeFactory.make_label("POS CASH REGISTER  •  LANE 2", 18, Color(0.32, 0.96, 0.66))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)
	var close_b := Button.new()
	close_b.text = "X"
	close_b.custom_minimum_size = Vector2(36.0, 32.0)
	UIThemeFactory.style_button(close_b, UIThemeFactory.COL_CRIMSON, 8, 13, true)
	close_b.pressed.connect(close_register)
	hdr.add_child(close_b)

	# Two-column POS screen: Left = Conveyor Items, Right = Digital POS Register Readout
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 14)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(cols)

	# Left: Conveyor Belt Queue
	var left_panel := PanelContainer.new()
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(Color(0.10, 0.12, 0.16, 0.95), Color(1, 1, 1, 0.10), 12, 1, 10))
	cols.add_child(left_panel)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 6)
	left_panel.add_child(lv)
	lv.add_child(UIThemeFactory.make_label("CONVEYOR BELT ITEMS", 12, Color(0.70, 0.78, 0.88)))
	_item_list_box = VBoxContainer.new()
	_item_list_box.add_theme_constant_override("separation", 5)
	_item_list_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lv.add_child(_item_list_box)

	_scan_btn = Button.new()
	_scan_btn.text = "SCAN NEXT ITEM"
	_scan_btn.custom_minimum_size = Vector2(0.0, 42.0)
	UIThemeFactory.style_button(_scan_btn, UIThemeFactory.COL_CYAN, 10, 14, true)
	_scan_btn.pressed.connect(_scan_next_item)
	lv.add_child(_scan_btn)

	# Right: POS Digital Screen + Cash Drawer Buttons
	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(Color(0.05, 0.08, 0.11, 0.98), Color(0.20, 0.80, 0.52, 0.40), 12, 1, 12))
	cols.add_child(right_panel)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	right_panel.add_child(rv)

	_total_lbl = UIThemeFactory.make_label("TOTAL:      $0.00", 16, Color.WHITE)
	_paid_lbl = UIThemeFactory.make_label("RECEIVED:   $0.00", 15, Color(0.65, 0.86, 1.0))
	_change_due_lbl = UIThemeFactory.make_label("CHANGE DUE: $0.00", 16, Color(0.98, 0.82, 0.28))
	_given_lbl = UIThemeFactory.make_label("GIVING:     $0.00", 16, Color(0.32, 0.96, 0.64))
	rv.add_child(_total_lbl)
	rv.add_child(_paid_lbl)
	rv.add_child(_change_due_lbl)
	rv.add_child(_given_lbl)

	_status_lbl = UIThemeFactory.make_label("Tap SCAN to ring up groceries.", 12, Color(0.75, 0.82, 0.90))
	rv.add_child(_status_lbl)

	_cash_panel = VBoxContainer.new()
	_cash_panel.add_theme_constant_override("separation", 6)
	rv.add_child(_cash_panel)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 6)
	_cash_panel.add_child(row1)
	for denom in [[1000, "+$10"], [500, "+$5"], [100, "+$1"]]:
		var b := Button.new()
		b.text = str(denom[1])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0.0, 36.0)
		UIThemeFactory.style_button(b, Color(0.14, 0.42, 0.26), 8, 13, true)
		var val: int = int(denom[0])
		b.pressed.connect(func(): _add_change(val))
		row1.add_child(b)

	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 6)
	_cash_panel.add_child(row2)
	for denom in [[50, "+$0.50"], [25, "+$0.25"], [10, "+$0.10"]]:
		var b2 := Button.new()
		b2.text = str(denom[1])
		b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b2.custom_minimum_size = Vector2(0.0, 34.0)
		UIThemeFactory.style_button(b2, Color(0.24, 0.30, 0.40), 8, 12, true)
		var val2: int = int(denom[0])
		b2.pressed.connect(func(): _add_change(val2))
		row2.add_child(b2)

	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 8)
	rv.add_child(act_row)
	var clr := Button.new()
	clr.text = "RESET"
	clr.custom_minimum_size = Vector2(78.0, 40.0)
	UIThemeFactory.style_button(clr, Color(0.28, 0.30, 0.36), 8, 12, true)
	clr.pressed.connect(func():
		_change_given_cents = 0
		_refresh_readout()
	)
	act_row.add_child(clr)

	_finish_btn = Button.new()
	_finish_btn.text = "COMPLETE SALE"
	_finish_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_finish_btn.custom_minimum_size = Vector2(0.0, 40.0)
	UIThemeFactory.style_button(_finish_btn, UIThemeFactory.COL_EMERALD, 10, 14, true)
	_finish_btn.pressed.connect(_try_finish_sale)
	act_row.add_child(_finish_btn)


func open_for_customer(basket: Array[Dictionary]) -> void:
	_items_to_scan = basket.duplicate(true)
	_scanned_count = 0
	_running_total_cents = 0
	_change_given_cents = 0
	var total_all: int = 0
	for it in _items_to_scan:
		total_all += int(it.get("price_cents", 450))
	_is_card_payment = (randf() < 0.30)
	if _is_card_payment:
		_customer_paid_cents = total_all
	else:
		# Round up to next $5 or $10 bill
		var bill: int = ((total_all / 500) + 1) * 500
		if bill - total_all < 100:
			bill += 500
		_customer_paid_cents = bill
	visible = true
	_refresh_items_list()
	_refresh_readout()


func close_register() -> void:
	visible = false
	checkout_closed.emit()


func _refresh_items_list() -> void:
	for c in _item_list_box.get_children():
		c.queue_free()
	for i in range(_items_to_scan.size()):
		var it: Dictionary = _items_to_scan[i]
		var scanned: bool = i < _scanned_count
		var prefix: String = "[OK] " if scanned else "[  ] "
		var col: Color = Color(0.32, 0.96, 0.64) if scanned else Color(0.92, 0.94, 0.98)
		var lbl := UIThemeFactory.make_label("%s%s  —  $%.2f" % [prefix, str(it.get("name", "Grocery Item")), float(it.get("price_cents", 450)) / 100.0], 13, col)
		_item_list_box.add_child(lbl)


func _scan_next_item() -> void:
	if _scanned_count >= _items_to_scan.size():
		return
	var it: Dictionary = _items_to_scan[_scanned_count]
	_running_total_cents += int(it.get("price_cents", 450))
	_scanned_count += 1
	_refresh_items_list()
	_refresh_readout()


func _add_change(cents: int) -> void:
	if _scanned_count < _items_to_scan.size():
		return
	_change_given_cents += cents
	_refresh_readout()


func _refresh_readout() -> void:
	var all_scanned: bool = (_scanned_count >= _items_to_scan.size())
	_total_lbl.text = "TOTAL:      $%.2f" % (float(_running_total_cents) / 100.0)
	if not all_scanned:
		_paid_lbl.text = "RECEIVED:   Scanning (%d/%d)..." % [_scanned_count, _items_to_scan.size()]
		_change_due_lbl.text = "CHANGE DUE: --"
		_given_lbl.text = "GIVING:     $0.00"
		_status_lbl.text = "Tap SCAN NEXT ITEM to scan customer basket."
		_scan_btn.disabled = false
		_cash_panel.visible = false
	else:
		_scan_btn.disabled = true
		var due: int = maxi(0, _customer_paid_cents - _running_total_cents)
		if _is_card_payment:
			_paid_lbl.text = "PAID (CARD): $%.2f" % (float(_customer_paid_cents) / 100.0)
			_change_due_lbl.text = "CHANGE DUE: $0.00 (CARD)"
			_given_lbl.text = "APPROVED ✓"
			_status_lbl.text = "Card authorized! Tap COMPLETE SALE."
			_cash_panel.visible = false
		else:
			_paid_lbl.text = "PAID (CASH): $%.2f" % (float(_customer_paid_cents) / 100.0)
			_change_due_lbl.text = "CHANGE DUE: $%.2f" % (float(due) / 100.0)
			_given_lbl.text = "GIVING:     $%.2f" % (float(_change_given_cents) / 100.0)
			_cash_panel.visible = true
			if _change_given_cents == due:
				_status_lbl.text = "Exact change ready! Tap COMPLETE SALE."
			elif _change_given_cents > due:
				_status_lbl.text = "Too much change! Tap RESET."
			else:
				_status_lbl.text = "Tap bills/coins to make exact change."


func _try_finish_sale() -> void:
	if _scanned_count < _items_to_scan.size():
		_scan_next_item()
		return
	var due: int = maxi(0, _customer_paid_cents - _running_total_cents)
	if (not _is_card_payment) and _change_given_cents != due:
		_status_lbl.text = "Need exact change: $%.2f (Tap RESET if over)" % (float(due) / 100.0)
		return
	visible = false
	checkout_completed.emit(_running_total_cents)
