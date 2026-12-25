extends CanvasLayer
## Authentic Mobile 3D Business Simulator HUD (Supermarket Simulator + Schedule I + Car For Sale):
## - Icon-only circular right-thumb ergonomic arc (ZERO text labels like RUN / JUMP)
## - Automatic joystick push-to-sprint + toggleable running-figure icon
## - Schedule I-style bottom-center compact translucent hotbar
## - Ultra-minimal top-left cash/clock pill + clean unboxed top-center biome label
## - Top-right circular GPS minimap, icon-only Pause & Smartphone button with red unread dot
## - Right-docked Portrait Handheld Smartphone OS

@export var player_path: NodePath
@export var streamer_path: NodePath
@export var walkin_market_path: NodePath
@export var bootstrap_path: NodePath

var _player: Node
var _streamer: Node
var _market: Node
var _bootstrap: Node

# Minimal Top HUD
var _cash_lbl: Label
var _clock_lbl: Label
var _biome_lbl: Label
var _objective_lbl: Label
var _science_lbl: Label
var _event_pill: PanelContainer
var _event_lbl: Label
var _combo_lbl: Label
var _event_hide_timer: float = 0.0
var _stamina_bar: ProgressBar
var _gps_lbl: Label
var _crosshair: Control
var _crosshair_active: bool = false
var _prompt_pill: PanelContainer
var _prompt_lbl: Label

# Icon-Only Ergonomic Touch Arc
var _onfoot_arc: Control
var _vehicle_arc: Control
var _interact_btn: Button
var _drop_btn: Button
var _jump_btn: Button
var _sprint_btn: Button
var _phone_btn: Button
var _phone_badge: PanelContainer
var _phone_badge_lbl: Label
var _top_right_hud: Control
var _minimap: MinimapRadar
var _hotbar_slots: Array[PanelContainer] = []
var _hotbar_crate_qty: Label

# Left Virtual Joystick (with Push-to-Sprint outer ring)
var _joy_pad: Control
var _joy_base: Panel
var _joy_knob: Panel
var _joy_touch_id: int = -1
var _joy_center: Vector2 = Vector2(88.0, 88.0)
var _joy_radius: float = 64.0

# Overlays
var _smartphone: SmartphoneOS
var _checkout_ui: CheckoutRegisterUI
var _haggle_ui: HaggleDealUI
var _speed_lbl: Label
var _title_overlay: Control
var _pause_overlay: Control
var _summary_overlay: Control
var _summary_vbox: VBoxContainer
var _toast_box: PanelContainer
var _toast_lbl: Label
var _toast_timer: float = 0.0

var _active_vehicle: EmpireVehicle = null

func _ready() -> void:
	Engine.max_fps = 60
	_player = get_node_or_null(player_path)
	_streamer = get_node_or_null(streamer_path)
	_market = get_node_or_null(walkin_market_path)
	_bootstrap = get_node_or_null(bootstrap_path)

	_build_hud()
	_build_smartphone()
	_build_pause_menu()
	_build_day_summary_modal()
	_build_title_screen()

	EconomyLedger.cash_changed.connect(_on_cash_changed)
	TimeWeatherManager.time_updated.connect(_on_time_updated)
	ContractSystem.contracts_updated.connect(_refresh_objective_and_badge)
	ContractSystem.toast_requested.connect(_show_toast)
	ContractSystem.day_summary_ready.connect(_show_day_summary)

	if _streamer != null:
		_streamer.biome_changed.connect(func(_id: String, disp: String): _biome_lbl.text = disp.to_upper())
	if _player != null:
		_player.interact_target_changed.connect(_on_interact_target_changed)
		_player.crate_count_changed.connect(_on_crate_changed)
		_player.driving_state_changed.connect(_on_driving_changed)
	if _market != null:
		_market.status_changed.connect(func(msg: String): _show_toast("Market", msg, UIThemeFactory.COL_EMERALD))
	if _bootstrap != null:
		_bootstrap.open_business_in_phone.connect(func(bid: String): _smartphone.open_phone("shop", bid))

	_refresh_top_stats()
	_refresh_objective_and_badge()

