extends RefCounted
## Saddle combat: gallop, momentum, rider and mount hit routing, trample, horn charge and mount death.

const Farming = preload("res://scripts/core/farming_rules.gd")
const ArenaRules = preload("res://scripts/core/arena_rules.gd")
const CombatVFX = preload("res://scripts/core/combat_vfx.gd")
const HumanRagdoll = preload("res://scripts/entities/human_ragdoll.gd")
const GroundRiding = preload("res://scripts/entities/ground_riding.gd")
const MountedSteering = preload("res://scripts/entities/mounted_steering.gd")

const MOMENTUM_BONUS := 0.6
const MOMENTUM_WEIGHTS := {
	GameData.DamageType.STAB: 1.0, GameData.DamageType.BLUNT: 0.8, GameData.DamageType.SLASH: 0.6,
}
const GALLOP_ORDER_FRAMES := 12
const IMPACT_SHARE := 0.6
const TRAMPLE_MARGIN := 0.6
const TRAMPLE_DOT := 0.8192 # 35 degrees on either side
const HORN_RANGE := 3.0
const HORN_DOT := 0.9397 # 20 degrees on either side
const HORN_COOLDOWN := 6.0
const FALL_DAMAGE := 0.08
const FALL_STAGGER := 1.5
## Foot attackers without an animated sweep strike the rider or the mount of a small mount equally often.
const SMALL_MOUNT_SHARE := 0.5
const AIM_DOWN := Vector2(2.0, 1.0)
const AIM_CONE := 0.7
## How far below the chest an animal's body must sit before a strike on foot pitches down to it.
const LOW_TARGET_DROP := 0.35


static func mount_of(unit: Node) -> CharacterBody3D:
	if not is_instance_valid(unit) or unit.get("_mounted") != true:
		return null
	var animal: Variant = unit._bonded_mount
	if not is_instance_valid(animal) or animal.rider_unit_id != unit.unit_id:
		var player: Node = GameState.player_controller
		animal = player._mounted_animal if is_instance_valid(player) and player.leader_unit == unit else null
	return animal as CharacterBody3D if is_instance_valid(animal) and not animal.is_dead else null


static func rider_of(animal: Node) -> CharacterBody3D:
	if animal.rider_unit_id <= 0:
		return null
	if is_instance_valid(animal._bonded_rider) and animal._bonded_rider.unit_id == animal.rider_unit_id:
		return animal._bonded_rider
	var player: Node = GameState.player_controller
	if is_instance_valid(player) and player._mounted_animal == animal and is_instance_valid(player.leader_unit):
		return player.leader_unit
	return null


static func gallop_speed(rider: Node, animal: Node) -> float:
	return float(rider.move_speed) * float(animal.mount_profile["speed_mult"]) * Farming.GALLOP_MULT


static func can_gallop(rider: Node, animal: Node) -> bool:
	var ride: MountedSteering = rider._mount_steering
	return Farming.GALLOP_SECONDS.has(animal.animal_type) \
		and animal.mount_stamina > (0.0 if ride.galloping else Farming.GALLOP_RESTART)


## Spend or recover the mount's pool and report whether it gallops this tick.
static func advance_gallop(rider: Node, animal: Node, wanted: bool, delta: float) -> bool:
	var ride: MountedSteering = rider._mount_steering
	ride.galloping = wanted and can_gallop(rider, animal)
	if not ride.galloping:
		rest(animal, delta)
		return false
	animal.mount_stamina = maxf(0.0, animal.mount_stamina - delta / float(Farming.GALLOP_SECONDS[animal.animal_type]))
	return true


static func rest(animal: Node, delta: float) -> void:
	animal.mount_stamina = minf(1.0, animal.mount_stamina + delta / Farming.GALLOP_REFILL_SECONDS)


## NPC riders gallop while a Charge order keeps renewing the request.
static func order_gallop(rider: Node) -> void:
	rider._mount_steering.gallop_until = Engine.get_physics_frames() + GALLOP_ORDER_FRAMES


static func advance_npc_gallop(rider: Node, delta: float) -> void:
	advance_gallop(rider, rider._bonded_mount, not rider.is_staggered()
		and Engine.get_physics_frames() <= rider._mount_steering.gallop_until, delta)


## Damage and knockback multiplier for a strike or throw along a direction.
static func momentum(attacker: Variant, direction: Vector3, weapon: Dictionary) -> float:
	if not is_instance_valid(attacker):
		return 1.0
	var animal := mount_of(attacker as Node)
	direction.y = 0.0
	if animal == null or direction.length_squared() < 0.0001:
		return 1.0
	var speed: float = attacker.velocity.dot(direction.normalized())
	var weight := float(MOMENTUM_WEIGHTS.get(int(weapon.get("damage_type", GameData.DamageType.BLUNT)), 0.0))
	return 1.0 + MOMENTUM_BONUS * clampf(speed / gallop_speed(attacker, animal), 0.0, 1.0) * weight


