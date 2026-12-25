class_name SmartphoneOS
extends Control
## Authentic Portrait Handheld Smartphone OS (docked right like GTA V iFruit / Schedule I).
## 3-col colorful squircle SVG app icons + 1-word unboxed labels, Supermarket Simulator pricing presets,
## Schedule I SMS chat bubbles, and non-blocking right-docked chassis.

signal phone_closed()

var player_ref: Node = null
var bootstrap_ref: Node = null
var walkin_market_ref: Node = null

var _phone_chassis: PanelContainer
var _status_clock: Label
var _header_bar: HBoxContainer
var _header_title: Label
var _back_btn: Button
var _body_scroll: ScrollContainer
var _body_vbox: VBoxContainer
var _current_app: String = "home"
var _selected_biz_id: String = "supermarket"

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_handheld_phone()

func open_phone(app_id: String = "home", focus_biz_id: String = "") -> void:
	if not focus_biz_id.is_empty():
		_selected_biz_id = focus_biz_id
	visible = true
	if player_ref != null:
		player_ref.ui_blocks_input = true
	open_app(app_id)

func close_phone() -> void:
	visible = false
	if player_ref != null:
		player_ref.ui_blocks_input = false
	phone_closed.emit()

func _build_handheld_phone() -> void:
	# Subtle right-docked portrait smartphone chassis (316x612px — GTA V / Schedule I proportions)
	_phone_chassis = PanelContainer.new()
	_phone_chassis.anchor_left = 1.0
	_phone_chassis.anchor_right = 1.0
	_phone_chassis.anchor_top = 0.5
	_phone_chassis.anchor_bottom = 0.5
	_phone_chassis.offset_left = -346.0
	_phone_chassis.offset_right = -24.0
	_phone_chassis.offset_top = -308.0
	_phone_chassis.offset_bottom = 308.0
	_phone_chassis.mouse_filter = Control.MOUSE_FILTER_STOP
	var bezel: StyleBoxFlat = UIThemeFactory.make_panel_style(Color(0.08, 0.12, 0.19, 0.97), Color(0.75, 0.82, 0.92, 0.35), 34, 3, 12)
	bezel.shadow_color = Color(0.0, 0.0, 0.0, 0.58)
	bezel.shadow_size = 24
	bezel.shadow_offset = Vector2(0.0, 10.0)
	_phone_chassis.add_theme_stylebox_override("panel", bezel)
	add_child(_phone_chassis)

	var screen_v: VBoxContainer = VBoxContainer.new()
	screen_v.add_theme_constant_override("separation", 8)
	_phone_chassis.add_child(screen_v)

	# Dynamic Island Notch + Status Bar (Clock | Pill | Signal + Battery)
	var status_row: HBoxContainer = HBoxContainer.new()
	screen_v.add_child(status_row)
	_status_clock = UIThemeFactory.make_label("08:00", 12, Color.WHITE)
	status_row.add_child(_status_clock)
	var sp_l: Control = Control.new()
	sp_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_row.add_child(sp_l)

	var notch: Panel = Panel.new()
	notch.custom_minimum_size = Vector2(76.0, 16.0)
	notch.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(Color(0.03, 0.04, 0.06, 1.0), Color(0, 0, 0, 0), 8, 0, 0))
	status_row.add_child(notch)

	var sp_r: Control = Control.new()
	sp_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_row.add_child(sp_r)
	status_row.add_child(UIThemeFactory.make_label("5G  98%", 11, UIThemeFactory.COL_EMERALD))

	# Compact App Nav Bar (Back / Title / Close)
	_header_bar = HBoxContainer.new()
	_header_bar.add_theme_constant_override("separation", 6)
	screen_v.add_child(_header_bar)

	_back_btn = Button.new()
	_back_btn.text = "‹"
	_back_btn.custom_minimum_size = Vector2(34.0, 32.0)
	UIThemeFactory.style_button(_back_btn, UIThemeFactory.COL_SLATE, 10, 18)
	_back_btn.pressed.connect(func(): open_app("home"))
	_header_bar.add_child(_back_btn)

	_header_title = UIThemeFactory.make_label("Home", 15, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_header_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header_bar.add_child(_header_title)

	var close_b: Button = Button.new()
	close_b.text = "✕"
	close_b.custom_minimum_size = Vector2(34.0, 32.0)
	UIThemeFactory.style_button(close_b, UIThemeFactory.COL_CRIMSON, 10, 14)
	close_b.pressed.connect(close_phone)
	_header_bar.add_child(close_b)

	# Scrollable App Viewport
	_body_scroll = ScrollContainer.new()
	_body_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	screen_v.add_child(_body_scroll)

	_body_vbox = VBoxContainer.new()
	_body_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_vbox.add_theme_constant_override("separation", 10)
	_body_scroll.add_child(_body_vbox)

	# iOS-style Home Indicator Bar
	var home_bar_wrap: CenterContainer = CenterContainer.new()
	screen_v.add_child(home_bar_wrap)
	var home_bar: Panel = Panel.new()
	home_bar.custom_minimum_size = Vector2(96.0, 4.0)
	home_bar.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(Color(1, 1, 1, 0.55), Color(0, 0, 0, 0), 2, 0, 0))
	home_bar_wrap.add_child(home_bar)

