extends RefCounted
## Formation and raid objectives only. HumanUnit owns movement, targeting and combat.

const Points = preload("res://scripts/core/battle_points.gd")
const FILES := 10


static func populate(center: Vector3) -> Node3D:
	GameState.factions[0]["is_founded"] = true
	if GameState.custom_battle.has("sandbox"):
		var rng := RandomNumberGenerator.new()
		rng.seed = GameState.custom_battle.seed
		GameState.faction_controllers[0].spawn_building("GRAND_ARENA", center, 0.0, true)
		_spawn(0, center + Vector3.BACK * 6, Points.chieftain_preset(0), 0, rng)
		GameState.rebuild_spatial_systems()
		var chief: Node3D = GameState.get_faction_leader(0)
		GameState.player_controller.setup(chief)
		return chief
	GameState.set_diplomatic_state(0, 1, GameData.DiplomaticState.AT_WAR)
	var roster := Points.roster()
	for fid in [0, 1]:
		var army: Dictionary = GameState.custom_battle["player" if fid == 0 else "cpu"]
		# Unit setup normally rolls base stats from the global stream. Isolate
		# those rolls per army, keeping combat randomness independent.
		var stats := RandomNumberGenerator.new()
		stats.seed = int(army.get("seed", GameState.custom_battle.seed + fid))
		var side := 1.0 if fid == 0 else -1.0
		var chief := Points.chieftain_preset(army.chieftain_tier)
		_spawn(fid, center + Vector3.BACK * side * 8.0, chief, 0, stats)
		var i := 0
		for preset in roster:
			for n in range(army.counts.get(preset.id, 0)):
				var row := floori(i / float(FILES))
				var width := mini(FILES, int(army.units) - row * FILES)
				var x := (i % FILES - (width - 1) * 0.5) * 1.45
				_spawn(fid, center + Vector3(x, 0, side * (3.5 + row * 1.45)), preset, i, stats)
				i += 1
	GameState.rebuild_spatial_systems()
	var leader: Node3D = GameState.get_faction_leader(0)
	var player: Node = GameState.player_controller
	player.setup(leader)
	if GameState.spectating_battle():
		leader.is_player_controlled = false
		player.cam_yaw = 90.0
		player.cam_pitch = 38.0
		player.cam_distance = 21.0
		player.target_cam_distance = 21.0
		player.set_arena_spectate(true, center)
	else:
		GameState.combat_command_system.issue_player_order(GameData.SquadOrder.CHARGE)
	direct_raids()
	return leader


static func _spawn(fid: int, point: Vector3, preset: Dictionary, index: int, stats: RandomNumberGenerator) -> void:
	var faction: Dictionary = GameState.factions[fid]
	var chief: bool = preset.kind == "chieftain"
	var params: Dictionary = preset.kit.duplicate()
	params.merge({"base_hp_stat": stats.randf_range(88.0, 114.0),
		"base_melee_stat": stats.randf_range(9.5, 14.5), "base_ranged_stat": stats.randf_range(8.5, 13.5),
		"morale": stats.randf_range(72.0, 86.0), "warrior_class": preset.warrior_class, "melee_rank": preset.rank,
		"ranged_rank": preset.rank, "has_armor": preset.kit.equipped_armor_id != "NONE"})
	var unit: Node3D = GameState.faction_controllers[fid].spawn_colonist(
		GameState.ground_for_overhaul(point), faction.primary_lineage, index % 2,
		GameData.Role.WARRIOR, chief, false, false, faction.leader_name if chief else "", "", params)
	# Unit level isn't a setup parameter. Recompute full health after applying it.
	unit.unit_level = preset.level
	unit.recalculate_stats(true)
	unit.rotation.y = 0.0 if fid == 0 else PI
	unit.squad_order = GameData.SquadOrder.CHARGE


## No campaign travel group or parley. Keep the raid pointed at a moving Chieftain
## even if the player withdraws beyond the ordinary local enemy scan.
static func direct_raids() -> void:
	for fid in [0, 1]:
		if fid == 0 and not GameState.spectating_battle():
			continue
		var target: Node3D = GameState.get_faction_leader(1 - fid)
		if not is_instance_valid(target):
			continue
		for unit in GameState.get_faction_units(fid):
			if not unit.is_wounded:
				unit.is_raiding = true
				unit.raid_target_pos = target.global_position
