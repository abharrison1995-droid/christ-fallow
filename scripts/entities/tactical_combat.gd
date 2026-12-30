extends RefCounted
## O18 Tactical Combat rules: active blocking, guard break, engagement slots, footwork, stun, and ranged tactics.

const Scaling = preload("res://scripts/core/enemy_scaling.gd")
const HumanRagdoll = preload("res://scripts/entities/human_ragdoll.gd")
const ArenaRules = preload("res://scripts/core/arena_rules.gd")
const Mobility = preload("res://scripts/entities/combat_mobility.gd")
const InteriorCommon = preload("res://scripts/systems/cave_interior_common.gd")
const NpcMeleeSwing = preload("res://scripts/entities/npc_melee_swing.gd")
const NpcDuelAI = preload("res://scripts/entities/npc_duel_ai.gd")
const CombatVFX = preload("res://scripts/core/combat_vfx.gd")

const FIDELITY_RADIUS := 25.0
const FIDELITY_RADIUS_SQ := FIDELITY_RADIUS * FIDELITY_RADIUS

# Pillar 1: Active guard & guard break
const GUARD_STAMINA_STANDARD := 10.0
const GUARD_STAMINA_HEAVY := 16.0
const GUARD_BREAK_THRESHOLD := 8.0
const GUARD_BREAK_STUN_SEC := 1.05
const ACTIVE_GUARD_MIN_STAMINA := 22.0
const ACTIVE_GUARD_MIN_DUR := 0.45
const ACTIVE_GUARD_MAX_DUR := 0.72

# Pillar 2: Engagement slots & footwork
const MAX_ENGAGEMENT_SLOTS := 6
const MAX_PLAYER_SWINGS := 3
const SWING_GAP := 0.12
const SLOT_SCAN_RADIUS := 4.8
const HOLD_FOOTWORK_MAX_DRIFT := 1.0

# Pillar 3: Stun & anti-stunlock immunity
const STUN_BASE_CHANCE := 0.06
const STUN_BLUNT_BONUS := 0.08
const STUN_HEAVY_BONUS := 0.05
const STUN_HEAD_BONUS := 0.10
const STUN_PROJECTILE_BASE := 0.04
const STUN_MAX_CHANCE := 0.30
const STUN_DURATION_MIN := 0.85
const STUN_DURATION_MAX := 1.15
const STUN_IMMUNITY_SEC := 4.5

# Pillar 4: Ranged skirmish & draw telegraph
const RANGED_AIM_TELEGRAPH_SEC := 0.28

# Job 35: target choice. Warriors spread across foes and answer whoever is attacking their leader.
const CROWD_RADIUS := 2.4
const CROWD_FREE := 2
const CROWD_COST := 1.6
const LEADER_THREAT_BONUS := 5.0
## A foe the unit could not reach is passed over until this many seconds have gone.
const UNREACHABLE_SECONDS := 6.0
const UNREACHABLE_COST := 40.0
## A chasing unit that has moved less than CHASE_PROGRESS metres in CHASE_STALL_SECONDS gives the target up.
const CHASE_STALL_SECONDS := 2.5
const CHASE_PROGRESS := 0.8
const CHASE_SLACK := 1.5
## A heavy smash at the player's tribe marks the ground it will land on.
const WINDUP_WARNING := "HeavyWindupWarning"
const WINDUP_WIDTH := 1.3
## A routed raider keeps running this far ahead of itself, away from the point it was raiding.
const ROUT_DISTANCE := 55.0
const RANGED_LANE_WIDTH := 0.85
const RANGED_ALLY_COVER_SCAN := 14.0


static var _vfx_script: Variant = null
static var _last_npc_popup_ms: int = 0


## Extra score (lower is better) for choosing `other` as the target, on top of distance. Crowded foes cost more,
## a foe attacking the unit's leader costs less, and one the unit could not reach is passed over for a while.
static func target_pressure(unit: Node, other: Node, at: Vector3, needs_bonus := false) -> float:
	var cost := 0.0
	if unit.get("_unreachable_target") == other and float(unit.get("_unreachable_left")) > 0.0:
		cost += UNREACHABLE_COST
	var faction: int = int(unit.faction_id)
	var leader: Node = GameState.get_faction_leader(faction)
	var threat := is_instance_valid(leader) and leader != unit and threatens(other, leader)
	if needs_bonus and not threat:
		return INF
	var crowd := 0
	for ally in GameState.spatial_index.query_units_in_radius(at, CROWD_RADIUS):
		if ally != unit and int(ally.faction_id) == faction and ally.get("is_dead") != true \
				and ally.get("is_wounded") != true and ally.get("role") == GameData.Role.WARRIOR:
			crowd += 1
	cost += maxf(0.0, float(crowd - CROWD_FREE)) * CROWD_COST
	if threat:
		cost -= LEADER_THREAT_BONUS
	return cost


