extends CanvasLayer
## Clean commercial mobile UI:
## - Live orbiting Title Screen
## - Minimal Top HUD (Cash, Day/Clock/OPEN, Store Level XP, 1-Line Guided Objective)
## - Ergonomic Left Joystick + Contextual Right Action Button
## - Playable Cash Register Minigame (Barcode Scan + Cash Change Drawer + Card Terminal)
## - Price Tag Setter Modal + Market OS Store Computer (Order Stock & Hire Staff) + Day Summary

@export var player_path: NodePath
@export var store_path: NodePath
@export var title_cam_path: NodePath

var _player: Node
var _store: Node
var _title_cam: Camera3D

# HUD widgets
var _cash_lbl: Label
var _clock_lbl: Label
var _status_badge: PanelContainer
var _status_lbl: Label
var _lvl_lbl: Label
var _xp_bar: ProgressBar
var _quest_lbl: Label
var _box_pill: PanelContainer
var _box_lbl: Label

var _crosshair: Panel
var _prompt_pill: PanelContainer
var _prompt_lbl: Label
var _action_btn: Button
var _drop_btn: Button
var _sprint_btn: Button

# Virtual Joystick
var _joy_pad: Control
var _joy_knob: Panel
var _joy_touch_id: int = -1
var _joy_center := Vector2(88.0, 88.0)
var _joy_radius: float = 64.0

# Overlays
var _title_overlay: Control
var _register_modal: Control
var _price_modal: Control
var _pc_modal: Control
var _day_modal: Control
var _toast_box: PanelContainer
var _toast_lbl: Label
var _toast_timer: float = 0.0

# Register Minigame State
var _reg_items: Array[Dictionary] = []
var _reg_scanned_idx: int = 0
var _reg_total: float = 0.0
var _reg_is_card: bool = false
var _reg_cash_given: float = 0.0
var _reg_change_built: float = 0.0
var _reg_list_vbox: VBoxContainer
var _reg_total_lbl: Label
var _reg_pay_box: VBoxContainer
var _reg_scan_btn: Button
var _reg_finish_btn: Button

# Price Modal State
var _price_pid: String = "milk"
var _price_title_lbl: Label
var _price_val_lbl: Label
var _price_fair_lbl: Label

# PC Modal State
var _pc_content: VBoxContainer
var _pc_tab: String = "stock"

var _orbit_angle: float = 0.0

func _ready() -> void:
	Engine.max_fps = 60
	_player = get_node_or_null(player_path)
	_store = get_node_or_null(store_path)
	_title_cam = get_node_or_null(title_cam_path) as Camera3D

	if _player != null and _store != null:
		_player.set_store_ref(_store)
		_store.set_player_ref(_player)

	_build_hud()
	_build_register_modal()
	_build_price_modal()
	_build_pc_modal()
	_build_day_summary_modal()
	_build_title_screen()

	GameState.cash_changed.connect(func(c: float): _cash_lbl.text = "$%.2f" % c)
	GameState.xp_changed.connect(func(lv: int, xp: int, nxt: int):
		_lvl_lbl.text = "LV.%d" % lv
		_xp_bar.max_value = float(nxt)
		_xp_bar.value = float(xp)
	)
	GameState.clock_changed.connect(func(d: int, h: int, m: int, is_open: bool):
		_clock_lbl.text = "Day %d  %02d:%02d" % [d, h, m]
		_status_lbl.text = "OPEN" if is_open else "CLOSED"
		_status_badge.add_theme_stylebox_override("panel", UITheme.panel_style(UITheme.COL_EMERALD if is_open else UITheme.COL_RED, 8))
	)
	GameState.quest_changed.connect(func(txt: String, _k: String): _quest_lbl.text = "▶  " + txt)
	GameState.toast_emitted.connect(_show_toast)
	GameState.day_ended.connect(_show_day_summary)

	if _player != null:
		_player.target_changed.connect(_on_target_changed)
		_player.box_changed.connect(_on_box_changed)
	if _store != null:
		_store.open_register_requested.connect(_open_register_modal)
		_store.open_price_editor_requested.connect(_open_price_modal)
		_store.open_computer_requested.connect(_open_pc_modal)

	GameState.refresh_all_signals()
	if _title_cam != null:
		_title_cam.current = true

