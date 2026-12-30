extends RefCounted
## Ash Horn uses the human combat rig for his armed form and shared terrain
## warnings for the Ascendant. The cavern owns stage, victory and rewards.
const Body = preload("res://scripts/systems/ash_horn_body.gd")
const ASCENDANT := "Ash Horn Ascendant"
const RISE_SECONDS := 2.4
const BEAST_HP := 210.0
const Layout = preload("res://scripts/systems/opening_cavern_layout.gd")
const HumanUnitScript = preload("res://scripts/entities/human_unit.gd")
const NpcMeleeSwing = preload("res://scripts/entities/npc_melee_swing.gd")
const ChieftainCombat = preload("res://scripts/entities/chieftain_combat.gd")
const CombatVFX = preload("res://scripts/core/combat_vfx.gd")
const BossMechanics = preload("res://scripts/core/boss_mechanics.gd")
const Placement = preload("res://scripts/core/world_placement.gd")

## The meta HumanUnit routes on, and the key of his state Dictionary.
const META := "opening_boss"
const NODE_NAME := "AshHorn"
const DISPLAY_NAME := "Ash Horn"
const DEN_SECTORS := ["Ash Horn's Den"]

const MAX_HP := 180.0
const MELEE_RANK := 3
const NOTICE_RANGE := 12.0
const WALK_SPEED := 2.6
const CIRCLE_SPEED := 1.1

const PATTERN := ["THRUST", "THRUST", "BASH"]
const ENRAGED_PATTERN := ["THRUST", "BASH"]
const ATTACK_GAP := 1.5
const ENRAGED_GAP := 1.0
## He raises his shield against a Chieftain swing he can see coming, at most this often.
const GUARD_SECONDS := 0.55
const GUARD_COOLDOWN := 1.7

## Spear thrust: a planted, drawn-back tell, then the shared spear swing played slower than a warrior's.
const THRUST_TELL := 0.6
const THRUST_SLOW := 1.45
const THRUST_DAMAGE := 12.0
const THRUST_RECOVER := 1.05
const PARRIED_RECOVER := 1.6
const THRUST_FALLBACK_SECONDS := 0.9

## Shield bash: a crouched coil, then a short lunge behind the shield. A held guard cannot stop it.
const BASH_START := 2.4
const BASH_TELL := 0.75
const BASH_LUNGE := 0.32
const BASH_LUNGE_DISTANCE := 1.7
const BASH_REACH := 1.45
const BASH_DAMAGE := 8.0
const BASH_GUARD_BREAK_DAMAGE := 3.0
const BASH_RECOVER := 0.7
const BASH_WHIFF_RECOVER := 1.35
const GUARD_BREAK_STAGGER := 0.95
const GUARD_BREAK_STAMINA := 40.0
const BASH_WEAPON := {"id": "WOOD_SHIELD", "damage_type": GameData.DamageType.BLUNT, "knockback_chance": 0.55, "knockback_force": 5.5}

## The low-health stagger window, once per fight.
const STAGGER_RATIO := BossMechanics.LOW
const STAGGER_SECONDS := 2.6
const DOWN_SECONDS := 1.6

const TELL_COLOR := Color(1.0, 0.78, 0.30)
const BASH_COLOR := Color(1.0, 0.52, 0.22)


static func home() -> Vector3:
	return Layout.ORIGIN + Vector3(Layout.DEN.x, Layout.floor_y(Vector2(Layout.DEN.x, Layout.DEN.z)) + 0.04, Layout.DEN.z)


## Where he looks while he waits: the way in from the Den Approach.
static func entry_point() -> Vector3:
	return Layout.ORIGIN + Vector3(46.0, 0.0, -26.0)


static func is_boss(unit: Node) -> bool:
	return is_instance_valid(unit) and unit.has_meta(META)


static func phase(unit: Node) -> String:
	return str(state_of(unit).get("phase", "")) if is_boss(unit) else ""


static func state_of(unit: Node) -> Dictionary:
	var data: Variant = unit.get_meta(META, {})
	return data if data is Dictionary else {}


## Spawns Ash Horn at home under the cavern interior, fresh and not yet engaged.
static func spawn(host: Node3D, ascended: bool = false) -> CharacterBody3D:
	var unit := CharacterBody3D.new()
	unit.set_script(HumanUnitScript)
	unit.name = NODE_NAME
	unit.set_meta(META, _fresh_state())
	host.add_child(unit)
	var at := home()
	unit.setup({
		"faction_id": Placement.OPPONENT_FACTION, "original_faction_id": Placement.OPPONENT_FACTION,
		"pos": at, "_preserve_cave_position": true, "unit_name": DISPLAY_NAME,
		"lineage": GameData.Lineage.CRAG_BORN, "gender": GameData.Gender.MALE, "role": GameData.Role.WARRIOR,
		"warrior_class": GameData.WarriorClass.SPEARMAN, "melee_rank": MELEE_RANK,
		"equipped_weapon_id": "STONE_SPEAR", "equipped_offhand_id": "WOOD_SHIELD", "equipped_armor_id": "NONE",
		# A feral exile's bone-toggled pelts, from the shared regional kits.
		"outfit_kit": "bone_toggles", "curated_outfit_id": "", "appearance_seed": 2207, "age_years": 34,
		"morale": 90.0, "base_hp_stat": MAX_HP,
	})
	unit.global_position = at
	unit.set_meta("armed_layer", unit.collision_layer)
	_face(unit, entry_point())
	unit.max_hp = MAX_HP
	unit.hp = MAX_HP
	unit._npc_stamina = 100.0
	var body := Body.new()
	body.mount(unit, ascended)
	if ascended:
		_arm_beast(unit)
	unit._update_hp_bar()
	if GameState.spatial_index != null:
		GameState.spatial_index.update_unit(unit)
	return unit


