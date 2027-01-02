extends RefCounted
## Blueprint previews, rotation, placement rules, and placement actions.

const Layout = preload("res://scripts/core/world_layout.gd")
const OverhaulMotion = preload("res://scripts/core/overhaul_ground_motion.gd")
const OutpostRules = preload("res://scripts/core/outpost_rules.gd")
## Share of two footprint radii that must separate buildings; edges may brush without overlapping.
const FOOTPRINT_SHARE := 0.85
const MAX_BUILDING_RADIUS := 21.5
## Provisional extra spacing in metres beyond existing footprints. No relocation action yet.
const FOUNDING_LANDMARK_MARGIN := 0.0
const FOUNDING_CAMP_MARGIN := 0.0
## Walls and gates chain along a line, so they keep the old close spacing between each other.
const LINE_DEFENCES := ["PALISADE_WALL", "STANDING_STONE_GATE"]


static func enter_build_mode(controller: Node, b_type: String) -> void:
	if controller.is_airborne():
		GameState.push_log("Land before placing buildings.", "warning")
		return
	controller._chieftain_combat.cancel()
	controller.blueprint_type = b_type
	controller.is_build_mode = true
	controller.blueprint_rot_y = 0.0
	_rebuild_blueprint_ghost(controller)
	GameState.push_log("Blueprint ready: %s. Left-Click ground to place, [T] rotate, Right-Click/Esc cancel." % GameData.BUILDINGS[b_type]["name"], "info")
	if GameState.game_active:
		controller._notify_tutorial_progress()


static func exit_build_mode(controller: Node) -> void:
	var was_build_mode: bool = controller.is_build_mode
	controller.is_build_mode = false
	_clear_blueprint_ghost(controller)
	if was_build_mode and GameState.game_active:
		controller._notify_tutorial_progress()


static func _rebuild_blueprint_ghost(controller: Node) -> void:
	_clear_blueprint_ghost(controller)
	if not controller.is_build_mode:
		return
	var col: Color = GameData.FACTION_COLORS[0]
	var faction: Dictionary = GameState.factions.get(0, {})
	var lineage: int = faction.get("primary_lineage", GameData.Lineage.CRAG_BORN)
	if controller.blueprint_type=="ANIMAL_PEN" and load("res://scripts/core/modular_pen_review.gd").enabled():
		var pen_review=load("res://scripts/core/modular_pen_review.gd")
		controller._blueprint_ghost=Node3D.new()
		pen_review.make_visual(controller._blueprint_ghost,pen_review.half_size(1,1),false,false,false)
	else:
		controller._blueprint_ghost = MeshFactory.build_building_mesh(controller.blueprint_type, col, true, 0, lineage)
	if GameState.world_node != null:
		GameState.world_node.add_child(controller._blueprint_ghost)


static func _clear_blueprint_ghost(controller: Node) -> void:
	if controller._blueprint_ghost == null:
		return
	var parent: Node = controller._blueprint_ghost.get_parent()
	if parent != null:
		parent.remove_child(controller._blueprint_ghost)
	controller._blueprint_ghost.queue_free()
	controller._blueprint_ghost = null


static func _update_blueprint_ghost(controller: Node, screen_pos: Vector2 = Vector2.INF) -> void:
	var pos: Vector3 = controller._get_ground_mouse_pos(screen_pos)
	pos.x = clampf(pos.x, -GameState.valley_layout.blueprint_half_extent, GameState.valley_layout.blueprint_half_extent)
	pos.z = clampf(pos.z, -GameState.valley_layout.blueprint_half_extent, GameState.valley_layout.blueprint_half_extent)
	var grounded := GameState.ground_for_overhaul(pos)
	if controller.blueprint_type == "OUTPOST":
		var site := OutpostRules.find_nearest_site(GameState.valley_layout, grounded, GameData.OUTPOST_SITE_SNAP_RADIUS)
		if not site.is_empty():
			var snapped := OutpostRules.site_world_pos(GameState, site)
			if snapped != Vector3.INF:
				grounded = snapped
	controller._blueprint_ghost.global_position = grounded
	controller._blueprint_ghost.rotation.y = controller.blueprint_rot_y


