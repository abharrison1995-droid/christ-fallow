extends RefCounted
## Distant military strength, raid and scout dispatch, and abstract battles.

const Data = preload("res://scripts/core/game_data.gd")
const Rules = preload("res://scripts/core/rival_colony_rules.gd")
const Records = preload("res://scripts/core/mounted_records.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")
const RivalMounts = preload("res://scripts/core/rival_mounts.gd")


static func military_power(simulation: RefCounted, fid: int) -> float:
	if not simulation.colonies.has(fid):
		return 0.0
	var power := 0.0
	for m in simulation.get_members(fid):
		if int(m.role) == Data.Role.WARRIOR or m.is_leader == true:
			power += float(m.max_hp) * 0.4 + float(m.attack_damage) * 3.0 + RivalMounts.record_power(m.snapshot, m.attack_damage)
	return power


## A scout and their bird stay home from a raid.
static func _keeps_bird(m: RefCounted) -> bool:
	return Records.Farming.FLIGHT.has(m.snapshot.get("mount", {}).get("animal_type", ""))


static func launch_raid(simulation: RefCounted, state: Node, fid: int, target_fid: int) -> int:
	if not simulation.colonies.has(fid) or not state.factions.has(target_fid) or state.has_truce(fid, target_fid):
		return -1
	var c: Dictionary = simulation.colonies[fid]
	var snaps: Array = simulation.take_members(fid, 5, func(m: RefCounted) -> bool:
		return int(m.role) == Data.Role.WARRIOR and m.is_leader != true and m.is_wounded != true and not _keeps_bird(m)
	)
	if snaps.is_empty() or state.travelling_groups == null:
		simulation.add_members(fid, snaps)
		return -1
	var target_camp: Vector3 = state.factions[target_fid]["camp_position"]
	var gid: int = state.travelling_groups.launch_abstract_group(state, "raid", fid, snaps, c["camp"], target_camp, target_fid)
	if gid < 0:
		simulation.add_members(fid, snaps)
		return -1
	var msg := "RAID ALERT: %s (%s) sent %d warriors against %s!" % [
		str(state.factions[fid]["leader_name"]), str(state.factions[fid]["name"]), snaps.size(), str(state.factions[target_fid]["name"])]
	state.raid_alert.emit(fid, target_fid, msg)
	return gid


static func _launch_scout(simulation: RefCounted, state: Node, c: Dictionary) -> bool:
	var fid := int(c["fid"])
	if state.travelling_groups == null:
		return false
	var candidates := []
	for other_fid: int in state.factions:
		if other_fid != fid and other_fid != 5 and state.factions[other_fid].get("is_founded", false) == true and state.factions[other_fid].get("is_defeated", false) != true:
			candidates.append({"pos": state.factions[other_fid]["camp_position"], "fid": other_fid})
	if candidates.is_empty():
		return false
	var pick: Dictionary = candidates[randi() % candidates.size()]
	var origin: Vector3 = c["camp"]
	var snaps: Array = simulation.take_members(fid, 1, func(m: RefCounted) -> bool:
		return int(m.role) == Data.Role.WARRIOR and m.is_leader != true and m.is_wounded != true \
			and Records.is_ready_scout(m.snapshot, m.snapshot.get("mount", {}))
	)
	var flies := not snaps.is_empty()
	if not flies:
		snaps = simulation.take_members(fid, 1, func(m: RefCounted) -> bool:
			return int(m.role) == Data.Role.WARRIOR and m.is_leader != true and m.is_wounded != true and not _keeps_bird(m)
		)
	if snaps.is_empty():
		return false
	if flies:
		var roost: Array = snaps[0]["mount"].get("pen_position", [])
		if roost.size() == 3:
			origin = Vector3(roost[0], roost[1], roost[2])
	var gid: int = state.travelling_groups.launch_abstract_group(state, "scout", fid, snaps, origin, pick["pos"], int(pick["fid"]), {}, "", flies)
	if gid < 0:
		simulation.add_members(fid, snaps)
		return false
	return true


