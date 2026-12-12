extends RefCounted
## One-time construction and discovery milestones for the campaign.

const FIRST_BUILDING_XP := {"CAMPFIRE": 34.0, "SLEEPING_HUT": 26.0, "STORAGE_PIT": 20.0, "SHAMAN_SHACK": 24.0}
const LANDMARK_XP := 10.0
const REGION_XP := 25.0
const LANDMARK_DISCOVERY_RANGE := 50.0


static func seed_existing_milestones(state: Node) -> void:
	for faction_id in state.factions:
		var faction: Dictionary = state.factions[faction_id]
		if faction.has("xp_milestones"):
			continue
		var milestones := {}
		for building in state.get_faction_buildings(faction_id, "", true):
			milestones["building:" + str(building.building_type)] = true
		if faction_id == 0:
			var layout = state.valley_layout.source
			var home: String = layout.region_at(layout.awakening_area.get_center())
			milestones["region:" + home] = true
			if state.obsidian_cache_claimed:
				milestones["landmark:obsidian_cache"] = true
		faction["xp_milestones"] = milestones


static func discover_places(state: Node) -> void:
	_discover_at(state, state.get_faction_leader(0))
	if state.second_player_id() > 0:
		_discover_at(state, state.commander(2))


static func _discover_at(state: Node, leader: Node3D) -> void:
	if not is_instance_valid(leader) or leader.get("is_arena_combatant") == true:
		return
	var point := Vector2(leader.global_position.x, leader.global_position.z)
	var layout = state.valley_layout.source
	var region_id: String = layout.region_at(point)
	if not region_id.is_empty() and state.award_milestone_xp(0, "region:" + region_id, REGION_XP, "Region discovery"):
		var region: Dictionary = layout.item_by_id(layout.regions, region_id)
		state.push_log("Reached %s (+%d Tribal XP)." % [region.get("name", region_id), int(REGION_XP)], "success")
	for landmark in layout.landmarks:
		if point.distance_squared_to(landmark["at"]) <= LANDMARK_DISCOVERY_RANGE * LANDMARK_DISCOVERY_RANGE:
			discover_landmark(state, landmark)


static func discover_landmark(state: Node, landmark: Dictionary) -> void:
	var landmark_id: String = landmark["id"]
	if state.award_milestone_xp(0, "landmark:" + landmark_id, LANDMARK_XP, "Landmark discovery"):
		state.push_log("Discovered %s (+%d Tribal XP)." % [landmark["name"], int(LANDMARK_XP)], "success")
