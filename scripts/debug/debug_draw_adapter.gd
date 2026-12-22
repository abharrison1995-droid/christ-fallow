extends RefCounted
## Sole dependency boundary for the optional Debug Draw 3D GDExtension (v1.7.3).
## Gameplay scripts never reference DebugDraw3D, GDExtensionManager or addons/.
## When the addon is absent or --combat-debug is not active, all draw calls no-op safely.

const EXTENSION_PATH := "res://addons/debug_draw_3d/debug_draw_3d.gdextension"

var _dd3d: Object = null
var _load_attempted := false
var _status := "disabled"


func ensure_loaded() -> bool:
	if Engine.has_singleton("DebugDraw3D"):
		_dd3d = Engine.get_singleton("DebugDraw3D")
		_status = "DebugDraw3D 1.7.3"
		return _dd3d != null
	if _load_attempted:
		return false
	_load_attempted = true
	if not FileAccess.file_exists(EXTENSION_PATH):
		_status = "addon absent"
		return false
	var st: int = GDExtensionManager.load_extension(EXTENSION_PATH)
	if st == GDExtensionManager.LOAD_STATUS_OK or st == GDExtensionManager.LOAD_STATUS_ALREADY_LOADED:
		if Engine.has_singleton("DebugDraw3D"):
			_dd3d = Engine.get_singleton("DebugDraw3D")
			_status = "DebugDraw3D 1.7.3"
			return _dd3d != null
	_status = "load failed (%d)" % st
	return false


func available() -> bool:
	return _dd3d != null and is_instance_valid(_dd3d)


func backend_status() -> String:
	return _status


func clear_all() -> void:
	if available():
		_dd3d.call("clear_all")


## Quantize thickness into at most two shared DD3D MultiMesh buckets (0.0 thin wireframe, 0.010 bold)
## so DebugDraw3D batches primitives into a handful of draw calls instead of one per float thickness.
func _make_scope(thickness: float, no_depth: bool) -> Variant:
	var cfg: Variant = _dd3d.call("new_scoped_config")
	if cfg != null:
		var bucket := 0.010 if thickness >= 0.0095 else 0.0
		cfg.call("set_thickness", bucket)
		cfg.call("set_no_depth_test", no_depth)
	return cfg


func draw_line(a: Vector3, b: Vector3, color: Color, thickness: float = 0.010, no_depth: bool = false, duration: float = 0.0) -> void:
	if not available() or a.distance_squared_to(b) < 1e-8:
		return
	var _cfg: Variant = _make_scope(thickness, no_depth)
	_dd3d.call("draw_line", a, b, color, duration)


func draw_arrow(a: Vector3, b: Vector3, color: Color, arrow_size: float = 0.075, thickness: float = 0.012, no_depth: bool = false, duration: float = 0.0) -> void:
	if not available() or a.distance_squared_to(b) < 1e-8:
		return
	var _cfg: Variant = _make_scope(thickness, no_depth)
	_dd3d.call("draw_arrow", a, b, color, arrow_size, true, duration)


func draw_sphere(pos: Vector3, radius: float, color: Color, thickness: float = 0.008, no_depth: bool = false, duration: float = 0.0) -> void:
	if not available() or radius <= 0.0:
		return
	var _cfg: Variant = _make_scope(thickness, no_depth)
	_dd3d.call("draw_sphere", pos, radius, color, duration)


func draw_capsule_ab(a: Vector3, b: Vector3, radius: float, color: Color, thickness: float = 0.006, no_depth: bool = false, duration: float = 0.0) -> void:
	if not available() or radius <= 0.0:
		return
	var _cfg: Variant = _make_scope(thickness, no_depth)
	_dd3d.call("draw_capsule_ab", a, b, radius, color, duration)


func draw_box_xf(xf: Transform3D, color: Color, is_box_centered: bool = true, thickness: float = 0.008, no_depth: bool = false, duration: float = 0.0) -> void:
	if not available():
		return
	var _cfg: Variant = _make_scope(thickness, no_depth)
	_dd3d.call("draw_box_xf", xf, color, is_box_centered, duration)


func draw_path(points: PackedVector3Array, color: Color, thickness: float = 0.012, no_depth: bool = false, duration: float = 0.0) -> void:
	if not available() or points.size() < 2:
		return
	var _cfg: Variant = _make_scope(thickness, no_depth)
	_dd3d.call("draw_line_path", points, color, duration)


func draw_circle(center: Vector3, normal: Vector3, radius: float, color: Color, segments: int = 24, thickness: float = 0.008, no_depth: bool = false, duration: float = 0.0) -> void:
	if not available() or radius <= 0.001 or segments < 6:
		return
	var n := normal.normalized()
	if not n.is_normalized():
		n = Vector3.UP
	var ref := Vector3.UP if absf(n.dot(Vector3.UP)) < 0.92 else Vector3.RIGHT
	var u := n.cross(ref).normalized()
	var v := n.cross(u).normalized()
	var pts := PackedVector3Array()
	pts.resize(segments + 1)
	for i in range(segments + 1):
		var a := TAU * float(i) / float(segments)
		pts[i] = center + (u * cos(a) + v * sin(a)) * radius
	draw_path(pts, color, thickness, no_depth, duration)


func draw_arc(center: Vector3, axis_a: Vector3, axis_b: Vector3, radius: float, from_rad: float, to_rad: float, color: Color, segments: int = 16, thickness: float = 0.009, no_depth: bool = false, duration: float = 0.0) -> void:
	if not available() or radius <= 0.001 or segments < 2:
		return
	var u := axis_a.normalized()
	var v := axis_b.normalized()
	if not u.is_normalized() or not v.is_normalized():
		return
	var pts := PackedVector3Array()
	pts.resize(segments + 1)
	for i in range(segments + 1):
		var t := float(i) / float(segments)
		var a := lerpf(from_rad, to_rad, t)
		pts[i] = center + (u * cos(a) + v * sin(a)) * radius
	draw_path(pts, color, thickness, no_depth, duration)