## True when `attacker` is fighting `defender`: its target scan or its swing is on them.
static func threatens(attacker: Node, defender: Node) -> bool:
	if attacker.get("_scan_enemy") == defender or attacker.get("_self_defense_target") == defender:
		return true
	var swing: Variant = attacker.get("_npc_melee_swing")
	return swing != null and swing.target == defender


## Called while a unit chases a target it cannot yet strike. Returns true once it has made no headway for
## CHASE_STALL_SECONDS: the target is then marked unreachable for UNREACHABLE_SECONDS.
static func chase_stalled(unit: Node3D, target: Node, distance: float, reach: float, delta: float) -> bool:
	if distance <= reach + CHASE_SLACK or unit.get("_mounted") == true:
		unit._chase_stall = 0.0
		return false
	if unit._chase_target != target or unit.global_position.distance_squared_to(unit._chase_anchor) > CHASE_PROGRESS * CHASE_PROGRESS:
		unit._chase_target = target
		unit._chase_anchor = unit.global_position
		unit._chase_stall = 0.0
		return false
	unit._chase_stall += delta
	if unit._chase_stall < CHASE_STALL_SECONDS:
		return false
	unit._chase_stall = 0.0
	unit._chase_target = null
	unit._unreachable_target = target
	unit._unreachable_left = UNREACHABLE_SECONDS
	return true


## Marks the ground a heavy smash will land on, filling until the blow connects. Only blows at the player's tribe
## are marked, so a fight between rivals stays unmarked.
static func show_heavy_windup(attacker: Node3D, target: Node3D, windup: float) -> void:
	if target.get("faction_id") != 0 or windup <= 0.0 or not in_fidelity_radius(attacker, target):
		return
	var from := attacker.global_position
	var to := target.global_position
	# The warning is top-level, so it can hang under the attacker and goes with it.
	var warning: MeshInstance3D = CombatVFX.spawn_boss_warning(attacker, from, to + (to - from).normalized() * 0.6,
		WINDUP_WIDTH, "line", func(at: Vector3) -> Vector3: return GameState.ground_for_overhaul(at) + Vector3.UP * 0.04)
	if warning == null:
		return
	warning.name = WINDUP_WARNING
	warning.set_meta("windup_attacker", attacker.get_instance_id())
	var tween := warning.create_tween()
	tween.tween_method(func(progress: float) -> void: CombatVFX.update_boss_warning(warning, progress), 0.0, 1.0, windup)
	tween.tween_callback(warning.queue_free)


## One step of a routed raider running away from the place it raided.
static func rout_step(unit: Node) -> void:
	var from: Vector3 = unit.raid_target_pos if unit.raid_target_pos != Vector3.ZERO else GameState.valley_layout.camp_position(0)
	var away: Vector3 = unit.global_position - from
	away.y = 0.0
	if away.length() < 0.5:
		away = Vector3(cos(float(unit.unit_id)), 0.0, sin(float(unit.unit_id)))
	unit._steer_toward(unit.global_position + away.normalized() * ROUT_DISTANCE, float(unit.move_speed) * float(unit._buff_speed_mult) * 1.1)


static func _popup(target: Node3D, text: String, col: Color, scale: float = 1.05) -> void:
	if target == null or not is_instance_valid(target):
		return
	var is_player: bool = target.get("is_player_controlled") == true
	if not is_player:
		var now_ms := Time.get_ticks_msec()
		if now_ms - _last_npc_popup_ms < 220:
			return
		var leader := GameState.nearest_player(target.global_position)
		if is_instance_valid(leader) and target.global_position.distance_squared_to(leader.global_position) > 16.0 * 16.0:
			return
		_last_npc_popup_ms = now_ms
	if _vfx_script == null:
		_vfx_script = load("res://scripts/core/combat_vfx.gd")
	if _vfx_script != null:
		_vfx_script.spawn_damage_popup(target, text, col, scale)