static func _fresh_state() -> Dictionary:
	return {"phase": "IDLE", "timer": 0.0, "cd": 0.0, "guard_cd": 0.0, "step": 0, "engaged": false,
		"enraged": false, "staggered": false, "hitstop": 0.0, "dir": Vector3.ZERO, "lunged": 0.0,
		"outcome": "", "last_thrust": "", "last_bash": "", "side": 1.0,
		"told_bash": false, "told_whiff": false, "told_break": false, "told_parry": false}


static func in_den(point: Vector3) -> bool:
	return Layout.walkable_sector_at(Vector2(point.x - Layout.ORIGIN.x, point.z - Layout.ORIGIN.z)) in DEN_SECTORS


static func restore_hp_phase(unit: Node) -> void:
	BossMechanics.restore_phase(unit)
	if BossMechanics.hp_phase(unit) == 3:
		var data := state_of(unit)
		data["enraged"] = true
		data["staggered"] = true


## Wakes him for the fight: from the den's notice range, a hit, or the card's Challenge button.
static func engage(cavern, unit: Node) -> void:
	var data := state_of(unit)
	if data.is_empty() or data["phase"] in ["DOWNED", "RISING"]:
		return
	var first: bool = data["engaged"] != true
	data["engaged"] = true
	if data["phase"] == "IDLE":
		data["phase"] = "STALK"
		data["cd"] = 0.8
	if first:
		cavern._play_sfx("animal_roar", (unit as Node3D).global_position, 0.05, -6.0)
		if unit.has_meta("ascendant"):
			GameState.push_log("Ash Horn Ascendant spreads his wings. Dodge the marked ground and strike as he lands.", "warning")
			return
		GameState.push_log("Ash Horn, Keeper of the shrine, levels the spear. Watch his stance: guard or parry the thrust, step aside from the shield bash, and strike while he recovers.", "warning")
		cavern._refresh_hud()


## One frame of Ash Horn while the cavern interior is active.
static func tick(cavern, unit: Node, delta: float) -> void:
	var data := state_of(unit)
	if data.is_empty() or unit.get("is_dead") == true:
		return
	var leader: CharacterBody3D = GameState.get_faction_leader(0) as CharacterBody3D
	if data.phase == "RISING":
		_rise(cavern, unit, data, delta)
		return
	if data.phase == "DOWNED":
		data.timer = maxf(0.0, data.timer - delta)
		unit.get_node("AshHornBody").collapse(1.0 - data.timer / DOWN_SECONDS)
		if data.timer <= 0.0:
			unload(unit)
			cavern._boss_gone()
		return
	if data.phase == "VOW":
		_tick_vow(cavern, unit, data, leader, delta)
		return
	_tick_timers(unit, data, delta)
	apply_knockback(unit, delta)
	if not is_instance_valid(leader):
		_animate(unit, delta)
		return
	if unit.has_meta("ascendant"):
		_beast(cavern, unit, data, leader, delta)
		return
	var current: String = data["phase"]
	if current not in ["DOWNED", "RISING"] and data["staggered"] != true and float(unit.hp) <= MAX_HP * STAGGER_RATIO:
		_begin_stagger(cavern, unit, data)
		current = data["phase"]
	if data["engaged"] == true and current not in ["DOWNED", "RISING"]:
		var can_start: bool = current == "STALK" and _flat(unit.global_position, leader.global_position) >= 3.0 \
			and not unit.is_staggered() and float(unit._npc_guard_remaining) <= 0.0
		if BossMechanics.tick(unit, leader, delta, can_start):
			_animate(unit, delta)
			GameState.spatial_index.update_unit(unit)
			return
	match current:
		"IDLE":
			_tick_idle(cavern, unit, data, leader, delta)
		"STALK":
			_tick_stalk(cavern, unit, data, leader, delta)
		"RETURN":
			_tick_return(cavern, unit, data, leader, delta)
		"THRUST_TELL", "BASH_TELL":
			_tick_tell(cavern, unit, data, leader, delta)
		"THRUST":
			_tick_thrust(cavern, unit, data, leader, delta)
		"BASH_LUNGE":
			_tick_lunge(cavern, unit, data, leader, delta)
		"RECOVER", "STAGGER":
			unit.velocity = Vector3.ZERO
			data["timer"] = float(data["timer"]) - delta
			if float(data["timer"]) <= 0.0:
				data["phase"] = "STALK"
	# A retry may have unloaded him this frame.
	if not is_instance_valid(unit) or unit.is_queued_for_deletion() or not unit.is_inside_tree():
		return
	_animate(unit, delta)
	if GameState.spatial_index != null and unit._index_registered:
		GameState.spatial_index.update_unit(unit)