func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_box.visible = false
	if _title_overlay != null and _title_overlay.visible and _title_cam != null:
		_orbit_angle += delta * 0.22
		var r: float = 15.5
		_title_cam.global_position = Vector3(sin(_orbit_angle) * r, 5.2, -5.0 + cos(_orbit_angle) * r * 0.65)
		_title_cam.look_at(Vector3(0.0, 2.0, -6.0), Vector3.UP)

func _build_hud() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# --- TOP-LEFT: Cash, Clock/OPEN, Level XP, 1-Line Guided Mission ---
	var tl := VBoxContainer.new()
	tl.position = Vector2(22, 16)
	tl.add_theme_constant_override("separation", 6)
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(tl)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 8)
	tl.add_child(top_row)

	var cash_p := PanelContainer.new()
	cash_p.add_theme_stylebox_override("panel", UITheme.panel_style(UITheme.COL_BG, 10, UITheme.COL_EMERALD, 1))
	_cash_lbl = UITheme.make_label("$500.00", 20, UITheme.COL_EMERALD)
	cash_p.add_child(_cash_lbl)
	top_row.add_child(cash_p)

	var clk_p := PanelContainer.new()
	clk_p.add_theme_stylebox_override("panel", UITheme.panel_style(UITheme.COL_BG, 10))
	var clk_h := HBoxContainer.new()
	clk_h.add_theme_constant_override("separation", 8)
	_clock_lbl = UITheme.make_label("Day 1  09:00", 15, UITheme.COL_TEXT)
	clk_h.add_child(_clock_lbl)
	_status_badge = PanelContainer.new()
	_status_badge.add_theme_stylebox_override("panel", UITheme.panel_style(UITheme.COL_RED, 8))
	_status_lbl = UITheme.make_label("CLOSED", 12, Color.WHITE)
	_status_badge.add_child(_status_lbl)
	clk_h.add_child(_status_badge)
	clk_p.add_child(clk_h)
	top_row.add_child(clk_p)

	# Level & XP Bar
	var xp_p := PanelContainer.new()
	xp_p.add_theme_stylebox_override("panel", UITheme.panel_style(UITheme.COL_BG, 10))
	var xp_h := HBoxContainer.new()
	xp_h.add_theme_constant_override("separation", 8)
	_lvl_lbl = UITheme.make_label("LV.1", 13, UITheme.COL_AMBER)
	xp_h.add_child(_lvl_lbl)
	_xp_bar = ProgressBar.new()
	_xp_bar.custom_minimum_size = Vector2(130, 12)
	_xp_bar.show_percentage = false
	xp_h.add_child(_xp_bar)
	xp_p.add_child(xp_h)
	top_row.add_child(xp_p)

	# 1-Line Guided Mission Pill
	var q_p := PanelContainer.new()
	q_p.add_theme_stylebox_override("panel", UITheme.panel_style(Color(0.08, 0.11, 0.16, 0.86), 10, UITheme.COL_AMBER, 1))
	_quest_lbl = UITheme.make_label("▶  Grab a Delivery Box outside the door", 14, Color(1.0, 0.94, 0.78))
	q_p.add_child(_quest_lbl)
	tl.add_child(q_p)

	# Held Box Indicator Pill
	_box_pill = PanelContainer.new()
	_box_pill.add_theme_stylebox_override("panel", UITheme.panel_style(Color(0.10, 0.24, 0.18, 0.90), 10, UITheme.COL_EMERALD, 1))
	_box_lbl = UITheme.make_label("", 14, Color.WHITE)
	_box_pill.add_child(_box_lbl)
	_box_pill.visible = false
	tl.add_child(_box_pill)

	# --- TOP-RIGHT: Quick Tablet PC & End Day / Save Buttons ---
	var tr := HBoxContainer.new()
	tr.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tr.position = Vector2(-235, 16)
	tr.add_theme_constant_override("separation", 8)
	root.add_child(tr)

	var pc_btn := UITheme.make_button("SHOP / PC", UITheme.COL_SKY, 14, 10)
	pc_btn.custom_minimum_size = Vector2(110, 42)
	pc_btn.pressed.connect(_open_pc_modal)
	tr.add_child(pc_btn)

	var end_btn := UITheme.make_button("END DAY", Color(0.24, 0.28, 0.36, 0.92), 13, 10)
	end_btn.custom_minimum_size = Vector2(96, 42)
	end_btn.pressed.connect(func(): GameState.end_current_day())
	tr.add_child(end_btn)

	# --- CENTER: Minimal Crosshair + Contextual Target Label ---
	_crosshair = Panel.new()
	_crosshair.set_anchors_preset(Control.PRESET_CENTER)
	_crosshair.position = Vector2(-5, -5)
	_crosshair.size = Vector2(10, 10)
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crosshair.add_theme_stylebox_override("panel", UITheme.panel_style(Color(1, 1, 1, 0.85), 5, Color(0, 0, 0, 0.5), 1))
	root.add_child(_crosshair)

	_prompt_pill = PanelContainer.new()
	_prompt_pill.set_anchors_preset(Control.PRESET_CENTER)
	_prompt_pill.position = Vector2(-160, 22)
	_prompt_pill.custom_minimum_size = Vector2(320, 34)
	_prompt_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_pill.add_theme_stylebox_override("panel", UITheme.panel_style(UITheme.COL_BG, 14, UITheme.COL_EMERALD, 1))
	_prompt_lbl = UITheme.make_label("", 14, Color.WHITE)
	_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_pill.add_child(_prompt_lbl)
	_prompt_pill.visible = false
	root.add_child(_prompt_pill)

	# --- BOTTOM-LEFT: Smooth Translucent Virtual Joystick ---
	_joy_pad = Control.new()
	_joy_pad.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_joy_pad.position = Vector2(32, -210)
	_joy_pad.size = Vector2(176, 176)
	_joy_pad.gui_input.connect(_on_joy_input)
	root.add_child(_joy_pad)

	var jbase := Panel.new()
	jbase.position = Vector2(14, 14)
	jbase.size = Vector2(148, 148)
	jbase.mouse_filter = Control.MOUSE_FILTER_IGNORE
	jbase.add_theme_stylebox_override("panel", UITheme.panel_style(Color(1, 1, 1, 0.10), 74, Color(1, 1, 1, 0.30), 2))
	_joy_pad.add_child(jbase)

	_joy_knob = Panel.new()
	_joy_knob.size = Vector2(58, 58)
	_joy_knob.position = _joy_center - Vector2(29, 29)
	_joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_knob.add_theme_stylebox_override("panel", UITheme.panel_style(Color(1, 1, 1, 0.72), 29, Color.WHITE, 2))
	_joy_pad.add_child(_joy_knob)

	# --- BOTTOM-RIGHT: Ergonomic Action Button + Sprint + Jump + Drop ---
	var br := Control.new()
	br.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	br.position = Vector2(-240, -220)
	br.size = Vector2(220, 200)
	br.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(br)

	_action_btn = UITheme.make_button("USE", UITheme.COL_EMERALD, 16, 44)
	_action_btn.position = Vector2(114, 96)
	_action_btn.size = Vector2(88, 88)
	_action_btn.disabled = true
	_action_btn.pressed.connect(func():
		if _player != null:
			_player.trigger_interact()
	)
	br.add_child(_action_btn)

	var jump_btn := UITheme.make_button("JUMP", Color(0.18, 0.22, 0.30, 0.86), 12, 30)
	jump_btn.position = Vector2(138, 22)
	jump_btn.size = Vector2(60, 60)
	jump_btn.pressed.connect(func():
		if _player != null:
			_player.trigger_jump()
	)
	br.add_child(jump_btn)

	_sprint_btn = UITheme.make_button("RUN", Color(0.18, 0.22, 0.30, 0.86), 12, 30)
	_sprint_btn.position = Vector2(44, 114)
	_sprint_btn.size = Vector2(60, 60)
	_sprint_btn.pressed.connect(func():
		if _player != null:
			var on: bool = _player.toggle_sprint()
			_sprint_btn.add_theme_stylebox_override("normal", UITheme.panel_style(UITheme.COL_AMBER if on else Color(0.18, 0.22, 0.30, 0.86), 30))
	)
	br.add_child(_sprint_btn)

	_drop_btn = UITheme.make_button("DROP", UITheme.COL_RED, 12, 28)
	_drop_btn.position = Vector2(56, 38)
	_drop_btn.size = Vector2(60, 56)
	_drop_btn.visible = false
	_drop_btn.pressed.connect(func():
		if _player != null:
			_player.drop_box_to_ground()
	)
	br.add_child(_drop_btn)

	# --- TOAST BANNER ---
	_toast_box = PanelContainer.new()
	_toast_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_box.position = Vector2(-210, 68)
	_toast_box.custom_minimum_size = Vector2(420, 44)
	_toast_box.add_theme_stylebox_override("panel", UITheme.panel_style(UITheme.COL_CARD, 12, UITheme.COL_EMERALD, 2))
	_toast_lbl = UITheme.make_label("", 15, Color.WHITE)
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_box.add_child(_toast_lbl)
	_toast_box.visible = false
	root.add_child(_toast_box)

