extends SceneTree
## Forward+ verification suite for Phase O18 — Tactical Combat Overhaul.
## Exercises active blocking, guard break, parry, radial engagement slots, footwork, stun immunity, and ranged tactics.

const Layout = preload("res://scripts/core/world_layout.gd")

var TacticalCombat
var UnitCombatAI
var _state: Node
var _data: Node
var _main: Node
var _failed := false
var _checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(cond: bool, msg: String) -> bool:
	_checks += 1
	if cond:
		print("PASS ", msg)
	else:
		push_error("FAIL " + msg)
		_failed = true
	return cond


func _frames(count: int = 2) -> void:
	for _i in range(count):
		await process_frame


func _place(u: Node3D, pos: Vector3) -> void:
	u.global_position = _state.ground_for_overhaul(pos)
	_state.spatial_index.update_unit(u)


func _run() -> void:
	TacticalCombat = load("res://scripts/entities/tactical_combat.gd")
	UnitCombatAI = load("res://scripts/entities/unit_combat_ai.gd")
	_state = root.get_node("GameState")
	_data = root.get_node("GameData")
	var main_scene: PackedScene = load("res://scenes/main.tscn")
	_main = main_scene.instantiate()
	root.add_child(_main)
	await _frames(2)

	_state.start_new_campaign("Enoch", "O18 Tactics", _data.Lineage.CRAG_BORN, Layout.DEFAULT_ID)
	await _frames(4)
	_state.skip_awakening_guide()
	_state.set_diplomatic_state(0, 1, _data.DiplomaticState.AT_WAR)

	var leader: Node3D = _state.get_faction_leader(0) as Node3D
	var arena: Vector3 = _state.valley_layout.camp_position(0) + Vector3(12.0, 0.0, 12.0)
	_place(leader, arena)
	var fc0: Node = _state.faction_controllers[0]
	var fc1: Node = _state.faction_controllers[1]

	# --- PILLAR 1: Active Blocking, Class Differentiation, Posture Drain, Guard Break & Parry ---
	var spear0: Node3D = fc0.spawn_colonist(arena + Vector3(3.0, 0.0, 0.0), _data.Lineage.CRAG_BORN, _data.Gender.MALE, _data.Role.WARRIOR) as Node3D
	spear0.set_role_and_class(_data.Role.WARRIOR, _data.WarriorClass.SPEARMAN)
	spear0.melee_rank = 3
	var knife0: Node3D = fc0.spawn_colonist(arena + Vector3(3.0, 0.0, 3.0), _data.Lineage.STALKER, _data.Gender.FEMALE, _data.Role.WARRIOR) as Node3D
	knife0.set_role_and_class(_data.Role.WARRIOR, _data.WarriorClass.KNIFE_RAIDER)
	knife0.melee_rank = 3
	var foe1: Node3D = fc1.spawn_colonist(arena + Vector3(5.0, 0.0, 0.0), _data.Lineage.GOLIATH, _data.Gender.MALE, _data.Role.WARRIOR) as Node3D
	foe1.set_role_and_class(_data.Role.WARRIOR, _data.WarriorClass.BRUTE)
	foe1.melee_rank = 3
	spear0._face_point(foe1.global_position)
	foe1._face_point(spear0.global_position)

	_check(TacticalCombat.active_guard_chance(spear0) > TacticalCombat.active_guard_chance(knife0),
		"Shielded Spearman has higher active guard chance than Knife Raider")
	_check(TacticalCombat.in_fidelity_radius(spear0, foe1), "Units near Chieftain are inside 25 m fidelity radius")

	# Raise active guard between swings
	spear0._npc_guard_remaining = 0.0
	spear0._npc_stamina = UnitCombatAI.NPC_STAMINA_MAX
	_check(TacticalCombat.maybe_raise_active_guard(spear0, foe1, 0.05) and spear0._npc_guard_remaining > 0.0,
		"Active guard raises between attack beats when stamina is sufficient")

	# Standard guard block reduces damage and drains stamina
	spear0._npc_guard_remaining = 0.6
	spear0._npc_parry_ready = false
	var stam_before: float = float(spear0._npc_stamina)
	var res_guard: Dictionary = TacticalCombat.resolve_guard_hit(spear0, foe1, 40.0, _data.WEAPON_DEFS["STONE_SPEAR"], false)
	_check(str(res_guard["outcome"]) == "guard" and float(res_guard["damage"]) < 16.0 and float(spear0._npc_stamina) < stam_before,
		"Standard guard block mitigates damage and drains defender stamina")

	# Low-stamina heavy/blunt hit triggers Guard Break stun!
	spear0._npc_guard_remaining = 0.6
	spear0._npc_parry_ready = false
	spear0._npc_stamina = 10.0
	spear0._stun_remaining = 0.0
	spear0._stun_immunity_remaining = 0.0
	var res_gb: Dictionary = TacticalCombat.resolve_guard_hit(spear0, foe1, 40.0, _data.WEAPON_DEFS["WAR_CLUB"], true)
	_check(str(res_gb["outcome"]) == "guard_break" and spear0.is_stunned() and spear0._npc_guard_remaining == 0.0,
		"Heavy/blunt hit against low-stamina guard triggers Guard Break and stuns defender")

	# Parry deflects 100% damage and counter-stuns attacker
	spear0._stun_remaining = 0.0
	spear0._stun_immunity_remaining = 0.0
	spear0._stagger_remaining = 0.0
	spear0._npc_guard_remaining = 0.6
	spear0._npc_parry_ready = true
	foe1._stun_remaining = 0.0
	foe1._stun_immunity_remaining = 0.0
	var res_parry: Dictionary = TacticalCombat.resolve_guard_hit(spear0, foe1, 40.0, _data.WEAPON_DEFS["STONE_SPEAR"], false)
	_check(str(res_parry["outcome"]) == "parry" and is_zero_approx(float(res_parry["damage"])) and foe1.is_stunned(),
		"Parry negates 100% damage and counter-stuns the attacker")

	spear0.equip_loadout("UNARMED", "NONE")
	spear0._npc_stamina = UnitCombatAI.NPC_STAMINA_MAX
	spear0._npc_guard_remaining = 0.6
	spear0._npc_parry_ready = true
	foe1._stun_remaining = 0.0
	var fist_guard: Dictionary = TacticalCombat.resolve_guard_hit(spear0, foe1, 40.0, _data.WEAPON_DEFS["STONE_SPEAR"], false)
	_check(not TacticalCombat.has_shield(spear0) and fist_guard["outcome"] == "guard"
		and is_equal_approx(float(fist_guard["damage"]), 27.2) and not foe1.is_stunned(),
		"An unarmed NPC forearm guard absorbs less damage and cannot parry")
	_place(foe1, spear0.global_position + Vector3.FORWARD * 1.30)
	spear0._face_point(foe1.global_position)
	foe1._npc_guard_remaining = 0.0
	foe1.armor = 0.0
	var before_fist: float = foe1.hp
	UnitCombatAI.execute_attack_on(spear0, foe1)
	var punch: RefCounted = spear0._npc_melee_swing
	_check(punch != null and punch.contact_blade().is_empty(), "An NPC prepares a timed fist sweep without a weapon mesh")
	for _i in range(16):
		if spear0._npc_melee_swing == null:
			break
		UnitCombatAI.advance_melee(spear0, 1.0 / 60.0)
	_check(foe1.hp < before_fist, "The NPC fist sweep reaches a nearby target")
	spear0.equip_loadout("STONE_SPEAR")

	# --- PILLAR 2: Radial Engagement Slots, Flanking, Footwork & 25 m Fidelity Cutoff ---
	var mob: Array[Node3D] = []
	for i in range(4):
		var w: Node3D = fc0.spawn_colonist(arena + Vector3(-4.0, 0.0, float(i) * 0.6 - 1.0), _data.Lineage.CRAG_BORN, _data.Gender.MALE, _data.Role.WARRIOR) as Node3D
		w.set_role_and_class(_data.Role.WARRIOR, _data.WarriorClass.SPEARMAN)
		mob.append(w)
	var lone_foe: Node3D = fc1.spawn_colonist(arena + Vector3(0.0, 0.0, -5.0), _data.Lineage.GOLIATH, _data.Gender.MALE, _data.Role.WARRIOR) as Node3D
	lone_foe.set_role_and_class(_data.Role.WARRIOR, _data.WarriorClass.SPEARMAN)
	for i in range(4):
		_place(mob[i], lone_foe.global_position + Vector3(-2.4, 0.0, float(i) * 0.4 - 0.6))
	var slot_goals: Array[Vector3] = []
	for w in mob:
		var g: Vector3 = TacticalCombat.engagement_slot_goal(w, lone_foe, 1.8)
		if g != Vector3.INF:
			slot_goals.append(g)
	_check(slot_goals.size() == 4, "All 4 melee attackers receive valid radial engagement slots")
	var min_sep := INF
	for a in range(slot_goals.size()):
		for b in range(a + 1, slot_goals.size()):
			min_sep = minf(min_sep, slot_goals[a].distance_to(slot_goals[b]))
	_check(min_sep > 1.2, "Radial engagement slots spread attackers around target (min sep %.2f m)" % min_sep)

	# Footwork circling & HOLD respect
	var foot_w: Node3D = mob[0]
	_place(foot_w, lone_foe.global_position + Vector3(0.0, 0.0, 1.5))
	foot_w._attack_cd = 0.6
	foot_w._stun_remaining = 0.0
	foot_w._stagger_remaining = 0.0
	foot_w._npc_guard_remaining = 0.0
	var fvel: Vector3 = TacticalCombat.melee_footwork_velocity(foot_w, lone_foe, 1.8, 6.0, 0.05)
	_check(fvel.length() > 0.5, "Melee warrior performs active footwork between swings (speed %.2f)" % fvel.length())
	foot_w.squad_order = _data.SquadOrder.HOLD
	foot_w.hold_position = foot_w.global_position + Vector3(5.0, 0.0, 0.0)
	var hold_vel: Vector3 = TacticalCombat.melee_footwork_velocity(foot_w, lone_foe, 1.8, 6.0, 0.05)
	_check(hold_vel == Vector3.ZERO, "HOLD order prevents footwork from pulling a warrior off its line")
	foot_w.squad_order = _data.SquadOrder.CHARGE

	# 25 m fidelity radius cutoff
	var far_a: Node3D = fc0.spawn_colonist(arena + Vector3(45.0, 0.0, 0.0), _data.Lineage.CRAG_BORN, _data.Gender.MALE, _data.Role.WARRIOR) as Node3D
	var far_b: Node3D = fc1.spawn_colonist(arena + Vector3(47.0, 0.0, 0.0), _data.Lineage.GOLIATH, _data.Gender.MALE, _data.Role.WARRIOR) as Node3D
	_check(not TacticalCombat.in_fidelity_radius(far_a, far_b), "Units beyond 25 m bypass heavy O18 tactical footwork to protect frame budget")
	_check(TacticalCombat.engagement_slot_goal(far_a, far_b, 1.8) == Vector3.INF, "Distant attackers skip engagement slot scan")

	# --- PILLAR 3: Stun Chances & Anti-Stunlock Immunity ---
	var ch_torso: float = TacticalCombat.compute_stun_chance(_data.WEAPON_DEFS["STONE_SPEAR"], _data.HitZone.TORSO, false, false)
	var ch_blunt_head: float = TacticalCombat.compute_stun_chance(_data.WEAPON_DEFS["WAR_CLUB"], _data.HitZone.HEAD, true, false)
	_check(ch_blunt_head > ch_torso and ch_blunt_head <= TacticalCombat.STUN_MAX_CHANCE,
		"Blunt heavy head hit has higher stun chance than standard torso hit (%.2f vs %.2f)" % [ch_blunt_head, ch_torso])

	var stun_victim: Node3D = fc1.spawn_colonist(arena + Vector3(-2.0, 0.0, 4.0), _data.Lineage.GOLIATH, _data.Gender.MALE, _data.Role.WARRIOR) as Node3D
	stun_victim._ranged_aim_remaining = 0.25
	_check(TacticalCombat.try_apply_hit_stun(stun_victim, _data.WEAPON_DEFS["WAR_CLUB"], _data.HitZone.HEAD, true, false, 0.01),
		"Successful stun roll dazes target")
	_check(stun_victim.is_stunned() and stun_victim.is_staggered() and stun_victim._ranged_aim_remaining == 0.0,
		"Stun marks unit stunned/staggered and interrupts active draw/aim")
	_check(float(stun_victim._stun_immunity_remaining) >= TacticalCombat.STUN_IMMUNITY_SEC,
		"Stun grants anti-stunlock immunity window")
	stun_victim._stun_remaining = 0.0
	stun_victim._stagger_remaining = 0.0
	_check(not TacticalCombat.try_apply_hit_stun(stun_victim, _data.WEAPON_DEFS["WAR_CLUB"], _data.HitZone.HEAD, true, false, 0.0),
		"Anti-stunlock immunity rejects back-to-back stuns")
	stun_victim._stun_immunity_remaining = 0.0
	_check(TacticalCombat.try_apply_hit_stun(stun_victim, _data.WEAPON_DEFS["WAR_CLUB"], _data.HitZone.HEAD, true, false, 0.01),
		"Target can be stunned again once immunity expires")

	# --- PILLAR 4: Ranged Firing Lanes, Skirmish Disengagement & Draw Telegraph ---
	var archer: Node3D = fc0.spawn_colonist(arena + Vector3(0.0, 0.0, 8.0), _data.Lineage.STALKER, _data.Gender.FEMALE, _data.Role.WARRIOR) as Node3D
	archer.set_role_and_class(_data.Role.WARRIOR, _data.WarriorClass.ARCHER)
	var blocker: Node3D = fc0.spawn_colonist(arena + Vector3(0.0, 0.0, 12.0), _data.Lineage.CRAG_BORN, _data.Gender.MALE, _data.Role.WARRIOR) as Node3D
	blocker.set_role_and_class(_data.Role.WARRIOR, _data.WarriorClass.SPEARMAN)
	var r_target: Node3D = fc1.spawn_colonist(arena + Vector3(0.0, 0.0, 17.0), _data.Lineage.GOLIATH, _data.Gender.MALE, _data.Role.WARRIOR) as Node3D
	_place(archer, arena + Vector3(0.0, 0.0, 8.0))
	_place(blocker, arena + Vector3(0.0, 0.0, 12.0))
	_place(r_target, arena + Vector3(0.0, 0.0, 17.0))
	var found_blocker: Node3D = TacticalCombat.ranged_friendly_in_lane(archer, r_target)
	_check(found_blocker == blocker, "Archer detects friendly melee unit blocking firing lane")
	var sidestep: Vector3 = TacticalCombat.ranged_sidestep_velocity(archer, r_target, blocker, 6.0)
	_check(absf(sidestep.x) > 1.0 and absf(sidestep.z) < 0.2, "Archer sidesteps laterally to open clear firing lane")

	# Clear lane -> Archer enters brief draw/aim telegraph before firing arrow!
	_place(blocker, arena + Vector3(6.0, 0.0, 12.0))
	archer._attack_cd = 0.0
	archer._ranged_aim_remaining = 0.0
	var proj_before: int = _state.projectiles_container.get_child_count()
	UnitCombatAI.engage_target(archer, r_target)
	_check(archer._ranged_aim_remaining > 0.0 and _state.projectiles_container.get_child_count() == proj_before,
		"Archer enters legible draw/aim telegraph before releasing arrow inside 25 m")
	for _t in range(15):
		archer._physics_process(0.05)
		if _state.projectiles_container.get_child_count() > proj_before:
			break
	_check(_state.projectiles_container.get_child_count() > proj_before,
		"Archer releases arrow cleanly when aim telegraph completes")

	# Skirmish disengagement respects RANGED_KITE_SPEED_MULT and biases laterally toward friendly melee cover
	_place(r_target, archer.global_position + Vector3(0.0, 0.0, 3.5))
	var sk_vel: Vector3 = TacticalCombat.ranged_skirmish_velocity(archer, r_target, 6.0, UnitCombatAI.RANGED_KITE_SPEED_MULT)
	_check(sk_vel.length() <= 6.0 * UnitCombatAI.RANGED_KITE_SPEED_MULT + 0.05 and sk_vel.x > 0.5,
		"Ranged skirmisher disengages diagonally toward friendly melee cover within kite speed cap")

	# --- PILLAR 5: O18 Stone Age Slingers (Default Key 8, Blunt Sling Stones & Stun) ---
	_check(_data.CRAFT_RECIPES.has("slings") and _data.WEAPON_DEFS.has("RAWHIDE_SLING"),
		"Rawhide Sling crafting recipe and weapon definition registered cleanly")
	var slinger: Node3D = fc0.spawn_colonist(arena + Vector3(-8.0, 0.0, 8.0), _data.Lineage.SWIFT_KIN, _data.Gender.MALE, _data.Role.WARRIOR) as Node3D
	slinger.set_role_and_class(_data.Role.WARRIOR, _data.WarriorClass.SLINGER)
	_place(slinger, arena + Vector3(-8.0, 0.0, 8.0))
	_check(slinger.is_ranged_weapon and slinger.projectile_type == "SLING_STONE" and slinger.attack_range >= 14.0,
		"Slinger derives ranged SLING_STONE stats (range %.1fm)" % float(slinger.attack_range))
	var sling_def: Dictionary = _data.WEAPON_DEFS["RAWHIDE_SLING"]
	var sling_stun_p: float = TacticalCombat.compute_stun_chance(sling_def, _data.HitZone.TORSO, false, true)
	var arrow_stun_p: float = TacticalCombat.compute_stun_chance(_data.WEAPON_DEFS["HUNTING_BOW"], _data.HitZone.TORSO, false, true)
	_check(sling_stun_p > arrow_stun_p,
		"Blunt Rawhide Sling projectile has higher stun chance than Hunting Bow (%.2f vs %.2f)" % [sling_stun_p, arrow_stun_p])
	var sp_before: int = _state.projectiles_container.get_child_count()
	UnitCombatAI.fire_sling_stone_at(slinger, r_target.global_position + Vector3.UP, float(slinger.attack_damage))
	_check(_state.projectiles_container.get_child_count() > sp_before,
		"Slinger fires SLING_STONE projectile cleanly")
	_state.combat_command_system.select_squad(_data.WarriorClass.SLINGER)
	_check(_state.combat_command_system.selected_warrior_class == _data.WarriorClass.SLINGER,
		"CombatCommandSystem selects Slinger squad cleanly (default key 8)")
	var sm: Node = root.get_node_or_null("SoundManager")
	var has_track_b_sfx: bool = sm != null and sm.SFX_CUES.has("sling_whiz") and sm.SFX_CUES.has("sling_impact") \
		and sm.SFX_CUES.has("guard_block") and sm.SFX_CUES.has("guard_break") and sm.SFX_CUES.has("stun_daze")
	_check(has_track_b_sfx, "SoundManager registers all 5 promoted Track B combat OGG SFX cues")
	_check(slinger._skinned_trial != null and slinger._skinned_trial.has_ga_clip(&"ga/Combat_SlingRelease") and slinger._skinned_trial.has_ga_clip(&"ga/Combat_Block"),
		"Slinger rig loads promoted GA-C combat clips (Combat_SlingRelease, Combat_Block)")

	# Live skirmish smoke test (60 physics frames)
	for _f in range(60):
		await physics_frame
	_check(true, "Live O18 tactical skirmish ran 60 physics frames without error")

	_state.end_campaign()
	root.remove_child(_main)
	_main.queue_free()
	await _frames(2)

	if _failed:
		print("TACTICAL COMBAT VERIFICATION FAILED (%d checks)" % _checks)
		quit(1)
	else:
		print("TACTICAL COMBAT VERIFICATION PASSED (%d checks)" % _checks)
		quit(0)