static func _play_sfx(cue: String, pos: Vector3, pitch: float = 0.08, db: float = -1.5) -> void:
	var sm: Node = GameState.get_node_or_null("/root/SoundManager")
	if sm != null:
		sm.play_sfx_3d(cue, pos, pitch, db)


static func in_fidelity_radius(unit: Node3D, target: Node3D = null) -> bool:
	var guest := GameState.commander(2)
	if guest != null:
		for actor in [unit, target]:
			if is_instance_valid(actor) and guest.global_position.distance_squared_to(actor.global_position) <= FIDELITY_RADIUS_SQ:
				return true
	var leader: Node3D = GameState.get_faction_leader(0) as Node3D
	if not is_instance_valid(leader):
		return true
	var lpos: Vector3 = leader.global_position
	if is_instance_valid(unit) and unit.global_position.distance_squared_to(lpos) <= FIDELITY_RADIUS_SQ:
		return true
	if is_instance_valid(target) and target.global_position.distance_squared_to(lpos) <= FIDELITY_RADIUS_SQ:
		return true
	return false


static func can_start_mobility(unit: CharacterBody3D) -> bool:
	return (unit.is_physics_processing() and in_fidelity_radius(unit) and unit.role == GameData.Role.WARRIOR
		and not unit.is_player_controlled and not unit._mounted and not unit.is_child
		and not unit.is_out_of_commission() and not unit.is_staggered() and not unit.has_meta("opening_boss")
		and unit._npc_jumps == 0 and unit._npc_roll_remaining == 0.0 and unit._npc_air_attack_age < 0.0
		and unit._npc_melee_swing == null and unit._ranged_aim_remaining <= 0.0 and unit._npc_guard_remaining <= 0.0
		and unit._knockback_vel.length_squared() < 0.04 and unit.squad_order != GameData.SquadOrder.RETREAT
		and Mobility.grounded(unit, GameState.interior_at(unit.global_position), GameState.get_overhaul_navigation()))


static func roll_direction(unit: CharacterBody3D, threat: Node3D, travel: float, escape: Vector3 = Vector3.ZERO) -> Vector3:
	var back := (unit.global_position - threat.global_position) * Vector3(1, 0, 1)
	back = back.normalized() if back.length_squared() > 0.01 else Mobility.flat_forward(unit.global_basis)
	var lateral := back.cross(Vector3.UP) * (1.0 if int(unit.unit_id) % 2 == 0 else -1.0)
	var first := escape if not escape.is_zero_approx() else (back + lateral).normalized()
	for direction: Vector3 in [first, (back - lateral).normalized(), lateral, -lateral, back]:
		var motion := direction * travel
		if mobility_destination_is_clear(unit, unit.global_position + motion) and not unit.test_move(unit.global_transform, motion):
			return direction
	return Vector3.ZERO


static func mobility_destination_is_clear(unit: CharacterBody3D, destination: Vector3) -> bool:
	if ArenaRules.is_in_bout(unit):
		var center: Vector3 = GameState.arena_bout.get("arena_pos", Vector3.INF)
		if Vector2(destination.x - center.x, destination.z - center.z).length() > ArenaRules.RING_LEASH_RADIUS:
			return false
	var from := unit.global_position
	var cave: Node = GameState.interior_at(from)
	if is_instance_valid(cave) and cave.is_cave_position(from):
		return InteriorCommon.mobility_leg_is_clear(cave, from, destination)
	var nav := GameState.get_overhaul_navigation()
	return nav != null and nav.can_traverse(from, destination) and InteriorCommon.world_position_is_safe(destination)


static func has_shield(unit: Node) -> bool:
	return shield_def(unit).get("kind") == "SHIELD"


static func shield_def(unit: Node) -> Dictionary:
	if not is_instance_valid(unit) or not unit.has_method("get_equipped_offhand_id"):
		return {}
	return GameData.OFFHAND_DEFS.get(unit.get_equipped_offhand_id(), {})


static func guard_chance_modifier(unit: Node) -> float:
	if not is_instance_valid(unit):
		return 0.0
	if unit.get("is_caveman") == true:
		return -0.10
	var eff_cls: int = int(unit._get_effective_warrior_class())
	if eff_cls == GameData.WarriorClass.KNIFE_RAIDER:
		return -0.10
	return float(shield_def(unit).get("guard_chance", 0.04))