func _on_joy_input(event: InputEvent) -> void:
	if _player == null or _player.ui_locked:
		return
	if event is InputEventScreenTouch:
		if event.pressed and _joy_touch_id == -1:
			_joy_touch_id = event.index
			_update_joy(event.position)
		elif not event.pressed and event.index == _joy_touch_id:
			_joy_touch_id = -1
			_joy_knob.position = _joy_center - Vector2(29, 29)
			_player.move_input = Vector2.ZERO
	elif event is InputEventScreenDrag and event.index == _joy_touch_id:
		_update_joy(event.position)

func _update_joy(pos: Vector2) -> void:
	var delta: Vector2 = pos - _joy_center
	if delta.length() > _joy_radius:
		delta = delta.normalized() * _joy_radius
	_joy_knob.position = _joy_center + delta - Vector2(29, 29)
	_player.move_input = delta / _joy_radius

func _on_target_changed(label_text: String, btn_text: String, can_interact: bool) -> void:
	if label_text.is_empty():
		_prompt_pill.visible = false
		_action_btn.text = "USE"
		_action_btn.disabled = true
		_crosshair.add_theme_stylebox_override("panel", UITheme.panel_style(Color(1, 1, 1, 0.8), 5))
	else:
		_prompt_pill.visible = true
		_prompt_lbl.text = label_text
		_action_btn.text = btn_text if not btn_text.is_empty() else "USE"
		_action_btn.disabled = not can_interact
		_crosshair.add_theme_stylebox_override("panel", UITheme.panel_style(UITheme.COL_EMERALD if can_interact else UITheme.COL_AMBER, 5))

