extends RefCounted
## Visual dressing follows the live building, leaving the front approach open.

const ROOT := "res://assets/models/environment/settlement/"
const Terrain = preload("res://scripts/core/overhaul_walkability.gd")
const Farming = preload("res://scripts/core/farming_rules.gd")
const PROPS := {
	"OUTPOST": [["outpost_gate", 1.8], ["outpost_platform", 1.15], ["outpost_brazier", 0.55]],
	"SLEEPING_HUT": [["shelter_leanto", 1.35], ["shelter_windbreak", 1.25], ["clothesline", 1.3]],
	"CROP_FIELD": [["crop_scarecrow", 0.45], ["wattle_hurdle", 1.2]],
	"CAMPFIRE": [["feast_table", 1.05], ["feast_bench", 0.95], ["roast_spit", 0.95]],
	"STORAGE_PIT": [["stilt_granary", 1.30], ["honey_rack", 0.8], ["grinding_quern", 0.65]],
	"FORAGER_LODGE": [["beehive_row", 1.4], ["bake_oven", 0.85]],
	"RIVER_FISH_WEIR": [["fish_drying_rack", 1.1]],
	"WEAPON_BENCH": [["bowyer_bench", 0.95], ["bow_rack", 0.70], ["fletcher_bench", 0.95], ["arrow_rack", 0.65]],
	"WEAPON_RACK": [["knapping_station", 0.65]],
	"CRAFTING_PIT": [["paint_table", 0.8], ["pattern_board", 0.65], ["tattoo_kit", 0.42], ["hide_tanning_frame", 0.95]],
	"BARRACKS": [["practice_mask", 0.5]],
	"ANIMAL_PEN": [["pen_feed_trough", 0.95], ["pen_water_bucket", 0.42]],
	"SKY_ROOST": [["feed_trough", 0.85], ["pen_water_bucket", 0.42]],
}
const PLACEMENT_ANGLES := [3.14, 2.0, 4.29, 1.50, 4.78]
const FEED_PROPS := ["pen_feed_trough", "feed_trough"]
## R3 (Job 17): how far from a building's centre its workers stop (unit_ai_routines.gd). Drop-offs at the Campfire,
## Storage Mound and Lodge stop at 3.2 m, the Crafting Pit at 3.0 m and the Training Hall at 3.4 m, and the
## Campfire's hearth seats (npc_brain.gd) sit on a 3.1 m ring inside that band. Workers reach these buildings from
## every side, not only the front lane, so dressing keeps its whole footprint and a worker's body outside the band.
const WORK_REACH := {"CAMPFIRE": 3.2, "STORAGE_PIT": 3.2, "FORAGER_LODGE": 3.2, "CRAFTING_PIT": 3.0, "BARRACKS": 3.4}
const WORKER_CLEARANCE := 0.45
## The gap kept between a prop and its building's footprint when no worker band applies.
const FOOTPRINT_GAP := 0.75


## How far out a prop of `half_width` is first tried: past the footprint, and past the worker band where one applies.
static func slot_reach(building_type: String, half_width: float) -> float:
	var info: Dictionary = GameData.BUILDINGS.get(building_type, {})
	var reach := float(info.get("radius", 0.0)) + half_width + FOOTPRINT_GAP
	return maxf(reach, float(WORK_REACH.get(building_type, 0.0)) + WORKER_CLEARANCE + half_width)


## True when a prop footprint at `local` stays outside the building's worker band.
static func clears_worker_band(building_type: String, local: Vector3, half_width: float) -> bool:
	var band := float(WORK_REACH.get(building_type, 0.0))
	return band <= 0.0 or Vector2(local.x, local.z).length() - half_width >= band + WORKER_CLEARANCE - 0.01


static func mount(building: StaticBody3D, nav: RefCounted) -> Node3D:
	var props: Array = PROPS.get(building.building_type, [])
	if props.is_empty() or not building.is_constructed or building.is_destroyed:
		return null
	var root := Node3D.new()
	root.name = "SettlementProps"
	building._visual_root.add_child(root)
	var radius := float(GameData.BUILDINGS[building.building_type]["radius"])
	var occupied: Array[Vector3] = []
	var sizes: Array[float] = []
	for entry: Array in props:
		var id: String = entry[0]
		var half_width: float = entry[1]
		var slot := _find_slot(building, nav, radius, half_width, occupied, sizes)
		if slot == Vector3.INF:
			continue
		if _instantiate_prop(root, id, slot, half_width) != null:
			occupied.append(slot)
			sizes.append(half_width)
	sync(building, root, GameState.factions.get(building.faction_id, {}))
	return root


