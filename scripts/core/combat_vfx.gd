extends RefCounted
## Shared procedural combat VFX helpers (hit flashes, damage popups, blood pools, slash arcs).

const Look = preload("res://scripts/ui/fallow_theme.gd")
const BOSS_WARNING_SHADER = preload("res://scripts/shaders/boss_warning.gdshader")

enum Cue { BOW, JAVELIN, HEAVY_IMPACT }

const CUE_VIEW_RANGE := 80.0
const CUE_LIFETIME := 0.27

class CuePool extends MultiMeshInstance3D:
	const CUES_PER_KIND := 4
	const SLOT_COUNT := 3 * CUES_PER_KIND
	const EMPTY_SLOT := -2.0
	const NEW_CUE := -1.0
	const CUE_SHADER = preload("res://scripts/shaders/combat_cues.gdshader")

	var _ages := PackedFloat32Array()
	var _next_slots := PackedInt32Array([0, 0, 0])

	func _ready() -> void:
		top_level = true
		global_transform = Transform3D.IDENTITY
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var plane := PlaneMesh.new()
		plane.size = Vector2.ONE
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_custom_data = true
		batch.mesh = plane
		batch.instance_count = SLOT_COUNT
		multimesh = batch
		var material := ShaderMaterial.new()
		material.shader = CUE_SHADER
		material_override = material
		_ages.resize(SLOT_COUNT)
		clear()

	func add_cue(kind: int, pose: Transform3D) -> void:
		var slot := kind * CUES_PER_KIND + _next_slots[kind]
		_next_slots[kind] = (_next_slots[kind] + 1) % CUES_PER_KIND
		_ages[slot] = NEW_CUE
		multimesh.set_instance_transform(slot, pose)
		multimesh.set_instance_custom_data(slot, Color(float(kind) * 0.5, 0.0, float(Preferences.get_value("reduced_motion")), 0.0))
		show()
		set_process(true)

	func clear() -> void:
		_ages.fill(EMPTY_SLOT)
		for slot in range(SLOT_COUNT):
			multimesh.set_instance_custom_data(slot, Color(0.0, 1.0, 0.0, 0.0))
		hide()
		set_process(false)

	func _process(delta: float) -> void:
		if not GameState.game_active or GameState.campaign_finished:
			clear()
			return
		if GameState.is_paused:
			return
		var reduced := float(Preferences.get_value("reduced_motion"))
		var active := false
		for slot in range(SLOT_COUNT):
			var age := _ages[slot]
			if age == EMPTY_SLOT:
				continue
			# Keep a new cue visible for one draw even when a frame ran several physics ticks.
			age = 0.0 if age == NEW_CUE else age + delta
			var progress := minf(age / CUE_LIFETIME, 1.0)
			_ages[slot] = age if progress < 1.0 else EMPTY_SLOT
			active = active or progress < 1.0
			var kind := slot / CUES_PER_KIND
			multimesh.set_instance_custom_data(slot, Color(float(kind) * 0.5, progress, reduced, 0.0))
		if not active:
			hide()
			set_process(false)

static var _hit_flash_mat: StandardMaterial3D = null
static var _cue_pool: CuePool


static func _cue_camera(origin: Vector3) -> Camera3D:
	var world := GameState.world_node
	if not is_instance_valid(world) or not GameState.game_active or GameState.is_paused or GameState.campaign_finished:
		return null
	if not RenderingServer.is_render_loop_enabled() or DisplayServer.get_name() == "headless":
		return null
	var camera := world.get_viewport().get_camera_3d()
	if camera == null or camera.global_position.distance_squared_to(origin) > CUE_VIEW_RANGE * CUE_VIEW_RANGE:
		return null
	return camera if camera.is_position_in_frustum(origin) else null


static func _add_cue(kind: int, pose: Transform3D) -> void:
	var world := GameState.world_node
	if not is_instance_valid(_cue_pool) or _cue_pool.get_parent() != world:
		_cue_pool = CuePool.new()
		_cue_pool.name = "CombatCues"
		world.add_child(_cue_pool)
	_cue_pool.add_cue(kind, pose)