func _on_box_changed(pid: String, qty: int) -> void:
	if pid.is_empty():
		_box_pill.visible = false
		_drop_btn.visible = false
	else:
		var p: Dictionary = GameState.get_product(pid)
		_box_pill.visible = true
		_box_lbl.text = "Holding: %s Box (%d left)" % [p["name"], qty] if qty > 0 else "Holding: Empty Box (Trash outside for +$2)"
		_drop_btn.visible = true

func _show_toast(title: String, msg: String, accent: Color) -> void:
	_toast_box.add_theme_stylebox_override("panel", UITheme.panel_style(UITheme.COL_CARD, 12, accent, 2))
	_toast_lbl.text = "%s — %s" % [title, msg]
	_toast_box.visible = true
	_toast_timer = 3.2

func _set_modal_lock(locked: bool) -> void:
	if _player != null:
		_player.ui_locked = locked

# ==============================================================================
# TITLE SCREEN (Live Orbiting Storefront)
# ==============================================================================
func _build_title_screen() -> void:
	_title_overlay = Control.new()
	_title_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_title_overlay)

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.position = Vector2(-240, -140)
	card.custom_minimum_size = Vector2(480, 260)
	card.add_theme_stylebox_override("panel", UITheme.panel_style(Color(0.06, 0.09, 0.14, 0.90), 20, UITheme.COL_EMERALD, 2))
	_title_overlay.add_child(card)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	card.add_child(v)

	var h1 := UITheme.make_label("EMPIRE MARKET 3D", 32, Color.WHITE)
	h1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(h1)

	var sub := UITheme.make_label("Stock Shelves • Set Prices • Run Checkout • Grow Your Store", 14, UITheme.COL_MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)

	var play_btn := UITheme.make_button("PLAY GAME", UITheme.COL_EMERALD, 20, 14)
	play_btn.custom_minimum_size = Vector2(260, 56)
	play_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	play_btn.pressed.connect(func():
		SFXEngine.play("click")
		_title_overlay.visible = false
		GameState.is_paused = false
		if _player != null:
			_player.ui_locked = false
			var pcam: Camera3D = _player.get_node_or_null("Camera3D") as Camera3D
			if pcam != null:
				pcam.current = true
	)
	v.add_child(play_btn)