func _build_hud() -> void:
	var root: Control = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# --- TOP-LEFT: Ultra-Minimal Cash + Day/Clock + 1-Line Objective (Safe Area Inset x=28, y=16) ---
	var tl_v: VBoxContainer = VBoxContainer.new()
	tl_v.position = Vector2(28.0, 16.0)
	tl_v.add_theme_constant_override("separation", 5)
	tl_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(tl_v)

	var cash_pill: PanelContainer = PanelContainer.new()
	cash_pill.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(UIThemeFactory.COL_HUD_PILL, UIThemeFactory.COL_HUD_BORDER, 10, 1, 7))
	cash_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl_v.add_child(cash_pill)
	var ch: HBoxContainer = HBoxContainer.new()
	ch.add_theme_constant_override("separation", 8)
	ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cash_pill.add_child(ch)
	var c_ico: TextureRect = TextureRect.new()
	c_ico.texture = IconBank.get_icon("cash_bill", 22, UIThemeFactory.COL_EMERALD)
	c_ico.custom_minimum_size = Vector2(22.0, 22.0)
	c_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	c_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ch.add_child(c_ico)
	_cash_lbl = UIThemeFactory.make_label("$8,500.00", 19, Color(0.24, 0.94, 0.56))
	ch.add_child(_cash_lbl)

	var clk_pill: PanelContainer = PanelContainer.new()
	clk_pill.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(Color(0.043, 0.059, 0.078, 0.48), Color(1, 1, 1, 0.10), 8, 1, 5))
	clk_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl_v.add_child(clk_pill)
	var clh: HBoxContainer = HBoxContainer.new()
	clh.add_theme_constant_override("separation", 6)
	clh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clk_pill.add_child(clh)
	var clk_ico: TextureRect = TextureRect.new()
	clk_ico.texture = IconBank.get_icon("clock", 15, UIThemeFactory.COL_TEXT_DIM)
	clk_ico.custom_minimum_size = Vector2(15.0, 15.0)
	clk_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	clk_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clh.add_child(clk_ico)
	_clock_lbl = UIThemeFactory.make_label("Day 1  08:00  •  Sunny", 12, Color.WHITE)
	clh.add_child(_clock_lbl)

	# Single-line compact Objective strip with 3px left amber bar (no bulky box!)
	var obj_pill: PanelContainer = PanelContainer.new()
	var obj_sb: StyleBoxFlat = UIThemeFactory.make_panel_style(Color(0.043, 0.059, 0.078, 0.45), Color(0, 0, 0, 0), 6, 0, 6)
	obj_sb.border_width_left = 3
	obj_sb.border_color = UIThemeFactory.COL_GOLD
	obj_pill.add_theme_stylebox_override("panel", obj_sb)
	obj_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl_v.add_child(obj_pill)

	# Compact Live Store Science & Rating Telemetry Pill (★ Rating • Cooler Temp • kW • Stamina)
	var sci_pill := PanelContainer.new()
	sci_pill.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(Color(0.05, 0.07, 0.11, 0.76), Color(0.22, 0.84, 0.58, 0.55), 8, 1, 6))
	sci_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 4)
	sv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sci_pill.add_child(sv)
	_science_lbl = UIThemeFactory.make_label("★ 4.6  •  3.5°C  •  2.4 kW  •  OPEN", 11, Color(0.86, 0.98, 0.92))
	sv.add_child(_science_lbl)
	_stamina_bar = ProgressBar.new()
	_stamina_bar.min_value = 0.0
	_stamina_bar.max_value = 100.0
	_stamina_bar.value = 100.0
	_stamina_bar.show_percentage = false
	_stamina_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stamina_bar.custom_minimum_size = Vector2(195.0, 5.0)
	var st_bg := StyleBoxFlat.new()
	st_bg.bg_color = Color(0.12, 0.16, 0.22, 0.85)
	st_bg.set_corner_radius_all(3)
	var st_fg := StyleBoxFlat.new()
	st_fg.bg_color = Color(0.18, 0.86, 0.56, 1.0)
	st_fg.set_corner_radius_all(3)
	_stamina_bar.add_theme_stylebox_override("background", st_bg)
	_stamina_bar.add_theme_stylebox_override("fill", st_fg)
	sv.add_child(_stamina_bar)
	tl_v.add_child(sci_pill)
	_objective_lbl = UIThemeFactory.make_label("Stock 4 Shelf Units (0/4)", 12, Color(0.95, 0.96, 0.98, 0.92))
	obj_pill.add_child(_objective_lbl)

	# --- TOP-CENTER: Clean Unboxed Location Name (Car For Sale Simulator style) + Optional GPS Distance ---
	var tc_v: VBoxContainer = VBoxContainer.new()
	tc_v.anchor_left = 0.5
	tc_v.anchor_right = 0.5
	tc_v.offset_left = -200.0
	tc_v.offset_right = 200.0
	tc_v.offset_top = 14.0
	tc_v.add_theme_constant_override("separation", 2)
	tc_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(tc_v)

	_biome_lbl = UIThemeFactory.make_label("DOWNTOWN COMMERCIAL CORE", 14, Color(1, 1, 1, 0.92), HORIZONTAL_ALIGNMENT_CENTER)
	_biome_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.72))
	_biome_lbl.add_theme_constant_override("shadow_offset_x", 1)
	_biome_lbl.add_theme_constant_override("shadow_offset_y", 2)
	tc_v.add_child(_biome_lbl)

	# Compact Live Entertainment / Event / Combo Fever Banner (auto-hides when idle!)
	_event_pill = PanelContainer.new()
	_event_pill.visible = false
	_event_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_event_pill.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(Color(0.08, 0.06, 0.14, 0.86), Color(1.0, 0.72, 0.18, 0.88), 10, 2, 6))
	tc_v.add_child(_event_pill)
	var ev_v := VBoxContainer.new()
	ev_v.alignment = BoxContainer.ALIGNMENT_CENTER
	ev_v.add_theme_constant_override("separation", 1)
	ev_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_event_pill.add_child(ev_v)
	_event_lbl = UIThemeFactory.make_label("", 12, Color(1.0, 0.92, 0.36), HORIZONTAL_ALIGNMENT_CENTER)
	ev_v.add_child(_event_lbl)
	_combo_lbl = UIThemeFactory.make_label("", 13, Color(1.0, 0.62, 0.16), HORIZONTAL_ALIGNMENT_CENTER)
	_combo_lbl.visible = false
	tc_v.add_child(_combo_lbl)

	_gps_lbl = UIThemeFactory.make_label("", 12, UIThemeFactory.COL_CYAN, HORIZONTAL_ALIGNMENT_CENTER)
	_gps_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	_gps_lbl.add_theme_constant_override("shadow_offset_y", 1)
	_gps_lbl.visible = false
	tc_v.add_child(_gps_lbl)

	# --- TOP-RIGHT: Icon-Only Pause + Compact Circular Minimap + Right-Edge Smartphone Icon ---
	_top_right_hud = Control.new()
	_top_right_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_top_right_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_top_right_hud)

	var pause_b: Button = UIThemeFactory.make_circle_icon_button("pause", 46.0, Color.WHITE, 0.52)
	pause_b.anchor_left = 1.0
	pause_b.anchor_right = 1.0
	pause_b.offset_left = -194.0
	pause_b.offset_right = -148.0
	pause_b.offset_top = 18.0
	pause_b.offset_bottom = 64.0
	pause_b.pressed.connect(func():
		_pause_overlay.visible = true
		TimeWeatherManager.is_paused = true
		if _player != null:
			_player.ui_blocks_input = true
	)
	_top_right_hud.add_child(pause_b)

	_minimap = MinimapRadar.new()
	_minimap.custom_minimum_size = Vector2(114.0, 114.0)
	_minimap.size = Vector2(114.0, 114.0)
	_minimap.anchor_left = 1.0
	_minimap.anchor_right = 1.0
	_minimap.offset_left = -138.0
	_minimap.offset_right = -24.0
	_minimap.offset_top = 16.0
	_minimap.offset_bottom = 130.0
	_minimap.player_ref = _player as Node3D
	_minimap.minimap_tapped.connect(func(): _smartphone.open_phone("map"))
	_top_right_hud.add_child(_minimap)

	# Right-edge Smartphone icon button with crisp red unread badge dot
	var phone_wrap: Control = Control.new()
	phone_wrap.anchor_left = 1.0
	phone_wrap.anchor_right = 1.0
	phone_wrap.offset_left = -88.0
	phone_wrap.offset_right = -24.0
	phone_wrap.offset_top = 148.0
	phone_wrap.offset_bottom = 212.0
	phone_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_right_hud.add_child(phone_wrap)

	_phone_btn = UIThemeFactory.make_circle_icon_button("smartphone", 60.0, Color.WHITE, 0.56)
	_phone_btn.pressed.connect(func(): _smartphone.open_phone("home"))
	phone_wrap.add_child(_phone_btn)

	_phone_badge = PanelContainer.new()
	_phone_badge.position = Vector2(42.0, -3.0)
	_phone_badge.custom_minimum_size = Vector2(20.0, 20.0)
	_phone_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_phone_badge.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(UIThemeFactory.COL_CRIMSON, Color.WHITE, 10, 1, 2))
	_phone_badge_lbl = UIThemeFactory.make_label("2", 10, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_phone_badge.add_child(_phone_badge_lbl)
	phone_wrap.add_child(_phone_badge)

	# --- CENTER: Subtle Crosshair Dot + Compact Contextual Hover Prompt ---
	_crosshair = Control.new()
	_crosshair.anchor_left = 0.5
	_crosshair.anchor_top = 0.5
	_crosshair.anchor_right = 0.5
	_crosshair.anchor_bottom = 0.5
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crosshair.draw.connect(_draw_crosshair)
	root.add_child(_crosshair)

	_prompt_pill = PanelContainer.new()
	_prompt_pill.anchor_left = 0.5
	_prompt_pill.anchor_right = 0.5
	_prompt_pill.anchor_top = 0.5
	_prompt_pill.anchor_bottom = 0.5
	_prompt_pill.offset_left = -130.0
	_prompt_pill.offset_right = 130.0
	_prompt_pill.offset_top = 20.0
	_prompt_pill.offset_bottom = 48.0
	_prompt_pill.visible = false
	_prompt_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_pill.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(Color(0.04, 0.06, 0.08, 0.68), Color(1, 1, 1, 0.22), 999, 1, 5))
	_prompt_lbl = UIThemeFactory.make_label("", 12, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_prompt_pill.add_child(_prompt_lbl)
	root.add_child(_prompt_pill)

	# --- BOTTOM-LEFT: Minimal Translucent Virtual Joystick ---
	_joy_pad = Control.new()
	_joy_pad.anchor_top = 1.0
	_joy_pad.anchor_bottom = 1.0
	_joy_pad.offset_left = 36.0
	_joy_pad.offset_right = 212.0
	_joy_pad.offset_top = -204.0
	_joy_pad.offset_bottom = -28.0
	_joy_pad.mouse_filter = Control.MOUSE_FILTER_STOP
	_joy_pad.gui_input.connect(_on_joy_input)
	root.add_child(_joy_pad)

	_joy_base = Panel.new()
	_joy_base.position = Vector2(18.0, 18.0)
	_joy_base.size = Vector2(140.0, 140.0)
	_joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_base.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(Color(1, 1, 1, 0.08), Color(1, 1, 1, 0.30), 70, 2, 0))
	_joy_pad.add_child(_joy_base)

	_joy_knob = Panel.new()
	_joy_knob.size = Vector2(54.0, 54.0)
	_joy_knob.position = _joy_center - Vector2(27.0, 27.0)
	_joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_knob.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(Color(1, 1, 1, 0.56), Color(1, 1, 1, 0.85), 27, 2, 0))
	_joy_pad.add_child(_joy_knob)

	# --- BOTTOM-CENTER: Schedule I-Style Compact 4-Slot Translucent Hotbar ---
	var hb_row: HBoxContainer = HBoxContainer.new()
	hb_row.anchor_left = 0.5
	hb_row.anchor_right = 0.5
	hb_row.anchor_top = 1.0
	hb_row.anchor_bottom = 1.0
	hb_row.offset_left = -114.0
	hb_row.offset_right = 114.0
	hb_row.offset_top = -66.0
	hb_row.offset_bottom = -16.0
	hb_row.add_theme_constant_override("separation", 6)
	hb_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hb_row)

	var slot_icons: Array[String] = ["hand_grab", "box_stock", "scanner", "cash_bill"]
	for i in range(slot_icons.size()):
		var slot: PanelContainer = PanelContainer.new()
		slot.custom_minimum_size = Vector2(50.0, 50.0)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(Color(0.06, 0.08, 0.12, 0.55), Color(1, 1, 1, 0.22) if i > 0 else UIThemeFactory.COL_GOLD, 10, 2 if i == 0 else 1, 8))
		var ico: TextureRect = TextureRect.new()
		ico.texture = IconBank.get_icon(slot_icons[i], 28, Color(1, 1, 1, 0.88))
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(ico)
		if i == 1:
			_hotbar_crate_qty = UIThemeFactory.make_label("", 11, UIThemeFactory.COL_GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
			_hotbar_crate_qty.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			slot.add_child(_hotbar_crate_qty)
		hb_row.add_child(slot)
		_hotbar_slots.append(slot)

	# --- BOTTOM-RIGHT: Ergonomic Right-Thumb Circular ICON-ONLY Arc ---
	_onfoot_arc = Control.new()
	_onfoot_arc.anchor_left = 1.0
	_onfoot_arc.anchor_right = 1.0
	_onfoot_arc.anchor_top = 1.0
	_onfoot_arc.anchor_bottom = 1.0
	_onfoot_arc.offset_left = -290.0
	_onfoot_arc.offset_top = -270.0
	_onfoot_arc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_onfoot_arc)

	# Primary Right-Thumb Interact/Hand Circle (92x92)
	_interact_btn = UIThemeFactory.make_circle_icon_button("hand_grab", 92.0, Color.WHITE, 0.35)
	_interact_btn.position = Vector2(146.0, 128.0)
	_interact_btn.pressed.connect(func():
		if _player != null:
			_player.trigger_interact()
	)
	_onfoot_arc.add_child(_interact_btn)

	# Contextual Drop Box Circle (70x70 — left of Interact, visible only when holding crate)
	_drop_btn = UIThemeFactory.make_circle_icon_button("box_drop", 70.0, UIThemeFactory.COL_GOLD, 0.58)
	_drop_btn.position = Vector2(54.0, 166.0)
	_drop_btn.visible = false
	_drop_btn.pressed.connect(func():
		if _player != null:
			_player.drop_crate()
	)
	_onfoot_arc.add_child(_drop_btn)

	# Jump Circle (68x68 — upper-outer arc above Interact)
	_jump_btn = UIThemeFactory.make_circle_icon_button("jump", 68.0, Color.WHITE, 0.48)
	_jump_btn.position = Vector2(188.0, 38.0)
	_jump_btn.pressed.connect(func():
		if _player != null:
			_player.trigger_jump()
	)
	_onfoot_arc.add_child(_jump_btn)

	# Sprint Circle (62x62 — inner-upper arc)
	_sprint_btn = UIThemeFactory.make_circle_icon_button("run", 62.0, Color.WHITE, 0.45)
	_sprint_btn.position = Vector2(96.0, 68.0)
	_sprint_btn.pressed.connect(func():
		if _player != null:
			var sp: bool = _player.toggle_sprint()
			_sprint_btn.icon = IconBank.get_icon("run", 32, UIThemeFactory.COL_CYAN if sp else Color.WHITE)
	)
	_onfoot_arc.add_child(_sprint_btn)

	# --- VEHICLE MODE: Icon-Only Steering & Pedals ---
	_vehicle_arc = Control.new()
	_vehicle_arc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vehicle_arc.visible = false
	_vehicle_arc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_vehicle_arc)

	var sl: Button = UIThemeFactory.make_circle_icon_button("arrow_left", 84.0, Color.WHITE, 0.52)
	sl.anchor_top = 1.0
	sl.anchor_bottom = 1.0
	sl.offset_left = 40.0
	sl.offset_right = 124.0
	sl.offset_top = -114.0
	sl.offset_bottom = -30.0
	sl.button_down.connect(func():
		if _active_vehicle != null:
			_active_vehicle.steer_input = 1.0
	)
	sl.button_up.connect(func():
		if _active_vehicle != null:
			_active_vehicle.steer_input = 0.0
	)
	_vehicle_arc.add_child(sl)

	var sr: Button = UIThemeFactory.make_circle_icon_button("arrow_right", 84.0, Color.WHITE, 0.52)
	sr.anchor_top = 1.0
	sr.anchor_bottom = 1.0
	sr.offset_left = 144.0
	sr.offset_right = 228.0
	sr.offset_top = -114.0
	sr.offset_bottom = -30.0
	sr.button_down.connect(func():
		if _active_vehicle != null:
			_active_vehicle.steer_input = -1.0
	)
	sr.button_up.connect(func():
		if _active_vehicle != null:
			_active_vehicle.steer_input = 0.0
	)
	_vehicle_arc.add_child(sr)

	var gas: Button = UIThemeFactory.make_circle_icon_button("gas_pedal", 88.0, UIThemeFactory.COL_EMERALD, 0.58)
	gas.anchor_left = 1.0
	gas.anchor_right = 1.0
	gas.anchor_top = 1.0
	gas.anchor_bottom = 1.0
	gas.offset_left = -124.0
	gas.offset_right = -36.0
	gas.offset_top = -124.0
	gas.offset_bottom = -36.0
	gas.button_down.connect(func():
		if _active_vehicle != null:
			_active_vehicle.throttle_input = 1.0
	)
	gas.button_up.connect(func():
		if _active_vehicle != null:
			_active_vehicle.throttle_input = 0.0
	)
	_vehicle_arc.add_child(gas)

	var brk: Button = UIThemeFactory.make_circle_icon_button("brake_pedal", 76.0, UIThemeFactory.COL_CRIMSON, 0.55)
	brk.anchor_left = 1.0
	brk.anchor_right = 1.0
	brk.anchor_top = 1.0
	brk.anchor_bottom = 1.0
	brk.offset_left = -220.0
	brk.offset_right = -144.0
	brk.offset_top = -112.0
	brk.offset_bottom = -36.0
	brk.button_down.connect(func():
		if _active_vehicle != null:
			_active_vehicle.throttle_input = -0.65
	)
	brk.button_up.connect(func():
		if _active_vehicle != null:
			_active_vehicle.throttle_input = 0.0
	)
	_vehicle_arc.add_child(brk)

	var nitro_btn: Button = UIThemeFactory.make_circle_icon_button("run", 72.0, UIThemeFactory.COL_CYAN, 0.62)
	nitro_btn.anchor_left = 1.0
	nitro_btn.anchor_right = 1.0
	nitro_btn.anchor_top = 1.0
	nitro_btn.anchor_bottom = 1.0
	nitro_btn.offset_left = -116.0
	nitro_btn.offset_right = -44.0
	nitro_btn.offset_top = -212.0
	nitro_btn.offset_bottom = -140.0
	nitro_btn.button_down.connect(func():
		if _active_vehicle != null and _active_vehicle.has_method("trigger_nitro"):
			_active_vehicle.trigger_nitro(true)
	)
	nitro_btn.button_up.connect(func():
		if _active_vehicle != null and _active_vehicle.has_method("trigger_nitro"):
			_active_vehicle.trigger_nitro(false)
	)
	_vehicle_arc.add_child(nitro_btn)

	var spd_pill := PanelContainer.new()
	spd_pill.anchor_left = 0.5
	spd_pill.anchor_right = 0.5
	spd_pill.anchor_top = 1.0
	spd_pill.anchor_bottom = 1.0
	spd_pill.offset_left = -110.0
	spd_pill.offset_right = 110.0
	spd_pill.offset_top = -132.0
	spd_pill.offset_bottom = -88.0
	spd_pill.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(Color(0.05, 0.08, 0.14, 0.84), Color(0.18, 0.88, 1.0, 0.75), 12, 2, 6))
	spd_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vehicle_arc.add_child(spd_pill)
	_speed_lbl = UIThemeFactory.make_label("0 KM/H  •  NITRO 100%", 15, Color(0.24, 0.94, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	_speed_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spd_pill.add_child(_speed_lbl)

	var ex_b: Button = UIThemeFactory.make_circle_icon_button("exit_door", 64.0, UIThemeFactory.COL_GOLD, 0.56)
	ex_b.anchor_left = 1.0
	ex_b.anchor_right = 1.0
	ex_b.anchor_top = 1.0
	ex_b.anchor_bottom = 1.0
	ex_b.offset_left = -216.0
	ex_b.offset_right = -148.0
	ex_b.offset_top = -202.0
	ex_b.offset_bottom = -134.0
	ex_b.pressed.connect(func():
		if _active_vehicle != null:
			_active_vehicle.exit_vehicle()
	)
	_vehicle_arc.add_child(ex_b)

	# Compact Toast Banner
	_toast_box = PanelContainer.new()
	_toast_box.anchor_left = 0.5
	_toast_box.anchor_right = 0.5
	_toast_box.offset_left = -190.0
	_toast_box.offset_right = 190.0
	_toast_box.offset_top = 64.0
	_toast_box.visible = false
	_toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_box.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(UIThemeFactory.COL_BG_DARK, UIThemeFactory.COL_EMERALD, 999, 1, 8))
	_toast_lbl = UIThemeFactory.make_label("", 13, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_toast_box.add_child(_toast_lbl)
	root.add_child(_toast_box)

func _build_smartphone() -> void:
	_smartphone = SmartphoneOS.new()
	_smartphone.player_ref = _player
	_smartphone.bootstrap_ref = _bootstrap
	_smartphone.walkin_market_ref = _market
	_smartphone.visibility_changed.connect(func():
		var open_now: bool = _smartphone.visible
		if _top_right_hud != null:
			_top_right_hud.visible = not open_now
		if _onfoot_arc != null:
			var driving: bool = (_active_vehicle != null)
			_onfoot_arc.visible = (not open_now) and (not driving)
		if _vehicle_arc != null:
			_vehicle_arc.visible = (not open_now) and (_active_vehicle != null)
	)
	add_child(_smartphone)
	_checkout_ui = CheckoutRegisterUI.new()
	_checkout_ui.checkout_completed.connect(func(earned: int):
		if _market != null:
			_market.complete_lane2_checkout(earned)
		if _player != null:
			_player.ui_blocks_input = false
		_show_toast("cash", "Checkout complete! +$%.2f" % (float(earned) / 100.0), UIThemeFactory.COL_EMERALD)
	)
	_checkout_ui.checkout_closed.connect(func():
		if _player != null:
			_player.ui_blocks_input = false
	)
	add_child(_checkout_ui)
	_haggle_ui = HaggleDealUI.new()
	_haggle_ui.deal_completed.connect(func(ok: bool, crates: int, _paid: int, msg: String):
		if _player != null:
			_player.ui_blocks_input = false
		if ok and _market != null:
			_market.deliver_haggle_crates(crates)
			if "entertainment" in _market and _market.entertainment != null:
				_market.entertainment.event_banner.emit("🤝 HAGGLE VICTORY!", msg, Color(0.24, 0.96, 0.62))
				_market.entertainment.register_action("haggle", 1500)
		else:
			_show_toast("Broker", msg, UIThemeFactory.COL_GOLD)
	)
	add_child(_haggle_ui)
	if _market != null and _market.has_signal("open_haggle_requested"):
		_market.open_haggle_requested.connect(func():
			if _player != null:
				_player.ui_blocks_input = true
			_haggle_ui.open_haggle()
		)
	if _market != null and "delivery_van" in _market and _market.delivery_van != null:
		_market.delivery_van.speed_updated.connect(func(kmh: int, nitro: float):
			if _speed_lbl != null:
				_speed_lbl.text = "%d KM/H  •  NITRO %d%%" % [kmh, int(round(nitro))]
		)
	if _player != null and _player.has_signal("crate_thrown") and _market != null:
		_player.crate_thrown.connect(func(wp: Vector3, imp: Vector3, u: int):
			_market.spawn_thrown_crate(wp, imp, u)
		)
	if _player != null and _player.has_signal("stamina_changed"):
		_player.stamina_changed.connect(func(st: float):
			if _stamina_bar != null:
				_stamina_bar.value = st
		)
	if _market != null and "entertainment" in _market and _market.entertainment != null:
		_market.entertainment.event_banner.connect(func(title: String, detail: String, col: Color):
			if _event_pill != null and _event_lbl != null:
				_event_lbl.text = "%s  —  %s" % [title, detail]
				_event_lbl.add_theme_color_override("font_color", col)
				_event_pill.visible = true
				_event_hide_timer = 5.5
		)
		_market.entertainment.combo_changed.connect(func(streak: int, _mult: float, tag: String):
			if _combo_lbl != null:
				_combo_lbl.text = tag
				_combo_lbl.visible = (streak >= 2 and not tag.is_empty())
		)
	if _market != null and _market.science != null:
		_market.science.science_updated.connect(func(snap: Dictionary):
			if _science_lbl != null:
				var st_txt: String = "OPEN" if bool(snap.get("open", true)) else "CLOSED"
				_science_lbl.text = "★ %.1f  •  %.1f°C  •  %.1f kW  •  %s" % [float(snap.get("rating", 4.6)), float(snap.get("cooler_c", 3.5)), float(snap.get("power_kw", 2.4)), st_txt]
		)
	if _market != null and _market.has_signal("open_checkout_requested"):
		_market.open_checkout_requested.connect(func(basket: Array):
			var typed_b: Array[Dictionary] = []
			for it in basket:
				typed_b.append(it)
			if _player != null:
				_player.ui_blocks_input = true
			_checkout_ui.open_for_customer(typed_b)
		)

func _build_title_screen() -> void:
	_title_overlay = ColorRect.new()
	_title_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title_overlay.color = Color(0.03, 0.05, 0.08, 0.72)
	_title_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_title_overlay)
	TimeWeatherManager.is_paused = true
	if _player != null:
		_player.ui_blocks_input = true

	var c: CenterContainer = CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title_overlay.add_child(c)
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	c.add_child(v)

	var t_lbl: Label = UIThemeFactory.make_label("EMPIRE SIM 3D", 54, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	t_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	t_lbl.add_theme_constant_override("shadow_offset_y", 4)
	v.add_child(t_lbl)
	v.add_child(UIThemeFactory.make_label("8 BIOMES  •  16 BUSINESSES  •  OPEN-WORLD SIMULATOR", 14, UIThemeFactory.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER))

	var play_b: Button = Button.new()
	play_b.text = "PLAY"
	play_b.custom_minimum_size = Vector2(220.0, 54.0)
	play_b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UIThemeFactory.style_button(play_b, UIThemeFactory.COL_EMERALD, 14, 20, true)
	play_b.pressed.connect(func():
		_title_overlay.visible = false
		TimeWeatherManager.is_paused = false
		if _player != null:
			_player.ui_blocks_input = false
	)
	v.add_child(play_b)

func _build_pause_menu() -> void:
	_pause_overlay = ColorRect.new()
	_pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.color = Color(0.02, 0.04, 0.07, 0.70)
	_pause_overlay.visible = false
	_pause_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_pause_overlay)

	var c: CenterContainer = CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(c)
	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(320.0, 260.0)
	card.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(UIThemeFactory.COL_BG_DARK, Color(1, 1, 1, 0.16), 20, 1, 20))
	c.add_child(card)
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)
	v.add_child(UIThemeFactory.make_label("PAUSED", 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))

	var res_b: Button = Button.new()
	res_b.text = "Resume"
	res_b.custom_minimum_size = Vector2(0.0, 44.0)
	UIThemeFactory.style_button(res_b, UIThemeFactory.COL_EMERALD, 10, 15, true)
	res_b.pressed.connect(func():
		_pause_overlay.visible = false
		TimeWeatherManager.is_paused = false
		if _player != null:
			_player.ui_blocks_input = false
	)
	v.add_child(res_b)

	var sv_b: Button = Button.new()
	sv_b.text = "Save Game"
	sv_b.custom_minimum_size = Vector2(0.0, 42.0)
	UIThemeFactory.style_button(sv_b, UIThemeFactory.COL_BLUE, 10, 14)
	sv_b.pressed.connect(func():
		SaveManager.save_game()
		_show_toast("Saved", "Progress saved.", UIThemeFactory.COL_EMERALD)
	)
	v.add_child(sv_b)

	var st_b: Button = Button.new()
	st_b.text = "Settings"
	st_b.custom_minimum_size = Vector2(0.0, 42.0)
	UIThemeFactory.style_button(st_b, UIThemeFactory.COL_SLATE, 10, 14)
	st_b.pressed.connect(func():
		_pause_overlay.visible = false
		TimeWeatherManager.is_paused = false
		_smartphone.open_phone("config")
	)
	v.add_child(st_b)