func _process(_delta: float) -> void:
	if visible and _status_clock != null:
		_status_clock.text = "%02d:%02d" % [TimeWeatherManager.get_hour(), TimeWeatherManager.get_minute()]

func open_app(app_id: String) -> void:
	_current_app = app_id
	_back_btn.visible = (app_id != "home")
	for c in _body_vbox.get_children():
		c.queue_free()
	match app_id:
		"home":
			_header_title.text = "Day %d  •  %s" % [TimeWeatherManager.current_day, TimeWeatherManager.current_weather]
			_render_home()
		"assets":
			_header_title.text = "Assets (16)"
			_render_assets()
		"shop":
			_header_title.text = "Wholesale & Pricing"
			_render_shop()
		"staff":
			_header_title.text = "Staff HR"
			_render_staff()
		"bank":
			_header_title.text = "Metro Bank"
			_render_bank()
		"map":
			_header_title.text = "GPS Map"
			_render_map()
		"chats":
			_header_title.text = "Messages"
			_render_chats()
		"garage":
			_header_title.text = "Garage"
			_render_garage()
		"config":
			_header_title.text = "Settings"
			_render_config()
		"arcade":
			_header_title.text = "Arcade & Events"
			_render_arcade()

func _render_home() -> void:
	# Compact wallet widget
	var wcard: PanelContainer = PanelContainer.new()
	wcard.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(Color(0.11, 0.16, 0.25, 0.85), Color(1, 1, 1, 0.14), 16, 1, 12))
	_body_vbox.add_child(wcard)
	var wv: VBoxContainer = VBoxContainer.new()
	wv.add_theme_constant_override("separation", 2)
	wcard.add_child(wv)
	wv.add_child(UIThemeFactory.make_label(EconomyLedger.format_money(EconomyLedger.cash_cents), 22, UIThemeFactory.COL_EMERALD))
	wv.add_child(UIThemeFactory.make_label("%s  •  %d/16 Owned" % [MilestoneProgression.evaluate_rank(), EconomyLedger.owned_businesses.size()], 11, UIThemeFactory.COL_TEXT_DIM))

	# 3-column colorful squircle SVG app icon grid with 1-word unboxed labels underneath
	var grid: GridContainer = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 18)
	var gwrap: CenterContainer = CenterContainer.new()
	gwrap.add_child(grid)
	_body_vbox.add_child(gwrap)

	var apps: Array[Array] = [
		["assets", "Assets", "app_assets", UIThemeFactory.COL_INDIGO, 0],
		["shop", "Shop", "app_shop", UIThemeFactory.COL_ORANGE, 0],
		["staff", "Staff", "app_staff", UIThemeFactory.COL_PURPLE, 0],
		["bank", "Bank", "app_bank", UIThemeFactory.COL_EMERALD, 0],
		["map", "Map", "app_map", Color(0.13, 0.77, 0.37), 0],
		["chats", "Chats", "app_chats", UIThemeFactory.COL_BLUE, ContractSystem.unread_count],
		["garage", "Garage", "app_garage", UIThemeFactory.COL_CRIMSON, 0],
		["config", "Config", "app_config", UIThemeFactory.COL_SLATE, 0],
		["arcade", "Arcade", "app_shop", UIThemeFactory.COL_GOLD, 0]
	]

	for a in apps:
		var cell: VBoxContainer = VBoxContainer.new()
		cell.alignment = BoxContainer.ALIGNMENT_CENTER
		cell.add_theme_constant_override("separation", 5)
		grid.add_child(cell)

		var holder: Control = Control.new()
		holder.custom_minimum_size = Vector2(60.0, 60.0)
		cell.add_child(holder)

		var btn: Button = Button.new()
		btn.position = Vector2(1.0, 1.0)
		UIThemeFactory.style_squircle_app_button(btn, str(a[2]), a[3] as Color)
		var aid: String = str(a[0])
		btn.pressed.connect(func(): open_app(aid))
		holder.add_child(btn)

		var badge_cnt: int = int(a[4])
		if badge_cnt > 0:
			var bdg: PanelContainer = PanelContainer.new()
			bdg.position = Vector2(44.0, -4.0)
			bdg.custom_minimum_size = Vector2(20.0, 20.0)
			bdg.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bdg.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(UIThemeFactory.COL_CRIMSON, Color.WHITE, 10, 1, 2))
			bdg.add_child(UIThemeFactory.make_label(str(badge_cnt), 10, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
			holder.add_child(bdg)

		cell.add_child(UIThemeFactory.make_label(str(a[1]), 11, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))

	# Compact Sleep Action Pill
	var sleep_b: Button = Button.new()
	sleep_b.text = "  Sleep Until Morning"
	sleep_b.icon = IconBank.get_icon("moon_sleep", 18, Color.WHITE)
	sleep_b.custom_minimum_size = Vector2(0.0, 40.0)
	UIThemeFactory.style_button(sleep_b, UIThemeFactory.COL_PURPLE, 14, 13, true)
	sleep_b.pressed.connect(func():
		close_phone()
		TimeWeatherManager.sleep_until_morning()
	)
	_body_vbox.add_child(sleep_b)

func _render_assets() -> void:
	for entry in EconomyLedger.BUSINESS_CATALOG:
		var bid: String = str(entry["id"])
		var owned: bool = EconomyLedger.owned_businesses.has(bid)
		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(UIThemeFactory.COL_BG_CARD, UIThemeFactory.COL_EMERALD if owned else Color(1, 1, 1, 0.12), 12, 1, 10))
		_body_vbox.add_child(card)
		var v: VBoxContainer = VBoxContainer.new()
		v.add_theme_constant_override("separation", 6)
		card.add_child(v)
		v.add_child(UIThemeFactory.make_label(str(entry["name"]), 13, Color.WHITE))
		if owned:
			var st: Dictionary = EconomyLedger.owned_businesses[bid]
			v.add_child(UIThemeFactory.make_label("Tier %d/5  •  Stock %d/%d" % [int(st.get("tier", 1)), int(st.get("stock_units", 0)), int(st.get("max_stock", 80))], 11, UIThemeFactory.COL_EMERALD))
		else:
			v.add_child(UIThemeFactory.make_label("For Sale  •  " + EconomyLedger.format_money(int(entry["cost_cents"])), 11, UIThemeFactory.COL_GOLD))

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		v.add_child(row)
		var gps_b: Button = Button.new()
		gps_b.text = "Pin"
		gps_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UIThemeFactory.style_button(gps_b, UIThemeFactory.COL_CYAN, 8, 12)
		gps_b.pressed.connect(func():
			if bootstrap_ref != null:
				GPSManager.set_waypoint(str(entry["name"]), bootstrap_ref.get_business_pos(bid), UIThemeFactory.COL_CYAN)
				close_phone()
		)
		row.add_child(gps_b)

		var visit_b: Button = Button.new()
		visit_b.text = "Go"
		visit_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UIThemeFactory.style_button(visit_b, UIThemeFactory.COL_BLUE, 8, 12)
		visit_b.pressed.connect(func():
			if bootstrap_ref != null and player_ref != null:
				player_ref.teleport_to(bootstrap_ref.get_business_pos(bid) + Vector3(0.0, 1.5, 11.5))
				close_phone()
		)
		row.add_child(visit_b)

		if not owned:
			var buy_b: Button = Button.new()
			buy_b.text = "Buy"
			buy_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			UIThemeFactory.style_button(buy_b, UIThemeFactory.COL_GOLD, 8, 12, true)
			buy_b.pressed.connect(func():
				if EconomyLedger.unlock_business(bid):
					open_app("assets")
			)
			row.add_child(buy_b)
		else:
			var st2: Dictionary = EconomyLedger.owned_businesses[bid]
			var tier: int = int(st2.get("tier", 1))
			var up_b: Button = Button.new()
			up_b.text = "Max" if tier >= 5 else "Tier %d" % (tier + 1)
			up_b.disabled = tier >= 5
			up_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			UIThemeFactory.style_button(up_b, UIThemeFactory.COL_EMERALD, 8, 12, true)
			up_b.pressed.connect(func():
				if bid == "supermarket":
					if EconomyLedger.spend_cash(450000 * tier, "Expand Supermarket"):
						st2["tier"] = tier + 1
						st2["max_stock"] = int(st2.get("max_stock", 80)) + 60
						EconomyLedger.business_changed.emit(bid)
						open_app("assets")
				elif bootstrap_ref != null:
					var bn: BusinessBase = bootstrap_ref.get_business_node(bid)
					if bn != null and bn.expand_building_tier():
						open_app("assets")
			)
			row.add_child(up_b)

func _render_shop() -> void:
	if not EconomyLedger.owned_businesses.has(_selected_biz_id):
		_selected_biz_id = "supermarket"
	var st: Dictionary = EconomyLedger.owned_businesses[_selected_biz_id]

	# Business selector chips
	var chips: HFlowContainer = HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 6)
	chips.add_theme_constant_override("v_separation", 6)
	_body_vbox.add_child(chips)
	for bid in EconomyLedger.owned_businesses.keys():
		var cb: Button = Button.new()
		cb.text = str(bid).capitalize()
		UIThemeFactory.style_button(cb, UIThemeFactory.COL_ORANGE if bid == _selected_biz_id else UIThemeFactory.COL_SLATE, 999, 11, bid == _selected_biz_id)
		var target_id: String = str(bid)
		cb.pressed.connect(func():
			_selected_biz_id = target_id
			open_app("shop")
		)
		chips.add_child(cb)

	# Stock Card
	var scard: PanelContainer = PanelContainer.new()
	scard.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(UIThemeFactory.COL_BG_CARD, Color(1, 1, 1, 0.12), 12, 1, 10))
	_body_vbox.add_child(scard)
	var sv: VBoxContainer = VBoxContainer.new()
	sv.add_theme_constant_override("separation", 8)
	scard.add_child(sv)
	sv.add_child(UIThemeFactory.make_label("Stock: %d / %d" % [int(st.get("stock_units", 0)), int(st.get("max_stock", 80))], 13, Color.WHITE))
	sv.add_child(UIThemeFactory.make_progress_bar(float(st.get("stock_units", 0)), float(st.get("max_stock", 80)), UIThemeFactory.COL_EMERALD, 8.0))

	var orow: HBoxContainer = HBoxContainer.new()
	orow.add_theme_constant_override("separation", 6)
	sv.add_child(orow)
	for qty in [6, 24, 48]:
		var ob: Button = Button.new()
		ob.text = "+%d ($%d)" % [qty, qty * 5]
		ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UIThemeFactory.style_button(ob, UIThemeFactory.COL_EMERALD, 8, 11, true)
		var q: int = qty
		ob.pressed.connect(func():
			if _selected_biz_id == "supermarket" and walkin_market_ref != null and q == 6:
				walkin_market_ref.order_and_drop_crate(6)
			elif _selected_biz_id == "supermarket":
				if EconomyLedger.spend_cash(q * 450, "Wholesale Order"):
					st["stock_units"] = mini(int(st.get("max_stock", 80)), int(st.get("stock_units", 0)) + q)
					RadioAudioManager.play_sfx("pallet_drop")
			elif bootstrap_ref != null:
				var bn: BusinessBase = bootstrap_ref.get_business_node(_selected_biz_id)
				if bn != null:
					bn.order_wholesale_pallet(q)
			open_app("shop")
		)
		orow.add_child(ob)

	# Supermarket Simulator-style Pricing Presets (-10%, MKT, +10%, +20%)
	var pcard: PanelContainer = PanelContainer.new()
	pcard.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(UIThemeFactory.COL_BG_CARD, Color(1, 1, 1, 0.12), 12, 1, 10))
	_body_vbox.add_child(pcard)
	var pv: VBoxContainer = VBoxContainer.new()
	pv.add_theme_constant_override("separation", 8)
	pcard.add_child(pv)
	var mk: float = float(st.get("markup_ratio", 1.07))
	var pb_pct: int = int(round(NPCSimMath.compute_purchase_probability(mk) * 100.0))
	pv.add_child(UIThemeFactory.make_label("Price: %.0f%% Mkt  •  Demand %d%%" % [mk * 100.0, pb_pct], 13, UIThemeFactory.COL_GOLD))

	var prow: HBoxContainer = HBoxContainer.new()
	prow.add_theme_constant_override("separation", 5)
	pv.add_child(prow)
	for pair in [["-10%", 0.90], ["MKT", 1.00], ["+10%", 1.10], ["+20%", 1.20]]:
		var pb: Button = Button.new()
		pb.text = str(pair[0])
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var ratio_v: float = float(pair[1])
		UIThemeFactory.style_button(pb, UIThemeFactory.COL_GOLD if absf(mk - ratio_v) < 0.03 else UIThemeFactory.COL_SLATE, 6, 11, absf(mk - ratio_v) < 0.03)
		pb.pressed.connect(func():
			st["markup_ratio"] = ratio_v
			open_app("shop")
		)
		prow.add_child(pb)

