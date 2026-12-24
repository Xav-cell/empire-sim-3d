extends CanvasLayer
## Clean, notch-safe mobile HUD with isolated virtual thumbstick and Diegetic Smartphone OS.

@export var player_path: NodePath
@export var streamer_path: NodePath
@export var supermarket_path: NodePath

var _cash_label: Label
var _clock_label: Label
var _biome_label: Label
var _stock_label: Label
var _phone_panel: PanelContainer
var _phone_body: VBoxContainer
var _fps_60: bool = false

var _stick_touch_index: int = -1
var _stick_origin: Vector2 = Vector2.ZERO
const STICK_RADIUS: float = 85.0

func _ready() -> void:
	Engine.max_fps = 30 # Thermal-safe mobile default (user can toggle 60 FPS)
	_build_hud()
	EconomyLedger.cash_changed.connect(_on_cash_changed)
	TimeWeatherManager.time_updated.connect(_on_time_updated)
	var streamer: Node = get_node_or_null(streamer_path)
	if streamer != null:
		streamer.biome_changed.connect(_on_biome_changed)
	var market: Node = get_node_or_null(supermarket_path)
	if market != null:
		market.state_updated.connect(_on_biz_updated)
	_refresh_labels()

func _input(event: InputEvent) -> void:
	if _phone_panel.visible:
		return
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		if event.pressed and event.position.x < vp_size.x * 0.42 and event.position.y > vp_size.y * 0.35 and _stick_touch_index == -1:
			_stick_touch_index = event.index
			_stick_origin = event.position
		elif not event.pressed and event.index == _stick_touch_index:
			_stick_touch_index = -1
			_set_player_move(Vector2.ZERO)
	elif event is InputEventScreenDrag and event.index == _stick_touch_index:
		var delta_v: Vector2 = (event.position - _stick_origin) / STICK_RADIUS
		if delta_v.length() > 1.0:
			delta_v = delta_v.normalized()
		_set_player_move(delta_v)

func _set_player_move(v: Vector2) -> void:
	var player: Node = get_node_or_null(player_path)
	if player != null:
		player.move_vector = v

func _build_hud() -> void:
	var root: Control = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# Top bar with DisplayServer safe-area padding for camera notches
	var top_bar: HBoxContainer = HBoxContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 20.0
	top_bar.offset_right = -20.0
	top_bar.offset_top = 18.0
	top_bar.offset_bottom = 78.0
	top_bar.add_theme_constant_override("separation", 12)
	root.add_child(top_bar)

	_cash_label = _make_pill_label("$8,500.00", Color(0.18, 0.85, 0.62))
	_clock_label = _make_pill_label("Day 1  08:00  |  Sunny", Color(0.96, 0.96, 0.98))
	_biome_label = _make_pill_label("Downtown Commercial Core", Color(0.55, 0.80, 0.98))
	_stock_label = _make_pill_label("Stock: 48/80 | T1", Color(0.98, 0.78, 0.32))
	top_bar.add_child(_cash_label)
	top_bar.add_child(_clock_label)
	top_bar.add_child(_biome_label)
	top_bar.add_child(_stock_label)

	# Bottom-right action buttons (Smartphone OS, Sleep, 30/60 FPS)
	var actions: VBoxContainer = VBoxContainer.new()
	actions.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	actions.offset_left = -210.0
	actions.offset_right = -20.0
	actions.offset_top = -220.0
	actions.offset_bottom = -24.0
	actions.add_theme_constant_override("separation", 10)
	root.add_child(actions)

	var phone_btn: Button = _make_action_btn("PHONE OS (EMPIRE)")
	phone_btn.pressed.connect(_toggle_phone)
	actions.add_child(phone_btn)

	var sleep_btn: Button = _make_action_btn("SLEEP (NEXT DAY)")
	sleep_btn.pressed.connect(func(): TimeWeatherManager.sleep_until_morning())
	actions.add_child(sleep_btn)

	var fps_btn: Button = _make_action_btn("FPS: 30 (ECO)")
	fps_btn.pressed.connect(func():
		_fps_60 = not _fps_60
		Engine.max_fps = 60 if _fps_60 else 30
		fps_btn.text = "FPS: 60 (PERF)" if _fps_60 else "FPS: 30 (ECO)"
	)
	actions.add_child(fps_btn)

	# Diegetic Smartphone OS Overlay
	_phone_panel = PanelContainer.new()
	_phone_panel.set_anchors_preset(Control.PRESET_CENTER)
	_phone_panel.custom_minimum_size = Vector2(540.0, 560.0)
	_phone_panel.offset_left = -270.0
	_phone_panel.offset_right = 270.0
	_phone_panel.offset_top = -280.0
	_phone_panel.offset_bottom = 280.0
	_phone_panel.visible = false
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.10, 0.14, 0.96)
	style.corner_radius_top_left = 18
	style.corner_radius_top_right = 18
	style.corner_radius_bottom_left = 18
	style.corner_radius_bottom_right = 18
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 16
	style.content_margin_bottom = 16
	_phone_panel.add_theme_stylebox_override("panel", style)
	root.add_child(_phone_panel)

	var scroll: ScrollContainer = ScrollContainer.new()
	_phone_panel.add_child(scroll)
	_phone_body = VBoxContainer.new()
	_phone_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_phone_body.add_theme_constant_override("separation", 10)
	scroll.add_child(_phone_body)
	_rebuild_phone_apps()