static func with_knockback(weapon: Dictionary, factor: float) -> Dictionary:
	if factor == 1.0 or weapon.is_empty():
		return weapon
	var scaled := weapon.duplicate()
	scaled["knockback_force"] = float(weapon.get("knockback_force", 0.0)) * factor
	return scaled


## Extra strike distance against a target in the saddle, so a foot attacker can stand clear of the mount.
static func target_reach(target: Node) -> float:
	var animal := mount_of(target)
	return MountedSteering.extra_reach(animal) if animal != null else 0.0


## Who takes a blow that has no swept contact. Riders meet riders, and a large mount shields its rider from the ground.
static func struck(attacker: Node, target: Node) -> Node3D:
	var animal := mount_of(target)
	if animal == null or mount_of(attacker) != null:
		return target as Node3D
	var faction: Variant = attacker.get("faction_id") if is_instance_valid(attacker) else null
	if faction != null and animal.is_protected_from(int(faction)):
		return target as Node3D
	if Farming.is_large_mount(animal.animal_type) or randf() < SMALL_MOUNT_SHARE:
		return animal
	return target as Node3D


static func chest_point(unit: Node3D) -> Vector3:
	return unit.global_position + Vector3.UP * ((unit.get_eye_height() - unit._rider_lift) * 0.76 + unit._rider_lift)


## Third person aims on the flat, so a saddle strike pitches towards the people beside the mount.
static func saddle_facing(rider: Node3D, facing: Basis, reach: float) -> Basis:
	var forward := -facing.z
	forward.y = 0.0
	if forward.length_squared() < 0.0001:
		return facing
	forward = forward.normalized()
	var origin := chest_point(rider)
	var ahead := reach + 1.0 + 0.3 * maxf(0.0, rider.velocity.dot(forward))
	var aim := rider.global_position + forward * AIM_DOWN.x + Vector3.UP * AIM_DOWN.y
	var points := PackedVector3Array()
	for unit: Node3D in GameState.spatial_index.query_units_in_radius(rider.global_position, ahead):
		if unit != rider and GameState.is_hostile(int(rider.faction_id), int(unit.faction_id)) and ArenaRules.allows_attack(rider, unit):
			points.append(unit.projectile_aim_point())
	for wild: Node3D in GameState.spatial_index.query_wildlife_in_radius(rider.global_position, ahead):
		if wild.owner_faction < 0 and ArenaRules.allows_attack(rider, wild):
			points.append(wild.projectile_hit_center())
	var nearest := INF
	for point in points:
		var offset := _flat(point - rider.global_position)
		var away := offset.length()
		if away < nearest and (away < 0.1 or forward.dot(offset / away) >= AIM_CONE):
			nearest = away
			aim = point
	var distance := maxf(0.6, _flat(aim - origin).length())
	return Basis.looking_at(forward * distance + Vector3.UP * (aim.y - origin.y))


## Third person aims on the flat too, so a strike on foot pitches down to meet a small hostile animal in front,
## such as the Waking Hollow's whelp, whose body would otherwise pass under a chest-high swing. A target the flat
## swing already meets keeps it, so a third-person blow on a grown hyena follows the same line as first person.
static func ground_facing(fighter: Node3D, facing: Basis, combat: RefCounted) -> Basis:
	var reach: float = combat.reach
	var forward := _flat(-facing.z)
	if forward.length_squared() < 0.0001:
		return facing
	forward = forward.normalized()
	var origin := chest_point(fighter)
	var aim := Vector3.INF
	var target: Node3D = null
	var nearest := INF
	for wild: Node3D in GameState.spatial_index.query_wildlife_in_radius(fighter.global_position, reach + 0.8):
		if wild.owner_faction >= 0 or wild.is_dead or wild.is_protected_from(0) or not ArenaRules.allows_attack(fighter, wild):
			continue
		var point: Vector3 = wild.projectile_hit_center()
		var offset := _flat(point - fighter.global_position)
		var away := offset.length()
		if point.y < origin.y - LOW_TARGET_DROP and away < nearest and (away < 0.1 or forward.dot(offset / away) >= AIM_CONE):
			nearest = away
			aim = point
			target = wild
	if target == null or _flat_swing_meets(combat, origin, target):
		return facing
	# A hostile person in front at least as near keeps the swing on the flat, aimed at them.
	for unit: Node3D in GameState.spatial_index.query_units_in_radius(fighter.global_position, nearest + 0.01):
		if unit == fighter or not GameState.is_hostile(int(fighter.faction_id), int(unit.faction_id)) \
				or unit.get("is_dead") == true or not ArenaRules.allows_attack(fighter, unit):
			continue
		var offset := _flat(unit.global_position - fighter.global_position)
		var away := offset.length()
		if away <= nearest and (away < 0.1 or forward.dot(offset / away) >= AIM_CONE):
			return facing
	var distance := maxf(0.6, _flat(aim - origin).length())
	return Basis.looking_at(forward * distance + Vector3.UP * (aim.y - origin.y))


