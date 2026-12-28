extends RefCounted
## Combat and AI decision routines for tribesfolk, raiders, cavemen, rebels, and wanderers.

const Scaling = preload("res://scripts/core/enemy_scaling.gd")
const Armour = preload("res://scripts/entities/physical_armour.gd")
const Data = preload("res://scripts/core/game_data.gd")
const Layout = preload("res://scripts/core/world_layout.gd")
const UnitAIRoutines = preload("res://scripts/entities/unit_ai_routines.gd")
const CombatVFX = preload("res://scripts/core/combat_vfx.gd")
const BlessingEffects = preload("res://scripts/systems/blessing_effects.gd")
const Projectile3D = preload("res://scripts/entities/projectile_3d.gd")
const ArenaRules = preload("res://scripts/core/arena_rules.gd")
const NpcMeleeSwing = preload("res://scripts/entities/npc_melee_swing.gd")
const NpcDuelAI = preload("res://scripts/entities/npc_duel_ai.gd")
const MeleeApproach = preload("res://scripts/entities/melee_approach.gd")
const MountedSteering = preload("res://scripts/entities/mounted_steering.gd")
const MountedCombat = preload("res://scripts/entities/mounted_combat.gd")
const Flight = preload("res://scripts/entities/flight_controller.gd")
const GroundRiding = preload("res://scripts/entities/ground_riding.gd")
const FeralRecruitment = preload("res://scripts/core/feral_recruitment.gd")
const WildBands = preload("res://scripts/core/wild_bands.gd")
const WildActivity = preload("res://scripts/entities/wild_band_activity.gd")
const Boss = preload("res://scripts/core/boss_mechanics.gd")
const ChieftainCombat = preload("res://scripts/entities/chieftain_combat.gd")
const Mobility = preload("res://scripts/entities/combat_mobility.gd")
const ProjectileImpact = preload("res://scripts/entities/projectile_impact.gd")
const TacticalCombat = preload("res://scripts/entities/tactical_combat.gd")
const WeaponGeometry = preload("res://scripts/entities/weapon_geometry.gd")

const RALLY_ARRIVAL_RADIUS := 1.0
const RALLY_BLOCKED_SLOT_RANGE := 5.0
const NPC_STAMINA_MAX := 100.0
const NPC_STAMINA_REGEN := 13.0
const RANGED_KITE_SPEED_MULT := 0.55
const NPC_ROLL_SPEED := 10.5
const NPC_JUMP_SPEED := 4.8
const NPC_PLUNGE_SECONDS := 0.36


static func _npc_exertion(unit: Node, cost: float) -> float:
	var available: float = minf(unit._npc_stamina, cost)
	unit._npc_stamina -= available
	unit._npc_rest_delay = 0.50
	return available / cost


static func _play_sfx_3d(cue: String, pos: Vector3, pitch_jitter: float = 0.08, volume_db: float = -2.0) -> void:
	var sm: Node = GameState.get_node_or_null("/root/SoundManager")
	if sm != null:
		sm.play_sfx_3d(cue, pos, pitch_jitter, volume_db)


static func process_wild_wanderer(u: Node, delta: float) -> void:
	var pos: Vector3 = u.global_position
	var band_member: bool = not str(u.band_id).is_empty()
	var leader := GameState.nearest_player(pos)
	var disposition := WildBands.disposition(GameState, u)

	if band_member and disposition == "hostile":
		u.feral_state = "hostile"
		var target := WildActivity.hostile_target(GameState, u, leader)
		u._band_engaged = target != null
		if target != null:
			u.relax_activity = ""
			engage_target(u, target)
			return
		u.clear_combat_target()
		var intruder := WildActivity.warning_target(GameState, u, leader)
		if intruder != null:
			WildActivity.warn(GameState, u, intruder)
			return
		u._band_warned = false
	elif not band_member and u.feral_state == "hostile":
		var target := u._self_defense_target as Node3D
		if not is_instance_valid(target) or target.get("is_dead") == true or target.get("is_wounded") == true:
			if leader != null and pos.distance_squared_to(GameState.actor_focus(leader)) <= 22.0 ** 2:
				target = leader
		if is_instance_valid(target) and target.get("is_dead") != true and target.get("is_wounded") != true \
				and pos.distance_squared_to(target.global_position) <= 28.0 ** 2:
			u.relax_activity = ""
			engage_target(u, target)
			return
		u.clear_combat_target()
		u.feral_state = "wary"

	if is_instance_valid(leader) and leader.get("is_dead") != true and disposition != "hostile":
		var anchor := GameState.actor_focus(leader)
		var distance := pos.distance_to(anchor)
		if disposition == "friendly":
			if WildActivity.greet(u, anchor, distance, delta):
				return
		elif distance <= FeralRecruitment.FACE_RADIUS:
			if distance <= FeralRecruitment.WARY_RADIUS:
				u.feral_state = "wary"
			WildActivity.stop(u)
			u._face_point(anchor)
			return

	if disposition != "hostile":
		u.feral_state = "roaming"
	WildActivity.run(GameState, u)


static func process_captive_feral(u: Node, _delta: float) -> void:
	# Non-hostile captive resting at the Healing Shack while resistance ticks down.
	var u3d := u as Node3D
	var u_body := u as CharacterBody3D
	var anchor: Vector3 = u.hold_position if u.hold_position != Vector3.ZERO else u.captive_shack_pos
	if anchor != Vector3.ZERO and u3d.global_position.distance_to(anchor) > 2.2:
		u._steer_toward(anchor, float(u.move_speed) * 0.45)
	else:
		u_body.velocity.x = 0.0
		u_body.velocity.z = 0.0
		var p_leader := GameState.nearest_player(u3d.global_position)
		var player_anchor := GameState.actor_focus(p_leader) if p_leader != null else Vector3.ZERO
		if is_instance_valid(p_leader) and u3d.global_position.distance_to(player_anchor) <= 8.0:
			u._face_point(player_anchor)


static func process_shrine_raider(u: Node) -> void:
	var center: Vector3 = GameState.shrines.active["terms"]["pos"]
	var target: Node = u._find_nearest_enemy_unit(42.0)
	if is_instance_valid(target) and target.global_position.distance_squared_to(center) <= 60.0 ** 2:
		engage_target(u, target)
	elif u.global_position.distance_squared_to(center) > 4.0:
		u._steer_toward(center, float(u.move_speed) * 0.8)
	else:
		u.velocity.x = 0.0
		u.velocity.z = 0.0


static func process_feral_caveman(u: Node, _delta: float) -> void:
	var u3d := u as Node3D
	var u_body := u as CharacterBody3D
	var u_pos: Vector3 = u3d.global_position
	var spd: float = float(u.move_speed)
	if u.is_arena_opponent:
		var bout_target: Node = u._find_nearest_enemy_unit(24.0)
		if is_instance_valid(bout_target):
			engage_target(u, bout_target)
		else:
			var arena_center: Vector3 = GameState.arena_bout.get("arena_pos", u_pos)
			if u_pos.distance_to(arena_center) > 2.0:
				u._steer_toward(arena_center, spd)
			else:
				u_body.velocity.x = 0.0
				u_body.velocity.z = 0.0
		return
	var target: Node = u._find_nearest_enemy_unit(32.0)
	if target == null:
		# March toward nearest founded non-caveman colony (or player leader if none founded)
		var march_pos := Vector3.ZERO
		var best_d := 999999999.0
		var found_goal := false
		for fid in GameState.factions.keys():
			var fid_int: int = int(fid)
			if fid_int == 5:
				continue
			var fdata: Dictionary = GameState.factions[fid_int]
			if fdata.get("is_defeated") == true or fdata.get("is_founded") != true:
				continue
			var c_pos: Vector3 = fdata.get("camp_position", Vector3.ZERO)
			var d: float = u_pos.distance_squared_to(c_pos)
			if d < best_d:
				best_d = d
				march_pos = c_pos
				found_goal = true
		if not found_goal:
			var p_leader: Node = GameState.get_faction_leader(0)
			if p_leader != null:
				march_pos = GameState.get_faction_world_anchor(0)
		u._steer_toward(march_pos, spd * 0.85)
		return

	engage_target(u, target)


