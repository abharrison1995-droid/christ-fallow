extends RefCounted
## O17 roaming feral tribesmen and RimWorld-style captive recruitment rules.

const WildBands = preload("res://scripts/core/wild_bands.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")
const AwakeningGuide = preload("res://scripts/core/awakening_guide.gd")
const ChieftainProfile = preload("res://scripts/core/chieftain_profile.gd")


static func _popup(target: Node3D, text: String, col: Color, scale: float = 1.1) -> void:
	if target == null or not is_instance_valid(target):
		return
	var vfx: Variant = load("res://scripts/core/combat_vfx.gd")
	if vfx != null:
		vfx.spawn_damage_popup(target, text, col, scale)

const VALID_STATES := ["", "roaming", "wary", "hostile", "subdued", "captive"]
const RECRUIT_MIN_LEVEL := 2

const FOOD_OFFER_COST := 3.0
const FOOD_OFFER_HEARTH_COST := 2.0
const FOOD_OFFER_COOLDOWN := 12.0
const FOOD_OFFER_BASE_CHANCE := 0.35
const FOOD_OFFER_STEP_CHANCE := 0.20
const FOOD_OFFER_GUARANTEE_OFFERS := 3
const FOOD_OFFER_CROWD_DIST := 2.0
const FOOD_OFFER_HOSTILE_CHANCE := 0.10

const WARY_RADIUS := 8.5
const FACE_RADIUS := 14.0
const PATROL_RADIUS := 7.0
const SUBDUED_BLEEDOUT_SEC := 120.0

const CAPTIVE_SLOTS_PER_SHACK := 2
const CAPTIVE_RESISTANCE_MAX := 100.0
const CAPTIVE_DAILY_FOOD := 2.0
const CAPTIVE_DAILY_DROP_HEALED := 55.0
const CAPTIVE_DAILY_DROP_WOUNDED := 35.0
const CAPTIVE_FEED_COST := 2.0
const CAPTIVE_FEED_COOLDOWN := 18.0
const CAPTIVE_FEED_DROP_HEALED := 35.0
const CAPTIVE_FEED_DROP_WOUNDED := 20.0
const CAPTIVE_STARVE_RESIST_GAIN := 15.0
const CAPTIVE_MAX_MISSED_RATIONS := 2

const SOLO_HARVEST_XP := 6.0
const SOLO_HARVEST_MILESTONES := 3
const PEACEFUL_RECRUIT_XP := 5.0
const CAPTIVE_RECRUIT_XP := 18.0


static func is_feral(u: Node) -> bool:
	if not is_instance_valid(u) or u.get("is_dead") == true:
		return false
	var st: String = str(u.get("feral_state"))
	return st != ""


static func is_wild_feral(u: Node) -> bool:
	if not is_instance_valid(u) or u.get("is_dead") == true or u.get("is_child") == true:
		return false
	return int(u.get("faction_id")) == -1 and str(u.get("feral_state")) in ["roaming", "wary", "hostile"]


static func is_hostile_feral(u: Node) -> bool:
	if not is_instance_valid(u) or u.get("is_dead") == true:
		return false
	return int(u.get("faction_id")) == -1 and str(u.get("feral_state")) == "hostile"


static func is_subdued_feral(u: Node) -> bool:
	if not is_instance_valid(u) or u.get("is_dead") == true:
		return false
	return u.get("is_wounded") == true and int(u.get("faction_id")) == -3 and str(u.get("feral_state")) == "subdued"


static func is_captive(u: Node) -> bool:
	if not is_instance_valid(u) or u.get("is_dead") == true:
		return false
	return int(u.get("faction_id")) == -3 and str(u.get("feral_state")) == "captive"


static func can_peaceful_recruit(state: Node) -> bool:
	if state == null or not state.factions.has(0):
		return false
	var f0: Dictionary = state.factions[0]
	return bool(f0.get("is_founded", false)) and PerkSystem.get_level(f0) >= RECRUIT_MIN_LEVEL


static func peaceful_food_cost(state: Node) -> float:
	var f0: Dictionary = state.factions.get(0, {})
	var hearth: int = int(f0.get("perks", {}).get("CALL_OF_THE_HEARTH", 0))
	return FOOD_OFFER_HEARTH_COST if hearth >= 1 else FOOD_OFFER_COST


