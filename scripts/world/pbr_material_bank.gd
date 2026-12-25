class_name PBRMaterialBank
extends RefCounted

## Generates and caches realistic PBR materials (Albedo + Bump/Normal + Roughness)
## and HiDPI SVG branded retail product labels for Godot 4.7 GL Compatibility.

static var _cache: Dictionary = {}


static func clear_cache() -> void:
	_cache.clear()


static func get_hardwood_floor() -> StandardMaterial3D:
	if _cache.has("hardwood"):
		return _cache["hardwood"]
	var w: int = 256
	var h: int = 256
	var img_alb := Image.create(w, h, false, Image.FORMAT_RGB8)
	var img_bump := Image.create(w, h, false, Image.FORMAT_RGB8)
	var img_rough := Image.create(w, h, false, Image.FORMAT_RGB8)

	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.045
	noise.fractal_octaves = 4
	noise.seed = 42

	var plank_h: int = 32
	var plank_w: int = 128
	for y in range(h):
		var row: int = y / plank_h
		var py: int = y % plank_h
		var row_off: int = (row % 2) * 64 + (row * 19) % 32
		for x in range(w):
			var px: int = (x + row_off) % plank_w
			var plank_id: int = ((x + row_off) / plank_w) + row * 7
			var seam: bool = (py <= 1 or py >= plank_h - 1 or px <= 1)
			var grain: float = noise.get_noise_2d(float(x) * 0.18 + float(plank_id) * 19.0, float(y) * 2.1)
			var tone_var: float = float((plank_id * 53) % 100) / 100.0 * 0.14 - 0.07
			var base_r: float = clampf(0.56 + tone_var + grain * 0.09, 0.25, 0.85)
			var base_g: float = clampf(0.37 + tone_var * 0.75 + grain * 0.065, 0.16, 0.65)
			var base_b: float = clampf(0.20 + tone_var * 0.45 + grain * 0.04, 0.08, 0.42)
			var b_val: float = 0.55 + grain * 0.25
			var r_val: float = clampf(0.42 + grain * 0.12, 0.26, 0.68)
			if seam:
				base_r *= 0.38
				base_g *= 0.36
				base_b *= 0.34
				b_val = 0.10
				r_val = 0.88
			img_alb.set_pixel(x, y, Color(base_r, base_g, base_b))
			img_bump.set_pixel(x, y, Color(b_val, b_val, b_val))
			img_rough.set_pixel(x, y, Color(r_val, r_val, r_val))

	img_alb.generate_mipmaps()
	img_bump.bump_map_to_normal_map(2.2)
	img_bump.generate_mipmaps()
	img_rough.generate_mipmaps()

	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img_alb)
	m.normal_enabled = true
	m.normal_texture = ImageTexture.create_from_image(img_bump)
	m.normal_scale = 0.75
	m.roughness_texture = ImageTexture.create_from_image(img_rough)
	m.roughness = 0.88
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(0.42, 0.42, 0.42)
	_cache["hardwood"] = m
	return m


static func get_plaster_wall(tint: Color = Color(0.91, 0.88, 0.80)) -> StandardMaterial3D:
	var key := "plaster_" + tint.to_html(false)
	if _cache.has(key):
		return _cache[key]
	var sz: int = 256
	var img_alb := Image.create(sz, sz, false, Image.FORMAT_RGB8)
	var img_bump := Image.create(sz, sz, false, Image.FORMAT_RGB8)
	var noise := FastNoiseLite.new()
	noise.frequency = 0.14
	noise.fractal_octaves = 3
	noise.seed = 108
	for y in range(sz):
		for x in range(sz):
			var n: float = noise.get_noise_2d(float(x), float(y)) * 0.045
			img_alb.set_pixel(x, y, Color(clampf(tint.r + n, 0, 1), clampf(tint.g + n, 0, 1), clampf(tint.b + n, 0, 1)))
			var bv: float = clampf(0.5 + n * 4.5, 0.0, 1.0)
			img_bump.set_pixel(x, y, Color(bv, bv, bv))
	img_alb.generate_mipmaps()
	img_bump.bump_map_to_normal_map(1.4)
	img_bump.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img_alb)
	m.normal_enabled = true
	m.normal_texture = ImageTexture.create_from_image(img_bump)
	m.normal_scale = 0.45
	m.roughness = 0.86
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(0.55, 0.55, 0.55)
	_cache[key] = m
	return m


static func get_brushed_metal(tint: Color = Color(0.76, 0.79, 0.84), metallic: float = 0.65) -> StandardMaterial3D:
	var key := "metal_" + tint.to_html(false)
	if _cache.has(key):
		return _cache[key]
	var sz: int = 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGB8)
	var noise := FastNoiseLite.new()
	noise.frequency = 0.08
	noise.seed = 77
	for y in range(sz):
		for x in range(sz):
			var n: float = noise.get_noise_2d(float(x) * 0.12, float(y) * 2.5) * 0.06
			img.set_pixel(x, y, Color(clampf(tint.r + n, 0, 1), clampf(tint.g + n, 0, 1), clampf(tint.b + n, 0, 1)))
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.metallic = metallic
	m.roughness = 0.34
	m.uv1_triplanar = true
	_cache[key] = m
	return m