static func process_rebel_ai(u: Node, delta: float) -> void:
	var target: Node = u._find_nearest_enemy_unit(32.0)
	if target != null:
		engage_target(u, target)
		return
	var b_target: Node = u._find_nearest_enemy_building(Layout.SCAN_RANGE_CAMP)
	if b_target != null:
		engage_building(u, b_target)
		return
	var camp: Vector3 = u._get_home_camp_pos()
	u._patrol_around(camp, 8.0, delta)


static func _unit_weapon_def(u: Node) -> Dictionary:
	if u.has_method("_is_warhorn_militia") and u._is_warhorn_militia():
		return {}
	var wid: String = u.get_equipped_weapon_id() if u.has_method("get_equipped_weapon_id") else str(u.get("equipped_weapon_id"))
	return GameData.resolve_weapon_def(wid, int(u.role), int(u._get_effective_warrior_class()), u.is_leader == true, u.is_caveman == true)


static func _melee_action(u: Node, weapon: Dictionary) -> String:
	return str(weapon.get("attack_anim", u._get_class_def().get("attack_anim", "TOOL_SWING")))


static func process_player_warrior(u: Node, delta: float, enemy: Node) -> void:
	var p_leader: Node = GameState.commander(u.commander_slot)
	var camp: Vector3 = u._get_home_camp_pos()
	# Look for crafted replacements between bouts without changing the player's selected loadout.
	var fid: int = int(u.faction_id)
	if u.role == GameData.Role.WARRIOR and not u.is_arena_combatant and float(u._ai_think_cd) <= 0.0:
		var fdata: Dictionary = GameState.factions.get(fid, {})
		var cur_tier: int = int(fdata.get("tech_tier", 1))
		var fstock: Dictionary = fdata.get("stockpile", {})
		var cleaver_available: bool = cur_tier >= 3 and u.warrior_class == GameData.WarriorClass.BRUTE and int(fstock.get("obsidian_cleavers", 0)) > 0
		var advanced_armor_available: bool = (cur_tier >= 2 and int(fstock.get("pelt_mantle", 0)) > 0) or (cur_tier >= 3 and int(fstock.get("obsidian_plate", 0)) > 0)
		var needs_weapon: bool = not u.has_equipped_weapon or u.weapon_tier < cur_tier or (u.equipped_weapon_id == "" and cleaver_available)
		var needs_armor: bool = u.equipped_armor_id == "" and (not u.has_armor or advanced_armor_available)
		if needs_weapon or needs_armor:
			u._ai_think_cd = 3.0
			u.try_equip_from_stockpile()

	if not is_instance_valid(enemy):
		enemy = null
	var u_pos: Vector3 = (u as Node3D).global_position
	var u_body := u as CharacterBody3D
	var eff_speed: float = float(u.move_speed) * float(u._buff_speed_mult)
	if u.is_arena_combatant:
		var bout_opp: Node = enemy
		if not ArenaRules.is_opponent(bout_opp):
			bout_opp = u._find_nearest_enemy_unit(24.0)
			if not is_instance_valid(bout_opp):
				bout_opp = u._find_nearest_hostile_wildlife(24.0)
		if is_instance_valid(bout_opp):
			engage_target(u, bout_opp)
		else:
			var arena_center: Vector3 = GameState.arena_bout.get("arena_pos", u_pos)
			if u_pos.distance_to(arena_center) > 2.0:
				u._steer_toward(arena_center, eff_speed)
			else:
				u_body.velocity.x = 0.0
				u_body.velocity.z = 0.0
		return
	var fire_will: bool = (u.fire_at_will == true)
	var is_ranged_unit: bool = u.is_ranged_weapon
	var order: int = int(u.squad_order)

	if is_instance_valid(u._bonded_mount) and order not in [GameData.SquadOrder.RETREAT, GameData.SquadOrder.GUARD_BASE]:
		u._bonded_mount._drill_handler = null
	match order:
		GameData.SquadOrder.RETREAT:
			if UnitAIRoutines.run_riding_duties(u, delta):
				return
			var can_train_idle: bool = GameState.current_phase == GameData.SchedulePhase.DAY_WORK
			var nearest_barracks: Node3D = null
			var home_radius: float = 4.0
			if can_train_idle:
				var barracks_list: Array = GameState.get_faction_buildings(fid, "BARRACKS", true)
				var best_b_dist: float = INF
				for b_item in barracks_list:
					if is_instance_valid(b_item) and b_item is Node3D:
						var b_node: Node3D = b_item as Node3D
						var d_u: float = u_pos.distance_to(b_node.global_position)
						if d_u < best_b_dist:
							best_b_dist = d_u
							nearest_barracks = b_node
				if nearest_barracks != null:
					var camp_b_dist: float = camp.distance_to(nearest_barracks.global_position)
					if camp_b_dist <= 28.0:
						home_radius = clampf(camp_b_dist + 4.0, 4.0, 32.0)
					else:
						nearest_barracks = null
			if u_pos.distance_to(camp) > home_radius:
				u._steer_toward(camp, eff_speed * 1.15)
			elif nearest_barracks != null:
				u._train_at_barracks(delta)
			else:
				u_body.velocity.x = 0.0
				u_body.velocity.z = 0.0
		GameData.SquadOrder.HOLD:
			var hold_pos: Vector3 = u.hold_position
			var commands: Node = u.squad_commands()
			if is_instance_valid(commands) and commands.is_reforming(u):
				var remaining := hold_pos - u_pos
				remaining.y = 0.0
				if remaining.length_squared() > RALLY_ARRIVAL_RADIUS * RALLY_ARRIVAL_RADIUS:
					if _rally_position_is_blocked(u_body, remaining, fid):
						# Keep a nearby standing position when a squadmate is in the way.
						hold_pos = GameState.ground_for_overhaul(u_pos)
						u.hold_position = hold_pos
					else:
						u._steer_toward(hold_pos, eff_speed, true, true)
						return
				commands.finish_reform(u)
			if enemy != null and can_shoot_or_reach(u, enemy):
				engage_target(u, enemy)
			elif u_pos.distance_to(hold_pos) > (MountedSteering.FOLLOW_ARRIVAL if u._mounted else 2.5):
				u._steer_toward(hold_pos, eff_speed)
			else:
				u_body.velocity.x = 0.0
				u_body.velocity.z = 0.0
				if u._mounted and u._hold_heading != Vector3.ZERO:
					u._face_point(u_pos + u._hold_heading)
		GameData.SquadOrder.GUARD_BASE:
			var base_enemy: Node = u._find_cached_enemy_near_point(camp, 28.0)
			if base_enemy == null:
				base_enemy = u._find_cached_wildlife_near_point(camp, 28.0)
			if base_enemy != null and (not is_ranged_unit or fire_will or u_pos.distance_to((base_enemy as Node3D).global_position) < 8.0):
				if is_instance_valid(u._bonded_mount):
					u._bonded_mount._drill_handler = null
				engage_target(u, base_enemy)
			elif UnitAIRoutines.run_riding_duties(u, delta):
				return
			elif GameState.current_phase == GameData.SchedulePhase.DAY_WORK and GameState.has_building(fid, "BARRACKS", true):
				u._train_at_barracks(delta)
			else:
				u._patrol_around(camp, 9.0, delta)
		GameData.SquadOrder.CHARGE:
			var charge_target: Node = enemy
			if charge_target == null:
				charge_target = u._find_nearest_enemy_unit(Layout.SCAN_RANGE_CHARGE)
			if u._mounted:
				charge_target = _committed_charge_target(u, charge_target)
			if u._mounted and charge_target != null:
				run_through(u, charge_target, eff_speed)
			elif charge_target != null and (not is_ranged_unit or fire_will or u_pos.distance_to((charge_target as Node3D).global_position) < 8.0):
				engage_target(u, charge_target)
			else:
				var b_target: Node = u._find_nearest_enemy_building(Layout.SCAN_RANGE_CHARGE)
				if b_target != null and (not is_ranged_unit or fire_will):
					engage_building(u, b_target)
				elif p_leader != null:
					u._follow_point(GameState.actor_focus(p_leader), 4.5)
		_: # FOLLOW
			if enemy != null and (fire_will or u_pos.distance_to((enemy as Node3D).global_position) < 8.0):
				engage_target(u, enemy)
			elif p_leader != null:
				if not u._mounted or not _follow_in_wedge(u, p_leader, eff_speed):
					u._follow_point(GameState.actor_focus(p_leader), 4.5)
			else:
				u._patrol_around(camp, 7.0, delta)