# ==============================================================================
# PLAYABLE CASH REGISTER MINIGAME (Scan Items -> Cash Change Drawer / Card)
# ==============================================================================
func _build_register_modal() -> void:
	_register_modal = ColorRect.new()
	_register_modal.color = Color(0.02, 0.04, 0.07, 0.65)
	_register_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_register_modal.visible = false
	add_child(_register_modal)

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.position = Vector2(-280, -230)
	card.custom_minimum_size = Vector2(560, 460)
	card.add_theme_stylebox_override("panel", UITheme.panel_style(UITheme.COL_CARD, 16, UITheme.COL_EMERALD, 2))
	_register_modal.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)

	var hdr := HBoxContainer.new()
	hdr.add_child(UITheme.make_label("CHECKOUT REGISTER — LANE 1", 19, UITheme.COL_EMERALD))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(sp)
	var close_b := UITheme.make_button("X", UITheme.COL_RED, 14, 8)
	close_b.custom_minimum_size = Vector2(36, 32)
	close_b.pressed.connect(func():
		_register_modal.visible = false
		_set_modal_lock(false)
	)
	hdr.add_child(close_b)
	v.add_child(hdr)

	_reg_list_vbox = VBoxContainer.new()
	_reg_list_vbox.add_theme_constant_override("separation", 6)
	v.add_child(_reg_list_vbox)

	_reg_total_lbl = UITheme.make_label("Total: $0.00", 20, Color.WHITE)
	v.add_child(_reg_total_lbl)

	_reg_scan_btn = UITheme.make_button("SCAN NEXT ITEM (BEEP)", UITheme.COL_SKY, 17, 12)
	_reg_scan_btn.custom_minimum_size = Vector2(0, 48)
	_reg_scan_btn.pressed.connect(_on_scan_next)
	v.add_child(_reg_scan_btn)

	_reg_pay_box = VBoxContainer.new()
	_reg_pay_box.add_theme_constant_override("separation", 8)
	v.add_child(_reg_pay_box)

func _open_register_modal(customer_data: Dictionary) -> void:
	_set_modal_lock(true)
	_reg_items.clear()
	_reg_scanned_idx = 0
	_reg_total = 0.0
	for pid in customer_data["basket"]:
		var p: Dictionary = GameState.get_product(str(pid))
		_reg_items.append({"name": str(p["name"]), "price": float(p["player_price"]), "scanned": false})
	_reg_is_card = (randi() % 2 == 0)
	_reg_change_built = 0.0
	_register_modal.visible = true
	_refresh_register_ui()