static func active_guard_chance(unit: Node) -> float:
	if not is_instance_valid(unit) or unit.get("is_ranged_weapon") == true or unit.get("is_player_controlled") == true:
		return 0.0
	if int(unit.get("role")) != GameData.Role.WARRIOR and unit.get("is_leader") != true:
		return 0.0
	var skill: float = NpcMeleeSwing.rank_skill(int(unit.get("melee_rank")))
	var courage := GameState.festival_buff("bones", 0.05, 0.09) if unit.get("faction_id") == 0 else 0.0
	return clampf(lerpf(0.24, 0.56, skill) + guard_chance_modifier(unit) + courage + 0.09 * Scaling.skill(unit), 0.08, 0.78)


static func maybe_raise_active_guard(unit: Node, target: Node3D, roll: float = -1.0) -> bool:
	if not is_instance_valid(unit) or not is_instance_valid(target):
		return false
	if unit.is_player_controlled or unit.is_ranged_weapon or unit.is_wounded or unit.is_staggered() \
			or unit.is_out_of_commission() or unit._npc_melee_swing != null or unit._npc_guard_remaining > 0.0 \
			or unit._mounted or float(unit._npc_stamina) < ACTIVE_GUARD_MIN_STAMINA:
		return false
	if unit.faction_id == 0 and unit.squad_order == GameData.SquadOrder.RETREAT:
		return false
	if int(unit.role) != GameData.Role.WARRIOR and not unit.is_leader:
		return false
	var chance: float = active_guard_chance(unit)
	var r: float = randf() if roll < 0.0 else roll
	if r >= chance:
		return false
	var skill: float = NpcMeleeSwing.rank_skill(int(unit.melee_rank))
	unit._npc_guard_remaining = lerpf(ACTIVE_GUARD_MIN_DUR, ACTIVE_GUARD_MAX_DUR, skill)
	unit._npc_parry_ready = unit.get_equipped_weapon_id() != "UNARMED" and r < chance * (0.26 + float(shield_def(unit).get("parry_chance", 0.0)))
	unit._duel_guard_zone = NpcDuelAI.compute_directional_guard(unit as Node3D, target)
	unit._face_point(target.global_position)
	return true


static func block_stamina_cost(defender: Node, weapon: Dictionary, heavy: bool) -> float:
	var dmg_type: int = int(weapon.get("damage_type", -1))
	var is_heavy_blow: bool = heavy or dmg_type == GameData.DamageType.BLUNT
	var cost: float = GUARD_STAMINA_HEAVY if is_heavy_blow else GUARD_STAMINA_STANDARD
	return cost * float(shield_def(defender).get("block_cost_mult", 1.0))


static func resolve_guard_hit(defender: Node3D, attacker: Node3D, damage: float, weapon: Dictionary = {}, heavy: bool = false, shield_contact: bool = false) -> Dictionary:
	var skill: float = NpcMeleeSwing.rank_skill(int(defender.melee_rank))
	var dmg_type: int = int(weapon.get("damage_type", -1))
	var is_heavy_blow: bool = heavy or dmg_type == GameData.DamageType.BLUNT

	# Parry deflects 100% and staggers/stuns the attacker cleanly.
	var unarmed: bool = defender.get_equipped_weapon_id() == "UNARMED"
	if defender._npc_parry_ready and not unarmed:
		defender._npc_parry_ready = false
		defender._npc_guard_remaining = 0.0
		defender._attack_cd = minf(float(defender._attack_cd), lerpf(0.20, 0.04, skill))
		if is_instance_valid(attacker) and attacker.has_method("_interrupt_attack_for_stagger"):
			apply_stun(attacker, lerpf(0.55, 0.85, skill), true)
		var cue := preload("res://scripts/entities/impact_audio.gd").shield(3, "guard_block") if shield_contact else "guard_block"
		_play_sfx(cue, defender.global_position, 0.05, 0.0)
		_popup(defender, "PARRY!", Color(0.96, 0.88, 0.50), 1.1)
		return {"damage": 0.0, "outcome": "parry"}

	# Standard guard drains posture/stamina; depletion triggers Guard Break.
	defender._npc_parry_ready = false
	var stam_cost: float = block_stamina_cost(defender, weapon, heavy)
	defender._npc_stamina = maxf(0.0, float(defender._npc_stamina) - stam_cost)
	defender._npc_rest_delay = 0.65
	defender._npc_guard_remaining = 0.0

	if float(defender._npc_stamina) <= GUARD_BREAK_THRESHOLD and (is_heavy_blow or float(defender._npc_stamina) <= 0.01):
		defender._npc_parry_ready = false
		apply_stun(defender, GUARD_BREAK_STUN_SEC, true)
		_play_sfx("guard_break", defender.global_position, 0.06, 0.0)
		_popup(defender, "GUARD BREAK!", Color(1.0, 0.52, 0.22), 1.18)
		return {"damage": damage * (0.90 if unarmed else 0.45), "outcome": "guard_break"}

	defender._attack_cd = minf(float(defender._attack_cd), lerpf(0.24, 0.04, skill))
	_play_sfx("guard_block", defender.global_position, 0.08, -1.5)
	_popup(defender, "GUARD", Color(0.82, 0.84, 0.68), 0.95)
	var pass_ratio: float = lerpf(0.45, 0.25, skill) if is_heavy_blow else lerpf(0.32, 0.14, skill)
	return {"damage": damage * (maxf(0.68, pass_ratio) if unarmed else pass_ratio), "outcome": "guard"}