## A rider finishes the committed run, then takes whichever enemy is closest for the next one.
static func _committed_charge_target(u: Node, nearest: Node) -> Node:
	var ride: RefCounted = u._mount_steering
	if not is_instance_valid(ride.charge_target):
		ride.charge_target = null
		ride.charge_goal = Vector3.INF
		return nearest
	var current: Node3D = ride.charge_target
	if ride.charge_goal == Vector3.INF or current.is_queued_for_deletion() or current.get("is_dead") == true \
			or current.get("is_wounded") == true or (current.get("airborne") == true and not Flight.may_target(u, current)):
		return nearest
	var target_faction: Variant = current.get("faction_id")
	if target_faction != null and not GameState.is_hostile(int(u.faction_id), int(target_faction)):
		return nearest
	return current


static func run_through(u: Node, target: Node, speed: float) -> void:
	if GameState.is_arena_bout_active() and not ArenaRules.allows_attack(u, target):
		return
	var ride: RefCounted = u._mount_steering
	var target_3d := target as Node3D
	MountedCombat.order_gallop(u)
	u._steer_toward(ride.charge_goal_for(u, target_3d, u.agent_navigation()), speed)
	if target_3d is CharacterBody3D and (target_3d.get("_mounted") != true or GameState.is_hostile(int(u.faction_id), int(target_3d.get("faction_id")))):
		ride.pass_one(u, target_3d)
	if ride.needs_pass_scan():
		var fid := int(u.faction_id)
		for other: Node3D in GameState.spatial_index.query_units_in_radius(u.global_position, MountedSteering.PASS_RANGE):
			if other != u and not ride.passing.has(other) and (not other._mounted or GameState.is_hostile(fid, int(other.faction_id))):
				ride.pass_one(u, other)
	if float(u._attack_cd) > 0.0 or not ride.faces(u, target_3d.global_position):
		return
	var distance: float = u.global_position.distance_to(target_3d.global_position)
	var reach: float = float(u.attack_range)
	if not u.is_ranged_weapon:
		reach += MountedSteering.extra_reach(u._bonded_mount) + MountedCombat.target_reach(target)
	if distance <= reach and (not u.is_ranged_weapon or u.fire_at_will == true or distance < 8.0):
		execute_attack_on(u, target)


static func _follow_in_wedge(u: Node, leader: Node3D, speed: float) -> bool:
	var commands: Node = u.squad_commands()
	if not is_instance_valid(commands):
		return false
	var slot: Vector3 = commands.rider_follow_slot(u, leader)
	if slot == Vector3.INF:
		return false
	if u.global_position.distance_to(slot) > MountedSteering.FOLLOW_ARRIVAL:
		u._steer_toward(slot, speed)
	else:
		u.velocity.x = 0.0
		u.velocity.z = 0.0
		u._face_point(u.global_position + commands.follow_heading)
	return true


static func process_ai_warrior(u: Node, delta: float, enemy: Node) -> void:
	if not is_instance_valid(enemy):
		enemy = null
	var camp: Vector3 = u._get_home_camp_pos()
	var u_pos: Vector3 = (u as Node3D).global_position
	var fid: int = int(u.faction_id)
	var eff_speed: float = float(u.move_speed) * float(u._buff_speed_mult)
	var leader: bool = (u.is_leader == true)
	if u.is_arena_opponent:
		var bout_target: Node = enemy
		if not ArenaRules.is_combatant(bout_target):
			bout_target = u._find_nearest_enemy_unit(24.0)
		if is_instance_valid(bout_target):
			engage_target(u, bout_target)
		else:
			var arena_center: Vector3 = GameState.arena_bout.get("arena_pos", u_pos)
			if u_pos.distance_to(arena_center) > 2.0:
				u._steer_toward(arena_center, eff_speed)
			else:
				(u as CharacterBody3D).velocity.x = 0.0
				(u as CharacterBody3D).velocity.z = 0.0
		return

	# Tactical Low-HP retreat toward Campfire healing aura
	if not leader and not GameState.is_custom_battle():
		var u_hp: float = float(u.hp)
		var u_max_hp: float = float(u.max_hp)
		if u_hp < u_max_hp * 0.22:
			u._retreating_to_heal = true
		elif u_hp >= u_max_hp * 0.45:
			u._retreating_to_heal = false
		if u._retreating_to_heal == true and u_pos.distance_to(camp) > 6.0:
			u.is_raiding = false
			u._steer_toward(camp, eff_speed * 1.15)
			return

	# Job 35: a routed raider runs and does not fight back.
	if u._routing == true:
		TacticalCombat.rout_step(u)
		return

	# Rival Leader Patron God Blessings in combat
	if leader and fid >= 1 and fid <= 4 and enemy != null and float(u._leader_blessing_cd) <= 0.0:
		if u_pos.distance_to((enemy as Node3D).global_position) <= 10.0:
			cast_rival_leader_blessing(u)

	if enemy != null:
		if is_instance_valid(u._bonded_mount):
			u._bonded_mount._drill_handler = null
		fight(u, enemy)
		return

	if u.is_raiding == true:
		var raid_pos: Vector3 = u.raid_target_pos
		if u_pos.distance_to(raid_pos) > 5.0:
			u._steer_toward(raid_pos, eff_speed)
		else:
			var b_target: Node = u._find_nearest_enemy_building(25.0)
			if b_target != null:
				engage_building(u, b_target)
			else:
				u.is_raiding = false
		return

	if not leader and UnitAIRoutines.run_riding_duties(u, delta):
		return

	if not leader and GameState.current_phase == GameData.SchedulePhase.DAY_WORK and GameState.has_building(fid, "BARRACKS", true):
		u._train_at_barracks(delta)
		return

	u._patrol_around(camp, 9.5, delta)


## Rival riders charge through their enemies, as mounted warriors do on a Charge order.
static func fight(u: Node, enemy: Node) -> void:
	if u._mounted and GroundRiding.rides_ground(u) and not u.is_arena_opponent:
		run_through(u, _committed_charge_target(u, enemy), float(u.move_speed) * float(u._buff_speed_mult))
	else:
		engage_target(u, enemy)


static func cast_rival_leader_blessing(u: Node) -> void:
	u._leader_blessing_cd = BlessingEffects.RIVAL_COOLDOWN
	BlessingEffects.trigger_leader_blessing(u, int(u.faction_id), false)


static func _rally_position_is_blocked(unit: CharacterBody3D, offset: Vector3, faction_id: int) -> bool:
	if offset.length_squared() > RALLY_BLOCKED_SLOT_RANGE * RALLY_BLOCKED_SLOT_RANGE:
		return false
	var direction := offset.normalized()
	for i in range(unit.get_slide_collision_count()):
		var contact := unit.get_slide_collision(i)
		var other := contact.get_collider() as CharacterBody3D
		if is_instance_valid(other) and other.get("faction_id") == faction_id and contact.get_normal().dot(direction) < -0.5:
			var nav = GameState.valley_nav
			var start := unit.global_position
			var goal := start + offset
			var start_cell: Vector2i = nav.world_to_cell(start)
			return not nav.is_cell_blocked(start_cell) and nav.has_line_of_sight(start_cell, nav.world_to_cell(goal)) \
				and nav.has_gate_clearance(start, goal)
	return false


static func can_shoot_or_reach(u: Node, enemy: Node) -> bool:
	if not is_instance_valid(u) or not is_instance_valid(enemy):
		return false
	var d: float = (u as Node3D).global_position.distance_to((enemy as Node3D).global_position)
	if u.is_ranged_weapon:
		return u.fire_at_will == true and d <= float(u.attack_range)
	return d <= 5.5