## HumanUnit's animation step would slide knockback a second time and clamp him to the valley's bounds,
## far outside the cave. The den's own knockback has already run, so the step sees none.
# The shrine approach lies outside the regular den attack leash. Mark a fixed
# patch of floor here once, then return to the normal masked attack rotation.
const VOW_SECONDS := 2.2


static func start_vow(cavern, unit, at: Vector3) -> void:
	engage(cavern, unit)
	var data := state_of(unit)
	var center := BossMechanics._ground(unit, at)
	data.center = center
	data.phase = "VOW"
	data.timer = VOW_SECONDS
	data.motion_duration = VOW_SECONDS
	data.motion_attack = "VOW"
	_face(unit, center)
	data.bash_warning = CombatVFX.spawn_boss_warning(unit, center, center, BossMechanics.MOVES.shockwave.width, "ring",
		func(point: Vector3) -> Vector3:
			return BossMechanics._ground(unit, point) if _exposed(cavern, unit, center, point) else Vector3.INF)
	cavern._refresh_hud()


static func _exposed(cavern, unit, center: Vector3, at: Vector3) -> bool:
	return cavern.is_valid_saved_actor_position(at) and BossMechanics.line_clear(unit,
		center + Vector3.UP * 0.55, at + Vector3.UP * 0.55)


static func _tick_vow(cavern, unit, data: Dictionary, leader, delta: float) -> void:
	if not is_instance_valid(data.bash_warning):
		_recover(data, 1.15)
		return
	if not is_instance_valid(leader) or not GameState.player_controller._can_use_melee():
		return
	data.timer -= delta
	CombatVFX.update_boss_warning(data.bash_warning, clampf(1.0 - data.timer / VOW_SECONDS, 0.0, 1.0))
	_animate(unit, delta)
	if data.timer > 0:
		return
	var center: Vector3 = data.center
	var spec: Dictionary = BossMechanics.MOVES.shockwave
	_recover(data, 1.15)
	cavern._refresh_hud()
	CombatVFX.spawn_heavy_impact(center, -1.0)
	var guide = cavern.story.companion
	if is_instance_valid(guide) and _flat(guide.global_position, center) <= spec.width and _exposed(cavern, unit, center, guide.global_position):
		cavern.story.down_guide()
	var at: Vector3 = leader.global_position
	if _flat(at, center) <= spec.width and _exposed(cavern, unit, center, at):
		BossMechanics.apply_hit(unit, leader, BossMechanics._damage(unit, spec), BossMechanics.IMPACT_WEAPON, (at - unit.global_position).normalized())


static func _animate(unit: Node, delta: float) -> void:
	var push: Vector3 = unit.get("_knockback_vel")
	unit.set("_knockback_vel", Vector3.ZERO)
	unit._update_procedural_animation(delta)
	unit.set("_knockback_vel", push)
	unit.get_node("AshHornBody").advance(unit, delta, phase(unit), unit.get_meta(BossMechanics.META, {}))


## The timers HumanUnit would run in its own frame: guard, posture, stun and the hit flash.
static func _tick_timers(unit: Node, data: Dictionary, delta: float) -> void:
	unit._update_hit_flash(delta)
	unit._npc_guard_remaining = maxf(0.0, float(unit._npc_guard_remaining) - delta)
	if float(unit._npc_guard_remaining) <= 0.0:
		unit._npc_parry_ready = false
	if float(unit._npc_stamina) < 100.0 and unit._npc_melee_swing == null and float(unit._npc_guard_remaining) <= 0.0:
		var recovery := maxf(0.0, delta - float(unit._npc_rest_delay))
		unit._npc_rest_delay = maxf(0.0, float(unit._npc_rest_delay) - delta)
		unit._npc_stamina = minf(100.0, float(unit._npc_stamina) + recovery * 13.0)
	unit._stun_remaining = maxf(0.0, float(unit._stun_remaining) - delta)
	unit._stun_immunity_remaining = maxf(0.0, float(unit._stun_immunity_remaining) - delta)
	unit._stagger_remaining = maxf(0.0, float(unit._stagger_remaining) - delta)
	data["cd"] = maxf(0.0, float(data["cd"]) - delta)
	data["guard_cd"] = maxf(0.0, float(data["guard_cd"]) - delta)


static func _tick_idle(cavern, unit: Node, data: Dictionary, leader: CharacterBody3D, delta: float) -> void:
	var at: Vector3 = unit.global_position
	if _flat(at, home()) > 0.5:
		_step(unit, home(), WALK_SPEED, delta)
		return
	unit.velocity = Vector3.ZERO
	if not in_den(leader.global_position) or _leader_down(leader):
		return
	if data["engaged"] == true or float(unit.hp) < MAX_HP or (_flat(at, leader.global_position) <= NOTICE_RANGE and cavern.has_line_of_sight(unit, leader)):
		engage(cavern, unit)