static func compute_stun_chance(weapon: Dictionary, hit_zone: int, heavy: bool, is_projectile: bool = false) -> float:
	var dmg_type: int = int(weapon.get("damage_type", -1))
	var chance: float = STUN_PROJECTILE_BASE if is_projectile else STUN_BASE_CHANCE
	if dmg_type == GameData.DamageType.BLUNT:
		chance += STUN_BLUNT_BONUS
	if heavy:
		chance += STUN_HEAVY_BONUS
	if hit_zone == GameData.HitZone.HEAD:
		chance += STUN_HEAD_BONUS
	return clampf(chance, 0.0, STUN_MAX_CHANCE)


static func try_apply_hit_stun(target: Node, weapon: Dictionary, hit_zone: int, heavy: bool, is_projectile: bool = false, rng_roll: float = -1.0) -> bool:
	if not is_instance_valid(target) or target.get("is_dead") == true or target.get("is_wounded") == true:
		return false
	if not target.has_method("get_equipped_weapon_id"):
		return false
	if float(target.get("_stun_immunity_remaining")) > 0.0 or float(target.get("_stun_remaining")) > 0.0:
		return false
	if target.combat_wounds.has("daze_seconds"):
		return false
	var dmg_type: int = int(weapon.get("damage_type", -1))
	if target.get("is_player_controlled") == true and not heavy and dmg_type != GameData.DamageType.BLUNT and hit_zone != GameData.HitZone.HEAD:
		return false
	var chance: float = compute_stun_chance(weapon, hit_zone, heavy, is_projectile)
	var roll: float = randf() if rng_roll < 0.0 else rng_roll
	if roll >= chance:
		return false
	var dur: float = STUN_DURATION_MAX if (heavy or hit_zone == GameData.HitZone.HEAD) else STUN_DURATION_MIN
	return apply_stun(target, dur, false)


static func apply_stun(target: Node, duration: float, bypass_immunity: bool = false) -> bool:
	if not is_instance_valid(target) or target.get("is_dead") == true or target.get("is_wounded") == true:
		return false
	if not target.has_method("get_equipped_weapon_id"):
		return false
	if not bypass_immunity and float(target.get("_stun_immunity_remaining")) > 0.0:
		return false
	var dur: float = clampf(duration, 0.35, 1.50)
	target._stun_remaining = maxf(float(target._stun_remaining), dur)
	target._stun_immunity_remaining = dur + STUN_IMMUNITY_SEC
	target._stagger_remaining = maxf(float(target._stagger_remaining), dur)
	if target.has_method("_interrupt_attack_for_stagger"):
		target._interrupt_attack_for_stagger()
	target._ranged_aim_remaining = 0.0
	target._ranged_aim_target = null
	_play_sfx("stun_daze", (target as Node3D).global_position, 0.06, -1.5)
	_popup(target as Node3D, "STUNNED!", Color(1.0, 0.86, 0.28), 1.15)
	return true


## Use live swings instead of a persistent queue. An interruption, death
## or target change frees a place immediately. Check only on attack beats.
static func player_attack_busy(target: Node3D) -> bool:
	var active := 0
	for other in GameState.spatial_index.query_units_in_radius(target.global_position, SLOT_SCAN_RADIUS):
		var swing: RefCounted = other._npc_melee_swing
		if swing == null or swing.target != target or swing.finished or other.is_dead or other.is_wounded:
			continue
		active += 1
		if active >= MAX_PLAYER_SWINGS or swing._elapsed < SWING_GAP:
			return true
	return false