static func engage_target(u: Node, target: Node) -> void:
	if is_instance_valid(target) and target.get("knocked_down") == true:
		u.velocity = Vector3.ZERO
		return
	if not is_instance_valid(u) or not is_instance_valid(target):
		return
	if GameState.is_arena_bout_active() and not ArenaRules.allows_attack(u, target):
		return
	# Bridge the time between AI decisions, including the target's recovery.
	if not GameState.is_custom_battle():
		u.battle_marker_until = Time.get_ticks_msec() + 1400
		if target.get("battle_marker_until") != null:
			target.battle_marker_until = u.battle_marker_until
	var u_body := u as CharacterBody3D
	var nearby := TacticalCombat.in_fidelity_radius(u_body)
	if nearby and try_combat_mobility(u_body, target as Node3D):
		return
	if u._npc_melee_swing != null or u._ranged_aim_remaining > 0.0:
		u_body.velocity.x = 0.0
		u_body.velocity.z = 0.0
		u._face_point((target as Node3D).global_position)
		return
	var u_pos: Vector3 = u_body.global_position
	var t_pos: Vector3 = (target as Node3D).global_position
	var d: float = u_pos.distance_to(t_pos)
	var eff_class: int = int(u._get_effective_warrior_class())
	var proj_type: String = u.projectile_type
	var eff_speed: float = float(u.move_speed) * float(u._buff_speed_mult)
	var in_fidelity: bool = nearby or TacticalCombat.in_fidelity_radius(null, target as Node3D)
	var is_ranged_kiter: bool = u.is_ranged_weapon and ((proj_type == "ARROW" and d < 6.5) or (proj_type == "JAVELIN" and d < 4.4))
	if is_ranged_kiter and float(u._attack_cd) > 0.15:
		# O18 Pillar 4: Tactical diagonal/lateral skirmish disengagement toward friendly melee cover
		var kite_vel: Vector3 = TacticalCombat.ranged_skirmish_velocity(u_body, target as Node3D, eff_speed, RANGED_KITE_SPEED_MULT) if in_fidelity else Vector3.ZERO
		if kite_vel == Vector3.ZERO:
			var away: Vector3 = u_pos - t_pos
			away.y = 0.0
			if away.length() > 0.1:
				kite_vel = away.normalized() * (eff_speed * RANGED_KITE_SPEED_MULT * u.hit_movement_multiplier())
		u_body.velocity.x = kite_vel.x
		u_body.velocity.z = kite_vel.z
		if kite_vel.length_squared() > 0.01:
			u._kiting_this_frame = true
		u._face_point(t_pos)
		return

	var target_is_human: bool = target.has_method("get_equipped_weapon_id")
	var effective_range: float = float(u.attack_range) + (0.8 if target.get("is_boss") == true else 0.0)
	if (not u.is_ranged_weapon or (proj_type == "JAVELIN" and d <= 3.2)) and NpcMeleeSwing.uses_contact(u_body, target):
		if target_is_human and float(u._cached_approach_reach) > 0.0:
			effective_range = float(u._cached_approach_reach) + MountedCombat.target_reach(target)
		else:
			effective_range = NpcMeleeSwing.approach_distance(u_body, target, u._cached_melee_action if not u._cached_melee_action.is_empty() else _melee_action(u, _unit_weapon_def(u)))
	elif not u.is_ranged_weapon:
		effective_range += MountedCombat.target_reach(target)
		if u._mounted:
			effective_range += MountedSteering.extra_reach(u._bonded_mount)
	var player_melee: bool = target_is_human and target.get("is_player_controlled") == true \
			and not u.is_arena_opponent and not u.is_arena_combatant and not u.is_ranged_weapon and not u._mounted
	if d > effective_range:
		# Job 35: a chase that makes no headway gives the target up, and the next scan picks another.
		if not u.is_arena_combatant and not u.is_arena_opponent \
				and TacticalCombat.chase_stalled(u_body, target, d, effective_range, u_body.get_physics_process_delta_time()):
			u.clear_combat_target()
			return
		if player_melee and d <= 4.5:
			# Share the existing staggered slot scan. Once near the player
			# give the front rank priority over short-range ally detours.
			if float(u._tactical_think_cd) <= 0.0:
				u._tactical_think_cd = 0.22 + float(int(u.unit_id) % 4) * 0.03
				u._tactical_slot_goal = TacticalCombat.engagement_slot_goal(u_body, target as Node3D, effective_range)
			var goal: Vector3 = u._tactical_slot_goal
			if goal.is_finite() and goal.distance_squared_to(t_pos) > 1.0:
				if u_pos.distance_squared_to(goal) > 0.25:
					u._steer_toward(goal, eff_speed)
				else:
					u_body.velocity.x = 0.0
					u_body.velocity.z = 0.0
					u._face_point(t_pos)
			else:
				u._steer_toward(t_pos, eff_speed)
			return
		if d <= MeleeApproach.MAX_RANGE and d >= MeleeApproach.MIN_RANGE \
				and u.role == GameData.Role.WARRIOR and not u.is_ranged_weapon and not u._mounted \
				and not u.is_arena_combatant and not u.is_arena_opponent \
				and (u.faction_id != 0 or u.squad_order == GameData.SquadOrder.CHARGE) \
				and target_is_human:
			if u._melee_approach == null:
				u._melee_approach = MeleeApproach.new()
			if u._melee_approach.steer(u_body, target, eff_speed):
				return
		# O18 Pillar 2: Radial engagement slots when clear of blocking allies inside 25 m fidelity radius
		if nearby and target_is_human and d <= 4.5 and not u.is_ranged_weapon and not u._mounted:
			if float(u._tactical_think_cd) <= 0.0:
				u._tactical_think_cd = 0.22 + float(int(u.unit_id) % 4) * 0.03
				u._tactical_slot_goal = TacticalCombat.engagement_slot_goal(u_body, target as Node3D, effective_range)
			if u._tactical_slot_goal != Vector3.INF and u_pos.distance_squared_to(u._tactical_slot_goal) > 0.25:
				u._steer_toward(u._tactical_slot_goal, eff_speed)
				return
		if eff_class == GameData.WarriorClass.KNIFE_RAIDER and d > effective_range * 1.4:
			var diff: Vector3 = t_pos - u_pos
			diff.y = 0.0
			if diff.length() > 0.2:
				var fwd: Vector3 = diff.normalized()
				var side: Vector3 = Vector3(-fwd.z, 0.0, fwd.x) * (0.45 if (int(u.unit_id) % 2 == 0) else -0.45)
				var flank_dir: Vector3 = (fwd + side).normalized()
				var flank_speed: float = eff_speed * u.hit_movement_multiplier()
				u_body.velocity.x = flank_dir.x * flank_speed
				u_body.velocity.z = flank_dir.z * flank_speed
		else:
			u._steer_toward(t_pos, eff_speed)
	else:
		u._face_point(t_pos)
		if u.is_ranged_weapon and in_fidelity and (u.faction_id != 0 or u.squad_order != GameData.SquadOrder.HOLD):
			# O18 Pillar 4: Staggered firing-lane check so archers sidestep blocked alleys
			if float(u._tactical_think_cd) <= 0.0:
				u._tactical_think_cd = 0.22 + float(int(u.unit_id) % 4) * 0.03
				var lane_blocker: Node3D = TacticalCombat.ranged_friendly_in_lane(u_body, target as Node3D)
				u._tactical_move_vel = TacticalCombat.ranged_sidestep_velocity(u_body, target as Node3D, lane_blocker, eff_speed) if lane_blocker != null else Vector3.ZERO
			if u._tactical_move_vel.length_squared() > 0.01:
				u_body.velocity.x = u._tactical_move_vel.x
				u_body.velocity.z = u._tactical_move_vel.z
				return
		# Reuse the final part of the existing reload for the nearby sling
		# windup. Its first shot and the regular cadence keep their clocks.
		if proj_type == "SLING_STONE" and d > 2.8 and nearby and not u._mounted \
				and float(u._attack_cd) > 0.0 and float(u._attack_cd) <= TacticalCombat.RANGED_AIM_TELEGRAPH_SEC:
			u._ranged_aim_target = target
			u._ranged_aim_remaining = u._attack_cd
			return
		if float(u._attack_cd) <= 0.0 and (not u._mounted or u._mount_steering.faces(u, t_pos)):
			u_body.velocity.x = 0.0
			u_body.velocity.z = 0.0
			u._tactical_move_vel = Vector3.ZERO
			if player_melee and TacticalCombat.player_attack_busy(target):
				# Recheck shortly. Do not spend stamina or start a fake swing.
				u._attack_cd = 0.08 + float(int(u.unit_id) % 4) * 0.02
				return
			if u.is_ranged_weapon and in_fidelity and (proj_type == "ARROW" or (proj_type == "JAVELIN" and d > 3.2)) and not u.is_arena_combatant and not u.is_arena_opponent:
				# O18 Pillar 4: Legible draw/aim telegraph before volley release
				u._ranged_aim_remaining = TacticalCombat.RANGED_AIM_TELEGRAPH_SEC
				u._ranged_aim_target = target
			else:
				execute_attack_on(u, target)
		elif nearby and not u.is_ranged_weapon and not u._mounted and float(u._attack_cd) > 0.25:
			# O18 Pillar 1 & 2: Staggered 5 Hz active guard between beats OR tactical circling & reach spacing
			if float(u._tactical_think_cd) <= 0.0:
				u._tactical_think_cd = 0.22 + float(int(u.unit_id) % 4) * 0.03
				if TacticalCombat.maybe_raise_active_guard(u, target as Node3D):
					u._tactical_move_vel = Vector3.ZERO
					u_body.velocity.x = 0.0
					u_body.velocity.z = 0.0
					return
				u._tactical_move_vel = TacticalCombat.melee_footwork_velocity(u_body, target as Node3D, effective_range, eff_speed, 0.22)
			u_body.velocity.x = u._tactical_move_vel.x
			u_body.velocity.z = u._tactical_move_vel.z
		else:
			u._tactical_move_vel = Vector3.ZERO
			u_body.velocity.x = 0.0
			u_body.velocity.z = 0.0