static func remount(building: StaticBody3D, nav: RefCounted, previous: Node3D) -> Node3D:
	if not is_instance_valid(previous):
		return mount(building, nav)
	var props: Array = PROPS.get(building.building_type, [])
	if props.is_empty() or not building.is_constructed or building.is_destroyed:
		var parent: Node = previous.get_parent()
		if parent != null:
			parent.remove_child(previous)
		previous.queue_free()
		return null
	var radius := float(GameData.BUILDINGS[building.building_type]["radius"])
	var occupied: Array[Vector3] = []
	var sizes: Array[float] = []
	var retained := {}
	for entry: Array in props:
		var id: String = entry[0]
		var half_width: float = entry[1]
		var prop := previous.get_node_or_null(id) as Node3D
		if prop == null:
			continue
		var old_slot: Vector3 = building.to_local(prop.global_position)
		var valid_slot := _checked_slot(building, nav, half_width, old_slot, occupied, sizes)
		if valid_slot == Vector3.INF:
			previous.remove_child(prop)
			prop.queue_free()
			continue
		prop.position = valid_slot
		occupied.append(valid_slot)
		sizes.append(half_width)
		retained[id] = true
	for entry: Array in props:
		var id: String = entry[0]
		if retained.has(id):
			continue
		var half_width: float = entry[1]
		var slot := _find_slot(building, nav, radius, half_width, occupied, sizes)
		if slot == Vector3.INF:
			continue
		var prop := _instantiate_prop(previous, id, slot, half_width)
		if prop == null:
			continue
		occupied.append(slot)
		sizes.append(half_width)
	sync(building, previous, GameState.factions.get(building.faction_id, {}))
	return previous


static func max_slot_radius(building_type: String) -> float:
	var props: Array = PROPS.get(building_type, [])
	var farthest := 0.0
	for entry: Array in props:
		farthest = maxf(farthest, slot_reach(building_type, float(entry[1])))
	var info: Dictionary = GameData.BUILDINGS.get(building_type, {})
	return maxf(farthest, float(info.get("radius", 0.0)) + FOOTPRINT_GAP)


static func _find_slot(building: StaticBody3D, nav: RefCounted, radius: float, half_width: float,
		occupied: Array[Vector3], sizes: Array[float]) -> Vector3:
	var reach := maxf(radius + half_width + FOOTPRINT_GAP, slot_reach(building.building_type, half_width))
	for angle: float in PLACEMENT_ANGLES:
		var local := Vector3(sin(angle) * reach, 0.0, cos(angle) * reach)
		var slot := _checked_slot(building, nav, half_width, local, occupied, sizes)
		if slot != Vector3.INF:
			return slot
	return Vector3.INF


