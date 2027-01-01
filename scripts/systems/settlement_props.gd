extends RefCounted
## Visual dressing follows the live building, leaving the front approach open.

const ROOT := "res://assets/models/environment/settlement/"
const FIRST_CAMP := "res://assets/models/environment/first_camp/"
const Terrain = preload("res://scripts/core/overhaul_walkability.gd")
const Farming = preload("res://scripts/core/farming_rules.gd")
const FoodStock = preload("res://scripts/tools/food_stock_review.gd")
const Layout = preload("res://scripts/core/world_layout.gd")
const Outposts = preload("res://scripts/core/outpost_rules.gd")
## Horizontal radii include the outermost mesh vertices, even when the prop is rotated.
const PROPS := {
	"OUTPOST": [["outpost_gate", 1.8], ["outpost_platform", 1.23], ["outpost_brazier", 0.55]],
	"SLEEPING_HUT": [["shelter_leanto", 1.35], ["shelter_windbreak", 1.25], ["clothesline", 1.3], ["water_sling", 1.01]],
	"CROP_FIELD": [["crop_scarecrow", 0.57], ["wattle_hurdle", 1.2], ["seed_hampers", 0.79]],
	"CAMPFIRE": [["feast_table", 1.05], ["feast_bench", 0.95], ["roast_spit", 0.95]],
	"STORAGE_PIT": [["stilt_granary", 1.30], ["honey_rack", 0.8], ["grinding_quern", 0.66], ["coil_bench", 1.8], ["fuel_bay", 1.40]],
	"FORAGER_LODGE": [["beehive_row", 1.4], ["bake_oven", 0.91], ["pounding_block", 0.75], ["herb_shelves", 1.04]],
	"RIVER_FISH_WEIR": [["fish_drying_rack", 1.1], ["dugout_cradle", 1.96]],
	"WEAPON_BENCH": [["bowyer_bench", 0.95], ["bow_rack", 0.70], ["fletcher_bench", 0.95], ["arrow_rack", 0.65]],
	"WEAPON_RACK": [["knapping_station", 0.69]],
	"CRAFTING_PIT": [["paint_table", 0.8], ["pattern_board", 0.65], ["tattoo_kit", 0.47], ["hide_tanning_frame", 0.95], ["rush_loom", 1.8]],
	"BARRACKS": [["practice_mask", 0.5]],
	"ANIMAL_PEN": [["pen_feed_trough", 0.95], ["pen_water_bucket", 0.42]],
	"SKY_ROOST": [["feed_trough", 0.85], ["pen_water_bucket", 0.42]],
}
const PLACEMENT_ANGLES := [3.14, 2.0, 4.29, 1.50, 4.78, 2.57, 3.71, 1.05, 5.23]
## Outposts also reserve the extraction lane. Try intermediate rear and side slots if the usual ones are occupied.
const EXTRA_OUTPOST_ANGLES := [PI * 1.25, PI * 0.75, PI * 1.125, PI * 0.875, PI * 1.375, PI * 0.625]
const FEED_PROPS := ["pen_feed_trough", "feed_trough"]
## Reedwater Shore props (14 Dec) are authored with their working face on +Z, so each turns it towards its
## building, where the worker stands. The rush loom and coil bench ask for about 1.2 m clear in front of that
## face; their radii above carry 0.75 m of padding for it. The fuel bay stays off the Campfire, where it closed
## three of the hearth's approach lanes and the Sacred Totem's usual spot, and stands with the Storage Mound.
const FACE_BUILDING := ["rush_loom", "pounding_block", "seed_hampers", "water_sling", "herb_shelves", "fuel_bay",
	"dugout_cradle", "coil_bench"]
## Stopping distances in unit_ai_routines.gd. The hearth's six 3.1 m seats fit inside
## the fallback prayer band. Include prayer, dusk at outposts, and returning bonded riders.
## The weir worker stops on the bank, offset from the building in world space.
const WORK_REACH := {
	"CAMPFIRE": 3.5, "STORAGE_PIT": 3.2, "FORAGER_LODGE": 3.2,
	"CRAFTING_PIT": 3.0, "BARRACKS": 3.4,
	"OUTPOST": 4.0, "CROP_FIELD": Farming.CROP_WORK_RADIUS,
	"ANIMAL_PEN": 2.8, "SKY_ROOST": 2.8,
	"RIVER_FISH_WEIR": Layout.FISH_WEIR_BANK_STEP + Layout.FISH_WEIR_WORK_REACH,
}
const LANE_LENGTH := 6.0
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