static func _tick_return(cavern, unit: Node, data: Dictionary, leader: CharacterBody3D, delta: float) -> void:
	if in_den(leader.global_position) and not _leader_down(leader):
		data["phase"] = "STALK"
		return
	if _step(unit, home(), WALK_SPEED, delta) <= 0.0002:
		data["phase"] = "IDLE"
		_face(unit, entry_point())


static func _tick_stalk(cavern, unit: Node, data: Dictionary, leader: CharacterBody3D, delta: float) -> void:
	if not in_den(leader.global_position) or _leader_down(leader):
		data["phase"] = "RETURN"
		return
	unit.velocity = Vector3.ZERO
	if unit.is_staggered() or float(unit._npc_guard_remaining) > 0.0:
		return
	var target := leader.global_position
	var distance := _flat(unit.global_position, target)
	var sees: bool = cavern.has_line_of_sight(unit, leader)
	# Reads the Chieftain's own windup: a swing he can see coming meets his shield (O18 guard, posture and break).
	var controller: Node = GameState.player_controller
	if sees and distance < 3.4 and float(data["guard_cd"]) <= 0.0 and is_instance_valid(controller) \
			and controller.leader_unit == leader and (controller._chieftain_combat.windup or controller._chieftain_combat.active()):
		_face(unit, target)
		unit._npc_guard_remaining = GUARD_SECONDS
		data["guard_cd"] = GUARD_COOLDOWN
		return
	var next := next_attack(data)
	var reach := thrust_reach(unit, leader) if next == "THRUST" else BASH_START
	if sees and float(data["cd"]) <= 0.0 and distance <= reach + 0.25:
		start_attack(cavern, unit, next)
		return
	var away: Vector3 = unit.global_position - target
	away.y = 0.0
	away = away.normalized() if away.length_squared() > 0.0001 else -(unit as Node3D).global_basis.z
	if distance > reach * 0.9 or not sees:
		_step(unit, target + away * reach * 0.8, WALK_SPEED, delta)
	else:
		# Circle at reach while the next attack readies, instead of standing on the spear's point.
		var goal := target + away.rotated(Vector3.UP, 0.55 * float(data["side"])) * reach
		if _step(unit, goal, CIRCLE_SPEED, delta, false) <= 0.0002:
			data["side"] = -float(data["side"])
		_face(unit, target)


static func next_attack(data: Dictionary) -> String:
	var pattern: Array = ENRAGED_PATTERN if data["enraged"] == true else PATTERN
	return str(pattern[int(data["step"]) % pattern.size()])


static func thrust_reach(unit: Node, leader: Node3D) -> float:
	if is_instance_valid(unit._skinned_trial) and is_instance_valid(leader):
		return clampf(NpcMeleeSwing.approach_distance(unit, leader, "SPEAR_THRUST"), 1.2, 2.2)
	return 1.6


## Begins a telegraphed attack now. The verifier calls this to drive each phase on demand.
static func start_attack(cavern, unit: Node, attack: String) -> void:
	var data := state_of(unit)
	var leader: Node3D = GameState.get_faction_leader(0) as Node3D
	if data.is_empty() or not is_instance_valid(leader):
		return
	data["engaged"] = true
	data["step"] = int(data["step"]) + 1
	_face(unit, leader.global_position)
	unit.velocity = Vector3.ZERO
	unit._npc_guard_remaining = 0.0
	if attack == "BASH":
		data["phase"] = "BASH_TELL"
		data["timer"] = BASH_TELL
		data["motion_duration"] = BASH_TELL
		data["last_bash"] = ""
		data["motion_hit_timer"] = -1.0
		unit.is_crouching = true
		var start: Vector3 = unit.global_position
		var finish := start - (unit as Node3D).global_basis.z * (BASH_LUNGE_DISTANCE + BASH_REACH)
		data["bash_warning"] = CombatVFX.spawn_boss_warning(unit, start, finish, BASH_REACH * 0.66, "lane",
			func(at: Vector3) -> Vector3: return BossMechanics._warning_point(unit, start, at))
		CombatVFX.spawn_damage_popup(unit, "Shield bash!", BASH_COLOR, 1.15, 1.6)
		cavern._play_sfx("guard_block", unit.global_position, 0.04, -3.0)
		if data["told_bash"] != true:
			data["told_bash"] = true
			GameState.push_log("Ash Horn crouches behind his shield to charge. A held guard will not stop a bash: step aside or roll with [%s]." % Preferences.keybind_text("roll"), "warning")
	else:
		data["phase"] = "THRUST_TELL"
		data["timer"] = THRUST_TELL
		data["motion_duration"] = THRUST_TELL
		data["last_thrust"] = ""
		data["motion_hit_timer"] = -1.0
		# The javelin draw pulls the spear back to the shoulder: the thrust's tell.
		unit._ranged_aim_remaining = THRUST_TELL
		CombatVFX.spawn_damage_popup(unit, "Spear thrust!", TELL_COLOR, 1.1, 1.6)
		cavern._play_sfx("melee_swing", unit.global_position, 0.02, -8.0)