static func _flat_swing_meets(combat: RefCounted, origin: Vector3, target: Node3D) -> bool:
	var previous := PackedVector3Array()
	for step in 11:
		var blade: PackedVector3Array = combat.sample_blade(origin, float(step) / 10.0)
		if not target.projectile_contact(blade[0], blade[1]).is_empty():
			return true
		if previous.size() == 2 and not target.projectile_contact(previous[1], blade[1]).is_empty():
			return true
		previous = blade
	return false


static func _flat(offset: Vector3) -> Vector3:
	return Vector3(offset.x, 0.0, offset.z)


## Large mounts at speed run over people and small animals. A galloping Triceratops also lowers its horns.
static func advance_impacts(rider: CharacterBody3D, animal: CharacterBody3D) -> void:
	if not Farming.is_large_mount(animal.animal_type) or animal.flight != null or rider.is_staggered():
		return
	# An NPC rider looks for victims on alternate ticks. At a gallop it covers a fifth of its reach in between.
	if not rider.is_player_controlled and rider.is_physics_processing() and ((Engine.get_physics_frames() + int(rider.unit_id)) & 1) != 0:
		return
	var ride: MountedSteering = rider._mount_steering
	var forward := ride.forward()
	var share := clampf(rider.velocity.dot(forward) / gallop_speed(rider, animal), 0.0, 1.0)
	if share <= IMPACT_SHARE or not HumanRagdoll.is_near_detail_source(rider, GameState.nearest_player(rider.global_position)):
		return
	var at := rider.global_position
	var reach: float = animal.get_mount_shape().radius + TRAMPLE_MARGIN
	var reach_sq := reach * reach
	var rider_fid := int(rider.faction_id)
	var arena_active := GameState.is_arena_bout_active()
	var now := Engine.get_physics_frames()
	var check_horn: bool = animal.animal_type == "TRICERATOPS" and ride.galloping and now >= ride.horn_ready
	var horn_best: Node3D = null
	var horn_nearest := HORN_RANGE
	var hostile := {}
	var blow := {}
	for foe: Node3D in GameState.spatial_index.query_units_in_radius(at, MountedSteering.PASS_RANGE):
		if foe == rider or foe.is_wounded or foe.is_dead:
			continue
		var fid := int(foe.faction_id)
		var is_foe: bool
		if hostile.has(fid):
			is_foe = hostile[fid]
		else:
			is_foe = GameState.is_hostile(rider_fid, fid)
			hostile[fid] = is_foe
		if not is_foe or (arena_active and not ArenaRules.allows_attack(rider, foe)):
			continue
		var fp := foe.global_position
		var dy := absf(fp.y - at.y)
		var dx := fp.x - at.x
		var dz := fp.z - at.z
		var d2 := dx * dx + dz * dz
		if check_horn and dy <= Farming.FLIGHT_TARGET_HEIGHT and d2 <= horn_nearest * horn_nearest:
			var dist := sqrt(d2)
			if dist < 0.1 or (dx * forward.x + dz * forward.z) / dist >= HORN_DOT:
				horn_best = foe
				horn_nearest = dist
		if foe.is_leader or foe._mounted:
			continue
		ride.pass_one(rider, foe)
		if d2 <= reach_sq and dy <= Farming.FLIGHT_TARGET_HEIGHT:
			var dist := sqrt(d2)
			if (dist <= 0.1 or (dx * forward.x + dz * forward.z) / dist >= TRAMPLE_DOT) and ride.may_trample(foe):
				if blow.is_empty():
					blow = {"id": "", "name": "Trample", "damage_type": GameData.DamageType.BLUNT,
						"knockback_chance": 1.0, "knockback_force": Farming.TRAMPLE_KNOCKBACK * share}
				foe.take_damage(Farming.TRAMPLE_DAMAGE * share, rider, rider_fid, blow, forward)
	for wild: Node3D in GameState.spatial_index.query_wildlife_in_radius(at, MountedSteering.PASS_RANGE):
		if wild == animal or wild.owner_faction >= 0 or wild.is_dead:
			continue
		if arena_active and not ArenaRules.allows_attack(rider, wild):
			continue
		var wp := wild.global_position
		var dy := absf(wp.y - at.y)
		var dx := wp.x - at.x
		var dz := wp.z - at.z
		var d2 := dx * dx + dz * dz
		if check_horn and (wild.is_aggro or wild.is_boss) and dy <= Farming.FLIGHT_TARGET_HEIGHT and d2 <= horn_nearest * horn_nearest:
			var dist := sqrt(d2)
			if dist < 0.1 or (dx * forward.x + dz * forward.z) / dist >= HORN_DOT:
				horn_best = wild
				horn_nearest = dist
		if wild.is_boss or wild._nests_in_wild or Farming.is_large_mount(wild.animal_type):
			continue
		ride.pass_one(rider, wild)
		if d2 <= reach_sq and dy <= Farming.FLIGHT_TARGET_HEIGHT:
			var dist := sqrt(d2)
			if (dist <= 0.1 or (dx * forward.x + dz * forward.z) / dist >= TRAMPLE_DOT) and ride.may_trample(wild):
				if blow.is_empty():
					blow = {"id": "", "name": "Trample", "damage_type": GameData.DamageType.BLUNT,
						"knockback_chance": 1.0, "knockback_force": Farming.TRAMPLE_KNOCKBACK * share}
				wild.take_damage(Farming.TRAMPLE_DAMAGE * share, rider, rider_fid, blow)
	if check_horn and horn_best != null and is_instance_valid(horn_best) and not horn_best.is_dead:
		ride.horn_ready = now + int(HORN_COOLDOWN * Engine.physics_ticks_per_second)
		_horn_charge(rider, animal, horn_best, forward, share)