## Pillar 2: Compute radial engagement slot around target so attackers fan out and flank instead of stacking.
static func engagement_slot_goal(unit: CharacterBody3D, target: Node3D, effective_range: float) -> Vector3:
	if not is_instance_valid(unit) or not is_instance_valid(target):
		return Vector3.INF
	if not in_fidelity_radius(unit, target) or unit._mounted or unit.is_ranged_weapon:
		return Vector3.INF
	if unit.faction_id == 0 and unit.squad_order == GameData.SquadOrder.HOLD:
		return Vector3.INF
	var t_pos: Vector3 = target.global_position
	var u_pos: Vector3 = unit.global_position
	var fid: int = int(unit.faction_id)
	var my_id: int = int(unit.unit_id)
	var ally_count := 1
	var slot_idx := 0
	var pressure: bool = target.get("is_player_controlled") == true and not unit.is_arena_opponent
	var nearer := 0
	var my_distance := u_pos.distance_squared_to(t_pos)
	for other in GameState.spatial_index.query_units_in_radius(t_pos, SLOT_SCAN_RADIUS):
		if other == unit or not is_instance_valid(other) or other.is_dead or other.is_wounded:
			continue
		if int(other.faction_id) != fid or other.is_ranged_weapon or other._mounted:
			continue
		if pressure:
			if not threatens(other, target) or other.is_staggered() or other._routing:
				continue
			var distance: float = other.global_position.distance_squared_to(t_pos)
			if distance < my_distance or (distance == my_distance and int(other.unit_id) < my_id):
				nearer += 1
		ally_count += 1
		if int(other.unit_id) < my_id:
			slot_idx += 1
	if pressure and ally_count > 1:
		# A low unit ID behind the crowd must never reserve the way in.
		# Close to actual weapon reach, even for short knives. The next
		# ranks spread sideways without crossing through the Chieftain.
		if nearer < MAX_PLAYER_SWINGS:
			return t_pos
		var radial := u_pos - t_pos
		radial.y = 0.0
		var radius := maxf(1.7, effective_range + 0.45) + 0.65 * mini(3, nearer / MAX_ENGAGEMENT_SLOTS)
		var flank := radial.normalized().rotated(Vector3.UP, 0.48 if my_id % 2 else -0.48)
		var support := t_pos + flank * radius
		var navigation := GameState.get_overhaul_navigation()
		if navigation == null or navigation.can_traverse(u_pos, support):
			return support
		return Vector3.INF
	if ally_count <= 1 and float(target.get("_npc_guard_remaining")) <= 0.0:
		return Vector3.INF
	# Anchor slot 0 along target's facing; additional attackers fan out to flanks/rear.
	var fwd := Vector3.ZERO
	if target.has_method("get_equipped_weapon_id"):
		fwd = -target.global_basis.z
	else:
		fwd = u_pos - t_pos
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length_squared() > 0.01 else Vector3.FORWARD
	var base_angle: float = atan2(fwd.x, fwd.z)
	# Fill both flanks before the rear. Offset successive ranks by half a slot.
	var ring := floori(float(slot_idx) / MAX_ENGAGEMENT_SLOTS)
	# For two or three attackers, aim for the sides before attempting a rear slot.
	var width := clampi(ally_count, 4, MAX_ENGAGEMENT_SLOTS)
	var lane := slot_idx % MAX_ENGAGEMENT_SLOTS
	var spoke := ceili(lane * 0.5) * (1 if lane % 2 else -1)
	var ring_radius := clampf(effective_range * 0.90, 1.25, 2.35) + ring * 1.05
	var angle := base_angle + (spoke + 0.5 * (ring % 2)) * TAU / width
	if ally_count == 1 and float(target.get("_npc_guard_remaining")) > 0.0:
		angle = base_angle + (0.95 if my_id % 2 == 0 else -0.95)
	var goal: Vector3 = t_pos + Vector3(sin(angle) * ring_radius, 0.0, cos(angle) * ring_radius)
	if unit.is_arena_combatant or unit.is_arena_opponent:
		var arena_center: Vector3 = GameState.arena_bout.get("arena_pos", t_pos)
		var from_c := goal - arena_center
		from_c.y = 0.0
		var limit: float = ArenaRules.RING_LEASH_RADIUS - 0.8
		if from_c.length() > limit:
			goal = arena_center + from_c.normalized() * limit
	var nav: Variant = GameState.get_overhaul_navigation()
	if nav != null and nav.is_ready() and nav.has_method("is_walkable_world") and not nav.is_walkable_world(goal):
		return Vector3.INF
	return goal