func _render_staff() -> void:
	if not EconomyLedger.owned_businesses.has(_selected_biz_id):
		_selected_biz_id = "supermarket"
	var st: Dictionary = EconomyLedger.owned_businesses[_selected_biz_id]
	var workers: Array = st.get("workers", [])
	var max_w: int = int(st.get("tier", 1)) * 3
	_body_vbox.add_child(UIThemeFactory.make_label("Roster: %d / %d" % [workers.size(), max_w], 13, UIThemeFactory.COL_TEXT_DIM))

	var hrow: HBoxContainer = HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 6)
	_body_vbox.add_child(hrow)
	for role in ["Stocker", "Cashier"]:
		var hb: Button = Button.new()
		hb.text = "+ %s ($850)" % role
		hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.disabled = workers.size() >= max_w
		UIThemeFactory.style_button(hb, UIThemeFactory.COL_EMERALD, 8, 12, true)
		var rname: String = role
		hb.pressed.connect(func():
			if EconomyLedger.hire_worker(_selected_biz_id, rname):
				open_app("staff")
		)
		hrow.add_child(hb)

	for i in range(workers.size()):
		var w: Dictionary = workers[i]
		var lvl: int = int(w.get("level", 1))
		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(UIThemeFactory.COL_BG_CARD, Color(1, 1, 1, 0.12), 10, 1, 8))
		_body_vbox.add_child(card)
		var r: HBoxContainer = HBoxContainer.new()
		r.add_theme_constant_override("separation", 6)
		card.add_child(r)
		var lbl: Label = UIThemeFactory.make_label("%s (Lv.%d)" % [str(w.get("name", "Staff")), lvl], 12, Color.WHITE)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(lbl)
		var tb: Button = Button.new()
		tb.text = "Max" if lvl >= 5 else "Train"
		tb.disabled = lvl >= 5
		UIThemeFactory.style_button(tb, UIThemeFactory.COL_GOLD, 6, 11)
		var idx: int = i
		tb.pressed.connect(func():
			if EconomyLedger.upgrade_worker(_selected_biz_id, idx):
				open_app("staff")
		)
		r.add_child(tb)