## One shot from every recorded Archer, Javelineer and Watchtower that can reach the point.
static func scout_volley(c: Dictionary, state: Node, fid: int, point: Vector3) -> Array[float]:
	var hits: Array[float] = []
	var faction: Dictionary = state.factions[fid]
	var members: Array = c["members"]
	for i in range(members.size()):
		var m: RefCounted = members[i]
		if int(m.role) != Data.Role.WARRIOR or m.is_wounded or m.is_child or not m.is_ranged_weapon:
			continue
		var spot: Vector3 = state.ground_for_overhaul(load("res://scripts/core/colony_simulation.gd").member_spot(c["camp"], i))
		if spot.distance_to(point) <= m.attack_range:
			hits.append(m.ranged_attack_damage)
	for b: Dictionary in c["buildings"]:
		if b["building_type"] != "WATCHTOWER" or b["is_constructed"] != true or float(b["hp"]) <= 0.0:
			continue
		var at: Vector3 = b["pos"] if b["pos"] is Vector3 else Vector3(b["pos"][0], b["pos"][1], b["pos"][2])
		if at.distance_to(point) <= 22.0 + PerkSystem.get_watchtower_range_bonus(faction):
			hits.append(20.0 * PerkSystem.get_watchtower_mult(faction) * (1.25 if state.has_tenet(fid, "ANCESTRAL_STONE") else 1.0))
	return hits


static func resolve_abstract_battle(simulation: RefCounted, state: Node, raid_group: Dictionary, defender_fid: int) -> Dictionary:
	if not simulation.colonies.has(defender_fid) or state == null:
		return {"attacker_losses": 0, "defender_losses": 0}
	var c: Dictionary = simulation.colonies[defender_fid]
	var attacker_fid := int(raid_group["home_fid"])

	# Collect attacker power & list
	var atk_power := 0.0
	var is_live_atk := str(raid_group["state"]) == "live"
	var live_attackers := []
	if is_live_atk:
		for uid in raid_group["live_ids"]:
			var u: Node = state.travelling_groups._unit(state, int(uid))
			if u != null and u.get("is_dead") != true:
				live_attackers.append(u)
				atk_power += float(u.max_hp) * 0.4 + float(u.attack_damage) * 3.0 + RivalMounts.unit_power(u)
	else:
		for m_s in raid_group["members"]:
			var sd: Dictionary = m_s
			var hp_est := float(sd.get("base_hp_stat", 100.0))
			var dmg_est := float(sd.get("base_melee_stat", 14.0))
			atk_power += hp_est * 0.4 + dmg_est * 3.0 + RivalMounts.record_power(sd, dmg_est)

	# Collect defenders (warriors + leader + watchtower bonus)
	var def_warriors := []
	var def_leader: RefCounted = null
	var def_power := 0.0
	for m in c["members"]:
		if m.is_leader == true:
			def_leader = m
			def_power += float(m.max_hp) * 0.4 + float(m.attack_damage) * 3.0
		elif int(m.role) == Data.Role.WARRIOR and m.is_child != true:
			def_warriors.append(m)
			def_power += float(m.max_hp) * 0.4 + float(m.attack_damage) * 3.0 + RivalMounts.record_power(m.snapshot, m.attack_damage)
	for b in c["buildings"]:
		if str((b as Dictionary)["building_type"]) == "WATCHTOWER" and (b as Dictionary)["is_constructed"] == true:
			def_power += 60.0

	var total_pwr := maxf(1.0, atk_power + def_power)
	var atk_share := atk_power / total_pwr
	var def_share := def_power / total_pwr

	var atk_count := live_attackers.size() if is_live_atk else (raid_group["members"] as Array).size()
	var atk_losses := mini(atk_count, int(round(float(atk_count) * def_share * 0.85)))
	var def_losses := mini(def_warriors.size(), int(round(float(def_warriors.size()) * atk_share * 0.85)))
	if atk_count > 0 and def_power > 0.0 and atk_losses == 0 and def_share >= 0.35:
		atk_losses = 1
	if not def_warriors.is_empty() and atk_power > 0.0 and def_losses == 0 and atk_share >= 0.35:
		def_losses = 1

	# Apply permanent attacker casualties
	var atk_dead_ids: Array[int] = []
	var def_dead_ids: Array[int] = []
	if is_live_atk:
		for _i in range(atk_losses):
			var drop_u: Node = live_attackers.pop_back()
			if drop_u != null:
				atk_dead_ids.append(int(drop_u.unit_id))
				if int(drop_u.bonded_mount_id) > 0:
					load(RivalMounts.RIDING).release(drop_u)
				(raid_group["live_ids"] as Array).erase(int(drop_u.unit_id))
				state.units_container.remove_child(drop_u)
				drop_u.queue_free()
		for u in live_attackers:
			u.hp = maxf(8.0, float(u.hp) * (1.0 - def_share * 0.45))
		if atk_losses > 0:
			state.spatial_index.rebuild_from_world(state.world_node)
	else:
		for _i in range(atk_losses):
			var popped: Variant = (raid_group["members"] as Array).pop_back()
			if popped is Dictionary:
				atk_dead_ids.append(int((popped as Dictionary).get("unit_id", -1)))
				Records.release(state, popped)
		for m_s in raid_group["members"]:
			var sd: Dictionary = m_s
			sd["hp"] = maxf(8.0, float(sd.get("hp", 100.0)) * (1.0 - def_share * 0.45))

	# Apply permanent defender casualties
	for _i in range(def_losses):
		var lost: RefCounted = def_warriors.pop_back()
		if lost != null:
			def_dead_ids.append(int(lost.unit_id))
			simulation._release_claim(c, lost)
			Records.release(state, lost.snapshot)
			(c["members"] as Array).erase(lost)
	for dv in def_warriors:
		dv.hp = maxf(8.0, float(dv.hp) * (1.0 - atk_share * 0.45))
	if def_leader != null:
		def_leader.hp = maxf(12.0, float(def_leader.hp) * (1.0 - atk_share * 0.35))

	# Combat XP & loot
	if def_losses > 0 and state.factions.has(attacker_fid):
		state.award_xp(attacker_fid, float(def_losses) * 18.0, "Combat victory")
	if atk_losses > 0 and state.factions.has(defender_fid):
		state.award_xp(defender_fid, float(atk_losses) * 18.0, "Combat victory")
	if atk_share > def_share and state.factions.has(defender_fid) and state.factions.has(attacker_fid):
		var def_res: Dictionary = state.factions[defender_fid]["resources"]
		for k: String in ["food", "wood", "stone"]:
			var loot := clampf(float(def_res.get(k, 0.0)), 0.0, 12.0)
			if loot > 0.0:
				state.spend_resources(defender_fid, {k: loot})
				state.add_resource(attacker_fid, k, loot)
	simulation.last_battle_reports.append({
		"group_id": int(raid_group["id"]),
		"attacker_fid": attacker_fid,
		"defender_fid": defender_fid,
		"attacker_losses": atk_losses,
		"defender_losses": def_losses,
		"attacker_casualties": atk_dead_ids,
		"defender_casualties": def_dead_ids,
	})
	return {"attacker_losses": atk_losses, "defender_losses": def_losses}


