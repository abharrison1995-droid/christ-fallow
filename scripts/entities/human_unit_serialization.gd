extends RefCounted
## Version 5 snapshot data for HumanUnit.

const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const UnitAIRoutines = preload("res://scripts/entities/unit_ai_routines.gd")


static func restore_snapshot(unit: CharacterBody3D, snapshot: Dictionary) -> void:
	unit._clear_crop_job()
	unit._clear_fishing_job()
	unit._clear_gather_job()
	unit._work_activity = UnitAIRoutines.WorkActivity.IDLE
	unit.setup(snapshot)
	var party = preload("res://scripts/core/personal_party_review.gd")
	party.clear(unit)
	if party.enabled() and int(snapshot.get("personal_party_order", 0)) > 0:
		unit.personal_party_order = int(snapshot.personal_party_order)
		unit.personal_party_returning = snapshot.get("personal_party_returning") == true
		unit.set_meta("party_id", "personal:%d" % unit.unit_id)
		unit.set_meta("personal_party_duty", true)
		if "--personal-party-orders-review" in OS.get_cmdline_user_args() and snapshot.get("party_combat_mode") == "DEFEND":
			unit.party_combat_mode = "DEFEND"
	if "--p2-diagnostic" in OS.get_cmdline_user_args() and not unit.named_companion_key.is_empty():
		print("P2 native restored ",unit.unit_name," order=",unit.personal_party_order," duty=",unit.has_meta("personal_party_duty"))
	unit._dusk_eaten_today = int(snapshot.get("dusk_eaten_today", -1))
	unit._night_morale_today = int(snapshot.get("night_morale_today", -1))
	unit._leader_blessing_cd = maxf(0.0, float(snapshot.get("leader_blessing_cd", 0.0)))
	unit._buff_timer = maxf(0.0, float(snapshot.get("buff_timer", 0.0)))
	if unit._buff_timer > 0.0:
		unit._buff_speed_mult = maxf(0.1, float(snapshot.get("buff_speed_mult", 1.0)))
		unit._buff_armor_bonus = float(snapshot.get("buff_armor_bonus", 0.0))
	else:
		unit._buff_speed_mult = 1.0
		unit._buff_armor_bonus = 0.0
	unit._carry_type = str(snapshot.get("carry_type", ""))
	unit._carry_amount = maxf(0.0, float(snapshot.get("carry_amount", 0.0)))
	if unit._carry_type.is_empty():
		unit._carry_amount = 0.0
	# A load restored in the arms is already held: no PickUpBundle after a load.
	unit._load_in_arms = unit._carry_amount > 0.0
	var field_aid: Variant = snapshot.get("field_aid_applied", false)
	unit._field_aid_applied = field_aid != null and bool(field_aid)
	unit.assigned_outpost_id = str(snapshot.get("assigned_outpost_id", ""))
	var porter_returning: Variant = snapshot.get("porter_returning", false)
	unit._porter_returning = porter_returning != null and bool(porter_returning)
	unit._porter_cargo.clear()
	var saved_cargo: Variant = snapshot.get("porter_cargo", {})
	if typeof(saved_cargo) == TYPE_DICTIONARY:
		for rk in (saved_cargo as Dictionary):
			var amt := maxf(0.0, float((saved_cargo as Dictionary)[rk]))
			if amt > 0.0:
				unit._porter_cargo[str(rk)] = amt
	if unit._porter_cargo.is_empty():
		unit._porter_returning = false
	unit.travel_group_id = int(snapshot.get("travel_group_id", -1))
	unit.travel_target = snapshot.get("travel_target", Vector3.ZERO)
	unit.bonded_mount_id = int(snapshot.get("bonded_mount_id", 0))
	unit.riding_drill = float(snapshot.get("riding_drill", 0.0))
	unit.scout_task = (snapshot.get("scout_task", {}) as Dictionary).duplicate()
	unit.hunger = clampf(float(snapshot.get("hunger", 85.0)), 0.0, 100.0)
	unit.energy = clampf(float(snapshot.get("energy", 90.0)), 0.0, 100.0)
	unit.social = clampf(float(snapshot.get("social", 75.0)), 0.0, 100.0)
	unit.home_hut_pos = snapshot.get("home_hut_pos", Vector3.ZERO)
	unit.bed_slot_index = int(snapshot.get("bed_slot_index", -1))
	if snapshot.has("personality_traits") and typeof(snapshot["personality_traits"]) == TYPE_ARRAY:
		unit.personality_traits.clear()
		for tr in snapshot["personality_traits"]:
			unit.personality_traits.append(str(tr))
	if snapshot.has("personal_history") and typeof(snapshot["personal_history"]) == TYPE_ARRAY:
		unit.personal_history.clear()
		for h in snapshot["personal_history"]:
			unit.personal_history.append(str(h))
	unit.hp = clampf(float(snapshot["hp"]), 0.0, unit.max_hp)
	unit._update_hp_bar()