static func _tick_tell(cavern, unit: Node, data: Dictionary, leader: CharacterBody3D, delta: float) -> void:
	unit.velocity = Vector3.ZERO
	if unit.is_staggered():
		# A Chieftain stun interrupts the tell, as it would any O18 swing.
		_cancel_attack(unit)
		data["phase"] = "STALK"
		data["cd"] = 0.6
		return
	var bash: bool = data["phase"] == "BASH_TELL"
	if not bash and float(data["timer"]) > 0.2:
		_face(unit, leader.global_position)
	data["timer"] = float(data["timer"]) - delta
	if bash:
		CombatVFX.update_boss_warning(data.get("bash_warning"), 1.0 - float(data["timer"]) / BASH_TELL)
	if float(data["timer"]) > 0.0:
		return
	if bash:
		unit.is_crouching = false
		var direction: Vector3 = -(unit as Node3D).global_basis.z
		direction.y = 0.0
		data["dir"] = direction.normalized()
		data["lunged"] = 0.0
		data["phase"] = "BASH_LUNGE"
		data["timer"] = BASH_LUNGE
		data["motion_duration"] = BASH_LUNGE
		data["motion_attack"] = "BASH_LUNGE"
		# The shield leads the lunge, so a strike into it is guarded.
		unit._npc_guard_remaining = BASH_LUNGE
		cavern._play_sfx("melee_swing", unit.global_position, 0.05, -2.0)
		return
	unit._ranged_aim_remaining = 0.0
	var duration := THRUST_FALLBACK_SECONDS
	var swing := NpcMeleeSwing.new()
	var weapon: Dictionary = GameData.WEAPON_DEFS["STONE_SPEAR"]
	if NpcMeleeSwing.uses_contact(unit, leader) and swing.prepare(unit, leader, "SPEAR_THRUST", weapon, THRUST_DAMAGE, false):
		swing.duration *= THRUST_SLOW
		duration = swing.duration
		unit._npc_melee_swing = swing
	data["phase"] = "THRUST"
	data["timer"] = duration
	data["motion_duration"] = duration
	data["motion_attack"] = "THRUST"
	data["fallback"] = unit._npc_melee_swing == null
	data["hitstop"] = 0.0
	unit.play_attack_animation("SPEAR_THRUST", duration)
	cavern._play_sfx("melee_swing", unit.global_position, 0.06, -1.0)


static func _tick_thrust(cavern, unit: Node, data: Dictionary, leader: CharacterBody3D, delta: float) -> void:
	unit.velocity = Vector3.ZERO
	var step := delta
	if float(data["hitstop"]) > 0.0:
		step = delta * ChieftainCombat.HITSTOP_RATE
		data["hitstop"] = maxf(0.0, float(data["hitstop"]) - delta)
	data["timer"] = float(data["timer"]) - step
	var swing: RefCounted = unit._npc_melee_swing
	if swing != null:
		var contact: Dictionary = swing.advance(unit, step)
		var blade: PackedVector3Array = swing.contact_blade()
		if swing.finished:
			unit._npc_melee_swing = null
		if not contact.is_empty():
			_land_thrust(cavern, unit, data, leader, blade, contact)
	elif data.get("fallback") == true and str(data["last_thrust"]).is_empty() \
			and float(data["timer"]) <= THRUST_FALLBACK_SECONDS * 0.45:
		# Without the skinned rig the thrust lands by reach and facing at the strike phase.
		var toward: Vector3 = leader.global_position - unit.global_position
		toward.y = 0.0
		if toward.length() <= thrust_reach(unit, leader) + 0.35 and toward.normalized().dot(-(unit as Node3D).global_basis.z) >= 0.5 \
				and cavern.has_line_of_sight(unit, leader):
			_land_thrust(cavern, unit, data, leader, PackedVector3Array(), {"point": leader.global_position + Vector3.UP * 1.1})
		else:
			data["last_thrust"] = "MISS"
	if unit._npc_melee_swing == null and (float(data["timer"]) <= 0.0 or data.get("fallback") != true or unit.is_staggered()):
		if str(data["last_thrust"]).is_empty():
			data["last_thrust"] = "MISS"
		_recover(data, PARRIED_RECOVER if data["last_thrust"] in ["PARRY", "DEFLECT"] else THRUST_RECOVER)