func _refresh_register_ui() -> void:
	for ch in _reg_list_vbox.get_children():
		ch.queue_free()
	for ch in _reg_pay_box.get_children():
		ch.queue_free()

	for it in _reg_items:
		var status: String = "[SCANNED]" if it["scanned"] else "[ON BELT]"
		var col: Color = UITheme.COL_EMERALD if it["scanned"] else UITheme.COL_MUTED
		_reg_list_vbox.add_child(UITheme.make_label("%s  %s — $%.2f" % [status, it["name"], it["price"]], 15, col))

	_reg_total_lbl.text = "Scanned Total: $%.2f" % _reg_total
	var all_scanned: bool = (_reg_scanned_idx >= _reg_items.size())
	_reg_scan_btn.visible = not all_scanned

	if all_scanned:
		if _reg_is_card:
			_reg_pay_box.add_child(UITheme.make_label("Customer pays by CREDIT CARD — Total: $%.2f" % _reg_total, 15, UITheme.COL_SKY))
			var charge_btn := UITheme.make_button("APPROVE CARD ($%.2f)" % _reg_total, UITheme.COL_EMERALD, 17, 12)
			charge_btn.custom_minimum_size = Vector2(0, 50)
			charge_btn.pressed.connect(_finish_register_sale)
			_reg_pay_box.add_child(charge_btn)
		else:
			if _reg_cash_given <= 0.01:
				var bills: Array[float] = [10.0, 20.0, 50.0, 100.0]
				_reg_cash_given = ceilf(_reg_total / 5.0) * 5.0
				for b in bills:
					if b >= _reg_total:
						_reg_cash_given = b
						break
			var due: float = snappedf(_reg_cash_given - _reg_total, 0.01)
			_reg_pay_box.add_child(UITheme.make_label("Cash Given: $%.2f   |   Change Due: $%.2f   |   In Hand: $%.2f" % [_reg_cash_given, due, _reg_change_built], 14, UITheme.COL_AMBER))

			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 6)
			for denom in [10.0, 5.0, 1.0, 0.50, 0.10]:
				var db := UITheme.make_button("+$%.2f" % denom, Color(0.20, 0.28, 0.38), 14, 8)
				db.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				db.custom_minimum_size = Vector2(0, 44)
				db.pressed.connect(func():
					SFXEngine.play("click")
					_reg_change_built = snappedf(_reg_change_built + denom, 0.01)
					_refresh_register_ui()
				)
				row.add_child(db)
			_reg_pay_box.add_child(row)

			var row2 := HBoxContainer.new()
			row2.add_theme_constant_override("separation", 8)
			var clr := UITheme.make_button("RESET", UITheme.COL_RED, 14, 10)
			clr.custom_minimum_size = Vector2(96, 46)
			clr.pressed.connect(func():
				_reg_change_built = 0.0
				_refresh_register_ui()
			)
			row2.add_child(clr)

			var ok_match: bool = absf(_reg_change_built - due) <= 0.02
			var done := UITheme.make_button("GIVE CHANGE & COMPLETE" if ok_match else "MATCH $%.2f CHANGE" % due, UITheme.COL_EMERALD if ok_match else Color(0.26, 0.30, 0.36), 15, 10)
			done.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			done.custom_minimum_size = Vector2(0, 46)
			done.disabled = not ok_match
			done.pressed.connect(_finish_register_sale)
			row2.add_child(done)
			_reg_pay_box.add_child(row2)

func _on_scan_next() -> void:
	if _reg_scanned_idx >= _reg_items.size():
		return
	var it: Dictionary = _reg_items[_reg_scanned_idx]
	it["scanned"] = true
	_reg_total = snappedf(_reg_total + float(it["price"]), 0.01)
	_reg_scanned_idx += 1
	_reg_cash_given = 0.0
	SFXEngine.play("beep")
	_refresh_register_ui()

func _finish_register_sale() -> void:
	_register_modal.visible = false
	_set_modal_lock(false)
	if _store != null and _store.has_method("complete_front_customer_checkout"):
		_store.complete_front_customer_checkout(_reg_total)

# ==============================================================================
# PRICE TAG SETTER MODAL
# ==============================================================================
func _build_price_modal() -> void:
	_price_modal = ColorRect.new()
	_price_modal.color = Color(0.02, 0.04, 0.07, 0.65)
	_price_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_price_modal.visible = false
	add_child(_price_modal)

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.position = Vector2(-210, -145)
	card.custom_minimum_size = Vector2(420, 290)
	card.add_theme_stylebox_override("panel", UITheme.panel_style(UITheme.COL_CARD, 16, UITheme.COL_AMBER, 2))
	_price_modal.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)

	_price_title_lbl = UITheme.make_label("Set Price", 20, Color.WHITE)
	_price_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_price_title_lbl)

	_price_val_lbl = UITheme.make_label("$4.00", 30, UITheme.COL_EMERALD)
	_price_val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_price_val_lbl)

	_price_fair_lbl = UITheme.make_label("FAIR PRICE", 14, UITheme.COL_SKY)
	_price_fair_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_price_fair_lbl)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	for delta_p in [-0.50, -0.10, 0.10, 0.50]:
		var txt: String = ("+$%.2f" % delta_p) if delta_p > 0.0 else ("-$%.2f" % absf(delta_p))
		var b := UITheme.make_button(txt, Color(0.20, 0.26, 0.34), 15, 10)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 44)
		b.pressed.connect(func():
			SFXEngine.play("click")
			var cur: float = float(GameState.get_product(_price_pid)["player_price"])
			GameState.set_product_price(_price_pid, cur + delta_p)
			_refresh_price_modal()
		)
		row.add_child(b)
	v.add_child(row)

	var done := UITheme.make_button("SAVE PRICE", UITheme.COL_EMERALD, 16, 10)
	done.custom_minimum_size = Vector2(0, 46)
	done.pressed.connect(func():
		SFXEngine.play("click")
		_price_modal.visible = false
		_set_modal_lock(false)
	)
	v.add_child(done)