# A committed tell can be read once per staggered beat. Preserve guaranteed
# boss escapes, heavy counters and anti-archer jumps on their existing clocks.
static func mobility_chance(rank: int, jump: bool) -> float:
	return NpcMeleeSwing.rank_skill(rank) * (0.22 if jump else 0.34)


static func try_combat_mobility(u: CharacterBody3D, target: Node3D) -> bool:
	if not is_instance_valid(target) or target.get("is_dead") == true or not ArenaRules.allows_attack(u, target):
		return false
	var warning := Boss.mobility_escape(target, u.global_position)
	var shooting: bool = target.get("_ranged_aim_target") == u and float(target.get("_ranged_aim_remaining")) <= 0.22
	if (warning != Vector3.ZERO or shooting) and try_dodge_roll(u, target, warning if not shooting else Vector3.ZERO):
		return true
	var offset := target.global_position - u.global_position
	var gap := Vector2(offset.x, offset.z).length()
	var reach := minf(float(u.attack_range), 3.2)
	var punish := false
	if (not u.is_ranged_weapon and not u._mounted and u.melee_rank > 1 and gap <= reach + 2.1
			and (Engine.get_physics_frames() + int(u.unit_id)) % 11 == 0
			and u.squad_order != GameData.SquadOrder.HOLD and target.has_method("get_equipped_weapon_id")
			and target.get("is_ranged_weapon") != true and _faces_attacker(u, target)):
		var swing: RefCounted = target.get("_npc_melee_swing")
		if swing != null and swing.target == u and not swing.heavy and swing.winding_up() and u._npc_roll_cd <= 0.0:
			if randf() < mobility_chance(u.melee_rank, false) and try_dodge_roll(u, target):
				return true
		elif swing == null and gap > reach + 0.30 and u._npc_jump_cd <= 0.0 and u._attack_cd <= 0.0:
			punish = float(target._attack_cd) > 0.38 and randf() < mobility_chance(u.melee_rank, true)
	if (u._npc_jump_cd > 0.0 or u._attack_cd > 0.0 or u.is_ranged_weapon or u._npc_stamina < 18.0
			or gap <= reach + 0.30 or gap > reach + 2.1 or absf(offset.y) > 0.6
			or not (punish or target.get("is_ranged_weapon") == true or Boss.is_recovering(target))
			or not TacticalCombat.can_start_mobility(u)):
		return false
	var direction := Vector3(offset.x, 0.0, offset.z).normalized()
	var landing := u.global_position + direction * (gap - reach * 0.65)
	if not TacticalCombat.mobility_destination_is_clear(u, landing) \
			or not Boss.line_clear(u, u.global_position + Vector3.UP, target.global_position + Vector3.UP, target):
		return false
	u._npc_air_target = target
	u._npc_mobility_dir = direction
	u._npc_jumps = 1
	u._npc_air_time = 0.0
	u._npc_jump_cd = Mobility.NPC_JUMP_COOLDOWN * (1.0 - 0.15 * Scaling.skill(u))
	u.is_crouching = false
	u.velocity.y = Mobility.JUMP_SPEED
	u._face_point(target.global_position)
	return true


static func try_dodge_roll(u: CharacterBody3D, threat: Node3D, escape: Vector3 = Vector3.ZERO) -> bool:
	if u._npc_roll_cd > 0.0 or u._npc_stamina < ChieftainCombat.DASH_COST or not TacticalCombat.can_start_mobility(u):
		return false
	var direction := TacticalCombat.roll_direction(u, threat,
		NPC_ROLL_SPEED * (Mobility.ROLL_DURATION - Mobility.ROLL_RECOVERY), escape)
	if direction.is_zero_approx():
		return false
	_npc_exertion(u, ChieftainCombat.DASH_COST)
	u._npc_roll_cd = Mobility.ROLL_COOLDOWN * (1.0 - 0.15 * Scaling.skill(u))
	u._npc_roll_remaining = Mobility.ROLL_DURATION
	u._npc_mobility_dir = direction
	u.is_crouching = false
	u._face_point(u.global_position + direction)
	return true


static func advance_mobility(u: CharacterBody3D, delta: float) -> bool:
	if not u.npc_mobility_active():
		return false
	var target: Node3D = u._npc_air_target if is_instance_valid(u._npc_air_target) else null
	var horizontal := Vector3.ZERO
	if u._npc_roll_remaining > 0.0:
		if u._npc_roll_remaining > Mobility.ROLL_RECOVERY:
			horizontal = u._npc_mobility_dir * NPC_ROLL_SPEED
		u._npc_roll_remaining = maxf(0.0, u._npc_roll_remaining - delta)
	elif u._npc_jumps > 0:
		u._npc_air_time += delta
		if is_instance_valid(target) and target.get("is_dead") != true and not u.is_staggered():
			var forward := (target.global_position - u.global_position) * Vector3(1, 0, 1)
			if forward.length() > 1.35:
				horizontal = u._npc_mobility_dir * NPC_JUMP_SPEED
			if u._npc_jumps == 1 and u._npc_air_time >= 0.19 and forward.length() > 1.75 \
					and TacticalCombat.mobility_destination_is_clear(u, u.global_position + horizontal * 0.35):
				u._npc_jumps = 2
				u.velocity.y = Mobility.AIR_JUMP_SPEED
			u._face_point(target.global_position)
		if u.is_staggered():
			horizontal = Vector3.ZERO
	if not horizontal.is_zero_approx() and not TacticalCombat.mobility_destination_is_clear(u, u.global_position + horizontal * delta):
		horizontal = Vector3.ZERO
	u.velocity.x = horizontal.x
	u.velocity.z = horizontal.z
	u.velocity.y -= Mobility.GRAVITY * delta
	# Use the capsule for vertical and dynamic contact. Roll and plunge legs cannot slide around a rejected edge.
	var from := u.global_position
	if GameState.interior_at(from) == null:
		u.move_on_ground(delta)
	else:
		u.move_and_slide()
	if not horizontal.is_zero_approx() and not TacticalCombat.mobility_destination_is_clear(u, from):
		u.global_position.x = from.x
		u.global_position.z = from.z
	if u.is_on_floor() and u._npc_jumps > 0:
		u._npc_jumps = 0
	if u._npc_jumps > 0 and u.velocity.y <= 0.0 and u._npc_air_attack_age < 0.0 and is_instance_valid(target) \
			and not u.is_staggered() and u.global_position.distance_to(target.global_position) < 2.7:
		u._npc_air_attack_age = 0.0
		u._npc_air_hit = false
		_npc_exertion(u, 18.0)
		u._attack_cd = maxf(u._attack_cd, u.attack_cooldown_max)
		u.play_attack_animation("AIR_ATTACK", NPC_PLUNGE_SECONDS)
		_play_sfx_3d("melee_swing", u.global_position)
	if u._npc_air_attack_age >= 0.0:
		_advance_npc_plunge(u, target, delta)
	if u._npc_jumps == 0 and u._npc_air_attack_age < 0.0:
		u._npc_air_target = null
	u._update_procedural_animation(delta)
	GameState.spatial_index.update_unit(u)
	return true