static func peaceful_join_chance(offer_count: int) -> float:
	if offer_count >= FOOD_OFFER_GUARANTEE_OFFERS:
		return 1.0
	return clampf(FOOD_OFFER_BASE_CHANCE + float(maxi(offer_count, 0)) * FOOD_OFFER_STEP_CHANCE, 0.0, 0.95)


static func get_captives(state: Node) -> Array:
	var out: Array = []
	if state == null:
		return out
	for u in state.get_faction_units(-3, true):
		if is_captive(u):
			out.append(u)
	return out


static func find_shack_for_pos(state: Node, pos: Vector3) -> Node3D:
	if state == null or pos == Vector3.ZERO:
		return null
	var best: Node3D = null
	var best_d2 := 3.5 * 3.5
	for b in state.get_faction_buildings(0, "SHAMAN_SHACK", true):
		if not is_instance_valid(b) or b.get("is_destroyed") == true:
			continue
		var b3d := b as Node3D
		if b3d == null:
			continue
		var d2 := Vector2(pos.x - b3d.global_position.x, pos.z - b3d.global_position.z).length_squared()
		if d2 <= best_d2:
			best_d2 = d2
			best = b3d
	return best


static func captives_at_shack(state: Node, shack: Node3D) -> Array:
	var out: Array = []
	if state == null or not is_instance_valid(shack):
		return out
	var spos: Vector3 = shack.global_position
	for c in get_captives(state):
		var cpos: Vector3 = c.captive_shack_pos
		if Vector2(cpos.x - spos.x, cpos.z - spos.z).length_squared() <= 3.5 * 3.5:
			out.append(c)
	return out


static func find_free_shack(state: Node, from_pos: Vector3) -> Node3D:
	if state == null:
		return null
	var best: Node3D = null
	var best_d2 := INF
	for b in state.get_faction_buildings(0, "SHAMAN_SHACK", true):
		if not is_instance_valid(b) or b.get("is_destroyed") == true:
			continue
		var b3d := b as Node3D
		if b3d == null:
			continue
		if captives_at_shack(state, b3d).size() >= CAPTIVE_SLOTS_PER_SHACK:
			continue
		var d2 := from_pos.distance_squared_to(b3d.global_position)
		if d2 < best_d2:
			best_d2 = d2
			best = b3d
	return best


## The Waking Hollow's captive is the only tribesman taken in before the chieftain leaves the cave.
static func opening_blocks_recruiting(state: Node) -> bool:
	if state == null or not state.has_method("is_world_held") or not state.is_world_held():
		return false
	state.push_log("Others can wait. Take in the Waking Hollow's captive and leave the cave first.", "info")
	return true