func _open_price_modal(pid: String) -> void:
	_set_modal_lock(true)
	_price_pid = pid
	_price_modal.visible = true
	_refresh_price_modal()

func _refresh_price_modal() -> void:
	var p: Dictionary = GameState.get_product(_price_pid)
	var f: Dictionary = GameState.get_price_fairness(_price_pid)
	_price_title_lbl.text = "%s  (Market: $%.2f)" % [p["name"], p["market_price"]]
	_price_val_lbl.text = "$%.2f" % float(p["player_price"])
	_price_fair_lbl.text = str(f["label"])
	_price_fair_lbl.add_theme_color_override("font_color", f["color"])

# ==============================================================================
# STORE COMPUTER / TABLET MODAL (Order Stock & Hire Staff / Upgrades)
# ==============================================================================
func _build_pc_modal() -> void:
	_pc_modal = ColorRect.new()
	_pc_modal.color = Color(0.02, 0.04, 0.07, 0.70)
	_pc_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pc_modal.visible = false
	add_child(_pc_modal)

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.position = Vector2(-340, -250)
	card.custom_minimum_size = Vector2(680, 500)
	card.add_theme_stylebox_override("panel", UITheme.panel_style(UITheme.COL_CARD, 16, UITheme.COL_SKY, 2))
	_pc_modal.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	hdr.add_child(UITheme.make_label("MARKET OS — STORE TABLET", 19, UITheme.COL_SKY))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(sp)
	var t1 := UITheme.make_button("ORDER STOCK", UITheme.COL_EMERALD, 13, 8)
	t1.pressed.connect(func(): _pc_tab = "stock"; _refresh_pc_ui())
	hdr.add_child(t1)
	var t2 := UITheme.make_button("STAFF & UPGRADES", UITheme.COL_AMBER, 13, 8)
	t2.pressed.connect(func(): _pc_tab = "upgrades"; _refresh_pc_ui())
	hdr.add_child(t2)
	var cls := UITheme.make_button("X", UITheme.COL_RED, 14, 8)
	cls.custom_minimum_size = Vector2(36, 32)
	cls.pressed.connect(func():
		_pc_modal.visible = false
		_set_modal_lock(false)
	)
	hdr.add_child(cls)
	v.add_child(hdr)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sc)

	_pc_content = VBoxContainer.new()
	_pc_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pc_content.add_theme_constant_override("separation", 8)
	sc.add_child(_pc_content)

func _open_pc_modal() -> void:
	_set_modal_lock(true)
	_pc_modal.visible = true
	_refresh_pc_ui()