static func _horn_target(rider: Node3D, animal: Node3D, forward: Vector3, people: Array) -> Node3D:
	var best: Node3D = null
	var nearest := HORN_RANGE
	var candidates := people.duplicate()
	for wild: Node3D in GameState.spatial_index.query_wildlife_in_radius(rider.global_position, HORN_RANGE):
		if wild != animal and wild.owner_faction < 0 and (wild.is_aggro or wild.is_boss) and ArenaRules.allows_attack(rider, wild):
			candidates.append(wild)
	for foe: Node3D in candidates:
		var offset := _flat(foe.global_position - rider.global_position)
		var distance := offset.length()
		if distance <= nearest and (distance < 0.1 or forward.dot(offset / distance) >= HORN_DOT) \
				and absf(foe.global_position.y - rider.global_position.y) <= Farming.FLIGHT_TARGET_HEIGHT:
			best = foe
			nearest = distance
	return best


static func _horn_charge(rider: Node3D, animal: Node3D, victim: Node3D, forward: Vector3, share: float) -> void:
	animal.play_horn_charge()
	var horns := {"id": "", "name": "Horns", "damage_type": GameData.DamageType.STAB,
		"knockback_chance": 1.0, "knockback_force": Farming.HORN_KNOCKBACK * share}
	var mount := mount_of(victim)
	var target: Node3D = mount if mount != null else victim
	rider._mount_steering.may_trample(victim)
	if target.has_method("get_equipped_weapon_id"):
		target.take_damage(Farming.HORN_DAMAGE * share, rider, int(rider.faction_id), horns, forward)
	else:
		target.take_damage(Farming.HORN_DAMAGE * share, rider, int(rider.faction_id), horns)
	CombatVFX.spawn_heavy_impact(target.global_position + Vector3.UP, 0.0)


## Set the rider of a dying mount down, then apply the fall.
static func throw_rider(animal: CharacterBody3D, killer: Node, killer_faction: int) -> void:
	var rider := rider_of(animal)
	if rider == null:
		if is_instance_valid(animal._bonded_rider):
			GroundRiding.release(animal._bonded_rider)
		return
	var player: Node = GameState.player_controller
	if is_instance_valid(player) and player._mounted_animal == animal:
		GroundRiding.set_down(rider, animal)
		player.dismount_from(animal)
	if is_instance_valid(animal._bonded_rider):
		GroundRiding.release(animal._bonded_rider)
	if rider.is_dead or rider.is_wounded or rider.is_queued_for_deletion():
		return
	rider._stagger_remaining = maxf(rider._stagger_remaining, FALL_STAGGER)
	rider._interrupt_attack_for_stagger()
	var fall: float = rider.max_hp * FALL_DAMAGE
	rider.hp = maxf(0.0, rider.hp - fall)
	rider._update_hp_bar()
	rider._set_hit_flash(0.16)
	CombatVFX.spawn_damage_popup(rider, "-%d" % roundi(fall), Color(1.0, 0.25, 0.22), 1.0)
	if rider.faction_id == 0:
		GameState.push_log("%s is thrown from a dying %s." % [rider.unit_name, animal.animal_name], "warning")
	if rider.hp <= 0.0:
		if rider.is_leader or rider.faction_id < 0:
			rider._die(killer, killer_faction)
		else:
			rider.enter_wounded_state(killer_faction)