static func _land_thrust(cavern, unit: Node, data: Dictionary, leader: CharacterBody3D, blade: PackedVector3Array, contact: Dictionary) -> void:
	var controller: Node = GameState.player_controller
	data["hitstop"] = ChieftainCombat.HITSTOP_SECONDS
	data["motion_hit_timer"] = maxf(0.0, float(data["timer"]))
	if is_instance_valid(controller) and controller.leader_unit == leader:
		if controller.try_deflect_melee(unit, blade):
			data["last_thrust"] = "DEFLECT"
			_tell_parry(data)
			return
		var factor: float = controller.defend_melee(unit, contact)
		if factor <= 0.0:
			# defend_melee has staggered him: the parry opens the longest thrust recovery.
			data["last_thrust"] = "PARRY"
			_tell_parry(data)
			return
		data["last_thrust"] = "GUARD" if factor < 1.0 else "HIT"
		var weapon: Dictionary = GameData.WEAPON_DEFS["STONE_SPEAR"]
		if factor < 1.0:
			weapon = weapon.duplicate()
			weapon["knockback_chance"] = 0.0
		_hurt_leader(cavern, unit, leader, THRUST_DAMAGE * factor, weapon, contact)
		return
	data["last_thrust"] = "HIT"
	_hurt_leader(cavern, unit, leader, THRUST_DAMAGE, GameData.WEAPON_DEFS["STONE_SPEAR"], contact)


static func _tell_parry(data: Dictionary) -> void:
	if data["told_parry"] != true:
		data["told_parry"] = true
		GameState.push_log("Parried! Ash Horn reels from his own thrust. Strike now.", "success")


static func _tick_lunge(cavern, unit: Node, data: Dictionary, leader: CharacterBody3D, delta: float) -> void:
	var direction: Vector3 = data["dir"]
	var left := maxf(0.0, BASH_LUNGE_DISTANCE - float(data["lunged"]))
	var travel := minf(left, BASH_LUNGE_DISTANCE / BASH_LUNGE * delta)
	if travel > 0.0:
		data["lunged"] = float(data["lunged"]) + maxf(travel * 0.25, _step(unit, unit.global_position + direction * travel, travel / maxf(delta, 0.001), delta, false))
	_face(unit, unit.global_position + direction)
	data["timer"] = float(data["timer"]) - delta
	if str(data["last_bash"]).is_empty():
		var toward: Vector3 = leader.global_position - unit.global_position
		toward.y = 0.0
		if toward.length() <= BASH_REACH and toward.normalized().dot(direction) >= 0.4 and not _leader_down(leader) \
				and not leader.is_dodge_evading() and cavern.has_line_of_sight(unit, leader):
			_land_bash(cavern, unit, data, leader, toward.normalized())
	if float(data["timer"]) > 0.0:
		return
	unit._npc_guard_remaining = 0.0
	if str(data["last_bash"]).is_empty():
		data["last_bash"] = "WHIFF"
		unit._stagger_remaining = maxf(float(unit._stagger_remaining), 0.35)
		CombatVFX.spawn_damage_popup(unit, "Off balance!", TELL_COLOR, 1.05, 1.4)
		if data["told_whiff"] != true:
			data["told_whiff"] = true
			GameState.push_log("Ash Horn's bash meets only air and he stumbles. Strike while he recovers!", "success")
		_recover(data, BASH_WHIFF_RECOVER)
	else:
		_recover(data, BASH_RECOVER)


## A bash through a held guard breaks it: the guard drops, the Chieftain loses posture and staggers.
static func _land_bash(cavern, unit: Node, data: Dictionary, leader: CharacterBody3D, direction: Vector3) -> void:
	data["motion_hit_timer"] = maxf(0.0, float(data["timer"]))
	var controller: Node = GameState.player_controller
	var combat: RefCounted = controller._chieftain_combat if is_instance_valid(controller) and controller.leader_unit == leader else null
	var contact := {"point": leader.global_position + Vector3.UP * 1.1, "direction": direction}
	if combat != null and combat.guarding:
		data["last_bash"] = "GUARD_BREAK"
		combat.solid.release_all()
		combat.spend(minf(float(combat.stamina), GUARD_BREAK_STAMINA))
		combat.guard_impact_kind = "BREAK"
		combat.guard_impact_age = 0.0
		leader._stagger_remaining = maxf(float(leader._stagger_remaining), GUARD_BREAK_STAGGER)
		leader._interrupt_attack_for_stagger()
		cavern._play_sfx("guard_break", leader.global_position, 0.04, 0.0)
		CombatVFX.spawn_damage_popup(leader, "GUARD BREAK!", BASH_COLOR, 1.2, 1.8)
		if data["told_break"] != true:
			data["told_break"] = true
			GameState.push_log("The bash smashes through your guard! Holding guard will not stop it: step aside or roll with [%s]." % Preferences.keybind_text("roll"), "warning")
		var weapon := BASH_WEAPON.duplicate()
		weapon["knockback_chance"] = 0.0
		_hurt_leader(cavern, unit, leader, BASH_GUARD_BREAK_DAMAGE, weapon, contact)
	else:
		data["last_bash"] = "HIT"
		cavern._play_sfx("club_smash", leader.global_position, 0.06, -2.0)
		_hurt_leader(cavern, unit, leader, BASH_DAMAGE, BASH_WEAPON, contact)