static func offer_food(state: Node, feral: Node, rng_roll: float = -1.0) -> Dictionary:
	if state == null or not is_instance_valid(feral) or feral.get("is_dead") == true:
		return {"ok": false, "joined": false, "hostile": false, "reason": "invalid"}
	if opening_blocks_recruiting(state):
		return {"ok": false, "joined": false, "hostile": false, "reason": "opening"}
	if not is_wild_feral(feral) or not (str(feral.feral_state) in ["roaming", "wary"]):
		return {"ok": false, "joined": false, "hostile": false, "reason": "not_wary"}
	if state.get_faction_units(0, true).size() >= state.get_max_population_cap(0):
		state.push_log("Population cap reached. Cannot recruit more tribesfolk.", "warning")
		return {"ok": false, "joined": false, "hostile": false, "reason": "pop_cap"}
	if not can_peaceful_recruit(state):
		state.push_log("Light your Campfire and reach Tribal Level %d before offering food to roaming ferals." % RECRUIT_MIN_LEVEL, "warning")
		return {"ok": false, "joined": false, "hostile": false, "reason": "level_gate"}
	if bool(state.get("is_exhausted")):
		state.push_log("Exhausted — rest at camp before winning over roaming ferals.", "warning")
		return {"ok": false, "joined": false, "hostile": false, "reason": "exhausted"}
	if float(feral.food_offer_cd) > 0.0:
		state.push_log("%s is still wary (wait %.0fs before offering food again)." % [str(feral.unit_name), ceilf(float(feral.food_offer_cd))], "info")
		return {"ok": false, "joined": false, "hostile": false, "reason": "cooldown"}
	var cost := peaceful_food_cost(state)
	if not state.spend_resources(0, {"food": cost}):
		state.push_log("Need %.0f Food to offer %s." % [cost, str(feral.unit_name)], "warning")
		return {"ok": false, "joined": false, "hostile": false, "reason": "no_food"}

	var chance := peaceful_join_chance(int(feral.food_offer_count))
	if int(feral.food_offer_count) == 0 and WildBands.disposition(state, feral) == "friendly":
		chance += WildBands.FRIENDLY_FIRST_OFFER_BONUS
	var roll := randf() if rng_roll < 0.0 else clampf(rng_roll, 0.0, 1.0)
	feral.food_offer_count = int(feral.food_offer_count) + 1
	feral.food_offer_cd = FOOD_OFFER_COOLDOWN

	# The Chieftain makes the offer aloud; the feral answers a beat later.
	var reply_delay := ChieftainProfile.chieftain_speaks(state.get_faction_leader(0))
	if roll < chance:
		_complete_join(state, feral, PEACEFUL_RECRUIT_XP, "Wanderer recruitment", "accepted your food offering and joined your tribe!", reply_delay)
		return {"ok": true, "joined": true, "hostile": false, "reason": "joined"}

	feral.feral_state = "wary"
	var leader: Node3D = state.nearest_player(feral.global_position)
	var crowded := leader != null and is_instance_valid(leader) \
		and leader.global_position.distance_to((feral as Node3D).global_position) < FOOD_OFFER_CROWD_DIST
	if rng_roll < 0.0 and crowded and int(feral.food_offer_count) == 1 and randf() < FOOD_OFFER_HOSTILE_CHANCE:
		provoke_feral(state, feral, leader)
		return {"ok": true, "joined": false, "hostile": true, "reason": "provoked"}

	ChieftainProfile.reply(feral, reply_delay)
	_popup(feral as Node3D, "Wary (Next: %d%%)" % int(roundf(peaceful_join_chance(int(feral.food_offer_count)) * 100.0)), Color(0.95, 0.86, 0.42), 1.05)
	state.push_log("%s took the %.0f Food warily (%d%% chance on next offering)." % [str(feral.unit_name), cost, int(roundf(peaceful_join_chance(int(feral.food_offer_count)) * 100.0))], "info")
	return {"ok": true, "joined": false, "hostile": false, "reason": "refused"}


static func provoke_feral(state: Node, feral: Node, attacker: Node = null) -> void:
	if not is_instance_valid(feral) or feral.get("is_dead") == true:
		return
	if int(feral.faction_id) != -1:
		return
	var was_hostile: bool = (str(feral.feral_state) == "hostile")
	feral.feral_state = "hostile"
	if attacker != null and is_instance_valid(attacker) and attacker is CharacterBody3D and attacker.get("is_dead") != true:
		feral._self_defense_target = attacker
	if state != null:
		WildBands.provoke(state, feral, attacker)
	if not was_hostile:
		feral.play_voice("voice_attack")
		_popup(feral as Node3D, "HOSTILE!", Color(1.0, 0.35, 0.25), 1.15)
		if state != null:
			state.push_log("%s turned hostile! Subdue them to capture and heal them at a Shaman Shack." % str(feral.unit_name), "warning")