func _build_day_summary_modal() -> void:
	_summary_overlay = ColorRect.new()
	_summary_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_summary_overlay.color = Color(0.02, 0.04, 0.07, 0.76)
	_summary_overlay.visible = false
	_summary_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_summary_overlay)

	var c: CenterContainer = CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_summary_overlay.add_child(c)
	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(420.0, 340.0)
	card.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(UIThemeFactory.COL_BG_DARK, UIThemeFactory.COL_GOLD, 20, 1, 22))
	c.add_child(card)
	_summary_vbox = VBoxContainer.new()
	_summary_vbox.add_theme_constant_override("separation", 8)
	card.add_child(_summary_vbox)

func _show_day_summary(summary: Dictionary) -> void:
	for c in _summary_vbox.get_children():
		c.queue_free()
	_summary_overlay.visible = true
	TimeWeatherManager.is_paused = true
	if _player != null:
		_player.ui_blocks_input = true

	_summary_vbox.add_child(UIThemeFactory.make_label("DAY %d SUMMARY" % int(summary["day_completed"]), 22, UIThemeFactory.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	_summary_vbox.add_child(UIThemeFactory.make_label("Sales: +" + EconomyLedger.format_money(int(summary["sales_cents"])), 15, UIThemeFactory.COL_EMERALD))
	_summary_vbox.add_child(UIThemeFactory.make_label("Contracts: +" + EconomyLedger.format_money(int(summary["contracts_cents"])), 15, UIThemeFactory.COL_EMERALD))
	_summary_vbox.add_child(UIThemeFactory.make_label("Expenses: -" + EconomyLedger.format_money(int(summary["expenses_cents"])), 15, UIThemeFactory.COL_CRIMSON))
	var net_c: int = int(summary["net_cents"])
	_summary_vbox.add_child(UIThemeFactory.make_label("Net Profit: " + EconomyLedger.format_money(net_c), 19, UIThemeFactory.COL_EMERALD if net_c >= 0 else UIThemeFactory.COL_CRIMSON))

	var next_b: Button = Button.new()
	next_b.text = "Start Day %d" % int(summary["new_day"])
	next_b.custom_minimum_size = Vector2(0.0, 48.0)
	UIThemeFactory.style_button(next_b, UIThemeFactory.COL_EMERALD, 12, 16, true)
	next_b.pressed.connect(func():
		_summary_overlay.visible = false
		TimeWeatherManager.is_paused = false
		if _player != null:
			_player.ui_blocks_input = false
	)
	_summary_vbox.add_child(next_b)

func _draw_crosshair() -> void:
	var col: Color = UIThemeFactory.COL_EMERALD if _crosshair_active else Color(1, 1, 1, 0.72)
	_crosshair.draw_circle(Vector2.ZERO, 4.0 if _crosshair_active else 2.6, col)
	if _crosshair_active:
		_crosshair.draw_arc(Vector2.ZERO, 10.0, 0.0, TAU, 24, col, 1.8)

func _on_joy_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _joy_touch_id == -1:
			_joy_touch_id = event.index
			_update_joy(event.position)
		elif not event.pressed and event.index == _joy_touch_id:
			_joy_touch_id = -1
			_joy_knob.position = _joy_center - _joy_knob.size * 0.5
			if _player != null:
				_player.move_vector = Vector2.ZERO
				_player.is_sprinting = false
	elif event is InputEventScreenDrag and event.index == _joy_touch_id:
		_update_joy(event.position)

func _update_joy(pos: Vector2) -> void:
	var diff: Vector2 = pos - _joy_center
	var dist: float = diff.length()
	if dist > _joy_radius:
		diff = diff.normalized() * _joy_radius
	_joy_knob.position = _joy_center + diff - _joy_knob.size * 0.5
	if _player != null:
		_player.move_vector = diff / _joy_radius
		# Automatic Push-to-Sprint when pushing joystick forward > 88%
		_player.is_sprinting = (dist >= _joy_radius * 0.88 and diff.y < -_joy_radius * 0.5)

func _on_crate_changed(cnt: int) -> void:
	_drop_btn.visible = cnt > 0
	_hotbar_crate_qty.text = "x%d" % cnt if cnt > 0 else ""
	for i in range(_hotbar_slots.size()):
		var active_slot: bool = (i == 1 and cnt > 0) or (i == 0 and cnt == 0)
		_hotbar_slots[i].add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(Color(0.06, 0.08, 0.12, 0.65 if active_slot else 0.45), UIThemeFactory.COL_GOLD if active_slot else Color(1, 1, 1, 0.20), 10, 2 if active_slot else 1, 8))

func _on_driving_changed(is_driving: bool, veh: Node) -> void:
	_active_vehicle = veh as EmpireVehicle
	_joy_pad.visible = not is_driving
	_onfoot_arc.visible = not is_driving
	_vehicle_arc.visible = is_driving

func _on_interact_target_changed(prompt: String, has_target: bool) -> void:
	_crosshair_active = has_target
	_crosshair.queue_redraw()
	_prompt_pill.visible = has_target
	if has_target:
		_prompt_lbl.text = prompt
		var ikey: String = "hand_grab"
		var up: String = prompt.to_upper()
		if up.find("STOCK") != -1:
			ikey = "box_stock"
		elif up.find("SCAN") != -1 or up.find("RING") != -1:
			ikey = "scanner"
		elif up.find("DRIVE") != -1:
			ikey = "steering_wheel"
		_interact_btn.icon = IconBank.get_icon(ikey, 46, UIThemeFactory.COL_EMERALD)
		_interact_btn.add_theme_stylebox_override("normal", UIThemeFactory.make_panel_style(Color(0.04, 0.16, 0.10, 0.78), UIThemeFactory.COL_EMERALD, 46, 2, 20))
	else:
		_interact_btn.icon = IconBank.get_icon("hand_grab", 46, Color(1, 1, 1, 0.55))
		_interact_btn.add_theme_stylebox_override("normal", UIThemeFactory.make_panel_style(Color(0.04, 0.06, 0.08, 0.35), Color(1, 1, 1, 0.25), 46, 2, 20))

func _on_cash_changed(_new_c: int, delta_c: int, _reason: String) -> void:
	_refresh_top_stats()
	_spawn_floating_cash(delta_c)

func _on_time_updated(_d: int, _h: int, _m: int) -> void:
	_clock_lbl.text = "Day %d  %02d:%02d  •  %s" % [TimeWeatherManager.current_day, TimeWeatherManager.get_hour(), TimeWeatherManager.get_minute(), TimeWeatherManager.current_weather]

func _refresh_top_stats() -> void:
	_cash_lbl.text = EconomyLedger.format_money(EconomyLedger.cash_cents)

func _refresh_objective_and_badge() -> void:
	_objective_lbl.text = ContractSystem.get_active_objective_text().replace("OBJECTIVE: ", "")
	_phone_badge.visible = ContractSystem.unread_count > 0
	_phone_badge_lbl.text = str(ContractSystem.unread_count)

func _show_toast(title: String, body: String, accent: Color) -> void:
	_toast_box.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(UIThemeFactory.COL_BG_DARK, accent, 999, 1, 8))
	_toast_lbl.text = "%s: %s" % [title, body]
	_toast_box.visible = true
	_toast_timer = 3.2