func _render_bank() -> void:
	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(UIThemeFactory.COL_BG_CARD, UIThemeFactory.COL_EMERALD, 12, 1, 10))
	_body_vbox.add_child(card)
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)
	v.add_child(UIThemeFactory.make_label(EconomyLedger.format_money(EconomyLedger.cash_cents), 22, UIThemeFactory.COL_EMERALD))
	v.add_child(UIThemeFactory.make_label("Loan: %s  •  Score: %d" % [EconomyLedger.format_money(EconomyLedger.loan_balance_cents), EconomyLedger.credit_score], 12, UIThemeFactory.COL_TEXT_DIM))

	var lrow: HBoxContainer = HBoxContainer.new()
	lrow.add_theme_constant_override("separation", 6)
	v.add_child(lrow)
	var b10: Button = Button.new()
	b10.text = "+$10k Loan"
	b10.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIThemeFactory.style_button(b10, UIThemeFactory.COL_GOLD, 8, 12)
	b10.pressed.connect(func():
		EconomyLedger.take_loan(1000000)
		open_app("bank")
	)
	lrow.add_child(b10)

	var rep: Button = Button.new()
	rep.text = "Repay $10k"
	rep.disabled = EconomyLedger.loan_balance_cents <= 0
	rep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIThemeFactory.style_button(rep, UIThemeFactory.COL_EMERALD, 8, 12)
	rep.pressed.connect(func():
		EconomyLedger.repay_loan(1000000)
		open_app("bank")
	)
	lrow.add_child(rep)

	var hcard: PanelContainer = PanelContainer.new()
	hcard.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(UIThemeFactory.COL_BG_CARD, UIThemeFactory.COL_CRIMSON, 12, 1, 10))
	_body_vbox.add_child(hcard)
	var hv: VBoxContainer = VBoxContainer.new()
	hv.add_theme_constant_override("separation", 6)
	hcard.add_child(hv)
	hv.add_child(UIThemeFactory.make_label("Heat: %.0f%%" % ComplianceHeatManager.heat_level, 13, UIThemeFactory.COL_CRIMSON))
	hv.add_child(UIThemeFactory.make_progress_bar(ComplianceHeatManager.heat_level, 100.0, UIThemeFactory.COL_CRIMSON, 8.0))
	var cb: Button = Button.new()
	cb.text = "Legal Retainer ($750)"
	UIThemeFactory.style_button(cb, UIThemeFactory.COL_CYAN, 8, 12)
	cb.pressed.connect(func():
		ComplianceHeatManager.cool_heat_with_legal_retainer()
		open_app("bank")
	)
	hv.add_child(cb)