static func subdue_feral(state: Node, feral: Node, attacker_faction: int = 0) -> void:
	if not is_instance_valid(feral) or feral.get("is_dead") == true:
		return
	feral.dismount_bonded_mount()
	feral.original_faction_id = -1
	feral.downed_by_faction = attacker_faction
	feral.is_revolting = false
	feral.is_wounded = true
	feral.is_healing_in_shack = false
	feral.being_rescued = false
	feral._rescue_shaman = null
	feral._rescue_lease_timer = 0.0
	feral._field_aid_applied = false
	feral.feral_state = "subdued"
	feral.captive_shack_pos = Vector3.ZERO
	feral.captive_resistance = CAPTIVE_RESISTANCE_MAX
	feral.captive_missed_rations = 0
	feral.faction_id = -3
	feral.hp = 5.0
	feral.wounded_timer = SUBDUED_BLEEDOUT_SEC
	feral.velocity = Vector3.ZERO
	feral._knockback_vel = Vector3.ZERO
	feral._stagger_remaining = 0.0
	feral._pinned_remaining = 0.0
	feral.clear_combat_target()
	feral._rebuild_visual()
	feral._update_hp_bar()
	_popup(feral as Node3D, "SUBDUED!", Color(0.98, 0.78, 0.28), 1.25)
	if state != null:
		state.push_log("Subdued feral %s! Press [E] near them to carry them to a Healing Shack (%.0fs)." % [str(feral.unit_name), SUBDUED_BLEEDOUT_SEC], "success")


static func deliver_to_shack(state: Node, feral: Node, shack: Node3D = null) -> Dictionary:
	if state == null or not is_subdued_feral(feral):
		return {"ok": false, "reason": "not_subdued"}
	if opening_blocks_recruiting(state):
		return {"ok": false, "reason": "opening"}
	var target_shack: Node3D = shack if is_instance_valid(shack) else find_free_shack(state, (feral as Node3D).global_position)
	if target_shack == null:
		var any_shacks: Array = state.get_faction_buildings(0, "SHAMAN_SHACK", true)
		if any_shacks.is_empty():
			if feral.has_method("apply_field_aid") and feral.apply_field_aid():
				feral.play_voice("voice_interact")
				state.push_log("Stabilized subdued %s (+20s). Build a Healing Shack ([B]) to house them as a captive!" % str(feral.unit_name), "warning")
			else:
				state.push_log("Build a Healing Shack ([B]) first to house captive %s!" % str(feral.unit_name), "warning")
			return {"ok": false, "reason": "no_shack"}
		state.push_log("All Healing Shack captive beds are full (%d per shack). Build another shack or recruit/release a captive." % CAPTIVE_SLOTS_PER_SHACK, "warning")
		return {"ok": false, "reason": "beds_full"}

	var slot_idx: int = captives_at_shack(state, target_shack).size()
	var angle: float = 0.9 + float(slot_idx) * 2.1
	var spot: Vector3 = target_shack.global_position + Vector3(cos(angle) * 1.45, 0.0, sin(angle) * 1.45)
	spot = state.ground_for_overhaul(spot)

	WildBands.detach(state, feral, "captured")
	feral.feral_state = "captive"
	feral.faction_id = -3
	feral.original_faction_id = -1
	feral.downed_by_faction = -3
	feral.is_wounded = true
	feral.is_healing_in_shack = true
	feral.being_rescued = true
	feral._rescue_shaman = null
	feral._rescue_lease_timer = 0.0
	feral.wounded_timer = SUBDUED_BLEEDOUT_SEC
	feral.captive_shack_pos = target_shack.global_position
	feral.captive_resistance = CAPTIVE_RESISTANCE_MAX
	feral.captive_missed_rations = 0
	feral.food_offer_cd = 0.0
	feral.global_position = spot
	feral.hold_position = spot
	feral.velocity = Vector3.ZERO
	state.spatial_index.update_unit(feral)
	feral._rebuild_visual()
	feral._update_hp_bar()
	feral.play_voice("voice_interact")
	_popup(feral as Node3D, "CAPTIVE (100% Resist)", Color(0.55, 0.88, 1.0), 1.1)
	state.push_log("Carried %s to the Healing Shack. Heal and feed them ([E] or daily rations) until resistance hits 0%%." % str(feral.unit_name), "success")
	state.resources_changed.emit(0)
	return {"ok": true, "reason": "delivered"}