static func clear_combat_cues(world: Node) -> void:
	var impacts := world.get_node_or_null("GroundImpacts")
	if impacts != null:
		world.remove_child(impacts)
		impacts.queue_free()
	if is_instance_valid(_cue_pool) and _cue_pool.get_parent() == world:
		_cue_pool.clear()


static func spawn_ranged_release(origin: Vector3, velocity: Vector3, projectile_type: String) -> void:
	var camera := _cue_camera(origin)
	if camera == null or velocity.length_squared() < 0.001:
		return
	var axis := velocity.normalized()
	var to_camera := camera.global_position - origin
	# The first-person viewmodel already animates releases at the camera.
	if to_camera.length_squared() < 1.0:
		return
	var size_scale := clampf(to_camera.length() / 16.0, 0.22, 1.55)
	var is_javelin := projectile_type == "JAVELIN"
	var length := (2.65 if is_javelin else 2.10) * size_scale
	var width := (1.10 if is_javelin else 0.85) * size_scale
	var center := origin + axis * length * 0.46
	var right := to_camera.normalized().cross(axis)
	if right.length_squared() < 0.025:
		axis = camera.global_basis.y
		right = camera.global_basis.x
	right = right.normalized()
	var z := -axis
	var pose := Transform3D(Basis(right * width, z.cross(right), z * length), center)
	_add_cue(Cue.JAVELIN if is_javelin else Cue.BOW, pose)


## Ground-projected radial and lane surfaces. Drop triangles across rock or out of the encounter.
static func spawn_boss_warning(owner: Node3D, from: Vector3, to: Vector3, width: float,
		shape: String, project: Callable) -> MeshInstance3D:
	var ring := shape == "ring"
	var along := 6 if ring else maxi(4, ceili(from.distance_to(to) * 2.0))
	var across := 28 if ring else 4
	var side := (to - from).cross(Vector3.UP).normalized()
	var points := PackedVector3Array()
	for u in range(along + 1):
		for v in range(across + 1):
			var x := float(u) / along
			var y := float(v) / across
			var sample := from.lerp(to, x) + side * (y * 2.0 - 1.0) * width
			if ring:
				sample = to + Vector3(cos(y * TAU), 0.0, sin(y * TAU)) * (x * width)
			var at: Vector3 = project.call(sample)
			points.append(at + Vector3.UP * 0.045)
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var surfaces := 0
	for u in along:
		for v in across:
			var i := u * (across + 1) + v
			var j := i + across + 1
			surfaces += int(_boss_warning_triangle(mesh, points, [i, j, i + 1], along, across))
			surfaces += int(_boss_warning_triangle(mesh, points, [i + 1, j, j + 1], along, across))
	if surfaces == 0:
		return null
	var warning := MeshInstance3D.new()
	warning.name = "BossWarning"
	warning.top_level = true
	warning.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	warning.mesh = mesh.commit()
	warning.set_meta("shape", shape)
	var mat := ShaderMaterial.new()
	mat.shader = BOSS_WARNING_SHADER
	mat.set_shader_parameter("ring", ring)
	warning.material_override = mat
	owner.add_child(warning)
	warning.global_transform = Transform3D.IDENTITY
	return warning


static func _boss_warning_triangle(mesh: SurfaceTool, points: PackedVector3Array, ids: Array,
		along: int, across: int) -> bool:
	for i: int in ids:
		if not points[i].is_finite():
			return false
	for i: int in ids:
		mesh.set_uv(Vector2(floorf(float(i) / (across + 1)) / along, float(i % (across + 1)) / across))
		mesh.add_vertex(points[i])
	return true


static func update_boss_warning(warning: Variant, progress: float) -> void:
	if is_instance_valid(warning):
		warning.material_override.set_shader_parameter("progress", clampf(progress, 0.0, 1.0))


static func spawn_heavy_impact(point: Vector3, volume_db: float, play_sfx: bool = true) -> void:
	if play_sfx:
		var sound := GameState.get_node_or_null("/root/SoundManager")
		if sound != null:
			sound.play_sfx_3d("club_smash", point, 0.08, volume_db)
	var ground := point + Vector3.UP * 0.16
	var camera := _cue_camera(ground)
	if camera == null:
		return
	var size := lerpf(2.8, 4.6, clampf((camera.global_position.distance_to(ground) - 10.0) / 32.0, 0.0, 1.0))
	var basis := Basis.from_scale(Vector3(size, 1.0, size))
	_add_cue(Cue.HEAVY_IMPACT, Transform3D(basis, ground))