func _render_map() -> void:
	for b_id in BiomeRegistry.BIOMES.keys():
		var bdata: Dictionary = BiomeRegistry.BIOMES[b_id]
		var card: PanelContainer = PanelContainer.new()
		var col: Color = bdata.get("accent_color", UIThemeFactory.COL_CYAN)
		card.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(UIThemeFactory.COL_BG_CARD, Color(1, 1, 1, 0.12), 10, 1, 8))
		_body_vbox.add_child(card)
		var v: VBoxContainer = VBoxContainer.new()
		v.add_theme_constant_override("separation", 5)
		card.add_child(v)
		v.add_child(UIThemeFactory.make_label(str(bdata["display_name"]), 12, Color.WHITE))
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		v.add_child(row)
		var pos: Vector3 = bdata["spawn_pos"]
		var dname: String = str(bdata["display_name"])
		var wb: Button = Button.new()
		wb.text = "Set GPS"
		wb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UIThemeFactory.style_button(wb, UIThemeFactory.COL_CYAN, 6, 11)
		wb.pressed.connect(func():
			GPSManager.set_waypoint(dname, pos, col)
			close_phone()
		)
		row.add_child(wb)
		var tp: Button = Button.new()
		tp.text = "Travel"
		tp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UIThemeFactory.style_button(tp, UIThemeFactory.COL_BLUE, 6, 11, true)
		tp.pressed.connect(func():
			if player_ref != null:
				player_ref.teleport_to(pos)
			close_phone()
		)
		row.add_child(tp)