## A click passes its own screen position: the root viewport's mouse position is the OS cursor, which can
## differ from the clicked point (and does under scripted input). With no position, the ghost already stands
## where it was drawn this frame, or where a caller put it.
static func _try_place_blueprint(controller: Node, screen_pos: Vector2 = Vector2.INF) -> void:
	if not controller._has_live_leader() or controller.leader_unit.is_arena_combatant or controller.leader_unit.is_out_of_commission():
		return
	if not GameState.game_active or GameState.is_paused or GameState.campaign_finished or controller._blueprint_ghost == null:
		return
	var b_info: Dictionary = GameData.BUILDINGS.get(controller.blueprint_type, {})
	if b_info.is_empty():
		return
	if screen_pos.is_finite():
		_update_blueprint_ghost(controller, screen_pos)
	var warning := blueprint_placement_message(controller)
	if not warning.is_empty():
		GameState.push_log(warning, "warning")
		return
	var pos: Vector3 = controller._blueprint_ghost.global_position
	GameState.spend_resources(0, b_info["costs"], true)

	var b_script := load("res://scripts/entities/building_entity.gd")
	var b := StaticBody3D.new()
	b.set_script(b_script)
	GameState.buildings_container.add_child(b)
	# Campfire finishes quickly if player is founding their tribe
	var instant: bool = (controller.blueprint_type == "CAMPFIRE" and GameState.factions[0]["is_founded"] != true)
	b.setup(controller.blueprint_type, 0, pos, controller.blueprint_rot_y, instant)
	if controller.blueprint_type == "OUTPOST":
		var site := OutpostRules.find_nearest_site(GameState.valley_layout, pos, GameData.OUTPOST_SITE_SNAP_RADIUS)
		b.outpost_site_id = str(site.get("id", ""))
		b.sync_visual_from_state()
	if instant:
		GameState.factions[0]["is_founded"] = true
		GameState.factions[0]["camp_position"] = pos
		GameState.shrines.camp.begin(GameState, b)
		GameState.award_construction_xp(0, controller.blueprint_type)
		GameState.push_log("Campfire lit! Your tribe has a home. Gather loose supplies to build your settlement.", "success")
		controller._play_sfx_3d("building_complete", pos, 0.04, 0.0)
	else:
		controller._play_ui_sfx("ui_click", 0.04)
		if controller.blueprint_type == "CAMPFIRE" and not GameState.has_building(0, "CAMPFIRE", true):
			GameState.factions[0]["camp_position"] = pos
		GameState.push_log("Placed %s blueprint. Builders will construct it." % b_info["name"], "info")
		if not GameState.builder_tip_shown:
			var has_builder := false
			for u in GameState.get_faction_units(0, true):
				if int(u.get("role")) == GameData.Role.BUILDER_CRAFTER:
					has_builder = true
					break
			if not has_builder:
				GameState.builder_tip_shown = true
				GameState.push_log("Assign a settler as Builder/Crafter in [%s] Tribe or press [%s] repeatedly by the blueprint." % [Preferences.keybind_text("command_drawer"), Preferences.keybind_text("interact")], "info")

	if not Input.is_key_pressed(KEY_SHIFT):
		exit_build_mode(controller)
	controller._notify_tutorial_progress()


