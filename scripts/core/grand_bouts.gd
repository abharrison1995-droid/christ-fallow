extends RefCounted
## Grand Arena match cards. Friendly opponents use temporary doubles so the roster
## never changes allegiance, loses a mount or acquires a death record.
const COUNTS := [1, 2, 1, 2, 3, 1, 2, 3, 1, 1]
const BOSSES := {3: "Flint Jaw", 6: "Ridge Breaker", 9: "Sky Talon", 10: "The Last Horn"}


static func gauntlet(stage: int) -> Dictionary:
	var boss := BOSSES.has(stage)
	var specs := []
	for i in COUNTS[stage - 1]:
		var weapon := "WAR_CLUB" if boss or i == 0 else ("STONE_SPEAR" if i == 1 else "FLINT_DIRK")
		specs.append({"kind": "human", "count": 1, "lineage": GameData.Lineage.CRAG_BORN,
			"unit_name": BOSSES.get(stage, "Pit fighter %d" % (i + 1)), "weapon_id": weapon,
			"melee_rank": mini(5, 1 + stage / 3 + int(boss)), "is_arena_champion": boss})
	return {"stage": stage, "name": "Gauntlet %d/10 · %s" % [stage, BOSSES.get(stage, "1v%d" % specs.size())],
		"opponents": specs, "difficulty": 1 + stage / 3 + int(boss),
		"rewards": {"xp": 10 * stage, "train_xp": 10, "champion": stage == 10}}


static func double_for(actor: Node) -> Dictionary:
	if actor.get("animal_type") != null:
		return {"kind": "wildlife", "animal_type": actor.animal_type, "count": 1}
	return {"kind": "human", "count": 1, "unit_level": actor.unit_level, "unit_name": actor.unit_name, "lineage": actor.lineage,
		"gender": actor.gender, "warrior_class": actor.warrior_class, "weapon_id": actor.equipped_weapon_id,
		"armor_id": actor.equipped_armor_id, "melee_rank": actor.melee_rank, "ranged_rank": actor.ranged_rank}


static func at_master(arena, leader) -> bool:
	return is_instance_valid(arena) and is_instance_valid(leader) and is_instance_valid(arena.arena_master) \
		and arena.damage_stage == 0 and not arena.is_destroyed and leader.global_position.distance_to(arena.arena_master.global_position) <= 4.0


static func eligible_mount(animal) -> bool:
	return is_instance_valid(animal) and not animal.is_queued_for_deletion() and animal.owner_faction == 0 \
		and not animal.is_arena_opponent and not animal.mount_profile.is_empty() and animal.rider_unit_id == 0 and not animal.is_dead and animal.hp > 0