## Job 33's route dressing: low cover framing the three Job 30 legs, all of it under knee height so a boar or a
## raider still reads above it. Each footprint keeps 2.5 m from the walking lines and the sightlines between beats,
## and 8 m from the camp 0 hearth point. Model, world X/Z, yaw in degrees, enclosing radius in metres.
const ROUTE_DRESSING := [
	["flora_valley_flowering_tussock", 102.4, -93.6, 40.0, 0.75],
	["flora_valley_meadow_tuft", 98.6, -83.0, 110.0, 0.7],
	["flora_valley_meadow_tuft", 116.6, -83.4, 205.0, 0.7],
	["flora_valley_meadow_tuft", 119.9, -76.2, 15.0, 0.7],
	["flora_valley_flowering_tussock", 110.4, -71.6, 290.0, 0.75],
	["flora_valley_flowering_tussock", 128.2, -69.6, 145.0, 0.75],
	["flora_valley_meadow_tuft", 123.2, -76.0, 320.0, 0.7],
	["flora_highlands_wind_turf", 134.6, -74.4, 60.0, 1.45],
	["flora_valley_flowering_tussock", 130.2, -80.6, 175.0, 0.75],
	["flora_valley_meadow_tuft", 140.6, -77.8, 250.0, 0.7],
]
const ENVIRONMENT := "res://assets/models/environment/"


## Job 30 pins are walking targets. These A4 offsets belong to the clearing,
## independent of where the player eventually builds the hearth.
static func mount_first_camp(world: Node3D, nav: RefCounted) -> Node3D:
	var root := Node3D.new()
	root.name = "FirstCamp"
	world.add_child(root)
	# Model, world X/Z, yaw in degrees, enclosing radius in metres.
	for item: Array in [
		["hearth_billet", 112.4, -96.5, 18.0, 0.974],
		["forked_hide", 115.0, -98.0, -65.0, 0.874],
	]:
		_place_camp_item(root, nav, item, FIRST_CAMP)
	for item: Array in ROUTE_DRESSING:
		var prop := _place_camp_item(root, nav, item, ENVIRONMENT)
		if prop != null:
			prop.set_meta("route_dressing", true)
	return root


static func _place_camp_item(root: Node3D, nav: RefCounted, item: Array, directory: String) -> Node3D:
	var point: Vector3 = nav.ground(Vector3(item[1], 0, item[2]))
	var prop := _instantiate_prop(root, item[0], root.to_local(point), item[4], directory)
	if prop != null:
		prop.rotation_degrees.y = item[3]
	return prop


## Yield to the actual founding position, orientation and seeded pickups.
static func refresh_first_camp(root: Node3D, pickups: Array[Node3D]) -> void:
	for prop: Node3D in root.get_children():
		var point := prop.global_position
		var radius: float = prop.get_meta("dressing_radius")
		prop.visible = _camp_slot_clear(point, radius, pickups)


static func _camp_slot_clear(point: Vector3, radius: float, pickups: Array[Node3D]) -> bool:
	for pickup in pickups:
		var delta := pickup.global_position - point
		if Vector2(delta.x, delta.z).length() < radius + 2.5:
			return false
	# Include distant centres whose outer dressing can extend beyond the front lane.
	for building: Node3D in GameState.spatial_index.query_buildings_in_radius(point, 2.0 * LANE_LENGTH + radius):
		var delta := building.global_position - point
		var distance := Vector2(delta.x, delta.z).length()
		if distance < slot_reach(building.building_type, radius) or not _clears_access(building, point, radius):
			return false
		if is_instance_valid(building._settlement_props):
			for other: Node3D in building._settlement_props.get_children():
				var gap := other.global_position - point
				if Vector2(gap.x, gap.z).length() < radius + float(other.get_meta("dressing_radius")) + WORKER_CLEARANCE:
					return false
	return true


# The new work surface already carries the bowyer and fletcher tools.
# Keep the separate bow rack (650 triangles), including after terrain refresh.
static func _building_props(building: StaticBody3D) -> Array:
	if building.building_type == "WEAPON_BENCH" and building._visual_root.scene_file_path == "res://assets/models/buildings/approved/building_weapon_bench_o9_stages.glb":
		return [["bow_rack", 0.70]]
	var props:Array=PROPS.get(building.building_type, []).duplicate()
	if FoodStock.enabled(GameState,building):props.push_front([FoodStock.KEY,.84])
	return props


