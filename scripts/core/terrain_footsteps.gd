extends RefCounted
## Resolves the surface under a moving foot using the same terrain contacts as navigation.

const Terrain = preload("res://scripts/core/overhaul_walkability.gd")
const Appearance = preload("res://scripts/core/overhaul_terrain_appearance.gd")


static func cue_at(state: Node, body: CharacterBody3D) -> String:
	var at := body.global_position
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.35, at + Vector3.DOWN * 0.40, body.collision_mask, [body.get_rid()])
	var hit := body.get_world_3d().direct_space_state.intersect_ray(ray)
	var floor_node: Node = hit.get("collider") as Node
	var wood: bool = is_instance_valid(floor_node) and (floor_node.is_in_group("wooden_walk_surface") or floor_node.get_meta("footstep_surface", "") == "wood")
	var nav: RefCounted = state.get_overhaul_navigation()
	var flags: int = nav.contact_flags(at) if nav != null and nav.is_ready() else 0
	var point := Vector2(at.x, at.z)
	var source: Resource = state.valley_layout.source
	if source == null:
		return "footstep_grass"
	var region: String = source.region_at(point)
	var ground: Vector3 = nav.ground(at) if nav != null else at
	var appearance: Variant = state.world_node.get("_appearance") if is_instance_valid(state.world_node) else null
	var snow_coverage := 0.0
	if appearance is Appearance:
		snow_coverage = appearance.snow_coverage_at(point, ground.y)
	return cue_for(wood, flags, region, state.get_season_index(), state.is_raining(),
		on_track(source.routes, point), snow_coverage)


static func cue_for(wood: bool, flags: int, region: String, season: int, raining: bool, on_road: bool,
		snow_coverage: float = 0.0) -> String:
	if wood:
		return "footstep_wood"
	if (flags & Terrain.SHALLOWS) != 0:
		return "footstep_shallow_water"
	if season == 3 and snow_coverage >= Appearance.SNOW_VISIBLE_THRESHOLD:
		return "footstep_snow"
	if region == "marsh" or (raining and on_road):
		return "footstep_mud"
	if on_road or region in ["shore", "badlands"]:
		return "footstep_dirt"
	if region in ["ridge", "canyon", "peaks"]:
		return "footstep_stone"
	return "footstep_grass"


static func on_track(routes: Array[Dictionary], point: Vector2) -> bool:
	for route: Dictionary in routes:
		var line: PackedVector2Array = route["line"]
		var width := 5.5 if route.get("kind") == "main" else 3.5
		for i in range(1, line.size()):
			if Geometry2D.get_closest_point_to_segment(point, line[i - 1], line[i]).distance_squared_to(point) <= width * width:
				return true
	return false