func _spawn_floating_cash(delta_c: int) -> void:
	var lbl: Label = UIThemeFactory.make_label(("+" if delta_c > 0 else "") + EconomyLedger.format_money(delta_c), 17, UIThemeFactory.COL_EMERALD if delta_c > 0 else UIThemeFactory.COL_CRIMSON)
	lbl.position = Vector2(180.0, 22.0)
	add_child(lbl)
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 34.0, 1.0)
	tw.tween_property(lbl, "modulate:a", 0.0, 1.0)
	tw.finished.connect(lbl.queue_free)

func _process(delta: float) -> void:
	if _event_hide_timer > 0.0:
		_event_hide_timer = maxf(0.0, _event_hide_timer - delta)
		if _event_hide_timer <= 0.0 and _event_pill != null:
			_event_pill.visible = false
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_box.visible = false
	if GPSManager.active and _player != null:
		var dist: float = (_player as Node3D).global_position.distance_to(GPSManager.target_pos)
		_gps_lbl.visible = true
		_gps_lbl.text = "▼ %s (%dm)" % [GPSManager.target_label, int(round(dist))]
		if dist < 9.0:
			GPSManager.clear_waypoint()
			_show_toast("Arrived", GPSManager.target_label, UIThemeFactory.COL_CYAN)
	else:
		_gps_lbl.visible = false