func _render_chats() -> void:
	# Schedule I-style SMS chat bubbles with inline contract cards
	for c in ContractSystem.contracts:
		var done: bool = int(c["progress"]) >= int(c["target"])
		var claimed: bool = bool(c["claimed"])
		var bubble: PanelContainer = PanelContainer.new()
		var bcol: Color = UIThemeFactory.COL_EMERALD if (done and not claimed) else Color(0.16, 0.20, 0.28, 0.95)
		bubble.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(bcol if not claimed else Color(0.10, 0.13, 0.18, 0.65), UIThemeFactory.COL_GOLD if (done and not claimed) else Color(1, 1, 1, 0.10), 14, 1, 10))
		_body_vbox.add_child(bubble)
		var v: VBoxContainer = VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		bubble.add_child(v)
		v.add_child(UIThemeFactory.make_label(str(c["sender"]), 11, UIThemeFactory.COL_GOLD))
		v.add_child(UIThemeFactory.make_label(str(c["title"]), 13, Color.WHITE))
		var dl: Label = UIThemeFactory.make_label(str(c["desc"]), 11, UIThemeFactory.COL_TEXT_DIM)
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD
		v.add_child(dl)
		v.add_child(UIThemeFactory.make_progress_bar(float(c["progress"]), float(c["target"]), UIThemeFactory.COL_EMERALD, 6.0))
		if done and not claimed:
			var cb: Button = Button.new()
			cb.text = "Claim " + EconomyLedger.format_money(int(c["reward_cents"]))
			UIThemeFactory.style_button(cb, UIThemeFactory.COL_EMERALD, 8, 12, true)
			var cid: String = str(c["id"])
			cb.pressed.connect(func():
				ContractSystem.claim_contract(cid)
				open_app("chats")
			)
			v.add_child(cb)