func _make_pill_label(txt: String, col: Color) -> Label:
	var lbl: Label = Label.new()
	lbl.text = "  " + txt + "  "
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_font_size_override("font_size", 18)
	return lbl

func _make_action_btn(txt: String) -> Button:
	var btn: Button = Button.new()
	btn.text = txt
	btn.custom_minimum_size = Vector2(180.0, 52.0)
	return btn

func _toggle_phone() -> void:
	_phone_panel.visible = not _phone_panel.visible
	if _phone_panel.visible:
		_rebuild_phone_apps()

func _rebuild_phone_apps() -> void:
	for child in _phone_body.get_children():
		child.queue_free()

	var header: Label = Label.new()
	header.text = "EMPIRE OS — OPERATIONS & 8-BIOME WORLD"
	header.add_theme_font_size_override("font_size", 20)
	_phone_body.add_child(header)

	var close_btn: Button = Button.new()
	close_btn.text = "CLOSE PHONE"
	close_btn.pressed.connect(func(): _phone_panel.visible = false)
	_phone_body.add_child(close_btn)

	var market: BusinessBase = get_node_or_null(supermarket_path)
	if market != null:
		var pallet_btn: Button = Button.new()
		pallet_btn.text = "Order Wholesale Pallet (+24 Stock | $108)"
		pallet_btn.pressed.connect(func(): market.order_wholesale_pallet(24))
		_phone_body.add_child(pallet_btn)

		var expand_btn: Button = Button.new()
		expand_btn.text = "Expand Supermarket Building Tier (Up to T5)"
		expand_btn.pressed.connect(func(): market.expand_building_tier())
		_phone_body.add_child(expand_btn)

		var hire_btn: Button = Button.new()
		hire_btn.text = "Hire Auto-Restocker Worker ($1,200)"
		hire_btn.pressed.connect(func(): market.hire_worker("Restocker", "Day"))
		_phone_body.add_child(hire_btn)

	var biome_hdr: Label = Label.new()
	biome_hdr.text = "FAST-TRAVEL TO ALL 8 BIOMES:"
	_phone_body.add_child(biome_hdr)

	for biome_id in BiomeRegistry.BIOMES.keys():
		var b_info: Dictionary = BiomeRegistry.BIOMES[biome_id]
		var b_btn: Button = Button.new()
		b_btn.text = "Travel -> " + b_info["display_name"]
		b_btn.pressed.connect(func():
			var p: Node = get_node_or_null(player_path)
			if p != null:
				p.teleport_to(b_info["spawn_pos"])
			_phone_panel.visible = false
		)
		_phone_body.add_child(b_btn)

func _on_cash_changed(_new_c: int, _delta: int, _reason: String) -> void:
	_refresh_labels()

func _on_time_updated(_d: int, _h: int, _m: int) -> void:
	_refresh_labels()

func _on_biome_changed(_id: String, disp: String) -> void:
	_biome_label.text = "  " + disp + "  "

func _on_biz_updated(_biz_id: String, _summary: Dictionary) -> void:
	_refresh_labels()

func _refresh_labels() -> void:
	_cash_label.text = "  " + EconomyLedger.format_money(EconomyLedger.cash_cents) + "  "
	_clock_label.text = "  " + TimeWeatherManager.get_clock_string() + " | " + TimeWeatherManager.current_weather + "  "
	var st: Dictionary = EconomyLedger.owned_businesses.get("supermarket", {})
	if not st.is_empty():
		_stock_label.text = "  Stock: %d/%d | T%d | Staff: %d  " % [
			int(st.get("stock_units", 0)),
			int(st.get("max_stock", 80)),
			int(st.get("tier", 1)),
			(st.get("workers", []) as Array).size()
		]
