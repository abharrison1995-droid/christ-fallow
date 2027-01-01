extends Node3D

const AwakeningGuide = preload("res://scripts/core/awakening_guide.gd")
const Look = preload("res://scripts/ui/fallow_theme.gd")

var _ring: MeshInstance3D = null
var _marker_pivot: Node3D = null
var _leader_pointer: Node3D = null
var _pointer_material := StandardMaterial3D.new()
var _prompt_label: Label3D = null
var _anim_time: float = 0.0
var _prompt_text: String = ""
## The guide target is looked up again after this long, when the leader moves more than a metre, or on a
## progress sync (delta 0), or when the last one was inactive or had no position. Between those it is reused,
## because the lookup scans nearby resources.
const TARGET_REFRESH_SEC := 0.2
const TARGET_REFRESH_MOVE_SQ := 1.0
var _target: Dictionary = {}
var _target_age := 0.0
var _target_leader_pos := Vector3.INF


func _init() -> void:
	name = "TutorialBeacon"
	visible = false
	_build_visuals()


func _build_visuals() -> void:
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(1.0, 0.84, 0.28, 0.86)
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.render_priority = 2

	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.88
	ring_mesh.outer_radius = 1.18
	ring_mesh.rings = 24
	ring_mesh.ring_segments = 6

	_ring = MeshInstance3D.new()
	_ring.name = "GroundRing"
	_ring.mesh = ring_mesh
	_ring.material_override = ring_mat
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.position = Vector3(0.0, 0.08, 0.0)
	add_child(_ring)

	_marker_pivot = Node3D.new()
	_marker_pivot.name = "MarkerPivot"
	_marker_pivot.position = Vector3(0.0, 2.6, 0.0)
	add_child(_marker_pivot)

	var marker_mat := StandardMaterial3D.new()
	marker_mat.albedo_color = Color(1.0, 0.92, 0.42, 0.95)
	marker_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	marker_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker_mat.render_priority = 2

	var diamond_mesh := SphereMesh.new()
	diamond_mesh.radius = 0.28
	diamond_mesh.height = 0.72
	diamond_mesh.radial_segments = 4
	diamond_mesh.rings = 2

	var diamond := MeshInstance3D.new()
	diamond.name = "DiamondMarker"
	diamond.mesh = diamond_mesh
	diamond.material_override = marker_mat
	diamond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marker_pivot.add_child(diamond)

	var chevron_mesh := CylinderMesh.new()
	chevron_mesh.top_radius = 0.22
	chevron_mesh.bottom_radius = 0.0
	chevron_mesh.height = 0.42
	chevron_mesh.radial_segments = 4

	var chevron := MeshInstance3D.new()
	chevron.name = "ChevronPointer"
	chevron.mesh = chevron_mesh
	chevron.material_override = marker_mat
	chevron.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chevron.position = Vector3(0.0, -0.58, 0.0)
	_marker_pivot.add_child(chevron)

	_prompt_label = Label3D.new()
	_prompt_label.name = "ProximityPrompt"
	_prompt_label.font = Look.body_font()
	_prompt_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt_label.no_depth_test = true
	_prompt_label.font_size = 30
	_prompt_label.pixel_size = 0.014
	_prompt_label.modulate = Color(1.0, 0.93, 0.48)
	_prompt_label.outline_modulate = Look.INK
	_prompt_label.outline_size = 6
	_prompt_label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_prompt_label.position = Vector3(0.0, 2.05, 0.0)
	_prompt_label.layers = 0
	_prompt_label.visible = false
	add_child(_prompt_label)

	_leader_pointer = Node3D.new()
	_leader_pointer.name = "LeaderPointerPivot"
	_leader_pointer.visible = false
	add_child(_leader_pointer)

	var ptr_mat := _pointer_material
	ptr_mat.albedo_color = Color(1.0, 0.88, 0.34, 0.90)
	ptr_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ptr_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ptr_mat.render_priority = 2

	var shaft_mesh := BoxMesh.new()
	shaft_mesh.size = Vector3(0.16, 0.04, 0.55)
	var shaft := MeshInstance3D.new()
	shaft.name = "PointerShaft"
	shaft.mesh = shaft_mesh
	shaft.material_override = ptr_mat
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shaft.position = Vector3(0.0, 0.0, -0.15)
	_leader_pointer.add_child(shaft)

	var head_mesh := PrismMesh.new()
	head_mesh.size = Vector3(0.46, 0.42, 0.05)
	var head := MeshInstance3D.new()
	head.name = "PointerHead"
	head.mesh = head_mesh
	head.material_override = ptr_mat
	head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	head.rotation_degrees.x = 90.0
	head.position = Vector3(0.0, 0.0, 0.28)
	_leader_pointer.add_child(head)