static func blueprint_placement_message(controller: Node) -> String:
	if not is_instance_valid(controller._blueprint_ghost) or not GameData.BUILDINGS.has(controller.blueprint_type):
		return ""
	var info: Dictionary = GameData.BUILDINGS[controller.blueprint_type]
	if not GameState.can_afford(0, info["costs"], true):
		return "Not enough resources for %s." % info["name"]
	var point: Vector3 = controller._blueprint_ghost.global_position
	if controller.blueprint_type == "OUTPOST":
		var outpost_err := OutpostRules.placement_error(GameState, point)
		if not outpost_err.is_empty():
			return outpost_err
	var is_weir: bool = controller.blueprint_type == "RIVER_FISH_WEIR"
	if is_weir:
		match GameState.valley_layout.fish_weir_site(point, controller.blueprint_rot_y, GameState.valley_nav.CELL_SIZE):
			Layout.FishWeirSite.OFF_BANK:
				return "Set the weir where the water meets the bank."
			Layout.FishWeirSite.FORD:
				return "Move the weir farther from the ford to keep the crossing clear."
	var pen_review=load("res://scripts/core/modular_pen_review.gd")
	var modular:bool=controller.blueprint_type=="ANIMAL_PEN" and pen_review.enabled()
	var radius := float(pen_review.half_size(1,1).length()) if modular else float(info["radius"])
	var camp = GameState.shrines.camp
	if camp.village != null and point.distance_to(camp.point) < radius + 12.0:
		return "Leave room for the survivors to rebuild."
	if camp.pending() and point.distance_to(camp.point) < radius + 12.0:
		return "Leave the tainted camp clear for the raid."
	var founding: bool = controller.blueprint_type == "CAMPFIRE" and GameState.factions[0]["is_founded"] != true
	var landmark_radius := radius + (FOUNDING_LANDMARK_MARGIN if founding else 0.0)
	var camp_margin := FOUNDING_CAMP_MARGIN if founding else 0.0
	for beacon in GameState.valley_layout.antler_beacon_positions:
		if point.distance_squared_to(beacon) < (landmark_radius + Layout.ANTLER_BEACON_RADIUS) ** 2:
			return "Leave room around the Antler Beacon."
	var cache_site: Variant = GameState.valley_layout.obsidian_cache_position
	if cache_site != null and not GameState.obsidian_cache_claimed \
			and point.distance_squared_to(cache_site) < (landmark_radius + Layout.OBSIDIAN_CACHE_RADIUS) ** 2:
		return "Leave the Obsidian Cache accessible."
	var nav := GameState.get_overhaul_navigation()
	if nav != null and not is_weir and controller.blueprint_type != "OUTPOST":
		var terrain_message := OverhaulMotion.placement_message(nav, point, radius, controller.blueprint_rot_y, controller.blueprint_type == "GRAND_ARENA")
		if not terrain_message.is_empty():
			return terrain_message
	# Footprints may brush at their edges but never stand inside another building of any tribe.
	for building in GameState.spatial_index.query_buildings_in_radius(point, radius + MAX_BUILDING_RADIUS + camp_margin):
		if not is_instance_valid(building) or building.get("is_destroyed") == true:
			continue
		var other := float(pen_review.radius_for(building)) if pen_review.applies(building) else float(GameData.BUILDINGS.get(building.building_type, {}).get("radius", 2.0))
		var separation := maxf(2.6, (radius + other) * FOOTPRINT_SHARE)
		if controller.blueprint_type in LINE_DEFENCES and building.building_type in LINE_DEFENCES:
			separation = 2.6
		if modular or pen_review.applies(building) or is_weir or building.building_type == "RIVER_FISH_WEIR" or "GRAND_ARENA" in [controller.blueprint_type, building.building_type]:
			separation = radius + other
		if building.building_type == "CAMPFIRE":
			separation += camp_margin
		var flat := Vector2(point.x - building.global_position.x, point.z - building.global_position.z)
		if flat.length_squared() < separation * separation:
			return "Too close to an existing building. Move to open ground."
	if controller.blueprint_type != "OUTPOST" and GameState.world_node != null:
		var obstruction: String = GameState.world_node.footprint_obstruction(point, radius if modular or controller.blueprint_type == "GRAND_ARENA" else radius * FOOTPRINT_SHARE)
		if not obstruction.is_empty():
			return obstruction
	return ""


static func rotate_blueprint(controller: Node) -> void:
	controller.blueprint_rot_y += deg_to_rad(45.0)
