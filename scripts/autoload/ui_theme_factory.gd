extends Node
## Clean, native mobile simulator UI design system (Supermarket Simulator + Schedule I + iOS).
## Flat translucent pills, circular icon-only touch buttons, crisp squircle app tiles.

const COL_HUD_PILL: Color = Color(0.043, 0.059, 0.078, 0.58)
const COL_HUD_BORDER: Color = Color(1.0, 1.0, 1.0, 0.16)
const COL_BG_DARK: Color = Color(0.067, 0.082, 0.110, 0.94)
const COL_BG_CARD: Color = Color(0.106, 0.133, 0.180, 0.96)
const COL_BG_PHONE: Color = Color(0.075, 0.118, 0.176, 0.98)
const COL_EMERALD: Color = Color(0.063, 0.725, 0.506, 1.0)
const COL_GOLD: Color = Color(0.961, 0.620, 0.043, 1.0)
const COL_CYAN: Color = Color(0.220, 0.741, 0.973, 1.0)
const COL_CRIMSON: Color = Color(0.937, 0.267, 0.267, 1.0)
const COL_PURPLE: Color = Color(0.545, 0.361, 0.965, 1.0)
const COL_ORANGE: Color = Color(0.976, 0.451, 0.086, 1.0)
const COL_BLUE: Color = Color(0.145, 0.388, 0.922, 1.0)
const COL_INDIGO: Color = Color(0.388, 0.400, 0.945, 1.0)
const COL_SLATE: Color = Color(0.392, 0.455, 0.545, 1.0)
const COL_TEXT_MAIN: Color = Color(0.96, 0.97, 0.99, 1.0)
const COL_TEXT_DIM: Color = Color(0.68, 0.74, 0.82, 1.0)

func make_panel_style(bg: Color = COL_HUD_PILL, border: Color = COL_HUD_BORDER, radius: int = 12, border_w: int = 1, pad: int = 8) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = float(pad)
	sb.content_margin_right = float(pad)
	sb.content_margin_top = float(pad)
	sb.content_margin_bottom = float(pad)
	return sb

func make_circle_icon_button(icon_key: String, diameter: float, accent: Color = Color.WHITE, bg_alpha: float = 0.55) -> Button:
	var btn: Button = Button.new()
	btn.text = ""
	btn.custom_minimum_size = Vector2(diameter, diameter)
	btn.size = Vector2(diameter, diameter)
	btn.icon = IconBank.get_icon(icon_key, int(diameter * 0.52), accent)
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.expand_icon = true
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var rad: int = int(diameter * 0.5)
	var bg_n: Color = Color(0.043, 0.059, 0.078, bg_alpha)
	var bg_p: Color = Color(accent.r * 0.45, accent.g * 0.45, accent.b * 0.45, 0.85)
	var bdr_n: Color = Color(accent.r, accent.g, accent.b, 0.45)
	var pad: int = int(diameter * 0.22)
	btn.add_theme_stylebox_override("normal", make_panel_style(bg_n, bdr_n, rad, 2, pad))
	btn.add_theme_stylebox_override("hover", make_panel_style(bg_n.lightened(0.1), accent, rad, 2, pad))
	btn.add_theme_stylebox_override("pressed", make_panel_style(bg_p, Color.WHITE, rad, 2, pad))
	btn.add_theme_stylebox_override("disabled", make_panel_style(Color(0.04, 0.06, 0.08, 0.28), Color(1, 1, 1, 0.14), rad, 1, pad))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	if not btn.pressed.is_connected(_play_click):
		btn.pressed.connect(_play_click)
	return btn

func style_squircle_app_button(btn: Button, icon_key: String, bg_col: Color) -> void:
	btn.text = ""
	btn.custom_minimum_size = Vector2(58.0, 58.0)
	btn.icon = IconBank.get_icon(icon_key, 32, Color.WHITE)
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.expand_icon = true
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var sb_n: StyleBoxFlat = make_panel_style(bg_col, Color(1, 1, 1, 0.26), 15, 1, 12)
	sb_n.shadow_color = Color(0, 0, 0, 0.35)
	sb_n.shadow_size = 6
	sb_n.shadow_offset = Vector2(0, 3)
	var sb_p: StyleBoxFlat = make_panel_style(bg_col.darkened(0.18), Color.WHITE, 15, 2, 12)
	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", make_panel_style(bg_col.lightened(0.08), Color.WHITE, 15, 1, 12))
	btn.add_theme_stylebox_override("pressed", sb_p)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	if not btn.pressed.is_connected(_play_click):
		btn.pressed.connect(_play_click)

func style_button(btn: Button, accent: Color = COL_BLUE, radius: int = 10, font_sz: int = 14, solid: bool = false) -> void:
	var bg_n: Color = Color(accent.r * 0.20, accent.g * 0.20, accent.b * 0.20, 0.90) if not solid else accent
	var bg_h: Color = bg_n.lightened(0.12)
	var bg_p: Color = bg_n.darkened(0.18)
	var bg_d: Color = Color(0.14, 0.16, 0.20, 0.45)
	btn.add_theme_stylebox_override("normal", make_panel_style(bg_n, accent if not solid else Color(1, 1, 1, 0.22), radius, 1, 8))
	btn.add_theme_stylebox_override("hover", make_panel_style(bg_h, accent.lightened(0.2), radius, 1, 8))
	btn.add_theme_stylebox_override("pressed", make_panel_style(bg_p, Color.WHITE, radius, 1, 8))
	btn.add_theme_stylebox_override("disabled", make_panel_style(bg_d, Color(1, 1, 1, 0.1), radius, 1, 8))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_font_size_override("font_size", font_sz)
	var tc: Color = Color.WHITE
	btn.add_theme_color_override("font_color", tc)
	btn.add_theme_color_override("font_hover_color", tc)
	btn.add_theme_color_override("font_pressed_color", tc)
	btn.add_theme_color_override("font_disabled_color", Color(0.6, 0.65, 0.72, 0.6))
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	if not btn.pressed.is_connected(_play_click):
		btn.pressed.connect(_play_click)

func _play_click() -> void:
	if is_instance_valid(RadioAudioManager):
		RadioAudioManager.play_sfx("ui_click")

func make_label(txt: String, font_sz: int = 14, col: Color = COL_TEXT_MAIN, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var lbl: Label = Label.new()
	lbl.text = txt
	lbl.horizontal_alignment = align
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_color", col)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return lbl

func make_progress_bar(val: float, max_val: float, fill_col: Color = COL_EMERALD, h: float = 8.0) -> ProgressBar:
	var pb: ProgressBar = ProgressBar.new()
	pb.min_value = 0.0
	pb.max_value = max_val
	pb.value = val
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(0.0, h)
	var bg: StyleBoxFlat = StyleBoxFlat.new()
	bg.bg_color = Color(0.14, 0.18, 0.25, 0.90)
	bg.set_corner_radius_all(4)
	var fg: StyleBoxFlat = StyleBoxFlat.new()
	fg.bg_color = fill_col
	fg.set_corner_radius_all(4)
	pb.add_theme_stylebox_override("background", bg)
	pb.add_theme_stylebox_override("fill", fg)
	pb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pb