static func _advance_npc_plunge(u: CharacterBody3D, target: Node3D, delta: float) -> void:
	u._npc_air_attack_age += delta
	if u._npc_air_attack_age >= NPC_PLUNGE_SECONDS:
		u._npc_air_attack_age = -1.0
		u._npc_air_target = null
		return
	if (u._npc_air_hit or u._npc_air_attack_age < 0.07 or u._npc_air_attack_age > 0.25
			or not ArenaRules.allows_attack(u, target) or target.get("is_dead") == true or target.get("is_wounded") == true
			or (target.has_method("is_dodge_evading") and target.is_dodge_evading())):
		return
	var origin := MountedCombat.chest_point(u)
	var sweep := inverse_lerp(0.07, 0.25, u._npc_air_attack_age)
	var reach := clampf(u.attack_range, 1.7, 2.6) + Mobility.PLUNGE_EXTRA_REACH
	var blade := Mobility.plunge_blade(origin, u.global_basis, reach, sweep)
	var contact: Dictionary
	if target.has_method("projectile_contact"):
		contact = target.projectile_contact(blade[0], blade[1])
	elif is_instance_valid(target.get("_skinned_trial")):
		contact = target._skinned_trial.resolve_body_contact(blade[0], blade[1], 0.09)
	elif target.has_method("projectile_aim_point"):
		var point: Variant = ProjectileImpact.sphere_contact(blade[0], blade[1], target.projectile_aim_point(), 0.50)
		if point is Vector3:
			contact = {"point": point, "zone": GameData.HitZone.TORSO}
	if contact.is_empty() or not Boss.line_clear(u, origin, contact["point"], target):
		return
	u._npc_air_hit = true
	contact["direction"] = blade[1] - blade[0]
	var weapon := _unit_weapon_def(u)
	var damage := resolve_melee_defense(target, u, u.attack_damage, weapon, false)
	if damage > 0.0:
		apply_melee_damage(u, target, damage, u.faction_id, weapon, false, -2.0, contact)


static func engage_building(u: Node, b: Node) -> void:
	if not is_instance_valid(u) or not ArenaRules.allows_attack(u, b):
		return
	var u_body := u as CharacterBody3D
	var b_pos: Vector3 = (b as Node3D).global_position
	var d: float = u_body.global_position.distance_to(b_pos)
	var reach: float = maxf(float(u.attack_range), 3.0)
	var eff_class: int = int(u._get_effective_warrior_class())
	var wdef: Dictionary = _unit_weapon_def(u)
	var w_anim: String = str(wdef.get("attack_anim", ""))
	var is_ranged_atk: bool = u.is_ranged_weapon
	var proj_type: String = u.projectile_type
	if d > reach:
		u._steer_toward(b_pos, float(u.move_speed) * float(u._buff_speed_mult))
	else:
		u_body.velocity.x = 0.0
		u_body.velocity.z = 0.0
		u._face_point(b_pos)
		if float(u._attack_cd) <= 0.0:
			u._attack_cd = float(u.attack_cooldown_max)
			var anim_dur: float = 0.44 if (w_anim == "HEAVY_SMASH" or eff_class == GameData.WarriorClass.BRUTE) else 0.38
			u.play_attack_animation("", anim_dur)
			var dmg: float = float(u.attack_damage)
			var fid: int = int(u.faction_id)
			if eff_class == GameData.WarriorClass.BRUTE or w_anim == "HEAVY_SMASH":
				dmg *= 1.35
			if GameState.has_tenet(fid, "SACRED_CONQUEST"):
				dmg *= 1.18
			if is_ranged_atk and proj_type == "ARROW" and GameState.projectiles_container != null:
				fire_arrow_at(u, b_pos + Vector3(0.0, 1.2, 0.0), dmg)
			elif is_ranged_atk and proj_type == "JAVELIN" and GameState.projectiles_container != null:
				fire_javelin_at(u, b_pos + Vector3(0.0, 1.2, 0.0), dmg)
			elif is_ranged_atk and proj_type == "SLING_STONE" and GameState.projectiles_container != null:
				fire_sling_stone_at(u, b_pos + Vector3(0.0, 1.2, 0.0), dmg)
			else:
				var heavy := w_anim == "HEAVY_SMASH"
				if not heavy:
					_play_sfx_3d("melee_swing", u_body.global_position, 0.08, -2.0)
				apply_melee_damage(u, b as Node3D, dmg, fid, wdef, heavy, -2.0)
			if fid == 0 or int(b.get("faction_id")) == 0:
				GameState.notify_combat_audio(14.0)


