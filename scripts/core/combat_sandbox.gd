extends RefCounted
## Local trial settings. Only the six known slots may be written to a fighter.
const Points = preload("res://scripts/core/battle_points.gd")
const RIDES := ["NONE", "BOAR", "DEER", "TRICERATOPS", "MAMMOTH"]
const TYPES := ["HUMAN", "BOAR", "DEER", "TRICERATOPS", "MAMMOTH", "TERATORN", "AZHDARCHID", "WOLF", "SABERTOOTH", "CAVE_BEAR", "EMBERCREST_RAPTOR", "SANDJAW_TYRANNOSAURUS"]
const RESTORE := ["hp", "unit_level", "unit_xp", "training_xp", "melee_rank", "ranged_rank", "morale",
	"arena_recovery_remaining", "has_armor", "has_equipped_weapon"]


static func defaults() -> Dictionary:
	var kit := Points.chieftain_basic_kit()
	kit.equipped_weapon_id = "WAR_CLUB"
	kit.equipped_offhand_id = "NONE"
	return {"kit": kit, "mount": "NONE", "foes": [{"type": "HUMAN", "level": 1, "kit": kit.duplicate()}]}


static func options(field: String) -> Array[String]:
	var items := Points.legal_items(field, -1, true)
	if field == "equipped_weapon_id":
		items.push_front("UNARMED")
	return items


static func valid_kit(kit: Variant) -> bool:
	if not kit is Dictionary or kit.size() != Points.SLOTS.size():
		return false
	for field in Points.SLOTS:
		if not kit.get(field) in options(field):
			return false
	return kit.equipped_offhand_id == "NONE" or GameData.WEAPON_DEFS[kit.equipped_weapon_id].get("uses_both_hands") != true


static func valid(config: Variant) -> bool:
	if not config is Dictionary or not valid_kit(config.get("kit")) or not config.get("mount") in RIDES:
		return false
	if not config.get("foes") is Array or config.foes.is_empty() or config.foes.size() > 3:
		return false
	for foe in config.foes:
		if not foe is Dictionary or not foe.get("type") in TYPES or not valid_kit(foe.get("kit")):
			return false
		if not foe.get("level") is int or foe.level < 1 or foe.level > Points.MAX_LEVEL:
			return false
		if foe.type != "HUMAN" and not GameData.WILDLIFE_DATA.has(foe.type):
			return false
	return true


static func card(config: Dictionary) -> Dictionary:
	var specs := []
	for foe in config.foes:
		if foe.type != "HUMAN":
			specs.append({"kind": "wildlife", "animal_type": foe.type, "unit_level": foe.level})
			continue
		var weapon: Dictionary = GameData.WEAPON_DEFS[foe.kit.equipped_weapon_id]
		var rank := mini(Points.MAX_RANK, int(foe.level) / 2)
		specs.append({"kind": "human", "unit_level": foe.level, "unit_name": "Sparring partner %d" % (specs.size()+1),
			"lineage": GameData.Lineage.CRAG_BORN, "kit": foe.kit, "melee_rank": rank, "ranged_rank": rank,
			"warrior_class": weapon.get("warrior_class", GameData.WarriorClass.BRUTE)})
	return {"name": "Combat Test Sandbox", "sandbox": true, "opponents": specs}


static func borrow(state, leader, config: Dictionary) -> Dictionary:
	var saved := {}
	for field in RESTORE + Points.SLOTS:
		saved[field] = leader.get(field)
	var pc: Node = state.player_controller
	var loan := {"saved": saved, "stamina": pc.get_stamina(), "cooldown": state.arena_cooldown,
		"yaw": pc.cam_yaw, "ride": null}
	leader.equip_loadout(config.kit.equipped_weapon_id, config.kit.equipped_armor_id, config.kit)
	leader.hp = leader.max_hp
	leader._update_hp_bar()
	return loan


static func mount(state, leader, species: String, loan: Dictionary) -> void:
	if species == "NONE":
		return
	var animal: Node3D = state.world_node._spawn_animal(species, leader.global_position)
	animal.rotation.y = leader.rotation.y
	animal.owner_faction = 0
	loan.ride = animal
	state.player_controller._mount_livestock(animal, true)


static func restore(state, loan: Dictionary) -> void:
	var pc: Node = state.player_controller
	var animal: Variant = loan.ride
	if is_instance_valid(animal):
		pc.dismount_from(animal)
		animal._unregister_from_index()
		if animal.get_parent() != null:
			animal.get_parent().remove_child(animal)
		animal.queue_free()
	var leader: Node = state.get_faction_leader(0)
	if is_instance_valid(leader):
		pc.interrupt_leader_attack()
		for field in loan.saved:
			leader.set(field, loan.saved[field])
		leader.recalculate_stats(false, true)
		pc._chieftain_combat.stamina = loan.stamina
		pc.cam_yaw = loan.yaw