## Ash Horn never kills the Chieftain: a blow that would wakes them at the den threshold for a clean retry.
static func _hurt_leader(cavern, unit: Node, leader: CharacterBody3D, damage: float, weapon: Dictionary, contact: Dictionary) -> void:
	GameState.notify_combat_audio(14.0)
	if damage <= 0.0 or leader.is_dodge_evading():
		return
	if float(leader.hp) - damage <= 1.0:
		cavern.on_chieftain_bested()
		return
	var direction: Vector3 = contact.get("direction", leader.global_position - unit.global_position)
	leader.take_damage(damage, unit, Placement.OPPONENT_FACTION, weapon, direction, GameData.HitZone.TORSO, contact)


static func _begin_stagger(cavern, unit: Node, data: Dictionary) -> void:
	_cancel_attack(unit)
	data["staggered"] = true
	data["enraged"] = true
	data["engaged"] = true
	data["phase"] = "STAGGER"
	data["timer"] = STAGGER_SECONDS
	data["motion_duration"] = STAGGER_SECONDS
	data["step"] = 0
	unit._stun_remaining = STAGGER_SECONDS
	unit._stagger_remaining = STAGGER_SECONDS
	unit._stun_immunity_remaining = STAGGER_SECONDS + 4.0
	unit.velocity = Vector3.ZERO
	cavern._play_sfx("stun_daze", unit.global_position, 0.04, 0.0)
	CombatVFX.spawn_damage_popup(unit, "STAGGERED!", BASH_COLOR, 1.3, 2.4)
	GameState.push_log("Ash Horn staggers, gasping! Press the attack while he reels.", "success")
	cavern._refresh_hud()


static func start_rise(cavern, unit, elapsed: float = 0.0) -> void:
	_cancel_attack(unit)
	# A hit may land during a leap. Resume and transform on the floor.
	unit.global_position.y = _floor(unit.global_position) + 0.04
	var data := state_of(unit)
	data.phase = "RISING"
	data.engaged = true
	data.timer = RISE_SECONDS - elapsed
	unit._unregister_from_index()
	unit.collision_layer = 0
	unit.velocity = Vector3.ZERO
	unit._knockback_vel = Vector3.ZERO
	unit.hp = 1.0
	unit._hp_bg.hide()
	unit._hp_fill.hide()
	unit.get_node("AshHornBody").rise(elapsed / RISE_SECONDS, 0.0)
	if elapsed == 0.0:
		cavern._play_sfx("cave_rockfall_c", unit.global_position, 0.0, -4.0)
		GameState.push_log("The mask cracks. Something beneath it is still alive.", "warning")
	cavern._refresh_hud()


static func _rise(cavern, unit, data: Dictionary, delta: float) -> void:
	data.timer = maxf(0.0, data.timer - delta)
	unit.get_node("AshHornBody").rise(1.0 - data.timer / RISE_SECONDS, delta)
	if data.timer > 0.0:
		return
	cavern.ascended = true
	_arm_beast(unit)
	unit._register_in_index()
	unit._update_hp_bar()
	engage(cavern, unit)
	cavern._refresh_hud()


static func _arm_beast(unit) -> void:
	unit.set_meta("ascendant", true)
	unit.set_meta(META, _fresh_state())
	if unit.has_meta(BossMechanics.META):
		unit.remove_meta(BossMechanics.META)
	unit.unit_name = ASCENDANT
	unit.collision_layer = unit.get_meta("armed_layer", 1)
	unit._foot_shape.radius = 0.68
	unit._foot_shape.height = 2.1
	unit._collider.position.y = 1.05
	unit._stagger_remaining = 0.0
	unit._stun_remaining = 0.0
	unit.combat_wounds.clear()
	unit.equipped_offhand_id = "NONE"
	unit.equipped_weapon_id = "UNARMED"
	unit.hp = BEAST_HP
	unit.max_hp = BEAST_HP


static func _beast(cavern, unit, data: Dictionary, leader, delta: float) -> void:
	if not in_den(leader.global_position) or _leader_down(leader):
		BossMechanics.stop(unit)
		data.phase = "IDLE"
		data.engaged = false
		_step(unit, home(), WALK_SPEED, delta)
	else:
		if not data.engaged:
			engage(cavern, unit)
		if not BossMechanics.tick(unit, leader, delta, not unit.is_staggered()):
			if not is_instance_valid(unit) or unit.is_queued_for_deletion():
				return
			_face(unit, leader.global_position)
			if _flat(unit.global_position, leader.global_position) > 2.25:
				_step(unit, leader.global_position, 3.6, delta)
			else:
				unit.velocity = Vector3.ZERO
	if not is_instance_valid(unit) or unit.is_queued_for_deletion():
		return
	var move := BossMechanics.state(unit)
	unit.get_node("AshHornBody").advance(unit, delta, "RECOVER" if move.mode == "recover" else data.phase, move)
	GameState.spatial_index.update_unit(unit)