static func feed_captive(state: Node, captive: Node) -> Dictionary:
	if state == null or not is_captive(captive):
		return {"ok": false, "joined": false, "reason": "not_captive"}
	if state.get_faction_units(0, true).size() >= state.get_max_population_cap(0):
		state.push_log("Population cap reached. Cannot recruit more tribesfolk.", "warning")
		return {"ok": false, "joined": false, "reason": "pop_cap"}
	if float(captive.food_offer_cd) > 0.0:
		state.push_log("%s was fed recently (wait %.0fs)." % [str(captive.unit_name), ceilf(float(captive.food_offer_cd))], "info")
		return {"ok": false, "joined": false, "reason": "cooldown"}
	if not state.spend_resources(0, {"food": CAPTIVE_FEED_COST}):
		state.push_log("Need %.0f Food to feed captive %s." % [CAPTIVE_FEED_COST, str(captive.unit_name)], "warning")
		return {"ok": false, "joined": false, "reason": "no_food"}

	var fully_healed: bool = float(captive.hp) >= float(captive.max_hp) * 0.99 and captive.combat_wounds.is_empty()
	var drop: float = CAPTIVE_FEED_DROP_HEALED if fully_healed else CAPTIVE_FEED_DROP_WOUNDED
	captive.captive_resistance = maxf(0.0, float(captive.captive_resistance) - drop)
	captive.captive_missed_rations = 0
	captive.food_offer_cd = CAPTIVE_FEED_COOLDOWN
	captive.heal(15.0)
	captive.play_voice("voice_interact")

	if float(captive.captive_resistance) <= 0.0:
		_complete_join(state, captive, CAPTIVE_RECRUIT_XP, "Feral recruitment", "recovered at the Healing Shack and agreed to join your tribe!")
		return {"ok": true, "joined": true, "reason": "joined"}

	_popup(captive as Node3D, "Resistance: %d%%" % int(roundf(float(captive.captive_resistance))), Color(0.55, 0.95, 0.72), 1.05)
	state.push_log("Fed captive %s (Resistance %d%%)." % [str(captive.unit_name), int(roundf(float(captive.captive_resistance)))], "info")
	state.resources_changed.emit(0)
	return {"ok": true, "joined": false, "reason": "fed"}


static func apply_daily_captive_upkeep(state: Node) -> void:
	var captives: Array = get_captives(state)
	if captives.is_empty():
		return
	captives.sort_custom(func(a: Node, b: Node) -> bool: return int(a.unit_id) < int(b.unit_id))
	var fed_count := 0
	var starved_count := 0
	for c in captives:
		if not is_captive(c):
			continue
		if state.spend_resources(0, {"food": CAPTIVE_DAILY_FOOD}):
			fed_count += 1
			c.captive_missed_rations = 0
			var fully_healed: bool = float(c.hp) >= float(c.max_hp) * 0.99 and c.combat_wounds.is_empty()
			var drop: float = CAPTIVE_DAILY_DROP_HEALED if fully_healed else CAPTIVE_DAILY_DROP_WOUNDED
			c.captive_resistance = maxf(0.0, float(c.captive_resistance) - drop)
			if float(c.captive_resistance) <= 0.0:
				_complete_join(state, c, CAPTIVE_RECRUIT_XP, "Feral recruitment", "grew to trust your tribe and joined as a full member!")
		else:
			starved_count += 1
			c.captive_missed_rations = mini(CAPTIVE_MAX_MISSED_RATIONS, int(c.captive_missed_rations) + 1)
			c.captive_resistance = minf(CAPTIVE_RESISTANCE_MAX, float(c.captive_resistance) + CAPTIVE_STARVE_RESIST_GAIN)
			if int(c.captive_missed_rations) >= CAPTIVE_MAX_MISSED_RATIONS:
				release_captive(state, c, "starved")
	if starved_count > 0:
		state.push_log("Captive rations short: %d fed, %d went hungry." % [fed_count, starved_count], "warning")
	elif fed_count > 0:
		state.push_log("Captive rations used %.0f Food (%d captive%s tended)." % [float(fed_count) * CAPTIVE_DAILY_FOOD, fed_count, "" if fed_count == 1 else "s"], "info")
	state.resources_changed.emit(0)


