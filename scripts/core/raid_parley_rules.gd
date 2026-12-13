extends RefCounted
## Validates and applies a single settlement for an arrived, unresolved raid.

const Data = preload("res://scripts/core/game_data.gd")
const Placement = preload("res://scripts/core/world_placement.gd")
const GroundRiding = preload("res://scripts/entities/ground_riding.gd")
const MountedCombat = preload("res://scripts/entities/mounted_combat.gd")
const Flight = preload("res://scripts/entities/flight_controller.gd")
const Records = preload("res://scripts/core/mounted_records.gd")
const Generations = preload("res://scripts/core/generations_system.gd")
const RESOURCES := ["food", "wood", "stone", "flint", "hide", "bone", "faith"]
const PREFERENCES_BY_PERSONALITY := {
	GameData.AIPersonality.WARLORD: ["flint", "bone", "flint"],
	GameData.AIPersonality.ZEALOT: ["faith", "bone", "faith"],
	GameData.AIPersonality.OPPORTUNIST: ["food", "hide", "food"],
	GameData.AIPersonality.GUARDIAN: ["wood", "stone", "wood"],
}


static func offer(state: Node, group: Dictionary) -> Dictionary:
	var rival: Dictionary = state.factions[int(group["home_fid"])]
	var personality := int(rival.get("ai_personality", GameData.AIPersonality.WARLORD))
	var choices: Array = RESOURCES + (PREFERENCES_BY_PERSONALITY.get(personality, []) as Array)
	if not Data.FAITH_ENABLED:
		choices = choices.filter(func(key: String) -> bool: return key != "faith")
	var rng := Placement.seeded_rng(int(state.campaign_seed), "parley %d:%d" % [int(group["home_fid"]), int(group["id"])])
	var resource: String = choices[rng.randi_range(0, choices.size() - 1)]
	var level := maxi(1, int(rival.get("level", 1)))
	var amount := 8 + level * 3 + int(rival.get("tech_tier", 1)) * 2
	if resource in ["flint", "faith", "hide", "bone"]:
		amount = ceili(amount * 0.65)
	return {"resource": resource, "amount": amount, "personality": personality}


static func shortfall(state: Node, demand: Dictionary) -> int:
	var stores: Dictionary = state.factions[0]["resources"]
	return ceili(maxf(0.0, float(demand["amount"]) - float(stores.get(demand["resource"], 0.0))))


static func villagers(state: Node) -> Array[Node]:
	var eligible: Array[Node] = []
	for unit: Node in state.get_faction_units(0):
		if not unit.is_leader and not unit.is_shaman and not unit.is_child and not unit.is_dead and not unit.is_wounded \
				and not unit.is_arena_combatant and unit.travel_group_id < 0 and not unit.airborne:
			eligible.append(unit)
	return eligible


static func mounts(state: Node) -> Array[CharacterBody3D]:
	var eligible: Array[CharacterBody3D] = []
	for animal: CharacterBody3D in state.wildlife_container.get_children():
		if not animal.is_dead and animal.is_trained_mount(0):
			eligible.append(animal)
	return eligible


static func resolve(state: Node, group: Dictionary, choice: String, subject: Node = null) -> bool:
	if group.get("parley_pending") != true or group.get("parley_done") == true or group.get("finished") == true \
			or not state.is_settled_rival(int(group["home_fid"])):
		return false
	var rival := int(group["home_fid"])
	var tribute := ""
	match choice:
		"resource":
			var demand := offer(state, group)
			var key: String = demand["resource"]
			var amount: int = demand["amount"]
			if not state.spend_resources(0, {key: amount}):
				return false
			state.add_resource(rival, key, amount, "TRIBUTE")
			tribute = "%d %s" % [amount, GameData.resource_label(key)]
		"villager":
			if not is_instance_valid(subject) or not villagers(state).has(subject):
				return false
			tribute = str(subject.unit_name)
			_transfer_villager(state, group, subject, rival)
		"mount":
			if not is_instance_valid(subject) or not mounts(state).has(subject) or not _transfer_mount(state, group, subject, rival):
				return false
			tribute = str(subject.animal_name)
		"refuse":
			group["parley_pending"] = false
			group["parley_done"] = true
			state.set_diplomatic_state(0, rival, GameData.DiplomaticState.AT_WAR)
			state.travelling_groups.engage_live_raid(state, group)
			return true
		_:
			return false

	group["parley_pending"] = false
	group["parley_done"] = true
	state.begin_truce(0, rival)
	var name: String = state.factions[rival]["name"]
	var summary := "%s withdrew after the tribe handed over %s." % [name, tribute]
	state.world_history.record(state.day_count, "parley", summary)
	state.push_log(summary, "success")
	return true


static func _transfer_villager(state: Node, group: Dictionary, unit: Node, rival: int) -> void:
	state.activity_registry.release_unit(unit.unit_id)
	unit._clear_crop_job()
	unit._clear_fishing_job()
	unit._clear_gather_job()
	if unit.bonded_mount_id > 0:
		GroundRiding.release(unit)
	for other: Node in state.get_faction_units(0, true):
		if other.partner_id == unit.unit_id:
			other.partner_id = -1
	unit.partner_id = -1
	unit.household_id = 0
	unit.bed_slot_index = -1
	unit.home_hut_pos = Vector3.ZERO
	unit.clear_combat_target()
	unit.convert_to_faction(rival, false)
	unit.travel_group_id = int(group["id"])
	(group["live_ids"] as Array).append(int(unit.unit_id))
	Generations.sync_households(state, 0)


static func _transfer_mount(state: Node, group: Dictionary, animal: CharacterBody3D, rival: int) -> bool:
	var rider := MountedCombat.rider_of(animal)
	var player: Node = state.player_controller
	if Flight.is_airborne(animal):
		var spot := Flight.nearest_landing(animal.global_position, 0)
		if spot == Vector3.INF:
			return false
		animal.flight.settle(animal, rider, spot)
	if is_instance_valid(rider) and is_instance_valid(player) and player._mounted_animal == animal:
		player._try_dismount()
		if player._mounted_animal == animal:
			# The animal leaves immediately, so the cleared saddle site is safe for its rider.
			player.dismount_from(animal)
	if is_instance_valid(animal._bonded_rider):
		GroundRiding.release(animal._bonded_rider)
	animal._pen = null
	animal.pen_position = null
	animal.owner_faction = rival
	group["tribute_mount"] = Records.take_tribute_mount(state, animal)
	return true