func sync_with_state(leader: Node, delta: float = 0.0) -> void:
	if not is_inside_tree():
		return
	if not GameState.game_active or GameState.is_paused or GameState.campaign_finished:
		_hide_beacon()
		return

	if is_instance_valid(GameState.hud_controller) and is_instance_valid(GameState.hud_controller._world_map) and GameState.hud_controller._world_map.opening_waypoint_overrides_guide():
		_hide_beacon()
		return
	var leader_now: Vector3 = (leader as Node3D).global_position if is_instance_valid(leader) else Vector3.ZERO
	_target_age += delta
	# A target without a position is never reused. The leader is attached while a new world is still being
	# populated, so the first lookup can find no wanderer, and the leader then waits at the same start.
	if delta <= 0.0 or not bool(_target.get("active", false)) or not bool(_target.get("has_position", false)) \
			or _target_age >= TARGET_REFRESH_SEC \
			or leader_now.distance_squared_to(_target_leader_pos) > TARGET_REFRESH_MOVE_SQ:
		_target = AwakeningGuide.get_objective_target(GameState)
		_target_age = 0.0
		_target_leader_pos = leader_now
	var target: Dictionary = _target
	var route_point: Variant = target.get("pointer_position", Vector3.INF)
	if target.get("opening") == true and route_point is Vector3 and (route_point as Vector3).is_finite() and is_instance_valid(leader):
		var cave := GameState.opening_cavern()
		if is_instance_valid(cave) and not cave.boss_defeated and cave.boss_engaged():
			# Both arrow meshes share this material. Never show a new pointer mid-fight.
			if _leader_pointer.visible and not Preferences.get_value("reduced_motion"):
				_pointer_material.albedo_color.a = move_toward(_pointer_material.albedo_color.a, 0.0, delta * 6.0)
				if _pointer_material.albedo_color.a > 0.0 and delta > 0.0:
					return
			_hide_beacon()
			return
		_show_route_pointer(leader, route_point as Vector3, delta)
		return
	if not bool(target.get("active", false)) or not bool(target.get("has_position", false)):
		_hide_beacon()
		return
	_ring.visible = true
	_marker_pivot.visible = true
	_set_cave_pointer(false)

	var target_pos: Vector3 = target["position"]
	visible = true
	global_position = GameState.ground_for_overhaul(target_pos)

	_anim_time += delta
	var reduced_motion: bool = bool(Preferences.get_value("reduced_motion"))
	if reduced_motion:
		_marker_pivot.position.y = 2.6
		_marker_pivot.rotation.y = 0.0
		_ring.scale = Vector3.ONE
	else:
		_marker_pivot.position.y = 2.6 + sin(_anim_time * 3.2) * 0.25
		_marker_pivot.rotation.y = fmod(_anim_time * 1.4, TAU)
		var pulse: float = 1.0 + sin(_anim_time * 4.0) * 0.08
		_ring.scale = Vector3(pulse, 1.0, pulse)

	var next_prompt := ""
	if is_instance_valid(leader) and leader.get("is_dead") != true:
		var lpos: Vector3 = (leader as Node3D).global_position
		var to_target := Vector3(global_position.x - lpos.x, 0.0, global_position.z - lpos.z)
		var dist: float = to_target.length()
		if _leader_pointer != null:
			if dist > 3.2:
				var dir: Vector3 = to_target / dist
				var offset_d: float = 1.85 if reduced_motion else (1.85 + sin(_anim_time * 4.5) * 0.16)
				_leader_pointer.visible = true
				_leader_pointer.global_position = GameState.ground_for_overhaul(lpos + dir * offset_d) + Vector3.UP * 0.10
				_leader_pointer.rotation = Vector3(0.0, atan2(dir.x, dir.z), 0.0)
			else:
				_leader_pointer.visible = false
		var step: int = int(target.get("step", 0))
		var pc: Node = GameState.player_controller
		var in_build_mode: bool = is_instance_valid(pc) and pc.get("is_build_mode") == true
		if target.get("opening") == true:
			pass  # The Waking Hollow mouth carries its own entry sign.
		elif step == 1 and dist <= 5.2:
			# Loose pickups and berries are gathered by hand; the player tree and rock take a swing.
			if str(target.get("gather_mode", "")) == "swing":
				next_prompt = "[LMB] Swing"
			else:
				next_prompt = "[%s] Gather" % Preferences.keybind_text("interact")
		elif step == 3 and (AwakeningGuide.find_pending_building(GameState, "SLEEPING_HUT", lpos) != null
				or AwakeningGuide.find_pending_building(GameState, "SHAMAN_SHACK", lpos) != null) and dist <= 5.0:
			next_prompt = "[%s] Help Build" % Preferences.keybind_text("interact")
		elif (step == 2 or step == 3) and in_build_mode and dist <= 8.0:
			next_prompt = "[LMB] Place Here"
		elif step == 4 and dist <= 6.5:
			var ikey: String = Preferences.keybind_text("interact")
			var hint_str: String = str(target.get("hint", ""))
			if hint_str.begins_with("Feed your Healing Shack"):
				next_prompt = "[%s] Feed Captive" % ikey
			elif hint_str.contains("subdued feral"):
				next_prompt = "[%s] Carry Captive" % ikey
			else:
				next_prompt = "[%s] Offer Food" % ikey
	elif _leader_pointer != null:
		_leader_pointer.visible = false

	_prompt_text = next_prompt
	_prompt_label.text = next_prompt
	_prompt_label.visible = not next_prompt.is_empty()