## Pillar 2: Tactical footwork velocity between swings (circling, reach spacing, stamina breather).
static func melee_footwork_velocity(unit: CharacterBody3D, target: Node3D, effective_range: float, speed: float, delta: float) -> Vector3:
	if not is_instance_valid(unit) or not is_instance_valid(target):
		return Vector3.ZERO
	if not in_fidelity_radius(unit, target) or unit._mounted or unit.is_ranged_weapon:
		return Vector3.ZERO
	if unit.is_staggered() or unit._npc_melee_swing != null or unit._npc_guard_remaining > 0.0:
		return Vector3.ZERO
	var u_pos: Vector3 = unit.global_position
	var t_pos: Vector3 = target.global_position
	var to_target: Vector3 = t_pos - u_pos
	to_target.y = 0.0
	var dist: float = to_target.length()
	if dist < 0.05:
		return Vector3.ZERO
	var fwd: Vector3 = to_target / dist
	var side: Vector3 = Vector3(-fwd.z, 0.0, fwd.x)

	unit._footwork_timer -= maxf(delta, 0.016)
	if unit._footwork_timer <= 0.0:
		unit._footwork_timer = 1.25 + float(int(unit.unit_id) % 5) * 0.14
		unit._footwork_strafe_sign = -float(unit._footwork_strafe_sign) if float(unit._footwork_strafe_sign) != 0.0 else (1.0 if int(unit.unit_id) % 2 == 0 else -1.0)
	var strafe_sign: float = float(unit._footwork_strafe_sign)
	if strafe_sign == 0.0:
		strafe_sign = 1.0

	var move := side * (strafe_sign * 0.48)
	var wid: String = unit.get_equipped_weapon_id()
	var band := NpcDuelAI.weapon_spacing_band(unit, wid)
	# Bias circling toward an opponent's unshielded right flank when facing a shield bearer.
	if has_shield(target):
		move = side * (-0.52)
	# Orbit toward the assigned flank between attacks, never cut through the target.
	var slot := engagement_slot_goal(unit, target, effective_range)
	if slot.is_finite():
		var tangent := (slot - u_pos).dot(side)
		if absf(tangent) > 0.18:
			move = side * (signf(tangent) * 0.62)
		else:
			move *= 0.25
	var preferred_min: float = maxf(0.92, effective_range * band.x)
	var preferred_max: float = maxf(preferred_min + 0.15, effective_range * band.y)
	if dist < preferred_min or float(unit._npc_stamina) < 28.0:
		# Step back to weapon reach or recover posture while circling.
		move -= fwd * 0.46
	elif dist > preferred_max:
		move += fwd * 0.28

	if move.length_squared() < 0.01:
		return Vector3.ZERO
	var vel: Vector3 = move.normalized() * (speed * 0.52 * unit.hit_movement_multiplier())

	# Respect HOLD order radius and Arena ring boundary.
	var step_pos: Vector3 = u_pos + vel * 0.25
	if unit.faction_id == 0 and unit.squad_order == GameData.SquadOrder.HOLD and unit.hold_position != Vector3.ZERO:
		if Vector2(step_pos.x - unit.hold_position.x, step_pos.z - unit.hold_position.z).length() > HOLD_FOOTWORK_MAX_DRIFT:
			return Vector3.ZERO
	if unit.is_arena_combatant or unit.is_arena_opponent:
		var arena_center: Vector3 = GameState.arena_bout.get("arena_pos", t_pos)
		if Vector2(step_pos.x - arena_center.x, step_pos.z - arena_center.z).length() > ArenaRules.RING_LEASH_RADIUS - 0.8:
			return Vector3.ZERO
	var nav: Variant = GameState.get_overhaul_navigation()
	if nav != null and nav.is_ready() and nav.has_method("is_walkable_world") and not nav.is_walkable_world(step_pos):
		unit._footwork_strafe_sign = -strafe_sign
		return Vector3.ZERO
	return vel