static func execute_attack_on(u: Node, target: Node, forced_angle: String = "") -> void:
	if (not is_instance_valid(u) or not is_instance_valid(target) or u.is_out_of_commission()
			or target.get("knocked_down") == true or u.is_staggered() or u._npc_melee_swing != null or not ArenaRules.allows_attack(u, target)):
		return
	u._attack_cd = float(u.attack_cooldown_max)
	var eff_class: int = int(u._get_effective_warrior_class())
	var wdef: Dictionary = _unit_weapon_def(u)
	var w_anim: String = str(wdef.get("attack_anim", ""))
	var is_ranged_atk: bool = u.is_ranged_weapon
	var proj_type: String = u.projectile_type
	var anim_dur: float = 0.44 if (w_anim == "HEAVY_SMASH" or eff_class == GameData.WarriorClass.BRUTE) else (0.34 if (w_anim == "DUAL_SLASH" or eff_class == GameData.WarriorClass.KNIFE_RAIDER) else 0.40)
	var dmg: float = float(u.attack_damage)
	var fid: int = int(u.faction_id)

	# Patron God & Tenet modifiers
	if GameState.factions.has(fid):
		var god: int = Data.patron_of(GameState.factions[fid])
		if god == GameData.PatronGod.SOL_KAR and GameState.is_daytime():
			dmg *= 1.20
		if god == GameData.PatronGod.FEN_ROR and (eff_class == GameData.WarriorClass.KNIFE_RAIDER or eff_class == GameData.WarriorClass.ARCHER or proj_type == "ARROW" or str(wdef.get("id", "")) == "FLINT_DIRK"):
			if randf() < 0.22:
				dmg *= 1.65
		if GameState.has_tenet(fid, "SACRED_CONQUEST") and target.get("faction_id") != null:
			dmg *= 1.18

	var u3d := u as Node3D
	var t_pos: Vector3 = (target as Node3D).global_position
	var throw_at: Vector3 = target.projectile_aim_point() if target.get("_mounted") == true else t_pos + Vector3.UP
	if is_ranged_atk and proj_type == "ARROW" and GameState.projectiles_container != null:
		u.play_attack_animation("", anim_dur)
		fire_arrow_at(u, throw_at, dmg)
	elif is_ranged_atk and proj_type == "JAVELIN" and GameState.projectiles_container != null and u3d.global_position.distance_to(t_pos) > 3.2:
		u.play_attack_animation("", anim_dur)
		fire_javelin_at(u, throw_at, dmg)
	elif is_ranged_atk and proj_type == "SLING_STONE" and GameState.projectiles_container != null and u3d.global_position.distance_to(t_pos) > 2.8:
		u.play_attack_animation("", anim_dur)
		fire_sling_stone_at(u, throw_at, dmg)
	else:
		var heavy := w_anim == "HEAVY_SMASH"
		var action := _melee_action(u, wdef)
		var duel_profile := {}
		var use_contact := NpcMeleeSwing.uses_contact(u3d, target)
		if use_contact and target.has_method("get_equipped_weapon_id"):
			if forced_angle.is_empty():
				var feint := NpcDuelAI.try_start_feint(u3d, target as Node3D, wdef)
				if not feint.is_empty():
					u._face_point(t_pos)
					u._attack_cd = float(feint["duration"]) + 0.06
					u.play_attack_animation(action, float(feint["duration"]) * 1.4)
					return
			duel_profile = NpcDuelAI.pick_attack_profile(u3d, target as Node3D, wdef, forced_angle)
			action = str(duel_profile.get("action", action))
			heavy = bool(duel_profile.get("heavy", heavy))
		var effort := _npc_exertion(u, 17.0 if heavy else 13.0)
		u._npc_stamina = maxf(0.0, u._npc_stamina - Armour.swing_cost(u))
		var swing_speed := lerpf(0.65, 1.0, effort)
		if duel_profile.get("family", "") in ["KNIFE", "CLEAVER"]:
			# Scale the animation, contact window and defence cue together.
			swing_speed /= float(duel_profile.windup_mult)
		dmg *= lerpf(0.50, 1.0, effort)
		u._attack_cd = float(u._attack_cd) / swing_speed
		anim_dur /= swing_speed
		var swing: RefCounted
		if use_contact:
			u._face_point(t_pos)
			var prepared := NpcMeleeSwing.new()
			if prepared.prepare(u3d, target, action, wdef, dmg, heavy, duel_profile):
				swing = prepared
				u._npc_melee_swing = swing
				swing.clip_speed = swing_speed
				swing.duration /= swing_speed
				anim_dur = swing.duration
				prepare_melee_defense(target, u3d, swing.defense_window(), heavy)
				if heavy:
					TacticalCombat.show_heavy_windup(u3d, target as Node3D, swing.duration * swing.strike_phase())
		u.play_attack_animation(action if not duel_profile.is_empty() else "", anim_dur)
		if not heavy:
			_play_sfx_3d("melee_swing", u3d.global_position, 0.08, -2.0)
			CombatVFX.spawn_slash_arc(
				GameState.world_node if GameState.world_node != null else u,
				u3d.global_position,
				-u3d.global_transform.basis.z,
				Color(1.0, 0.52, 0.25, 0.85) if fid != 0 else Color(0.95, 0.90, 0.55, 0.85),
				1.25 if u.is_leader == true else 0.95
			)
		if swing == null:
			apply_melee_damage(u, MountedCombat.struck(u, target), dmg, fid, wdef, heavy, -2.0)
	if fid == 0 and ((target.get("faction_id") != null and int(target.get("faction_id")) != 0 and target.get("is_child") != true) or target.get("is_aggro") == true or target.get("is_boss") == true):
		GameState.notify_combat_audio(14.0)


static func advance_melee(u: Node3D, delta: float) -> void:
	var swing: RefCounted = u._npc_melee_swing
	if is_instance_valid(swing.target) and swing.target.get("knocked_down") == true:
		u._interrupt_attack_for_stagger()
		return
	var contact: Dictionary = swing.advance(u, delta)
	if swing.finished:
		u._npc_melee_swing = null
	if not contact.is_empty():
		if contact.get("blocked") == true:
			var bkind := str(contact.get("kind", "SHIELD"))
			if bkind == "SHIELD":
				var btarget: Variant = contact.get("target")
				if btarget != null and is_instance_valid(btarget) and btarget is Node3D and btarget.get("_npc_parry_ready") == true:
					TacticalCombat.resolve_guard_hit(btarget as Node3D, u, swing.damage, swing.weapon, swing.heavy)
				else:
					_play_sfx_3d("shield_block", contact.get("point", u.global_position), 0.08, -1.2)
			elif bkind == "PARRY":
				_play_sfx_3d("guard_block", contact.get("point", u.global_position), 0.08, -1.2)
			elif bkind == "WALL":
				_play_sfx_3d("guard_block", contact.get("point", u.global_position), 0.12, -3.0)
			return
		var player: Node = GameState.player_controller
		if is_instance_valid(player) and swing.target == player.leader_unit and player.try_deflect_melee(u, swing.contact_blade()):
			var apb: Variant = u.get("_physical_body")
			if apb != null and is_instance_valid(apb):
				apb.apply_arm_recoil(-u.global_basis.z, 1.15)
			return
		var struck: Node3D = contact.get("target", swing.target)
		var damage := resolve_melee_defense(struck, u, swing.damage, swing.weapon, swing.heavy)
		if damage <= 0.0:
			var rpb: Variant = u.get("_physical_body")
			if rpb != null and is_instance_valid(rpb):
				rpb.apply_arm_recoil(-u.global_basis.z, 1.2)
			return
		if damage < swing.damage * 0.99:
			var gpb: Variant = u.get("_physical_body")
			if gpb != null and is_instance_valid(gpb):
				gpb.apply_arm_recoil(-u.global_basis.z, 0.85)
		var tangent := Armour.glance(struck, contact, swing.weapon, swing.heavy, contact.get("velocity", Vector3.ZERO))
		if tangent != Vector3.ZERO:
			CombatVFX.spawn_damage_popup(struck, "Glance", Color("9beafa"))
			swing.stopped_kind = "GLANCE"
			swing._trigger_attacker_recoil(u, tangent.normalized(), clampf(tangent.length() * 0.22, 0.2, 1.2))
			_play_sfx_3d("guard_block", contact.point, 0.06, -2.0)
			return
		apply_melee_damage(u, struck, damage, swing.faction, swing.weapon, swing.heavy, -2.0, contact)


static func _faces_attacker(defender: Node3D, attacker: Node3D) -> bool:
	var direction := attacker.global_position - defender.global_position
	direction.y = 0.0
	return -defender.global_basis.z.dot(direction.normalized()) >= 0.45


static func prepare_melee_defense(defender: Node3D, attacker: Node3D, duration: float, heavy: bool = false) -> void:
	if (not defender.has_method("get_equipped_weapon_id") or defender.is_player_controlled or not defender.is_physics_processing()
			or defender.role != GameData.Role.WARRIOR or defender.is_ranged_weapon or defender.is_wounded
			or defender.is_staggered() or defender.is_out_of_commission() or defender._npc_melee_swing != null
			or (defender._mounted and defender._mount_steering.galloping)
			or defender._npc_guard_remaining > 0.0 or not _faces_attacker(defender, attacker)):
		return
	if defender.faction_id == 0 and defender.squad_order == GameData.SquadOrder.RETREAT:
		return
	if heavy and _faces_attacker(defender, attacker) and try_dodge_roll(defender as CharacterBody3D, attacker):
		return
	var roll := randf()
	var stance := NpcMeleeSwing.defense_for_roll(defender.melee_rank, roll)
	if stance == NpcMeleeSwing.Defense.OPEN:
		var bonus := TacticalCombat.guard_chance_modifier(defender)
		if bonus > 0.0 and NpcMeleeSwing.defense_for_roll(defender.melee_rank, maxf(0.20, roll - bonus)) != NpcMeleeSwing.Defense.OPEN:
			stance = NpcMeleeSwing.Defense.GUARD
	if stance == NpcMeleeSwing.Defense.OPEN:
		return
	if defender.get_equipped_weapon_id() == "UNARMED":
		stance = NpcMeleeSwing.Defense.GUARD
	var cost := 11.0 if stance == NpcMeleeSwing.Defense.PARRY else 7.0
	if defender._npc_stamina < cost:
		return
	_npc_exertion(defender, cost)
	defender._npc_guard_remaining = duration
	defender._npc_parry_ready = stance == NpcMeleeSwing.Defense.PARRY
	defender._duel_guard_zone = NpcDuelAI.compute_directional_guard(defender, attacker)
	defender._attack_cd = maxf(defender._attack_cd, duration)


