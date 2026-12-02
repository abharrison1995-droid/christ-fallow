extends RefCounted
## Temporary, visual-only dressing. The festival never registers navigation obstacles.

const Festivals = preload("res://scripts/core/festival_system.gd")
const DIRECTORY := "res://assets/models/props/festivals/"
const MODULES := {
	"shared": ["Banner", "Garland", "HearthBrazier"],
	"bones": ["AncestorPole", "BoneCairn", "IncenseBowl"],
	"harvest": ["FeastPlatter", "HarvestBaskets", "GrainSheaf"],
	"winter": ["EvergreenBoughs", "VigilCandles", "AntlerChimes"],
}


static func refresh(state: Node) -> void:
	if not state.is_festival_day() or not is_instance_valid(state.world_node):
		clear(state)
		return
	var center := Festivals.camp_center(state)
	var id: String = state.festival_state["active_festival_id"]
	if is_instance_valid(state.festival_dressing) and state.festival_center == center \
			and state.festival_dressing.get_meta("festival_id") == id:
		return
	clear(state)
	state.festival_center = center
	var dressing := Node3D.new()
	dressing.name = "FestivalDressing"
	dressing.set_meta("festival_id", id)
	state.world_node.add_child(dressing)
	state.festival_dressing = dressing

	var spec: Dictionary = Festivals.FESTIVALS[id]
	var shared := _load_modules("shared")
	var themed := _load_modules(id)
	var points: Array[Vector3] = []
	# Two radial gaps connect the square to the settlement paths.
	for slot in range(12):
		if slot == 0 or slot == 6:
			continue
		var angle := TAU * float(slot) / 12.0
		var outer := slot in [2, 4, 8, 10]
		var radius := 8.6 if outer else 6.4
		var placed := Vector3.INF
		for shift in [0.0, -0.21, 0.21]:
			var direction := Vector3(cos(angle + shift), 0.0, sin(angle + shift))
			var point: Vector3 = state.ground_for_overhaul(center + direction * radius)
			if absf(point.y - center.y) > 2.4 or not open_point(state, point):
				continue
			if points.any(func(other: Vector3) -> bool: return other.distance_squared_to(point) < 4.0):
				continue
			placed = point
			break
		if placed == Vector3.INF:
			continue
		points.append(placed)
		var prop: Node3D = null
		if outer and not shared.is_empty():
			var shared_index := [2, 4, 8, 10].find(slot)
			prop = shared[posmod(shared_index, shared.size())].duplicate()
		elif not outer and not themed.is_empty():
			prop = themed[posmod(slot, themed.size())].duplicate()
		if prop == null:
			continue
		var module_name: String = prop.name
		dressing.add_child(prop)
		prop.global_position = placed
		prop.rotation.y = -angle + PI * 0.5
		if module_name in ["HearthBrazier", "IncenseBowl", "VigilCandles"]:
			embers(prop, placed + Vector3.UP * 0.65, spec["color"], false, 1.0, module_name == "IncenseBowl")
	for source: Node3D in shared + themed:
		source.free()


static func clear(state: Node) -> void:
	var dressing: Node3D = state.festival_dressing
	state.festival_dressing = null
	if is_instance_valid(dressing):
		var parent := dressing.get_parent()
		if parent != null:
			parent.remove_child(dressing)
		dressing.queue_free()


static func _load_modules(id: String) -> Array[Node3D]:
	var result: Array[Node3D] = []
	var packed := load(DIRECTORY + id + ".glb") as PackedScene
	if packed == null:
		return result
	var source := packed.instantiate()
	for name: String in MODULES[id]:
		var model := source.get_node_or_null(name) as Node3D
		if model != null:
			result.append(model.duplicate())
	source.free()
	return result


static func open_point(state: Node, point: Vector3) -> bool:
	if state.valley_nav.is_cell_blocked(state.valley_nav.world_to_cell(point)):
		return false
	for building: Node3D in state.spatial_index.query_buildings_in_radius(point, 8.0):
		if building.get("is_destroyed") == true:
			continue
		var clearance: float = building._nav_footprint_radius() + 1.1
		var offset := Vector2(point.x - building.global_position.x, point.z - building.global_position.z)
		if offset.length_squared() < clearance * clearance:
			return false
	return true


static func embers(parent: Node3D, point: Vector3, color: Color, one_shot: bool, strength: float, smoke: bool = false) -> void:
	var particles := GPUParticles3D.new()
	particles.name = "FestivalEmbers"
	particles.amount = roundi((32 if one_shot else 11) * strength)
	particles.lifetime = 2.4 if one_shot else 2.0
	particles.one_shot = one_shot
	particles.explosiveness = 0.80 if one_shot else 0.0
	particles.visibility_aabb = AABB(Vector3(-6, -1, -6), Vector3(12, 10, 12))
	var motion := ParticleProcessMaterial.new()
	motion.direction = Vector3.UP
	motion.spread = 60.0 if one_shot else 20.0
	motion.initial_velocity_min = 0.6
	motion.initial_velocity_max = 3.3 if one_shot else 1.3
	motion.gravity = Vector3.UP * 0.18
	motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	motion.emission_sphere_radius = 0.55 if one_shot else 0.12
	particles.process_material = motion
	var crystal := SphereMesh.new()
	crystal.radius = 0.042 if one_shot else 0.033
	crystal.height = crystal.radius * 2.3
	crystal.radial_segments = 4
	crystal.rings = 2
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	crystal.material = material
	particles.draw_pass_1 = crystal
	parent.add_child(particles)
	particles.global_position = point
	particles.emitting = true
	if smoke:
		var haze := particles.duplicate() as GPUParticles3D
		var haze_mesh := crystal.duplicate() as SphereMesh
		haze_mesh.radius = 0.12
		haze_mesh.height = 0.23
		var haze_material := material.duplicate() as StandardMaterial3D
		haze_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		haze_material.albedo_color = Color(0.42, 0.29, 0.19, 0.28)
		haze_mesh.material = haze_material
		haze.draw_pass_1 = haze_mesh
		haze.amount = 9
		haze.lifetime = 2.8
		parent.add_child(haze)
		haze.global_position = point
		haze.emitting = true