## Pillar 4: Ranged firing-lane check and tactical lateral/skirmish repositioning.
static func ranged_friendly_in_lane(unit: CharacterBody3D, target: Node3D) -> Node3D:
	if not is_instance_valid(unit) or not is_instance_valid(target):
		return null
	var u_pos: Vector3 = unit.global_position
	var t_pos: Vector3 = target.global_position
	var to_t: Vector3 = t_pos - u_pos
	to_t.y = 0.0
	var dist: float = to_t.length()
	if dist < 2.2:
		return null
	var fwd: Vector3 = to_t / dist
	var side: Vector3 = Vector3(-fwd.z, 0.0, fwd.x)
	var fid: int = int(unit.faction_id)
	var scan_r: float = minf(dist, 12.0)
	for ally in GameState.spatial_index.query_units_in_radius(u_pos + fwd * (scan_r * 0.5), scan_r * 0.55):
		if ally == unit or ally == target or not is_instance_valid(ally) or ally.is_dead or ally.is_wounded:
			continue
		if int(ally.faction_id) != fid:
			continue
		var diff: Vector3 = (ally as Node3D).global_position - u_pos
		diff.y = 0.0
		var along: float = diff.dot(fwd)
		if along > 0.8 and along < dist - 0.8 and absf(diff.dot(side)) < RANGED_LANE_WIDTH:
			return ally as Node3D
	return null


static func ranged_skirmish_velocity(unit: CharacterBody3D, target: Node3D, eff_speed: float, kite_mult: float) -> Vector3:
	if not is_instance_valid(unit) or not is_instance_valid(target):
		return Vector3.ZERO
	var u_pos: Vector3 = unit.global_position
	var t_pos: Vector3 = target.global_position
	var away: Vector3 = u_pos - t_pos
	away.y = 0.0
	if away.length_squared() < 0.04:
		return Vector3.ZERO
	var back_dir: Vector3 = away.normalized()
	var side_dir: Vector3 = Vector3(-back_dir.z, 0.0, back_dir.x)
	var lateral_sign: float = 1.0 if int(unit.unit_id) % 2 == 0 else -1.0
	# Bias lateral disengagement toward nearby friendly melee cover if available.
	var best_cover: Node3D = null
	var best_d2 := RANGED_ALLY_COVER_SCAN * RANGED_ALLY_COVER_SCAN
	var fid: int = int(unit.faction_id)
	for ally in GameState.spatial_index.query_units_in_radius(u_pos, RANGED_ALLY_COVER_SCAN):
		if ally == unit or not is_instance_valid(ally) or ally.is_dead or ally.is_wounded:
			continue
		if int(ally.faction_id) != fid or ally.is_ranged_weapon or int(ally.role) != GameData.Role.WARRIOR:
			continue
		var d2: float = u_pos.distance_squared_to((ally as Node3D).global_position)
		if d2 < best_d2:
			best_d2 = d2
			best_cover = ally as Node3D
	if best_cover != null:
		var to_cover: Vector3 = best_cover.global_position - u_pos
		to_cover.y = 0.0
		if to_cover.dot(side_dir) < 0.0:
			lateral_sign = -1.0
		else:
			lateral_sign = 1.0
	var dir: Vector3 = (back_dir * 0.72 + side_dir * (lateral_sign * 0.68)).normalized()
	var vel: Vector3 = dir * (eff_speed * kite_mult * unit.hit_movement_multiplier())
	var nav: Variant = GameState.get_overhaul_navigation()
	if nav != null and nav.is_ready() and not nav.can_traverse(u_pos, u_pos + vel * 0.3):
		vel = back_dir * (eff_speed * kite_mult * unit.hit_movement_multiplier())
	return vel


static func ranged_sidestep_velocity(unit: CharacterBody3D, target: Node3D, blocker: Node3D, eff_speed: float) -> Vector3:
	var u_pos: Vector3 = unit.global_position
	var to_t: Vector3 = target.global_position - u_pos
	to_t.y = 0.0
	if to_t.length_squared() < 0.04:
		return Vector3.ZERO
	var fwd: Vector3 = to_t.normalized()
	var side: Vector3 = Vector3(-fwd.z, 0.0, fwd.x)
	var b_side: float = (blocker.global_position - u_pos).dot(side)
	var clear_sign: float = -1.0 if b_side >= 0.0 else 1.0
	var vel: Vector3 = side * (clear_sign * eff_speed * 0.68 * unit.hit_movement_multiplier())
	var nav: Variant = GameState.get_overhaul_navigation()
	if nav != null and nav.is_ready() and not nav.can_traverse(u_pos, u_pos + vel * 0.3):
		vel = -vel
		if not nav.can_traverse(u_pos, u_pos + vel * 0.3):
			return Vector3.ZERO
	return vel