func _render_garage() -> void:
	for veh in EconomyLedger.VEHICLE_CATALOG:
		var vid: String = str(veh["id"])
		var owned: bool = EconomyLedger.owned_vehicles.has(vid)
		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(UIThemeFactory.COL_BG_CARD, Color(1, 1, 1, 0.12), 12, 1, 10))
		_body_vbox.add_child(card)
		var v: VBoxContainer = VBoxContainer.new()
		v.add_theme_constant_override("separation", 5)
		card.add_child(v)
		v.add_child(UIThemeFactory.make_label(str(veh["name"]), 13, Color.WHITE))
		v.add_child(UIThemeFactory.make_label("Speed %.0f  •  %d Pallets" % [float(veh["speed"]), int(veh["capacity"])], 11, UIThemeFactory.COL_TEXT_DIM))
		var btn: Button = Button.new()
		if owned:
			btn.text = "Summon"
			UIThemeFactory.style_button(btn, UIThemeFactory.COL_EMERALD, 8, 12, true)
			btn.pressed.connect(func():
				EconomyLedger.active_vehicle_id = vid
				if bootstrap_ref != null:
					bootstrap_ref.summon_vehicle_near_player(vid)
				close_phone()
			)
		else:
			btn.text = "Buy " + EconomyLedger.format_money(int(veh["cost_cents"]))
			UIThemeFactory.style_button(btn, UIThemeFactory.COL_GOLD, 8, 12, true)
			btn.pressed.connect(func():
				if EconomyLedger.unlock_vehicle(vid):
					open_app("garage")
			)
		v.add_child(btn)

func _render_config() -> void:
	var frow: HBoxContainer = HBoxContainer.new()
	frow.add_theme_constant_override("separation", 6)
	_body_vbox.add_child(frow)
	var f30: Button = Button.new()
	f30.text = "30 FPS"
	f30.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIThemeFactory.style_button(f30, UIThemeFactory.COL_EMERALD, 8, 12)
	f30.pressed.connect(func(): Engine.max_fps = 30)
	frow.add_child(f30)
	var f60: Button = Button.new()
	f60.text = "60 FPS"
	f60.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIThemeFactory.style_button(f60, UIThemeFactory.COL_CYAN, 8, 12)
	f60.pressed.connect(func(): Engine.max_fps = 60)
	frow.add_child(f60)

	var mute_b: Button = Button.new()
	mute_b.text = "Audio: Muted" if RadioAudioManager.is_muted else "Audio: On"
	UIThemeFactory.style_button(mute_b, UIThemeFactory.COL_SLATE, 8, 12)
	mute_b.pressed.connect(func():
		RadioAudioManager.set_muted(not RadioAudioManager.is_muted)
		open_app("config")
	)
	_body_vbox.add_child(mute_b)

	var save_b: Button = Button.new()
	save_b.text = "Save Now"
	UIThemeFactory.style_button(save_b, UIThemeFactory.COL_EMERALD, 8, 13, true)
	save_b.pressed.connect(func():
		SaveManager.save_game()
		ContractSystem.toast_requested.emit("Saved", "Progress saved.", UIThemeFactory.COL_EMERALD)
	)
	_body_vbox.add_child(save_b)


