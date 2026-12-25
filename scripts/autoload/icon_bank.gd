extends Node
## Generates razor-sharp HiDPI vector icons at runtime via Image.load_svg_from_string().
## Zero external PNG dependencies; cached by (key, px, hex).

const SVG_HEADER: String = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24" fill="none" stroke="%s" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round">'
const SVG_FOOTER: String = '</svg>'

const PATHS: Dictionary = {
	# Core Mobile HUD Icons (Icon-Only Touch Controls)
	"hand_grab": '<path d="M18 11V6a2 2 0 0 0-4 0v5"/><path d="M14 10V4a2 2 0 0 0-4 0v6"/><path d="M10 10.5V6a2 2 0 0 0-4 0v8"/><path d="M18 8a2 2 0 1 1 4 0v6a8 8 0 0 1-8 8h-2c-2.8 0-4.5-.86-5.99-2.34l-3.6-3.6a2 2 0 0 1 2.83-2.82L7 15"/>',
	"box_stock": '<path d="M21 8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73l7 4a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16Z"/><path d="m3.3 7 8.7 5 8.7-5"/><path d="M12 22V12"/>',
	"box_drop": '<path d="M21 8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73l7 4a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16Z"/><path d="M12 8v8"/><path d="m9 13 3 3 3-3"/>',
	"scanner": '<path d="M3 7V5a2 2 0 0 1 2-2h2"/><path d="M17 3h2a2 2 0 0 1 2 2v2"/><path d="M21 17v2a2 2 0 0 1-2 2h-2"/><path d="M7 21H5a2 2 0 0 1-2-2v-2"/><path d="M7 12h10"/>',
	"run": '<circle cx="15" cy="4.5" r="2"/><path d="M10 9l3.5-1.5 3 3.5 3 1"/><path d="M13.5 11.5l-3 4-4 3.5"/><path d="M11 15.5l4 2 2 4"/>',
	"jump": '<path d="M12 19V5"/><path d="m6 11 6-6 6 6"/><path d="M5 20h14"/>',
	"smartphone": '<rect x="6" y="2" width="12" height="20" rx="2.5"/><path d="M11 18h2"/>',
	"pause": '<rect x="6" y="4" width="4" height="16" rx="1"/><rect x="14" y="4" width="4" height="16" rx="1"/>',
	"steering_wheel": '<circle cx="12" cy="12" r="9"/><circle cx="12" cy="12" r="2"/><path d="M3.5 10h17"/><path d="M12 14v7"/>',
	"arrow_left": '<path d="m15 18-6-6 6-6"/>',
	"arrow_right": '<path d="m9 18 6-6-6-6"/>',
	"gas_pedal": '<rect x="6" y="3" width="12" height="18" rx="2"/><path d="M9 8h6M9 12h6M9 16h6"/>',
	"brake_pedal": '<rect x="4" y="7" width="16" height="11" rx="2"/><path d="M8 12h8"/>',
	"exit_door": '<path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"/><polyline points="16 17 21 12 16 7"/><line x1="21" y1="12" x2="9" y2="12"/>',
	"cash_bill": '<rect x="2" y="6" width="20" height="12" rx="2"/><circle cx="12" cy="12" r="2.5"/><path d="M6 12h.01M18 12h.01"/>',
	"clock": '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>',
	"map_pin": '<path d="M20 10c0 6-8 12-8 12S4 16 4 10a8 8 0 1 1 16 0Z"/><circle cx="12" cy="10" r="3"/>',
	"moon_sleep": '<path d="M12 3a6 6 0 0 0 9 9 9 9 0 1 1-9-9Z"/>',
	# 8 Smartphone OS App Icons
	"app_assets": '<path d="M3 10h18l-1.5-5h-15Z"/><path d="M5 10v10h14V10"/><path d="M9 20v-5h6v5"/>',
	"app_shop": '<circle cx="8" cy="20" r="1.5"/><circle cx="18" cy="20" r="1.5"/><path d="M2.5 3h3l2.2 11h10.8l2-8H6.5"/>',
	"app_staff": '<circle cx="9" cy="8" r="3"/><path d="M3 20v-1a4 4 0 0 1 4-4h4a4 4 0 0 1 4 4v1"/><circle cx="17" cy="9" r="2.2"/><path d="M18 15a3 3 0 0 1 3 3v2"/>',
	"app_bank": '<path d="M3 10h18M5 10v8M9 10v8M15 10v8M19 10v8M2 19h20M12 3 2 8h20Z"/>',
	"app_map": '<polygon points="3 6 9 3 15 6 21 3 21 18 15 21 9 18 3 21"/><path d="M9 3v15M15 6v15"/>',
	"app_chats": '<path d="M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2Z"/>',
	"app_garage": '<path d="M5 16l1.5-5.5A2 2 0 0 1 8.4 9h7.2a2 2 0 0 1 1.9 1.5L19 16"/><rect x="3" y="15" width="18" height="4" rx="1"/><circle cx="7" cy="19" r="1.5"/><circle cx="17" cy="19" r="1.5"/>',
	"app_config": '<circle cx="12" cy="12" r="3"/><path d="M12 2v3M12 19v3M2 12h3M19 12h3M4.9 4.9l2.1 2.1M17 17l2.1 2.1M4.9 19.1 7 17M17 7l2.1-2.1"/>'
}

var _cache: Dictionary = {}

func get_icon(key: String, target_px: int = 48, color: Color = Color.WHITE) -> ImageTexture:
	var hex: String = color.to_html(false)
	var final_px: int = clampi(target_px * 2, 32, 160)
	var cache_key: String = "%s_%d_%s" % [key, final_px, hex]
	if _cache.has(cache_key):
		return _cache[cache_key]
	var body: String = PATHS.get(key, "")
	if body.is_empty():
		return null
	var svg: String = (SVG_HEADER % ("#" + hex)) + body + SVG_FOOTER
	var img: Image = Image.new()
	var err: Error = img.load_svg_from_string(svg, float(final_px) / 24.0)
	if err != OK:
		return null
	img.generate_mipmaps()
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[cache_key] = tex
	return tex
