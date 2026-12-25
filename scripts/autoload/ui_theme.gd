extends Node
## Clean modern glassmorphic mobile UI factory.

const COL_BG := Color(0.07, 0.09, 0.13, 0.88)
const COL_CARD := Color(0.11, 0.14, 0.20, 0.94)
const COL_BORDER := Color(1.0, 1.0, 1.0, 0.16)
const COL_EMERALD := Color(0.14, 0.78, 0.48, 1.0)
const COL_AMBER := Color(0.96, 0.68, 0.16, 1.0)
const COL_SKY := Color(0.24, 0.66, 0.96, 1.0)
const COL_RED := Color(0.90, 0.28, 0.30, 1.0)
const COL_TEXT := Color(0.96, 0.97, 0.99, 1.0)
const COL_MUTED := Color(0.70, 0.75, 0.82, 1.0)

func panel_style(bg: Color = COL_BG, radius: int = 12, border_col: Color = COL_BORDER, border_w: int = 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.corner_radius_top_left = radius
	s.corner_radius_top_right = radius
	s.corner_radius_bottom_left = radius
	s.corner_radius_bottom_right = radius
	s.border_color = border_col
	s.border_width_left = border_w
	s.border_width_right = border_w
	s.border_width_top = border_w
	s.border_width_bottom = border_w
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

func make_button(text: String, bg: Color = COL_EMERALD, font_size: int = 15, radius: int = 10) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color(0.9, 0.95, 1.0))
	b.add_theme_stylebox_override("normal", panel_style(bg, radius, Color(1, 1, 1, 0.22), 1))
	b.add_theme_stylebox_override("hover", panel_style(bg.lightened(0.10), radius, Color(1, 1, 1, 0.35), 1))
	b.add_theme_stylebox_override("pressed", panel_style(bg.darkened(0.14), radius, Color(1, 1, 1, 0.35), 1))
	b.add_theme_stylebox_override("disabled", panel_style(Color(0.22, 0.25, 0.30, 0.75), radius, Color(1, 1, 1, 0.08), 1))
	b.focus_mode = Control.FOCUS_NONE
	return b

func make_label(text: String, size: int = 15, col: Color = COL_TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l
