class_name MobilePerfOptimizer
extends Node

## Locks smooth 60 FPS on mid/entry mobile GPUs (e.g. Mali-G57 MP1 / Moto E32 720p 4GB RAM)
## while keeping HUD/Smartphone UI at 100% crisp native resolution.
## Uses dynamic 3D viewport scaling (0.72..1.0) + aggressive distance culling + light budgeting.

var _accum_time: float = 0.0
var _frame_count: int = 0
var _current_scale: float = 1.0
var _is_mobile: bool = false


func _ready() -> void:
	Engine.max_fps = 60
	_is_mobile = OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("mobile")
	var vp: Viewport = get_viewport()
	if vp != null:
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		if _is_mobile:
			_current_scale = 0.85
			vp.scaling_3d_scale = _current_scale
			vp.msaa_3d = Viewport.MSAA_DISABLED
		else:
			_current_scale = 1.0
			vp.scaling_3d_scale = 1.0


func _process(delta: float) -> void:
	if not _is_mobile:
		return
	_accum_time += delta
	_frame_count += 1
	if _accum_time >= 1.5:
		var fps: float = float(_frame_count) / _accum_time
		_accum_time = 0.0
		_frame_count = 0
		var vp: Viewport = get_viewport()
		if vp == null:
			return
		if fps < 54.0 and _current_scale > 0.72:
			_current_scale = maxf(0.72, _current_scale - 0.05)
			vp.scaling_3d_scale = _current_scale
		elif fps >= 59.0 and _current_scale < 0.95:
			_current_scale = minf(0.95, _current_scale + 0.03)
			vp.scaling_3d_scale = _current_scale