func _refresh_pc_ui() -> void:
	for ch in _pc_content.get_children():
		ch.queue_free()
	if _pc_tab == "stock":
		for pid in ["milk", "cereal", "bread", "coffee", "oil", "cheese"]:
			var p: Dictionary = GameState.get_product(pid)
			var unlocked: bool = GameState.is_product_unlocked(pid)
			var row_p := PanelContainer.new()
			row_p.add_theme_stylebox_override("panel", UITheme.panel_style(Color(0.14, 0.18, 0.25, 0.9), 10))
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 10)
			var info := VBoxContainer.new()
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info.add_child(UITheme.make_label("%s (%dx Box)" % [p["name"], p["box_qty"]], 16, Color.WHITE))
			var profit: float = float(p["market_price"]) * float(p["box_qty"]) - float(p["box_cost"])
			info.add_child(UITheme.make_label("Wholesale: $%.2f  •  Retail: $%.2f/ea  •  Est. Profit: +$%.2f" % [p["box_cost"], p["market_price"], profit], 12, UITheme.COL_MUTED))
			h.add_child(info)

			var buy := UITheme.make_button(("BUY $%.0f" % p["box_cost"]) if unlocked else "LOCKED (LV.2)", UITheme.COL_EMERALD if unlocked else Color(0.3, 0.3, 0.35), 14, 8)
			buy.custom_minimum_size = Vector2(126, 42)
			buy.disabled = not unlocked
			buy.pressed.connect(func():
				if GameState.spend_cash(float(p["box_cost"]), true):
					if _store != null:
						_store.spawn_delivery_box(pid)
					SFXEngine.play("honk")
					GameState.notify_stock_ordered()
					GameState.toast_emitted.emit("Delivery Arrived!", "%s box dropped outside the front door!" % p["name"], UITheme.COL_SKY)
			)
			h.add_child(buy)
			row_p.add_child(h)
			_pc_content.add_child(row_p)
	else:
		for uid in ["cashier", "restocker", "license_2", "fast_scan"]:
			var u: Dictionary = GameState.upgrades[uid]
			var row_p := PanelContainer.new()
			row_p.add_theme_stylebox_override("panel", UITheme.panel_style(Color(0.14, 0.18, 0.25, 0.9), 10))
			var h := HBoxContainer.new()
			var info := VBoxContainer.new()
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info.add_child(UITheme.make_label(str(u["name"]), 16, Color.WHITE))
			info.add_child(UITheme.make_label(str(u["desc"]), 12, UITheme.COL_MUTED))
			h.add_child(info)

			var owned: bool = bool(u["owned"])
			var buy := UITheme.make_button("OWNED" if owned else ("BUY $%.0f" % u["cost"]), UITheme.COL_AMBER if not owned else UITheme.COL_EMERALD, 14, 8)
			buy.custom_minimum_size = Vector2(120, 42)
			buy.disabled = owned
			buy.pressed.connect(func():
				if GameState.buy_upgrade(uid):
					_refresh_pc_ui()
			)
			h.add_child(buy)
			row_p.add_child(h)
			_pc_content.add_child(row_p)

# ==============================================================================
# END-OF-DAY SUMMARY MODAL
# ==============================================================================
func _build_day_summary_modal() -> void:
	_day_modal = ColorRect.new()
	_day_modal.color = Color(0.02, 0.04, 0.07, 0.78)
	_day_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_day_modal.visible = false
	add_child(_day_modal)

func _show_day_summary(summary: Dictionary) -> void:
	_set_modal_lock(true)
	for ch in _day_modal.get_children():
		ch.queue_free()
	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.position = Vector2(-230, -185)
	card.custom_minimum_size = Vector2(460, 370)
	card.add_theme_stylebox_override("panel", UITheme.panel_style(UITheme.COL_CARD, 18, UITheme.COL_AMBER, 2))
	_day_modal.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)

	var h := UITheme.make_label("DAY %d COMPLETE!" % int(summary["day"]), 24, UITheme.COL_AMBER)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(h)
	v.add_child(UITheme.make_label("Customers Served: %d  (%d items sold)" % [summary["customers"], summary["items_sold"]], 15, Color.WHITE))
	v.add_child(UITheme.make_label("Sales Revenue:  +$%.2f" % summary["revenue"], 16, UITheme.COL_EMERALD))
	v.add_child(UITheme.make_label("Stock Ordered:  -$%.2f" % summary["stock_cost"], 15, UITheme.COL_MUTED))
	v.add_child(UITheme.make_label("Rent & Staff Bills:  -$%.2f" % summary["bills"], 15, UITheme.COL_RED))
	v.add_child(UITheme.make_label("Net Day Profit:  $%.2f" % summary["net"], 18, UITheme.COL_EMERALD if float(summary["net"]) >= 0.0 else UITheme.COL_RED))
	v.add_child(UITheme.make_label("Cash Balance:  $%.2f" % summary["cash_after"], 16, Color.WHITE))

	var nxt := UITheme.make_button("START DAY %d" % (int(summary["day"]) + 1), UITheme.COL_EMERALD, 18, 12)
	nxt.custom_minimum_size = Vector2(0, 50)
	nxt.pressed.connect(func():
		SFXEngine.play("click")
		_day_modal.visible = false
		_set_modal_lock(false)
		GameState.start_next_day()
	)
	v.add_child(nxt)
	_day_modal.visible = true