static func get_hit_flash_material() -> StandardMaterial3D:
	if _hit_flash_mat == null:
		_hit_flash_mat = StandardMaterial3D.new()
		_hit_flash_mat.albedo_color = Color(1.0, 0.32, 0.22, 0.72)
		_hit_flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_hit_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _hit_flash_mat


static func apply_overlay_recursive(node: Node, mat: Material) -> void:
	if node == null:
		return
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_overlay = mat
	for child in node.get_children():
		apply_overlay_recursive(child, mat)


static func spawn_damage_popup(anchor: Node3D, text_str: String, col: Color, size_mult: float = 1.0,
		height_offset: float = 2.15, marks: Texture2D = null) -> void:
	if anchor == null or not anchor.is_inside_tree():
		return
	var is_priority: bool = anchor.get("is_player_controlled") == true or anchor.get("is_leader") == true
	if not is_priority and anchor.get_tree().get_node_count_in_group("combat_popups") >= 12:
		return
	var host: Node = GameState.world_node if GameState.world_node != null else anchor.get_tree().current_scene
	if host == null:
		host = anchor.get_parent()
	if host == null:
		return
	var lbl := _damage_label(text_str, col, size_mult, marks)
	host.add_child(lbl)
	lbl.add_to_group("combat_popups")
	lbl.global_position = anchor.global_position + Vector3(randf_range(-0.25, 0.25), height_offset, randf_range(-0.25, 0.25))
	var tw := lbl.create_tween()
	tw.set_parallel(true)
	if marks != null:
		tw.tween_property(lbl.get_node("HitMarks"), "modulate:a", 0.0, 0.85).set_delay(0.12)
	if not bool(Preferences.get_value("reduced_motion")):
		tw.tween_property(lbl, "position:y", lbl.position.y + 1.15, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.85).set_delay(0.12)
	tw.tween_property(lbl, "outline_modulate:a", 0.0, 0.85).set_delay(0.12)
	tw.chain().tween_callback(lbl.queue_free)


static func _damage_label(text_str: String, col: Color, size_mult: float, marks: Texture2D) -> Label3D:
	var lbl := Label3D.new()
	lbl.text = text_str
	lbl.font = Look.body_font()
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.font_size = int(28.0 * size_mult)
	lbl.pixel_size = 0.015
	lbl.modulate = col
	lbl.outline_modulate = Look.INK
	lbl.outline_size = 5
	lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if marks != null:
		var icon := Sprite3D.new()
		icon.name = "HitMarks"
		icon.texture = marks
		icon.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		icon.no_depth_test = true
		icon.pixel_size = 0.019 * size_mult
		icon.offset.y = -24.0
		lbl.add_child(icon)
	return lbl