static func resolve_melee_defense(defender: Node3D, attacker: Node3D, damage: float, weapon: Dictionary = {}, heavy: bool = false) -> float:
	if (not defender.has_method("get_equipped_weapon_id") or defender._npc_guard_remaining <= 0.0
			or defender.is_wounded or defender.is_staggered() or not _faces_attacker(defender, attacker)):
		return damage
	var res: Dictionary = TacticalCombat.resolve_guard_hit(defender, attacker, damage, weapon, heavy)
	return float(res.get("damage", damage))


static func is_unarmed_weapon(weapon: Dictionary, attacker: Node) -> bool:
	var wid := str(weapon.get("id", ""))
	if wid == "UNARMED":
		return true
	if not wid.is_empty():
		return false
	if is_instance_valid(attacker) and attacker.has_method("get_equipped_weapon_id") and attacker.get("is_caveman") != true:
		return str(attacker.get_equipped_weapon_id()) == "UNARMED"
	return false


static func fist_impact_cue(weapon: Dictionary, heavy: bool, mitigated: float, max_hp: float) -> String:
	if weapon.has("strength_band"):
		var band := int(weapon["strength_band"])
		if band >= WeaponGeometry.StrengthBand.HEAVY:
			return "fist_impact_heavy"
		if band == WeaponGeometry.StrengthBand.BRISK:
			return "fist_impact_medium"
		return "fist_impact_light"
	if heavy or mitigated >= maxf(max_hp * 0.16, 1.0):
		return "fist_impact_heavy"
	if mitigated >= maxf(max_hp * 0.08, 1.0):
		return "fist_impact_medium"
	return "fist_impact_light"


static func apply_melee_damage(attacker: Node, target: Node3D, damage: float, faction_id: int, weapon: Dictionary, heavy: bool, volume_db: float, contact: Dictionary = {}) -> void:
	if target.has_method("is_dodge_evading") and target.is_dodge_evading():
		return
	var momentum := MountedCombat.momentum(attacker, _strike_direction(attacker, target, contact), weapon)
	damage *= momentum
	weapon = MountedCombat.with_knockback(weapon, momentum)
	var player: Node = GameState.player_controller
	if is_instance_valid(player) and target == player.leader_unit and is_instance_valid(attacker) and attacker.has_method("_interrupt_attack_for_stagger"):
		var defense: float = player.defend_melee(attacker, contact)
		damage *= defense
		if damage <= 0.0:
			return
		if defense < 1.0 and not weapon.is_empty():
			weapon = weapon.duplicate()
			weapon["knockback_chance"] = 0.0
	var hit_point: Vector3 = contact.get("point", target.global_position)
	var previous_hp: float = target.hp
	var was_downed: bool = target.get("is_wounded") == true
	var was_arena_combatant: bool = target.get("is_arena_combatant") == true
	if target is StaticBody3D:
		target.take_damage(damage, faction_id)
	elif target.has_method("get_equipped_weapon_id"):
		if weapon.is_empty() and attacker.is_caveman:
			weapon = GameData.WEAPON_DEFS["WAR_CLUB"]
		target.take_damage(damage, attacker, faction_id, weapon, contact.get("direction", Vector3.ZERO),
			contact.get("zone", GameData.HitZone.TORSO), contact)
	elif not contact.is_empty() and target.has_method("projectile_contact"):
		target.take_damage(damage, attacker, faction_id, weapon, contact["zone"], contact)
	else:
		target.take_damage(damage, attacker, faction_id, weapon)
	if is_instance_valid(target) and (target.hp < previous_hp or (not was_downed and target.get("is_wounded") == true)
			or (was_arena_combatant and target.get("is_arena_combatant") != true)):
		if not target.has_meta("shrine_opponent") and is_instance_valid(attacker) and attacker.has_method("award_combat_training"):
			attacker.award_combat_training()
		var unarmed_hit := is_unarmed_weapon(weapon, attacker)
		if unarmed_hit and not target.has_method("get_equipped_weapon_id"):
			var dealt := maxf(previous_hp - float(target.hp), damage)
			var target_max := float(target.get("max_hp")) if "max_hp" in target else previous_hp
			_play_sfx_3d(fist_impact_cue(weapon, heavy, dealt, maxf(target_max, 1.0)), hit_point, 0.05, volume_db)
		if heavy:
			CombatVFX.spawn_heavy_impact(hit_point, volume_db, not unarmed_hit)


## A saddle strike gains the mount's speed along the swing, or towards the target when it has no swept facing.
static func _strike_direction(attacker: Node, target: Node3D, contact: Dictionary) -> Vector3:
	if contact.has("facing"):
		return contact["facing"]
	return target.global_position - (attacker as Node3D).global_position if is_instance_valid(attacker) and attacker is Node3D else Vector3.ZERO


static func fire_arrow_at(u: Node, aim_pos: Vector3, dmg: float) -> void:
	var origin: Vector3 = u.hunting_bow_origin(aim_pos, 1.0)
	u.show_bow_release(aim_pos, 1.0)
	Projectile3D.spawn(u, int(u.faction_id), origin, aim_pos, dmg, 26.0, "ARROW", int(u.weapon_tier), false)
	_play_sfx_3d("bow_release", origin, 0.08, -2.0)


static func fire_javelin_at(u: Node, aim_pos: Vector3, dmg: float) -> void:
	var pos: Vector3 = (u as Node3D).global_position
	_play_sfx_3d("javelin_throw", pos, 0.08, -2.0)
	Projectile3D.spawn(u, int(u.faction_id), pos + Vector3(0.0, 1.45 + float(u._rider_lift), 0.0), aim_pos, dmg, 29.0, "JAVELIN", int(u.weapon_tier), false)


static func fire_sling_stone_at(u: Node, aim_pos: Vector3, dmg: float) -> void:
	var pos: Vector3 = (u as Node3D).global_position
	_play_sfx_3d("sling_whiz", pos, 0.10, -2.5)
	Projectile3D.spawn(u, int(u.faction_id), pos + Vector3(0.0, 1.40 + float(u._rider_lift), 0.0), aim_pos, dmg, 33.0, "SLING_STONE", int(u.weapon_tier), false)


static func engage_unarmed_self_defense(u: Node, target: Node) -> void:
	if not is_instance_valid(target) or not (target is CharacterBody3D) or target.get("is_dead") == true or target.get("is_wounded") == true:
		return
	if not ArenaRules.allows_attack(u, target):
		return
	var u_body := u as CharacterBody3D
	var t_pos: Vector3 = (target as Node3D).global_position
	var d: float = u_body.global_position.distance_to(t_pos)
	var reach := 1.65
	if d > reach:
		u._steer_toward(t_pos, float(u.move_speed) * 0.95)
	else:
		u_body.velocity.x = 0.0
		u_body.velocity.z = 0.0
		u._face_point(t_pos)
		if float(u._attack_cd) <= 0.0:
			var eff_lin: int = GameData.resolve_effective_lineage(int(u.lineage), u.is_caveman == true)
			var lin_data: Dictionary = GameData.LINEAGE_DATA.get(eff_lin, GameData.LINEAGE_DATA[GameData.Lineage.CRAG_BORN])
			var atk_spd: float = float(lin_data.get("attack_speed_mult", 1.0))
			u._attack_cd = 1.15 / atk_spd * u.wound_attack_cooldown_multiplier()
			u._unarmed_punch_vis_timer = 0.36
			u._set_hand_mounts_visible(false)
			u.play_attack_animation("UNARMED_PUNCH", 0.36)
			_play_sfx_3d("melee_swing", u_body.global_position, 0.08, -4.0)
			MountedCombat.struck(u, target).take_damage(float(u.unarmed_attack_damage), u, int(u.faction_id))