static func _checked_slot(building: StaticBody3D, nav: RefCounted, half_width: float,
		local: Vector3, occupied: Array[Vector3], sizes: Array[float]) -> Vector3:
	for i in occupied.size():
		if local.distance_to(occupied[i]) < sizes[i] + half_width + 0.45:
			return Vector3.INF
	if building.physics_reach >= 0.0 and local.z >= building.physics_reach:
		return Vector3.INF
	if not clears_worker_band(building.building_type, local, half_width):
		return Vector3.INF
	if nav == null or not nav.is_ready():
		return local
	var point := building.to_global(local)
	var ground: Vector3 = nav.ground(point)
	if absf(ground.y - building.global_position.y) > 0.8:
		return Vector3.INF
	for edge: Vector3 in [Vector3.ZERO, Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		var sample := ground + edge * half_width
		if (nav.contact_flags(sample) & (Terrain.BLOCKING | Terrain.SHALLOWS)) != 0 \
			or nav.is_cell_blocked(nav.world_to_cell(sample)):
			return Vector3.INF
	return building.to_local(ground)


static func _instantiate_prop(root: Node3D, id: String, slot: Vector3, half_width: float) -> Node3D:
	var scene := load(ROOT + id + ".glb") as PackedScene
	if scene == null:
		return null
	var prop := scene.instantiate() as Node3D
	if prop == null:
		return null
	prop.name = id
	prop.position = slot
	prop.set_meta("dressing_radius", half_width)
	root.add_child(prop)
	_apply_prop_materials(prop)
	if id in FEED_PROPS:
		_add_contents(prop, false)
	elif id == "pen_water_bucket":
		_add_contents(prop, true)
	return prop


static func _apply_prop_materials(node: Node) -> void:
	if node is MeshInstance3D and node.name != "Contents":
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for slot in range(mi.mesh.get_surface_count()):
				var base_mat: Material = mi.get_surface_override_material(slot)
				if base_mat == null:
					base_mat = mi.mesh.surface_get_material(slot)
				if base_mat is StandardMaterial3D:
					var arrays := mi.mesh.surface_get_arrays(slot)
					var has_col: bool = arrays.size() > Mesh.ARRAY_COLOR and arrays[Mesh.ARRAY_COLOR] != null and not (arrays[Mesh.ARRAY_COLOR] as PackedColorArray).is_empty()
					var mat_dup := (base_mat as StandardMaterial3D).duplicate() as StandardMaterial3D
					mat_dup.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
					mat_dup.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
					mat_dup.roughness = maxf(mat_dup.roughness, 0.86)
					mat_dup.vertex_color_use_as_albedo = has_col
					mi.set_surface_override_material(slot, mat_dup)
	for c in node.get_children():
		_apply_prop_materials(c)


static func _add_contents(prop: Node3D, water: bool) -> void:
	var mesh := MeshInstance3D.new()
	mesh.name = "Contents"
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("577a7e") if water else Color("b89a52")
	if water:
		var disk := CylinderMesh.new()
		disk.top_radius = 0.14
		disk.bottom_radius = 0.14
		disk.height = 0.018
		disk.radial_segments = 10
		disk.rings = 0
		mesh.mesh = disk
		mesh.position.y = 0.21
	else:
		var hay := BoxMesh.new()
		hay.size = Vector3(0.88, 0.05, 0.28)
		mesh.mesh = hay
		mesh.position.y = 0.36
	mesh.material_override = material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	prop.add_child(mesh)


static func sync(building: StaticBody3D, root: Node3D, faction: Dictionary) -> void:
	if root == null:
		return
	root.visible = building.is_constructed and not building.is_destroyed and building.damage_stage < 3
	if building.building_type not in ["ANIMAL_PEN", "SKY_ROOST"]:
		return
	var stock: Dictionary = faction.get("resources", {})
	for id: String in FEED_PROPS:
		var feed := root.get_node_or_null(id + "/Contents") as MeshInstance3D
		if feed != null:
			feed.visible = float(stock.get("food", 0.0)) >= Farming.FEED_COST


## Job 12 Wild Bands camp: a fire at the band home with a hide lean-to and a drying frame round it.
## Visual only: no colliders and no navigation obstacles, so the camp stays walkable.
const BAND_CAMP := [["band_hearth", 0.0, 0.0, 0.70], ["shelter_leanto", 4.6, 0.0, 1.35], ["hide_tanning_frame", 4.0, 2.3, 0.95]]


static func mount_band_camp(holder: Node3D, band_id: String, home: Vector3, nav: RefCounted) -> Node3D:
	var root := Node3D.new()
	root.name = "BandCamp"
	root.set_meta("band_id", band_id)
	root.set_meta("home", home)
	holder.add_child(root)
	var centre: Vector3 = nav.ground(home) if nav != null and nav.is_ready() else home
	root.global_position = centre
	var base_angle := TAU * float(posmod(hash(band_id), 997)) / 997.0
	for entry: Array in BAND_CAMP:
		var id: String = entry[0]
		var reach: float = entry[1]
		var half_width: float = entry[3]
		var slot := Vector3.ZERO
		if reach > 0.0:
			slot = Vector3.INF
			for attempt in 6:
				var angle: float = base_angle + float(entry[2]) + float(attempt) * 0.9
				slot = _band_camp_slot(nav, centre, Vector3(cos(angle), 0.0, sin(angle)) * reach, half_width)
				if slot != Vector3.INF:
					break
			if slot == Vector3.INF:
				continue
		var prop := _instantiate_prop(root, id, slot, half_width)
		if prop != null and reach > 0.0:
			# Each piece opens towards the fire.
			prop.rotation.y = atan2(-slot.x, -slot.z)
	var light := OmniLight3D.new()
	light.name = "FireLight"
	light.light_color = Color(1.0, 0.62, 0.30)
	light.light_energy = 1.4
	light.omni_range = 7.0
	light.shadow_enabled = false
	light.distance_fade_enabled = true
	light.distance_fade_begin = 70.0
	light.distance_fade_length = 20.0
	light.position = Vector3(0.0, 0.7, 0.0)
	root.add_child(light)
	return root


static func _band_camp_slot(nav: RefCounted, centre: Vector3, local: Vector3, half_width: float) -> Vector3:
	if nav == null or not nav.is_ready():
		return local
	var ground: Vector3 = nav.ground(centre + local)
	if absf(ground.y - centre.y) > 0.8:
		return Vector3.INF
	for edge: Vector3 in [Vector3.ZERO, Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		var sample := ground + edge * half_width
		if (nav.contact_flags(sample) & (Terrain.BLOCKING | Terrain.SHALLOWS)) != 0 \
			or nav.is_cell_blocked(nav.world_to_cell(sample)):
			return Vector3.INF
	return ground - centre