static func down(cavern, unit: Node) -> void:
	var data := state_of(unit)
	if data.is_empty() or data["phase"] in ["DOWNED", "RISING"]:
		return
	_cancel_attack(unit)
	data["phase"] = "DOWNED"
	data["timer"] = DOWN_SECONDS
	unit.hp = 1.0
	unit.velocity = Vector3.ZERO
	unit.set("_knockback_vel", Vector3.ZERO)
	unit._stun_remaining = DOWN_SECONDS
	unit._stagger_remaining = DOWN_SECONDS
	# Out of every query and in no one's way: nothing can strike him again or be blocked by him.
	unit._unregister_from_index()
	unit.collision_layer = 0
	for bar: Variant in [unit._hp_bg, unit._hp_fill, unit._selection_ring]:
		if bar is Node3D and is_instance_valid(bar):
			(bar as Node3D).visible = false
	CombatVFX.spawn_damage_popup(unit, "SHRINE BROKEN", Color(1.0, 0.72, 0.22), 1.3, 2.2)
	cavern._play_sfx("stun_daze", unit.global_position, 0.04, -2.0)


## Removes him with no corpse, loot or XP; HumanUnit's exit unregisters him from the spatial index.
static func unload(unit: Node) -> void:
	if not is_instance_valid(unit):
		return
	unit._npc_melee_swing = null
	var parent: Node = unit.get_parent()
	if parent != null:
		parent.remove_child(unit)
	unit.queue_free()


static func _cancel_attack(unit: Node) -> void:
	BossMechanics.stop(unit)
	_clear_bash_warning(state_of(unit))
	unit._npc_melee_swing = null
	unit._ranged_aim_remaining = 0.0
	unit._npc_guard_remaining = 0.0
	if unit.is_crouching:
		unit.is_crouching = false


static func _recover(data: Dictionary, seconds: float) -> void:
	_clear_bash_warning(data)
	data["phase"] = "RECOVER"
	data["timer"] = seconds
	data["motion_duration"] = seconds
	data["cd"] = seconds + (ENRAGED_GAP if data["enraged"] == true else ATTACK_GAP) * 0.5
	data["guard_cd"] = maxf(float(data["guard_cd"]), seconds)


static func _clear_bash_warning(data: Dictionary) -> void:
	var warning: Variant = data.get("bash_warning")
	if is_instance_valid(warning):
		warning.hide()
		warning.queue_free()
	data.erase("bash_warning")


## Strike knockback slides against the rock and pillars and never carries him out of the den.
static func apply_knockback(unit: Node, delta: float) -> void:
	var push: Vector3 = unit.get("_knockback_vel")
	push.y = 0.0
	if push.length_squared() <= 0.04:
		unit.set("_knockback_vel", Vector3.ZERO)
		return
	var before: Vector3 = unit.global_position
	unit.move_and_collide(push * delta)
	var after: Vector3 = unit.global_position
	if not in_den(after):
		unit.global_position = before
		unit.set("_knockback_vel", Vector3.ZERO)
		return
	unit.global_position = Vector3(after.x, Layout.ORIGIN.y + _floor(after) + 0.04, after.z)
	unit.set("_knockback_vel", push.lerp(Vector3.ZERO, minf(1.0, 10.0 * delta)))


## One ground step toward a goal inside the den, sliding around pillars. Returns the distance moved.
static func _step(unit: Node, goal: Vector3, speed: float, delta: float, face_travel: bool = true) -> float:
	var from: Vector3 = unit.global_position
	var offset := Vector2(goal.x - from.x, goal.z - from.z)
	if offset.length() < 0.05 or delta <= 0.0:
		unit.velocity = Vector3.ZERO
		return 0.0
	var flat := offset.limit_length(speed * delta)
	var motion := Vector3(flat.x, 0.0, flat.y)
	var blocked: KinematicCollision3D = unit.move_and_collide(motion, true)
	if blocked != null:
		motion = motion.slide(blocked.get_normal())
		motion.y = 0.0
	var landing := from + motion
	if motion.length_squared() < 0.000001 or not in_den(landing):
		unit.velocity = Vector3.ZERO
		return 0.0
	unit.move_and_collide(motion)
	var after: Vector3 = unit.global_position
	unit.global_position = Vector3(after.x, Layout.ORIGIN.y + _floor(after) + 0.04, after.z)
	var moved: Vector3 = unit.global_position - from
	moved.y = 0.0
	unit.velocity = moved / delta
	if face_travel and moved.length_squared() > 0.00001:
		_face(unit, unit.global_position + moved)
	return moved.length()


static func _face(unit: Node, point: Vector3) -> void:
	var flat: Vector3 = point - unit.global_position
	if Vector2(flat.x, flat.z).length_squared() > 0.0004:
		unit.rotation.y = atan2(-flat.x, -flat.z)


static func _leader_down(leader: Node3D) -> bool:
	return leader.get("is_dead") == true or (leader.has_method("is_out_of_commission") and leader.is_out_of_commission())


static func _floor(point: Vector3) -> float:
	return Layout.floor_y(Vector2(point.x - Layout.ORIGIN.x, point.z - Layout.ORIGIN.z))


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