func _render_arcade() -> void:
	var ent: Node = walkin_market_ref.get("entertainment") if walkin_market_ref != null else null
	var stats: Dictionary = ent.get_stats() if (ent != null and ent.has_method("get_stats")) else {}

	# 1) Mystery Crate Lucky Wheel ($50)
	var spin_card: PanelContainer = PanelContainer.new()
	spin_card.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(Color(0.14, 0.11, 0.22, 0.92), Color(1.0, 0.80, 0.20, 0.65), 14, 2, 10))
	_body_vbox.add_child(spin_card)
	var sv: VBoxContainer = VBoxContainer.new()
	sv.add_theme_constant_override("separation", 6)
	spin_card.add_child(sv)
	sv.add_child(UIThemeFactory.make_label("🎰 MYSTERY CRATE SPIN", 14, Color(1.0, 0.86, 0.24)))
	sv.add_child(UIThemeFactory.make_label(str(stats.get("last_spin", "Win $250 Jackpot, Rush Hour, or Free Power!")), 11, Color(0.88, 0.92, 0.96)))
	var spin_btn: Button = Button.new()
	spin_btn.text = "SPIN WHEEL ($50)"
	spin_btn.custom_minimum_size = Vector2(0.0, 36.0)
	spin_btn.pressed.connect(func():
		if ent != null and ent.has_method("spin_mystery_wheel"):
			ent.spin_mystery_wheel(walkin_market_ref)
			open_app("arcade")
	)
	sv.add_child(spin_btn)

	# 2) Live Chaos & Flash Sale Triggers
	var ev_card: PanelContainer = PanelContainer.new()
	ev_card.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(Color(0.10, 0.15, 0.22, 0.90), Color(0.22, 0.84, 0.58, 0.45), 14, 1, 10))
	_body_vbox.add_child(ev_card)
	var evv: VBoxContainer = VBoxContainer.new()
	evv.add_theme_constant_override("separation", 6)
	ev_card.add_child(evv)
	evv.add_child(UIThemeFactory.make_label("⚡ LIVE STORE EVENTS", 13, Color(0.28, 0.96, 0.64)))

	var rush_btn: Button = Button.new()
	rush_btn.text = "⚡ LAUNCH FLASH RUSH HOUR (45s)"
	rush_btn.custom_minimum_size = Vector2(0.0, 34.0)
	rush_btn.pressed.connect(func():
		if ent != null and ent.has_method("trigger_rush_hour"):
			ent.trigger_rush_hour(45.0)
		close_phone()
	)
	evv.add_child(rush_btn)

	var vip_btn: Button = Button.new()
	vip_btn.text = "⭐ INVITE VIP FOOD CRITIC"
	vip_btn.custom_minimum_size = Vector2(0.0, 34.0)
	vip_btn.pressed.connect(func():
		if walkin_market_ref != null and walkin_market_ref.has_method("spawn_vip_critic"):
			walkin_market_ref.spawn_vip_critic()
		close_phone()
	)
	evv.add_child(vip_btn)

	var thief_btn: Button = Button.new()
	thief_btn.text = "🚨 TRIGGER SHOPLIFTER CHASE"
	thief_btn.custom_minimum_size = Vector2(0.0, 34.0)
	thief_btn.pressed.connect(func():
		if walkin_market_ref != null and walkin_market_ref.has_method("spawn_shoplifter"):
			walkin_market_ref.spawn_shoplifter()
		close_phone()
	)
	evv.add_child(thief_btn)

	var party_btn: Button = Button.new()
	party_btn.text = "🎉 TOGGLE NEON PARTY MODE"
	party_btn.custom_minimum_size = Vector2(0.0, 34.0)
	party_btn.pressed.connect(func():
		if walkin_market_ref != null and walkin_market_ref.has_method("toggle_party_mode"):
			walkin_market_ref.toggle_party_mode()
		close_phone()
	)
	evv.add_child(party_btn)

	# 3) Arcade Scoreboard
	var sc_card: PanelContainer = PanelContainer.new()
	sc_card.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(Color(0.09, 0.12, 0.18, 0.88), Color(1, 1, 1, 0.14), 14, 1, 10))
	_body_vbox.add_child(sc_card)
	var scv: VBoxContainer = VBoxContainer.new()
	scv.add_theme_constant_override("separation", 3)
	sc_card.add_child(scv)
	scv.add_child(UIThemeFactory.make_label("🏆 ARCADE SCOREBOARD", 12, Color(0.95, 0.85, 0.35)))
	scv.add_child(UIThemeFactory.make_label("Shoplifters Busted: %d  •  VIPs: %d" % [int(stats.get("shoplifters_busted", 0)), int(stats.get("vips_impressed", 0))], 11, Color.WHITE))
	scv.add_child(UIThemeFactory.make_label("Dumpster Swishes: %d  •  Best Combo: %dx" % [int(stats.get("trick_shots_scored", 0)), int(stats.get("best_combo", 0))], 11, Color(0.75, 0.90, 0.82)))