## Inside the Waking Hollow: only the ground arrow, at the leader's own floor, toward the next room on the route.
func _show_route_pointer(leader: Node, waypoint: Vector3, delta: float) -> void:
	var lpos: Vector3 = (leader as Node3D).global_position
	visible = true
	global_position = lpos
	_ring.visible = false
	_marker_pivot.visible = false
	_prompt_text = ""
	_prompt_label.visible = false
	var to_point := Vector3(waypoint.x - lpos.x, 0.0, waypoint.z - lpos.z)
	var dist := to_point.length()
	if _leader_pointer == null or leader.get("is_dead") == true or dist <= 3.2:
		if _leader_pointer != null:
			_leader_pointer.visible = false
		return
	_anim_time += delta
	_set_cave_pointer(true)
	var dir: Vector3 = to_point / dist
	var offset_d: float = 2.7 if bool(Preferences.get_value("reduced_motion")) else (2.7 + sin(_anim_time * 4.5) * 0.2)
	_leader_pointer.visible = true
	_leader_pointer.global_position = lpos + dir * offset_d + Vector3.UP * 0.10
	_leader_pointer.rotation = Vector3(0.0, atan2(dir.x, dir.z), 0.0)


## In the cave the third-person camera sits low behind the chieftain, so the arrow grows and draws over the Chieftain's body.
func _set_cave_pointer(in_cave: bool) -> void:
	if _leader_pointer == null:
		return
	if _pointer_material.albedo_color.a < 0.899:
		_pointer_material.albedo_color.a = 0.9
	_leader_pointer.scale = Vector3.ONE * (1.6 if in_cave else 1.0)
	for part: Node in _leader_pointer.get_children():
		var mat: StandardMaterial3D = (part as MeshInstance3D).material_override as StandardMaterial3D if part is MeshInstance3D else null
		if mat != null:
			mat.no_depth_test = in_cave


func _hide_beacon() -> void:
	visible = false
	_prompt_text = ""
	if _leader_pointer != null:
		_leader_pointer.visible = false
	if _prompt_label != null:
		_prompt_label.visible = false
		_prompt_label.text = ""


func is_beacon_visible() -> bool:
	return visible


func is_pointer_visible() -> bool:
	return visible and _leader_pointer != null and _leader_pointer.visible


func get_pointer_world_position() -> Vector3:
	return _leader_pointer.global_position if _leader_pointer != null else global_position


func get_beacon_position() -> Vector3:
	return global_position


func get_prompt_text() -> String:
	return _prompt_text