static func release_captive(state: Node, captive: Node, reason: String = "released") -> bool:
	if state == null or not is_captive(captive):
		return false
	var shack_pos: Vector3 = captive.captive_shack_pos
	var escape_dir := Vector3(1.0, 0.0, 0.6).normalized()
	if shack_pos != Vector3.ZERO and state.factions.has(0):
		var camp_pos: Vector3 = state.factions[0].get("camp_position", Vector3.ZERO)
		var away := shack_pos - camp_pos
		away.y = 0.0
		if away.length_squared() > 0.25:
			escape_dir = away.normalized()
	var target_pos: Vector3 = state.ground_for_overhaul((captive as Node3D).global_position + escape_dir * 6.5)

	captive.feral_state = "roaming"
	captive.captive_shack_pos = Vector3.ZERO
	captive.captive_resistance = 0.0
	captive.captive_missed_rations = 0
	captive.food_offer_cd = 0.0
	captive.is_wounded = false
	captive.is_healing_in_shack = false
	captive.being_rescued = false
	captive.downed_by_faction = -3
	captive.original_faction_id = -1
	captive.faction_id = -1
	captive.hp = maxf(float(captive.hp), float(captive.max_hp) * 0.65)
	captive.global_position = target_pos
	captive.hold_position = target_pos
	state.spatial_index.update_unit(captive)
	captive._rebuild_visual()
	captive._update_hp_bar()
	match reason:
		"starved":
			state.push_log("Starved captive %s broke loose and returned to the wilds!" % str(captive.unit_name), "warning")
		"shack_destroyed":
			state.push_log("Captive %s slipped back into the wilds when the Healing Shack fell." % str(captive.unit_name), "warning")
		_:
			state.push_log("Released captive %s back into the wilds." % str(captive.unit_name), "info")
	state.resources_changed.emit(0)
	return true


static func on_shack_destroyed(state: Node, shack: Node3D) -> void:
	if state == null or not is_instance_valid(shack):
		return
	var affected: Array = captives_at_shack(state, shack)
	for c in affected:
		# Find another constructed shack with free capacity
		var alt: Node3D = null
		var best_d2 := INF
		for b in state.get_faction_buildings(0, "SHAMAN_SHACK", true):
			if b == shack or not is_instance_valid(b) or b.get("is_destroyed") == true:
				continue
			var b3d := b as Node3D
			if b3d == null or captives_at_shack(state, b3d).size() >= CAPTIVE_SLOTS_PER_SHACK:
				continue
			var d2 := (c as Node3D).global_position.distance_squared_to(b3d.global_position)
			if d2 < best_d2:
				best_d2 = d2
				alt = b3d
		if alt != null:
			var spot: Vector3 = state.ground_for_overhaul(alt.global_position + Vector3(1.4, 0.0, 1.0))
			c.captive_shack_pos = alt.global_position
			c.global_position = spot
			c.hold_position = spot
			state.spatial_index.update_unit(c)
			state.push_log("Moved captive %s to another Healing Shack." % str(c.unit_name), "info")
		else:
			release_captive(state, c, "shack_destroyed")


static func _complete_join(state: Node, feral: Node, xp_amount: float, xp_source: String, log_suffix: String, voice_delay: float = 0.0) -> void:
	feral.feral_state = ""
	feral.captive_shack_pos = Vector3.ZERO
	feral.captive_resistance = 0.0
	feral.captive_missed_rations = 0
	feral.food_offer_cd = 0.0
	feral.food_offer_count = 0
	feral.downed_by_faction = -3
	feral.combat_wounds.clear()
	feral.convert_to_faction(0, false)
	feral.hp = feral.max_hp
	feral._update_hp_bar()
	ChieftainProfile.reply(feral, voice_delay)
	_popup(feral as Node3D, "JOINED TRIBE!", Color(1.0, 0.90, 0.35), 1.3)
	if is_instance_valid(state.world_node) and not str(feral.get("cave_kin_id")).is_empty():
		var expedition: Node = state.world_node.get("cave_expedition")
		if is_instance_valid(expedition):
			expedition.record_cave_kin_recruitment(feral)
	state.award_xp(0, xp_amount, xp_source)
	state.push_log("%s %s" % [str(feral.unit_name), log_suffix], "success")
	AwakeningGuide.advance(state)
	if is_instance_valid(state.hud_controller):
		state.hud_controller.refresh_awakening_guide()
	state.resources_changed.emit(0)
