extends Node3D
## Tall ochre 3D smoke column marking the active World Map waypoint.

const COLUMN_HEIGHT := 36.0
const WISP_COUNT := 10
const OCHRE_CORE := Color(0.88, 0.52, 0.16, 0.82)
const OCHRE_GLOW := Color(0.95, 0.66, 0.26, 0.56)
const OCHRE_RING := Color(0.94, 0.60, 0.20, 0.90)

var _base_ring: MeshInstance3D = null
var _static_pillar: Node3D = null
var _wisps_root: Node3D = null
var _wisps: Array[Dictionary] = []
var _anim_time: float = 0.0
var _active: bool = false
var _static_mode: bool = false


func _init() -> void:
	name = "WaypointBeacon"
	visible = false
	_build_visuals()


func _build_visuals() -> void:
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = OCHRE_RING
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.render_priority = 2

	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.95
	ring_mesh.outer_radius = 1.32
	ring_mesh.rings = 24
	ring_mesh.ring_segments = 6

	_base_ring = MeshInstance3D.new()
	_base_ring.name = "WaypointGroundRing"
	_base_ring.mesh = ring_mesh
	_base_ring.material_override = ring_mat
	_base_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_base_ring.position = Vector3(0.0, 0.08, 0.0)
	add_child(_base_ring)

	_static_pillar = Node3D.new()
	_static_pillar.name = "StaticSmokePillar"
	_static_pillar.visible = false
	add_child(_static_pillar)

	var inner_mat := StandardMaterial3D.new()
	inner_mat.albedo_color = OCHRE_CORE
	inner_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	inner_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	inner_mat.render_priority = 1

	var inner_mesh := CylinderMesh.new()
	inner_mesh.top_radius = 0.72
	inner_mesh.bottom_radius = 0.34
	inner_mesh.height = COLUMN_HEIGHT
	inner_mesh.radial_segments = 10
	inner_mesh.rings = 1

	var inner_col := MeshInstance3D.new()
	inner_col.name = "StaticCoreColumn"
	inner_col.mesh = inner_mesh
	inner_col.material_override = inner_mat
	inner_col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inner_col.position = Vector3(0.0, COLUMN_HEIGHT * 0.5, 0.0)
	_static_pillar.add_child(inner_col)

	var outer_mat := StandardMaterial3D.new()
	outer_mat.albedo_color = Color(OCHRE_GLOW.r, OCHRE_GLOW.g, OCHRE_GLOW.b, 0.34)
	outer_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	outer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	outer_mat.render_priority = 1

	var outer_mesh := CylinderMesh.new()
	outer_mesh.top_radius = 1.45
	outer_mesh.bottom_radius = 0.58
	outer_mesh.height = COLUMN_HEIGHT + 2.0
	outer_mesh.radial_segments = 10
	outer_mesh.rings = 1

	var outer_col := MeshInstance3D.new()
	outer_col.name = "StaticSheathColumn"
	outer_col.mesh = outer_mesh
	outer_col.material_override = outer_mat
	outer_col.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	outer_col.position = Vector3(0.0, (COLUMN_HEIGHT + 2.0) * 0.5, 0.0)
	_static_pillar.add_child(outer_col)

	_wisps_root = Node3D.new()
	_wisps_root.name = "AnimatedSmokeWisps"
	add_child(_wisps_root)

	var wisp_mesh := SphereMesh.new()
	wisp_mesh.radius = 0.82
	wisp_mesh.height = 1.45
	wisp_mesh.radial_segments = 8
	wisp_mesh.rings = 4

	for i in range(WISP_COUNT):
		var wisp_mat := StandardMaterial3D.new()
		wisp_mat.albedo_color = OCHRE_GLOW
		wisp_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		wisp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		wisp_mat.render_priority = 1

		var wisp := MeshInstance3D.new()
		wisp.name = "SmokeWisp_%d" % i
		wisp.mesh = wisp_mesh
		wisp.material_override = wisp_mat
		wisp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_wisps_root.add_child(wisp)
		_wisps.append({
			"node": wisp,
			"mat": wisp_mat,
			"phase": float(i) / float(WISP_COUNT),
			"sway_seed": float(i) * 1.37,
		})
	_update_wisps(0.0)


func sync_with_state(waypoint: Variant, state: Node, delta: float = 0.0, reduced_motion: bool = false) -> void:
	if not is_inside_tree():
		return
	var valid_state: bool = is_instance_valid(state) and state.get("game_active") == true and state.get("campaign_finished") != true
	if not valid_state or not (waypoint is Vector3):
		hide_beacon()
		return

	var target: Vector3 = waypoint as Vector3
	if not target.is_finite():
		hide_beacon()
		return

	var grounded: Vector3 = state.call("ground_for_overhaul", target) if state.has_method("ground_for_overhaul") else target
	global_position = grounded
	_active = true
	visible = true
	_static_mode = reduced_motion

	if reduced_motion:
		_static_pillar.visible = true
		_wisps_root.visible = false
		_base_ring.scale = Vector3.ONE
	else:
		_static_pillar.visible = false
		_wisps_root.visible = true
		if state.get("is_paused") != true:
			_anim_time += maxf(0.0, delta)
		var pulse: float = 1.0 + sin(_anim_time * 3.2) * 0.08
		_base_ring.scale = Vector3(pulse, 1.0, pulse)
		_update_wisps(_anim_time)


func _update_wisps(elapsed: float) -> void:
	for item: Dictionary in _wisps:
		var node: MeshInstance3D = item["node"] as MeshInstance3D
		var mat: StandardMaterial3D = item["mat"] as StandardMaterial3D
		var phase: float = float(item["phase"])
		var seed_val: float = float(item["sway_seed"])
		var t: float = fmod(phase + elapsed * 0.16, 1.0)
		var height: float = 0.9 + t * COLUMN_HEIGHT
		var sway_r: float = 0.22 + t * 0.95
		var angle: float = elapsed * 1.15 + seed_val + t * 2.4
		node.position = Vector3(cos(angle) * sway_r, height, sin(angle) * sway_r)
		var width_scale: float = lerpf(0.65, 1.85, t)
		var height_scale: float = lerpf(1.0, 2.35, t)
		node.scale = Vector3(width_scale, height_scale, width_scale)
		var fade_in: float = smoothstep(0.0, 0.12, t)
		var fade_out: float = 1.0 - smoothstep(0.62, 1.0, t)
		var base_col: Color = OCHRE_CORE.lerp(OCHRE_GLOW, t)
		base_col.a = 0.72 * fade_in * fade_out
		mat.albedo_color = base_col


func hide_beacon() -> void:
	_active = false
	visible = false


func is_beacon_visible() -> bool:
	return visible and _active


func is_static_mode() -> bool:
	return _static_mode


func get_beacon_position() -> Vector3:
	return global_position