static func serialize(unit: CharacterBody3D) -> Dictionary:
	var saved_position := unit.global_position
	if is_instance_valid(unit.carried_by):
		saved_position = GameState.ground_for_overhaul(saved_position)
	var snapshot := {
		"unit_id": unit.unit_id,
		"unit_name": unit.unit_name,
		"cave_kin_id": unit.cave_kin_id,
		"faction_id": unit.faction_id,
		"gender": unit.gender,
		"lineage": unit.lineage,
		"role": unit.role,
		"warrior_class": unit.warrior_class,
		"is_leader": unit.is_leader,
		"is_player_controlled": unit.is_player_controlled,
		"is_caveman": unit.is_caveman,
		"archetype": unit.archetype,
		"is_child": unit.is_child,
		"growth_progress": unit.growth_progress,
		"hungry_days": unit.hungry_days,
		"original_faction_id": unit.original_faction_id,
		"base_hp_stat": unit.base_hp_stat,
		"base_melee_stat": unit.base_melee_stat,
		"base_ranged_stat": unit.base_ranged_stat,
		"melee_rank": unit.melee_rank,
		"ranged_rank": unit.ranged_rank,
		"training_xp": unit.training_xp,
		"morale": unit.morale,
		"is_revolting": unit.is_revolting,
		"is_wounded": unit.is_wounded,
		"downed_by_faction": unit.downed_by_faction,
		"is_healing_in_shack": unit.is_healing_in_shack,
		"being_rescued": unit.being_rescued,
		"wounded_timer": unit.wounded_timer,
		"arena_recovery_remaining": unit.arena_recovery_remaining,
		"combat_wounds": unit.combat_wounds.duplicate(),
		"is_arena_champion": unit.is_arena_champion,
		"is_arena_combatant": unit.is_arena_combatant,
		"field_aid_applied": unit._field_aid_applied,
		"has_equipped_weapon": unit.has_equipped_weapon,
		"weapon_tier": unit.weapon_tier,
		"has_armor": unit.has_armor,
		"equipped_weapon_id": unit.equipped_weapon_id,
		"equipped_armor_id": unit.equipped_armor_id,
		"equipped_offhand_id": unit.equipped_offhand_id,
		"equipped_head_id": unit.equipped_head_id,
		"equipped_legs_id": unit.equipped_legs_id,
		"equipped_feet_id": unit.equipped_feet_id,
		"gear_upgrade_tier": unit.gear_upgrade_tier,
		"hp": unit.hp,
		"commander_slot": unit.commander_slot,
		"squad_order": unit.squad_order,
		"hold_position": CampaignSave.pack_position(unit.hold_position),
		"fire_at_will": unit.fire_at_will,
		"is_raiding": unit.is_raiding,
		"raid_target_pos": CampaignSave.pack_position(unit.raid_target_pos),
		"dusk_eaten_today": unit._dusk_eaten_today,
		"night_morale_today": unit._night_morale_today,
		"leader_blessing_cd": unit._leader_blessing_cd,
		"buff_timer": unit._buff_timer,
		"buff_speed_mult": unit._buff_speed_mult,
		"buff_armor_bonus": unit._buff_armor_bonus,
		"carry_type": unit._carry_type,
		"carry_amount": unit._carry_amount,
		"assigned_outpost_id": unit.assigned_outpost_id,
		"porter_cargo": unit._porter_cargo.duplicate(true),
		"porter_returning": unit._porter_returning,
		"travel_group_id": unit.travel_group_id,
		"travel_target": CampaignSave.pack_position(unit.travel_target),
		"recruit_perks_mult": unit._recruit_perks_mult,
		"pos": CampaignSave.pack_position(saved_position),
	}
	if unit.bonded_mount_id > 0:
		snapshot["bonded_mount_id"] = unit.bonded_mount_id
		snapshot["riding_drill"] = unit.riding_drill
	if not unit.scout_task.is_empty():
		var task: Dictionary = unit.scout_task.duplicate()
		task["target"] = CampaignSave.pack_position(task["target"])
		task["home"] = CampaignSave.pack_position(task["home"])
		snapshot["scout_task"] = task
	if not unit.band_id.is_empty():
		snapshot["band_id"] = unit.band_id
	if not unit.feral_state.is_empty():
		snapshot["feral_state"] = unit.feral_state
		if unit.food_offer_cd > 0.0:
			snapshot["food_offer_cd"] = unit.food_offer_cd
		if unit.food_offer_count > 0:
			snapshot["food_offer_count"] = unit.food_offer_count
		if unit.feral_state == "captive":
			snapshot["captive_shack_pos"] = CampaignSave.pack_position(unit.captive_shack_pos)
			snapshot["captive_resistance"] = unit.captive_resistance
			snapshot["captive_missed_rations"] = unit.captive_missed_rations
		elif unit.feral_state == "subdued":
			snapshot["captive_resistance"] = unit.captive_resistance
	if not is_equal_approx(unit.hunger, 85.0):
		snapshot["hunger"] = snappedf(unit.hunger, 0.1)
	if not is_equal_approx(unit.energy, 90.0):
		snapshot["energy"] = snappedf(unit.energy, 0.1)
	if not is_equal_approx(unit.social, 75.0):
		snapshot["social"] = snappedf(unit.social, 0.1)
	if unit.home_hut_pos != Vector3.ZERO and unit.bed_slot_index >= 0:
		snapshot["home_hut_pos"] = CampaignSave.pack_position(unit.home_hut_pos)
		snapshot["bed_slot_index"] = unit.bed_slot_index
	if not unit.personality_traits.is_empty():
		snapshot["personality_traits"] = unit.personality_traits.duplicate()
	if not unit.personal_history.is_empty():
		snapshot["personal_history"] = unit.personal_history.duplicate()
	snapshot["age_years"] = unit.age_years
	snapshot["life_stage"] = unit.life_stage
	if unit.is_shaman:
		snapshot["is_shaman"] = true
	snapshot["unit_level"] = unit.unit_level
	if unit.unit_xp > 0.0:
		snapshot["unit_xp"] = snappedf(unit.unit_xp, 0.1)
	if unit.partner_id > 0:
		snapshot["partner_id"] = unit.partner_id
	if not unit.parent_ids.is_empty():
		snapshot["parent_ids"] = unit.parent_ids.duplicate()
	if not unit.children_ids.is_empty():
		snapshot["children_ids"] = unit.children_ids.duplicate()
	if unit.household_id > 0:
		snapshot["household_id"] = unit.household_id
	if not unit.outfit_kit.is_empty():
		snapshot["outfit_kit"] = unit.outfit_kit
	if not unit.curated_outfit_id.is_empty():
		snapshot["curated_outfit_id"] = unit.curated_outfit_id
	if not unit.body_variant.is_empty():
		snapshot["body_variant"] = unit.body_variant
	if not unit.voice_id.is_empty():
		snapshot["voice_id"] = unit.voice_id
	if not unit.skin_tone.is_empty():
		snapshot["skin_tone"] = unit.skin_tone
	if not unit.face_preset.is_empty():
		snapshot["face_preset"] = unit.face_preset
	snapshot["appearance_seed"] = unit.appearance_seed
	if unit.named_companion_key in ["kou_ugh","barrius_of_ugh"]:
		snapshot["named_companion_key"] = unit.named_companion_key
	if preload("res://scripts/core/personal_party_review.gd").assigned(unit):
		snapshot["personal_party_order"] = unit.personal_party_order
		snapshot["personal_party_returning"] = unit.personal_party_returning
		if "--personal-party-orders-review" in OS.get_cmdline_user_args():
			snapshot["party_combat_mode"] = unit.party_combat_mode
	return snapshot