static func get_cardboard() -> StandardMaterial3D:
	if _cache.has("cardboard"):
		return _cache["cardboard"]
	var sz: int = 256
	var img_alb := Image.create(sz, sz, false, Image.FORMAT_RGB8)
	var img_bump := Image.create(sz, sz, false, Image.FORMAT_RGB8)
	var noise := FastNoiseLite.new()
	noise.frequency = 0.16
	noise.fractal_octaves = 3
	noise.seed = 313
	for y in range(sz):
		var flute: float = sin(float(y) * 0.45) * 0.025
		for x in range(sz):
			var n: float = noise.get_noise_2d(float(x), float(y)) * 0.055 + flute
			img_alb.set_pixel(x, y, Color(clampf(0.72 + n, 0, 1), clampf(0.55 + n * 0.8, 0, 1), clampf(0.36 + n * 0.6, 0, 1)))
			var bv: float = clampf(0.5 + n * 4.0, 0.0, 1.0)
			img_bump.set_pixel(x, y, Color(bv, bv, bv))
	img_alb.generate_mipmaps()
	img_bump.bump_map_to_normal_map(1.8)
	img_bump.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img_alb)
	m.normal_enabled = true
	m.normal_texture = ImageTexture.create_from_image(img_bump)
	m.normal_scale = 0.55
	m.roughness = 0.90
	_cache["cardboard"] = m
	return m


static func get_product_label_mat(brand: String, subtitle: String, bg_hex: String, accent_hex: String) -> StandardMaterial3D:
	var key := "prod_" + brand
	if _cache.has(key):
		return _cache[key]
	var svg := '''<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 256 256">
		<rect width="256" height="256" fill="%s"/>
		<rect x="0" y="18" width="256" height="58" fill="%s"/>
		<rect x="14" y="92" width="228" height="96" rx="14" fill="#FFFFFF" fill-opacity="0.92"/>
		<circle cx="128" cy="140" r="32" fill="%s" fill-opacity="0.88"/>
		<text x="128" y="54" text-anchor="middle" font-family="sans-serif" font-weight="bold" font-size="28" fill="#11151C">%s</text>
		<text x="128" y="224" text-anchor="middle" font-family="sans-serif" font-weight="bold" font-size="20" fill="#FFFFFF">%s</text>
		<rect x="20" y="236" width="216" height="10" fill="#FFFFFF" fill-opacity="0.72"/>
	</svg>''' % [bg_hex, accent_hex, bg_hex, brand, subtitle]
	var img := Image.new()
	img.load_svg_from_string(svg, 1.0)
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.roughness = 0.36
	m.metallic = 0.05
	_cache[key] = m
	return m


static func get_contact_shadow_mat() -> StandardMaterial3D:
	if _cache.has("contact_shadow"):
		return _cache["contact_shadow"]
	var sz: int = 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half: float = float(sz) * 0.5
	for y in range(sz):
		for x in range(sz):
			var dx: float = (float(x) - half) / half
			var dy: float = (float(y) - half) / half
			var d: float = sqrt(dx * dx + dy * dy)
			var a: float = clampf((1.0 - d) * (1.0 - d) * 0.46, 0.0, 0.46)
			img.set_pixel(x, y, Color(0.02, 0.03, 0.05, a))
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_cache["contact_shadow"] = m
	return m


static func add_contact_shadow(parent: Node3D, radius_x: float, radius_z: float, y_off: float = 0.012) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(radius_x * 2.0, radius_z * 2.0)
	mi.mesh = qm
	mi.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	mi.position = Vector3(0.0, y_off, 0.0)
	mi.material_override = get_contact_shadow_mat()
	parent.add_child(mi)
	return mi


static func get_promo_poster_mat(headline: String, subline: String, bg1: String, bg2: String, badge: String) -> StandardMaterial3D:
	var key := "poster_" + headline
	if _cache.has(key):
		return _cache[key]
	var svg := '''<svg xmlns="http://www.w3.org/2000/svg" width="512" height="320" viewBox="0 0 512 320">
		<defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1"><stop offset="0%%" stop-color="%s"/><stop offset="100%%" stop-color="%s"/></linearGradient></defs>
		<rect width="512" height="320" rx="18" fill="url(#g)"/>
		<rect x="16" y="16" width="480" height="288" rx="12" fill="none" stroke="#FFFFFF" stroke-opacity="0.35" stroke-width="4"/>
		<rect x="330" y="34" width="144" height="54" rx="27" fill="#F6CE36"/>
		<text x="402" y="70" text-anchor="middle" font-family="sans-serif" font-weight="bold" font-size="26" fill="#12161E">%s</text>
		<text x="42" y="148" font-family="sans-serif" font-weight="bold" font-size="44" fill="#FFFFFF">%s</text>
		<text x="42" y="206" font-family="sans-serif" font-weight="bold" font-size="26" fill="#E8F4FF">%s</text>
		<rect x="42" y="242" width="220" height="12" rx="6" fill="#FFFFFF" fill-opacity="0.72"/>
	</svg>''' % [bg1, bg2, badge, headline, subline]
	var img := Image.new()
	img.load_svg_from_string(svg, 1.0)
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.roughness = 0.42
	_cache[key] = m
	return m