static func spawn_blood_pool(parent: Node3D, radius: float = 0.70) -> void:
	var gore := int(Preferences.get_value("gore"))
	if parent == null or gore == Preferences.Gore.OFF:
		return
	if gore == Preferences.Gore.REDUCED:
		radius *= 0.62
	var pool := _blood_pool_mesh(radius)
	parent.add_child(pool)
	pool.add_to_group("combat_blood")
	if not bool(Preferences.get_value("reduced_motion")):
		pool.scale = Vector3(0.15, 1.0, 0.15)
		var tw := pool.create_tween()
		tw.tween_property(pool, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


static func _blood_pool_mesh(radius: float) -> MeshInstance3D:
	var pool := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius * 1.08
	cm.height = 0.03
	cm.radial_segments = 10
	pool.mesh = cm
	if _pool_material == null:
		_pool_material = StandardMaterial3D.new()
		_pool_material.albedo_color = Color(0.32, 0.03, 0.03, 0.88)
		_pool_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_pool_material.roughness = 0.35
	pool.material_override = _pool_material
	pool.position = Vector3(0.0, 0.03, 0.0)
	pool.name = "BloodPool"
	return pool


static var _pool_material: StandardMaterial3D
static var _spurt_mesh: ArrayMesh
static var _spurt_material: StandardMaterial3D
static var _slash_mesh: TorusMesh
static var _slash_template: StandardMaterial3D


static func spawn_blood_spurt(anchor: Node3D, point: Vector3, direction: Vector3) -> void:
	var gore := int(Preferences.get_value("gore"))
	var host: Node3D = GameState.world_node
	if gore == Preferences.Gore.OFF or host == null or anchor.get_tree().get_node_count_in_group("combat_spurts") >= 16:
		return
	var camera := anchor.get_viewport().get_camera_3d()
	if camera == null or camera.global_position.distance_squared_to(point) > 25.0 * 25.0 or not camera.is_position_in_frustum(point):
		return
	var spurt := _blood_mesh()
	host.add_child(spurt)
	spurt.add_to_group("combat_blood")
	spurt.add_to_group("combat_spurts")
	spurt.global_position = point
	var extent := 0.62 if gore == Preferences.Gore.REDUCED else 1.0
	spurt.scale = Vector3.ONE * extent
	var tw := spurt.create_tween().set_parallel(true)
	if not bool(Preferences.get_value("reduced_motion")):
		var drift := (direction.normalized() * 0.23 + Vector3.UP * 0.15) * extent
		tw.tween_property(spurt, "global_position", point + drift, 0.25).set_ease(Tween.EASE_OUT)
	tw.tween_property(spurt, "transparency", 1.0, 0.28)
	tw.chain().tween_callback(spurt.queue_free)


static func _blood_mesh() -> MeshInstance3D:
	if _spurt_mesh == null:
		var mesh := SurfaceTool.new()
		mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
		for offset in [Vector3(0.09, 0.03, 0.0), Vector3(-0.05, 0.12, 0.02), Vector3(0.16, 0.17, -0.02), Vector3(-0.10, 0.25, 0.03)]:
			var a: Vector3 = offset + Vector3(-0.018, -0.024, 0.0)
			var b: Vector3 = offset + Vector3(0.018, -0.024, 0.0)
			var c: Vector3 = offset + Vector3(0.018, 0.024, 0.0)
			var d: Vector3 = offset + Vector3(-0.018, 0.024, 0.0)
			for v in [a, b, c, a, c, d]:
				mesh.add_vertex(v)
		_spurt_mesh = mesh.commit()
		_spurt_material = StandardMaterial3D.new()
		_spurt_material.albedo_color = Color(0.34, 0.035, 0.026, 0.9)
		_spurt_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_spurt_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_spurt_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_spurt_material.billboard_keep_scale = true
		_spurt_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var spurt := MeshInstance3D.new()
	spurt.name = "BloodSpurt"
	spurt.mesh = _spurt_mesh
	spurt.material_override = _spurt_material
	spurt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return spurt


static func spawn_slash_arc(host: Node, origin: Vector3, forward_dir: Vector3, col: Color = Color(1.0, 0.90, 0.55, 0.85), arc_scale: float = 1.0) -> void:
	if host == null or (host.get_tree() != null and host.get_tree().get_node_count_in_group("combat_slash_arcs") >= 10):
		return
	var arc := _slash_arc(col)
	var smat := arc.material_override as StandardMaterial3D
	var dir := Vector3(forward_dir.x, 0.0, forward_dir.z).normalized()
	if dir.length_squared() < 0.01:
		dir = Vector3.FORWARD
	arc.position = origin + Vector3(0.0, 1.05, 0.0) + dir * (0.9 * arc_scale)
	arc.rotation.y = atan2(-dir.x, -dir.z) - 0.65
	arc.rotation.z = deg_to_rad(-16.0)
	arc.scale = Vector3(0.55 * arc_scale, 0.18, 0.55 * arc_scale)
	host.add_child(arc)
	arc.add_to_group("combat_slash_arcs")
	var tw := arc.create_tween()
	tw.set_parallel(true)
	if not bool(Preferences.get_value("reduced_motion")):
		tw.tween_property(arc, "rotation:y", arc.rotation.y + 1.35, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(arc, "scale", Vector3(1.15 * arc_scale, 0.18, 1.15 * arc_scale), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(smat, "albedo_color:a", 0.0, 0.22)
	tw.chain().tween_callback(arc.queue_free)


## Keep the material alive after the temporary samples leave the tree.
static func warm_melee_effects(parent: Node3D) -> void:
	parent.add_child(_slash_arc(Color.WHITE))
	if Preferences.get_value("gore") != Preferences.Gore.OFF:
		parent.add_child(_blood_mesh())
		parent.add_child(_blood_pool_mesh(0.70))


## The normal world scan misses effects that only exist after the first hit.
## Use the same render resources without playing sounds, consuming RNG or starting tweens.
static func warm_battle_effects(parent: Node3D) -> void:
	const Marks = preload("res://scripts/ui/combat_marks.gd")
	warm_melee_effects(parent)
	# Wound indicators use depth testing, unlike the floating damage icons.
	var wound := Sprite3D.new()
	wound.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	wound.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	wound.texture = Marks.wounds(1)
	wound.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(wound)
	parent.add_child(_damage_label("-10", Color.WHITE, 1.0, Marks.hit(0, 0)))
	var warning := spawn_boss_warning(parent, Vector3.ZERO, Vector3.FORWARD, 0.5, "lane", func(p: Vector3) -> Vector3: return p)
	warning.top_level = false
	warning.transform = Transform3D.IDENTITY
	for kind in ["ARROW", "SLING_STONE"]:
		parent.add_child(MeshFactory.build_projectile_mesh(kind, 1))
	# The batched release shader uses a different vertex layout from a single plane.
	var cues := CuePool.new()
	parent.add_child(cues)
	cues.top_level = false
	cues.transform = Transform3D.IDENTITY
	cues.multimesh.set_instance_transform(0, Transform3D.IDENTITY)
	cues.multimesh.set_instance_custom_data(0, Color(0, 0, 0, 0))
	cues.show()


static func _slash_arc(col: Color) -> MeshInstance3D:
	if _slash_mesh == null:
		var tm := TorusMesh.new()
		tm.inner_radius = 1.15
		tm.outer_radius = 1.55
		tm.rings = 10
		tm.ring_segments = 6
		_slash_mesh = tm
		_slash_template = StandardMaterial3D.new()
		_slash_template.emission_enabled = true
		_slash_template.emission_energy_multiplier = 2.0
		_slash_template.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_slash_template.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var arc := MeshInstance3D.new()
	arc.mesh = _slash_mesh
	# Hold the shader variant between swings. Each arc still fades independently.
	var smat := _slash_template.duplicate() as StandardMaterial3D
	smat.albedo_color = col
	smat.emission = Color(col.r, col.g, col.b, 1.0)
	arc.material_override = smat
	arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return arc


static func spawn_first_person_slash_arc(host: Node, cam: Camera3D, col: Color = Color(1.0, 0.90, 0.55, 0.85)) -> void:
	if not is_instance_valid(host) or not host.is_inside_tree() or not is_instance_valid(cam) or not cam.is_inside_tree():
		return
	var arc := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.58
	tm.outer_radius = 0.84
	tm.rings = 14
	tm.ring_segments = 8
	arc.mesh = tm
	var smat := StandardMaterial3D.new()
	smat.albedo_color = col
	smat.emission_enabled = true
	smat.emission = Color(col.r, col.g, col.b, 1.0)
	smat.emission_energy_multiplier = 2.0
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	arc.material_override = smat
	arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cam_basis := cam.global_transform.basis
	var fwd := -cam_basis.z
	var up := cam_basis.y
	var arc_pos: Vector3 = cam.global_position + fwd * 1.18 - up * 0.10
	host.add_child(arc)
	arc.global_transform = Transform3D(cam_basis * Basis(Vector3.BACK, deg_to_rad(-18.0)) * Basis(Vector3.UP, -0.55), arc_pos)
	arc.scale = Vector3(1.10, 0.14, 0.68)
	var tw := arc.create_tween()
	tw.set_parallel(true)
	if not bool(Preferences.get_value("reduced_motion")):
		tw.tween_property(arc, "scale", Vector3(1.42, 0.16, 0.86), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(smat, "albedo_color:a", 0.0, 0.22)
	tw.chain().tween_callback(arc.queue_free)