static func mount(building: StaticBody3D, nav: RefCounted) -> Node3D:
	var props := _building_props(building)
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
	var props := _building_props(building)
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
		_face_building(prop)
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
	var angles: Array = PLACEMENT_ANGLES + EXTRA_OUTPOST_ANGLES if building.building_type == "OUTPOST" else PLACEMENT_ANGLES
	for angle: float in angles:
		var local := Vector3(sin(angle) * reach, 0.0, cos(angle) * reach)
		var slot := _checked_slot(building, nav, half_width, local, occupied, sizes)
		if slot != Vector3.INF:
			return slot
	return Vector3.INF


static func _clears_props(local: Vector3, half_width: float, occupied: Array[Vector3], sizes: Array[float]) -> bool:
	for i in occupied.size():
		var delta := local - occupied[i]
		if Vector2(delta.x, delta.z).length() < sizes[i] + half_width + WORKER_CLEARANCE:
			return false
	return true


static func _checked_slot(building: StaticBody3D, nav: RefCounted, half_width: float,
		local: Vector3, occupied: Array[Vector3], sizes: Array[float]) -> Vector3:
	if not _clears_props(local, half_width, occupied, sizes):
		return Vector3.INF
	if building.physics_reach >= 0.0 and local.z >= building.physics_reach:
		return Vector3.INF
	var point := building.to_global(local)
	if not _clears_access(building, point, half_width):
		return Vector3.INF
	# A clear slot on one building can still cover another's seats or approach.
	# Include the footprint in the query so a prop centre beyond the lane counts.
	for other: Node3D in GameState.spatial_index.query_buildings_in_radius(point, LANE_LENGTH + half_width + WORKER_CLEARANCE):
		if other != building and other.is_constructed and not _clears_access(other, point, half_width):
			return Vector3.INF
	if nav == null or not nav.is_ready():
		return local
	var ground: Vector3 = nav.ground(point)
	if absf(ground.y - building.global_position.y) > 0.8:
		return Vector3.INF
	for edge: Vector3 in [Vector3.ZERO, Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		var sample := ground + edge * half_width
		if (nav.contact_flags(sample) & (Terrain.BLOCKING | Terrain.SHALLOWS)) != 0 \
			or nav.is_cell_blocked(nav.world_to_cell(sample)):
			return Vector3.INF
	return building.to_local(ground)


static func _blocks_lane(offset: Vector3, end: Vector3, margin: float) -> bool:
	if end.length_squared() <= 0.01:
		return false
	var closest := Geometry3D.get_closest_point_to_segment(offset, Vector3.ZERO, end)
	return offset.distance_to(closest) < margin


## Reserve the front lane and the last stretch of the walk from camp, including
## walkable fields and pens. Test in plan view so slopes cannot shrink clearance.
static func _clears_access(building: Node3D, point: Vector3, half_width: float) -> bool:
	var kind: String = building.building_type
	var offset := point - building.global_position
	offset.y = 0.0
	if not clears_worker_band(kind, offset, half_width):
		return false
	var margin := half_width + WORKER_CLEARANCE
	# Totems carry no dressing of their own. Keep neighbours off their prayer ring.
	if kind == "SACRED_TOTEM" and offset.length() < 3.5 + margin:
		return false
	var front := building.global_basis.z.normalized() * LANE_LENGTH
	if _blocks_lane(offset, front, margin):
		return false
	var faction: Dictionary = GameState.factions.get(building.faction_id, {})
	var camp: Vector3 = faction.get("camp_position", building.global_position)
	# A camp without a built hearth is still the fallback drop-off and prayer site.
	if faction.has("camp_position") and Vector2(point.x - camp.x, point.z - camp.z).length() < 3.5 + margin - 0.01:
		return false
	var lane := camp - building.global_position
	lane.y = 0.0
	if _blocks_lane(offset, lane.limit_length(LANE_LENGTH), margin):
		return false
	if kind == "OUTPOST":
		# Preserve the extraction route and its endpoint, including the fallback work spot.
		var site := Outposts.site_by_id(GameState.valley_layout, building.outpost_site_id)
		var deposit := Outposts.find_outpost_deposit(GameState, Outposts.site_resource(site))
		var work := Vector3.RIGHT * 2.4
		if deposit != null and deposit.global_position.distance_to(building.global_position) <= 45.0:
			work = deposit.global_position - building.global_position
			work.y = 0.0
		if offset.distance_to(work) < 2.8 + margin:
			return false
		if _blocks_lane(offset, work, margin):
			return false
	return true


static func _instantiate_prop(root: Node3D, id: String, slot: Vector3, half_width: float,
		directory: String = ROOT) -> Node3D:
	if id==FoodStock.KEY:return FoodStock.make(root,slot,half_width)
	var scene := load(directory + id + ".glb") as PackedScene
	if scene == null:
		return null
	var prop := scene.instantiate() as Node3D
	if prop == null:
		return null
	prop.name = id
	prop.position = slot
	_face_building(prop)
	prop.set_meta("dressing_radius", half_width)
	root.add_child(prop)
	_apply_prop_materials(prop)
	if id in FEED_PROPS:
		_add_contents(prop, false)
	elif id == "pen_water_bucket":
		_add_contents(prop, true)
	return prop


## Turns a FACE_BUILDING prop so its +Z working face points at the building centre (the root's origin).
static func _face_building(prop: Node3D) -> void:
	if String(prop.name) in FACE_BUILDING and Vector2(prop.position.x, prop.position.z).length() > 0.01:
		prop.rotation.y = atan2(-prop.position.x, -prop.position.z)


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
	if building.building_type == "STORAGE_PIT" and FoodStock.DISPLAY_FLAG in OS.get_cmdline_user_args():FoodStock.sync(GameState,building,root)
	if building.building_type not in ["ANIMAL_PEN", "SKY_ROOST"]:
		return
	var stock: Dictionary = faction.get("resources", {})
	for id: String in FEED_PROPS:
		var feed := root.get_node_or_null(id + "/Contents") as MeshInstance3D
		if feed != null:
			feed.visible = float(stock.get("food", 0.0)) >= Farming.FEED_COST


## Job 12 Wild Bands camp: a fire at the band home with a hide lean-to and a drying frame round it.
## Visual only: no colliders and no navigation obstacles, so the camp stays walkable.
## wild_band_activity.gd chooses 3, 5 and 7 m destinations and stops within
## 0.9 m. Leave those rings clear while retaining the central fire at home.
const BAND_REACH := 7.0 + 0.9 + WORKER_CLEARANCE
const BAND_CAMP := [["shelter_leanto", 0.0, 1.35], ["hide_tanning_frame", 2.3, 0.95]]


static func mount_band_camp(holder: Node3D, band_id: String, home: Vector3, nav: RefCounted) -> Node3D:
	var root := Node3D.new()
	root.name = "BandCamp"
	root.set_meta("band_id", band_id)
	root.set_meta("home", home)
	holder.add_child(root)
	var centre: Vector3 = nav.ground(home) if nav != null and nav.is_ready() else home
	root.global_position = centre
	var base_angle := TAU * float(posmod(hash(band_id), 997)) / 997.0
	_instantiate_prop(root, "band_hearth", Vector3.ZERO, 1.42)
	var occupied: Array[Vector3] = []
	var sizes: Array[float] = []
	for entry: Array in BAND_CAMP:
		var half_width: float = entry[2]
		for attempt in 32:
			var angle: float = base_angle + float(entry[1]) + TAU * attempt / 32.0
			var local := Vector3(cos(angle), 0.0, sin(angle)) * (BAND_REACH + half_width)
			if not _clears_props(local, half_width, occupied, sizes):
				continue
			var slot := _band_camp_slot(nav, centre, local, half_width)
			if slot == Vector3.INF:
				continue
			var prop := _instantiate_prop(root, entry[0], slot, half_width)
			if prop != null:
				prop.rotation.y = atan2(-slot.x, -slot.z)
				occupied.append(slot)
				sizes.append(half_width)
			break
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
	if absf(ground.y - centre.y) > 0.8 or not nav.can_traverse(centre, ground):
		return Vector3.INF
	for edge: Vector3 in [Vector3.ZERO, Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		var sample := ground + edge * half_width
		if (nav.contact_flags(sample) & (Terrain.BLOCKING | Terrain.SHALLOWS)) != 0 \
			or nav.is_cell_blocked(nav.world_to_cell(sample)):
			return Vector3.INF
	return ground - centre