static func _has_hostile_live_unit_near(state: Node, fid: int, camp: Vector3, radius: float) -> bool:
	if state.units_container == null:
		return false
	var r_sq := radius * radius
	for u in state.units_container.get_children():
		if not is_instance_valid(u) or u.get("is_dead") == true:
			continue
		var ofid := int(u.get("faction_id"))
		if ofid >= 0 and ofid != fid and state.is_hostile(fid, ofid):
			var p := (u as Node3D).global_position
			var dx := p.x - camp.x
			var dz := p.z - camp.z
			if dx * dx + dz * dz <= r_sq:
				return true
	return false


static func _travelling_warrior_count(state: Node, fid: int) -> int:
	if state == null or state.travelling_groups == null:
		return 0
	var count := 0
	for gid: int in state.travelling_groups.groups:
		var g: Dictionary = state.travelling_groups.groups[gid]
		if g.get("finished") != true and int(g["home_fid"]) == fid:
			for ms in g["members"]:
				if int((ms as Dictionary).get("role", 0)) == Data.Role.WARRIOR:
					count += 1
			for lid in g["live_ids"]:
				var lu: Node = state.travelling_groups._unit(state, int(lid))
				if lu != null and int(lu.get("role")) == Data.Role.WARRIOR:
					count += 1
	return count


static func _has_active_group_kind(state: Node, fid: int, kind: String) -> bool:
	if state == null or state.travelling_groups == null:
		return false
	for gid: int in state.travelling_groups.groups:
		var g: Dictionary = state.travelling_groups.groups[gid]
		if g.get("finished") != true and int(g["home_fid"]) == fid and str(g["kind"]) == kind:
			return true
	return false


static func dispatch_groups(simulation: RefCounted, state: Node, c: Dictionary, fid: int, fdata: Dictionary, home_under_attack: bool, warriors: Array) -> void:
	if not home_under_attack and not state.is_raid_grace_active() and float(c["scout_cooldown"]) <= 0.0 and warriors.size() >= 3:
		if _launch_scout(simulation, state, c):
			c["scout_cooldown"] = randf_range(80.0, 120.0)

	if float(c["raid_cooldown"]) > 0.0 or home_under_attack or state.is_raid_grace_active() or warriors.size() < 2 or _has_active_group_kind(state, fid, "raid"):
		return
	var personality := int(fdata["ai_personality"])
	var target_fid := Rules.pick_ai_target(state, fid, personality)
	if target_fid >= 0:
		if state.get_diplomatic_state(fid, target_fid) != Data.DiplomaticState.AT_WAR \
				and not state.set_diplomatic_state(fid, target_fid, Data.DiplomaticState.AT_WAR):
			return
		launch_raid(simulation, state, fid, target_fid)
		c["raid_cooldown"] = Rules.raid_cooldown(state, personality)
