class_name MinimapRadar
extends Control
## Real-time vector GPS minimap showing biomes, all 16 business pins, active waypoint, and player heading.

signal minimap_tapped()

var player_ref: Node3D = null
var world_scale: float = 0.28 # pixels per meter

func _ready() -> void:
	custom_minimum_size = Vector2(148.0, 148.0)
	mouse_filter = Control.MOUSE_FILTER_STOP

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		minimap_tapped.emit()
		accept_event()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		minimap_tapped.emit()
		accept_event()

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var sz: Vector2 = size
	var center: Vector2 = sz * 0.5
	var radius: float = minf(sz.x, sz.y) * 0.5 - 3.0

	# Radar dark glass circle
	draw_circle(center, radius, Color(0.05, 0.08, 0.13, 0.88))
	draw_arc(center, radius, 0.0, TAU, 48, UIThemeFactory.COL_CYAN, 2.5)
	draw_arc(center, radius * 0.55, 0.0, TAU, 36, Color(0.25, 0.40, 0.55, 0.25), 1.0)
	draw_line(center + Vector2(-radius + 4, 0), center + Vector2(radius - 4, 0), Color(0.25, 0.40, 0.55, 0.18), 1.0)
	draw_line(center + Vector2(0, -radius + 4), center + Vector2(0, radius - 4), Color(0.25, 0.40, 0.55, 0.18), 1.0)

	if player_ref == null:
		return

	var ppos: Vector3 = player_ref.global_position
	var pyaw: float = player_ref.rotation.y

	# Draw all 16 business pins relative to player (North-up)
	for biz_id in EmpireWorldBootstrap_COORDS.keys():
		var bpos: Vector3 = EmpireWorldBootstrap_COORDS[biz_id]
		var rel: Vector2 = Vector2(bpos.x - ppos.x, bpos.z - ppos.z) * world_scale
		if rel.length() > radius - 8.0:
			rel = rel.normalized() * (radius - 8.0)
		var owned: bool = EconomyLedger.owned_businesses.has(biz_id)
		var col: Color = UIThemeFactory.COL_EMERALD if owned else UIThemeFactory.COL_GOLD
		draw_circle(center + rel, 4.0 if owned else 3.0, col)

	# Active GPS Waypoint line & pulsing beacon
	if GPSManager.active:
		var wrel: Vector2 = Vector2(GPSManager.target_pos.x - ppos.x, GPSManager.target_pos.z - ppos.z) * world_scale
		if wrel.length() > radius - 6.0:
			wrel = wrel.normalized() * (radius - 6.0)
		draw_line(center, center + wrel, Color(0.20, 0.92, 0.62, 0.7), 2.0)
		draw_circle(center + wrel, 5.5, UIThemeFactory.COL_CYAN)

	# Player directional triangle
	var fwd: Vector2 = Vector2(-sin(pyaw), -cos(pyaw))
	var right: Vector2 = Vector2(-fwd.y, fwd.x)
	var tri: PackedVector2Array = PackedVector2Array([
		center + fwd * 8.5,
		center - fwd * 5.0 + right * 5.0,
		center - fwd * 5.0 - right * 5.0
	])
	draw_colored_polygon(tri, Color.WHITE)

const EmpireWorldBootstrap_COORDS: Dictionary = {
	"supermarket": Vector3(0.0, 0.0, -14.0),
	"motel": Vector3(180.0, 0.0, 162.0),
	"gaming_cafe": Vector3(180.0, 0.0, -8.0),
	"ghost_kitchen": Vector3(180.0, 0.0, -194.0),
	"pharmacy": Vector3(24.0, 0.0, -14.0),
	"laundromat": Vector3(-180.0, 0.0, -8.0),
	"freight_warehouse": Vector3(-180.0, 0.0, 162.0),
	"scrapyard": Vector3(210.0, 0.0, 162.0),
	"nightclub": Vector3(210.0, 0.0, -8.0),
	"real_estate": Vector3(-24.0, 0.0, -14.0),
	"pawn_shop": Vector3(210.0, 0.0, -194.0),
	"botanical_ops": Vector3(-180.0, 0.0, -194.0),
	"crypto_datacenter": Vector3(0.0, 0.0, -194.0),
	"armored_logistics": Vector3(-210.0, 0.0, -194.0),
	"resort_lounge": Vector3(-210.0, 0.0, -8.0),
	"harbor_terminal": Vector3(-210.0, 0.0, 162.0)
}
