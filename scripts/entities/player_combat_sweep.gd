extends RefCounted
## Chieftain swing contact for PlayerController: melee and player-node harvest sweeps, blade glance, the obstacle ray,
## cleave targeting, the first-person aim point and solo harvest credit. Harvests still go through
## GameState.harvest_player_node(), never creature damage. Stateless; every function takes the controller as `p`.

const ArenaRules = preload("res://scripts/core/arena_rules.gd")
const ChieftainCombat = preload("res://scripts/entities/chieftain_combat.gd")
const CombatVFX = preload("res://scripts/core/combat_vfx.gd")
const FeralRecruitment = preload("res://scripts/core/feral_recruitment.gd")
const MountedCombat = preload("res://scripts/entities/mounted_combat.gd")
const PlayerGathering = preload("res://scripts/core/player_gathering.gd")
const Projectile3D = preload("res://scripts/entities/projectile_3d.gd")
const ProjectileImpact = preload("res://scripts/entities/projectile_impact.gd")
const UnitCombatAI = preload("res://scripts/entities/unit_combat_ai.gd")

const FIRST_PERSON_JAVELIN_RELEASE := 0.22
## World layer 1 and the cave's rock layer 2. A strike that meets a near-vertical static face inside its reach glances.
const STRIKE_OBSTACLE_MASK := 3
const STRIKE_WALL_NORMAL_Y := 0.6


## A blade that meets standing rock inside its reach stops there: contact closes, the arm recoils and stone rings.
static func check_blade_glance(p, before: PackedVector3Array, blade: PackedVector3Array) -> void:
	var chieftain_combat: ChieftainCombat = p._chieftain_combat if is_instance_valid(p._chieftain_combat) else null
	var hit := strike_obstacle(p, blade[0], blade[1])
	if hit.is_empty() and before.size() == 2:
		hit = strike_obstacle(p, before[1], blade[1])
	if hit.is_empty():
		return
	chieftain_combat.register_impact("ROCK")
	chieftain_combat.blade = PackedVector3Array([blade[0], hit["position"]])
	p._play_sfx_3d("stone_mine", hit["position"], 0.12, -4.0)
	GameState.notify_combat_audio(10.0)


static func strike_obstacle(p, from: Vector3, to: Vector3) -> Dictionary:
	var leader_unit: CharacterBody3D = p.leader_unit if is_instance_valid(p.leader_unit) else null
	var query := PhysicsRayQueryParameters3D.create(from, to, STRIKE_OBSTACLE_MASK, [leader_unit.get_rid()])
	query.hit_back_faces = true
	var hit := leader_unit.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return {}
	var collider: Object = hit.get("collider")
	# Units, animals, mounts and damageable buildings are targets, and floors and gentle slopes are not walls.
	if not collider is StaticBody3D or collider.has_method("take_damage") or absf((hit["normal"] as Vector3).y) > STRIKE_WALL_NORMAL_Y:
		return {}
	return hit


static func sweep_chieftain_weapon(p, origin: Vector3, before: PackedVector3Array, blade: PackedVector3Array) -> void:
	var chieftain_combat: ChieftainCombat = p._chieftain_combat if is_instance_valid(p._chieftain_combat) else null
	var leader_unit: CharacterBody3D = p.leader_unit if is_instance_valid(p.leader_unit) else null
	var reach: float = chieftain_combat.reach + 0.8
	for target: Node3D in GameState.spatial_index.query_units_in_radius(origin, reach):
		if target != leader_unit and ArenaRules.allows_attack(leader_unit, target) and can_target_human(p, target):
			var enemy_swing: RefCounted = target._npc_melee_swing
			if enemy_swing != null and not enemy_swing._connected and p.try_deflect_melee(target, enemy_swing.contact_blade()):
				return
			try_swing_contact(p, target, origin, before, blade)
			if not chieftain_combat.active():
				return
	for target: Node3D in GameState.spatial_index.query_wildlife_in_radius(origin, reach + 1.2):
		if ArenaRules.allows_attack(leader_unit, target) and not target.is_protected_from(0):
			try_swing_contact(p, target, origin, before, blade)
	if leader_unit.is_arena_combatant:
		return
	for target: Node3D in GameState.spatial_index.query_buildings_in_radius(origin, reach):
		if target.hp > 0.0 and GameState.is_hostile(0, target.faction_id):
			try_swing_contact(p, target, origin, before, blade)
	if not chieftain_combat.aerial:
		sweep_harvest_nodes(p, origin, before, blade)


## Swing harvesting, a sibling of the combat sweep: the blade or fist strikes a player tree or rock through its
## proxy, never through creature damage. Arena bouts, interiors and saddles do not harvest.
static func sweep_harvest_nodes(p, origin: Vector3, before: PackedVector3Array, blade: PackedVector3Array) -> void:
	var chieftain_combat: ChieftainCombat = p._chieftain_combat if is_instance_valid(p._chieftain_combat) else null
	var leader_unit: CharacterBody3D = p.leader_unit if is_instance_valid(p.leader_unit) else null
	var combat := chieftain_combat
	if not combat.active() or combat.contact_closed or leader_unit.is_arena_combatant or p.is_mounted():
		return
	var interior: Node = p._cave_expedition()
	if interior != null and interior.is_active():
		return
	if not is_instance_valid(GameState.world_node) or not GameState.world_node.has_method("player_nodes"):
		return
	var reach: float = combat.reach + 0.8 + PlayerGathering.ROCK_RADIUS
	for node: Node3D in GameState.world_node.player_nodes():
		var id := str(node.get_meta("player_node_id"))
		# Loose pickups are collected by hand, never struck.
		if not PlayerGathering.is_swing_node(node) or combat.hit_ids.has(node.get_instance_id()) \
				or PlayerGathering.is_felled(GameState, id):
			continue
		if Vector2(node.global_position.x - origin.x, node.global_position.z - origin.z).length() > reach:
			continue
		var point := harvest_contact(p, node, before, blade)
		if point == Vector3.INF:
			continue
		var query := PhysicsRayQueryParameters3D.create(origin, point, 1, [leader_unit.get_rid()])
		if not leader_unit.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			continue
		# One swing, one credit: the node is spent for this stroke whatever the authority answers.
		combat.hit_ids[node.get_instance_id()] = true
		strike_player_node(p, node, point)
		return


static func harvest_contact(_p, node: Node3D, previous: PackedVector3Array, current: PackedVector3Array) -> Vector3:
	var point := PlayerGathering.strike_contact(node, current[0], current[1])
	if point == Vector3.INF and previous.size() == 2:
		point = PlayerGathering.strike_contact(node, previous[1], current[1])
		if point == Vector3.INF:
			point = PlayerGathering.strike_contact(node, previous[0].lerp(current[0], 0.5), previous[1].lerp(current[1], 0.5))
	return point


static func strike_player_node(p, node: Node3D, point: Vector3) -> void:
	var chieftain_combat: ChieftainCombat = p._chieftain_combat if is_instance_valid(p._chieftain_combat) else null
	var leader_unit: CharacterBody3D = p.leader_unit if is_instance_valid(p.leader_unit) else null
	var combat := chieftain_combat
	var data := PlayerGathering.class_data(str(node.get_meta("player_node_class")))
	var tool_id := str(combat.weapon.get("id", "UNARMED"))
	var fist := PlayerGathering.harvest_power(tool_id) == PlayerGathering.FIST_POWER
	combat.register_impact(str(data["impact"]), 0.55 if fist else 1.0)
	if combat.blade.size() == 2:
		combat.blade = PackedVector3Array([combat.blade[0], point])
	p._play_sfx_3d(str(data["cue"]), point, 0.08, -5.0 if fist else -2.0)
	var result := GameState.harvest_player_node(str(node.get_meta("player_node_id")), leader_unit, tool_id)
	if result.get("ok") != true:
		return
	if GameState.is_exhausted and p._harvest_warn_cd <= 0.0:
		p._harvest_warn_cd = 30.0
		GameState.push_log(load("res://scripts/core/daily_cycle.gd").exhaustion_message("harvest"), "warning")
	if result.get("granted") == true:
		credit_solo_harvest(p)
		var label := "+%d %s" % [int(result["amount"]), str(data["label"])]
		CombatVFX.spawn_damage_popup(leader_unit, label, data["color"], 0.95)
		GameState.push_log("%s %s." % [str(data["verb"]), label], "info")
	if result.get("felled") == true:
		GameState.push_log("The tree comes down." if result.get("node_class") == "TREE" else "The rock breaks apart.", "success")
	if result.get("granted") == true:
		p._notify_tutorial_progress()


## A granted yield counts toward the first guide step and the early solo-gathering XP, by swing or by hand.
static func credit_solo_harvest(_p) -> void:
	GameState.tutorial_harvested = true
	GameState.tutorial_harvest_count += 1
	if GameState.tutorial_harvest_count <= FeralRecruitment.SOLO_HARVEST_MILESTONES:
		GameState.award_milestone_xp(0, "solo_harvest:%d" % GameState.tutorial_harvest_count, FeralRecruitment.SOLO_HARVEST_XP, "Solo gathering")


## First-person aim at a standing player node counts as a swing target, so the attack chops instead of inspecting.
static func aims_at_player_node(p) -> bool:
	var camera: Camera3D = p.camera if is_instance_valid(p.camera) else null
	if camera == null or not is_instance_valid(GameState.world_node) or not GameState.world_node.has_method("player_nodes"):
		return false
	var forward := -camera.global_basis.z
	for node: Node3D in GameState.world_node.player_nodes():
		if not PlayerGathering.is_swing_node(node) or PlayerGathering.is_felled(GameState, str(node.get_meta("player_node_id"))):
			continue
		var to_node := PlayerGathering.aim_point(node) - camera.global_position
		if to_node.length() <= 4.5 and forward.dot(to_node.normalized()) >= 0.82:
			return true
	return false


static func try_swing_contact(p, target: Node3D, origin: Vector3, previous: PackedVector3Array, current: PackedVector3Array) -> void:
	var chieftain_combat: ChieftainCombat = p._chieftain_combat if is_instance_valid(p._chieftain_combat) else null
	var leader_unit: CharacterBody3D = p.leader_unit if is_instance_valid(p.leader_unit) else null
	var combat := chieftain_combat
	var id := target.get_instance_id()
	if combat.hit_ids.has(id) or (target.has_method("is_dodge_evading") and target.is_dodge_evading()):
		return
	var contact := swing_contact(p, target, previous, current)
	if contact.is_empty():
		return
	# One swing meets a rider or their mount, whichever surface is nearer.
	var mount := MountedCombat.mount_of(target)
	var rider: CharacterBody3D = MountedCombat.rider_of(target) if target.has_method("projectile_hit_center") else null
	if mount != null and not mount.is_protected_from(0):
		var mount_contact := swing_contact(p, mount, previous, current)
		if not mount_contact.is_empty() and origin.distance_squared_to(mount_contact.get("entry", mount_contact["point"])) < origin.distance_squared_to(contact["point"]):
			rider = target as CharacterBody3D
			target = mount
			contact = mount_contact
	elif rider != null and combat.hit_ids.has(rider.get_instance_id()):
		return
	var obstacle_mask := 1
	var cave: Node = GameState.interior_at(origin)
	if (combat.aerial or combat.held != null) and is_instance_valid(cave) and cave.is_cave_position(origin):
		obstacle_mask |= 2
	var query := PhysicsRayQueryParameters3D.create(origin, contact["point"], obstacle_mask, [leader_unit.get_rid()])
	if (obstacle_mask & 2) != 0:
		query.hit_back_faces = true
	var obstacle := leader_unit.get_world_3d().direct_space_state.intersect_ray(query)
	if not obstacle.is_empty() and obstacle.get("collider") != target and (rider == null or obstacle.get("collider") != rider):
		return
	combat.hit_ids[id] = true
	combat.hit_ids[target.get_instance_id()] = true
	if rider != null:
		combat.hit_ids[rider.get_instance_id()] = true
	contact["direction"] = current[1] - previous[1]
	contact["facing"] = -combat.swing_basis.z
	var heavy: bool = combat.weapon.get("id") != "UNARMED" and (combat.weapon.get("attack_anim") == "HEAVY_SMASH" or combat.force >= 1.2)
	var damage := UnitCombatAI.resolve_melee_defense(target, leader_unit, combat.damage, combat.weapon, heavy)
	combat.register_impact("GUARDED" if damage < combat.damage * 0.99 else "HIT")
	if damage > 0.0:
		UnitCombatAI.apply_melee_damage(leader_unit, target, damage, 0, combat.weapon, heavy, 0.0, contact)
	GameState.notify_combat_audio(14.0)


static func swing_contact(p, target: Node3D, previous: PackedVector3Array, current: PackedVector3Array) -> Dictionary:
	var contact := blade_contact(p, target, current[0], current[1])
	if contact.is_empty():
		contact = blade_contact(p, target, previous[1], current[1])
	if contact.is_empty():
		contact = blade_contact(p, target, previous[0].lerp(current[0], 0.5), previous[1].lerp(current[1], 0.5))
	return contact


static func blade_contact(_p, target: Node3D, from: Vector3, to: Vector3) -> Dictionary:
	if target.has_method("projectile_contact"):
		return target.projectile_contact(from, to)
	if target is StaticBody3D:
		var query := PhysicsRayQueryParameters3D.create(from, to, target.collision_layer)
		var result := target.get_world_3d().direct_space_state.intersect_ray(query)
		return {"point": result["position"]} if result.get("collider") == target else {}
	if target._skinned_trial != null:
		return target._skinned_trial.resolve_body_contact(from, to, 0.06)
	var point: Variant = ProjectileImpact.sphere_contact(from, to, target.projectile_aim_point(), 0.5)
	return {"point": point, "zone": target.projectile_hit_zone(point)} if point is Vector3 else {}


static func get_cleave_targets(p, reach_scale: float = 1.0) -> Array[Node3D]:
	var camera: Camera3D = p.camera if is_instance_valid(p.camera) else null
	var is_first_person: bool = p.is_first_person
	var leader_unit: CharacterBody3D = p.leader_unit if is_instance_valid(p.leader_unit) else null
	var center := leader_unit.global_position - leader_unit.global_basis.z * (1.6 * reach_scale)
	if is_first_person:
		center = camera.global_position - camera.global_basis.z * (1.85 * reach_scale)
	var unit_reach := 3.2 * reach_scale
	var wild_reach := 3.6 * reach_scale
	var targets: Array[Node3D] = []
	for u in GameState.spatial_index.query_units_in_radius(center, unit_reach):
		if not ArenaRules.allows_attack(leader_unit, u) or u == leader_unit or not can_target_human(p, u):
			continue
		var point: Vector3 = u.projectile_aim_point() if is_first_person else u.global_position
		if cleave_reaches(p, center, point, unit_reach):
			targets.append(u)

	for w in GameState.spatial_index.query_wildlife_in_radius(center, wild_reach):
		if not ArenaRules.allows_attack(leader_unit, w) or w.is_protected_from(0):
			continue
		var point: Vector3 = w.projectile_hit_center() if is_first_person else w.global_position
		if cleave_reaches(p, center, point, (3.6 if w.is_boss else 2.8) * reach_scale):
			targets.append(w)
	if not targets.is_empty() or leader_unit.is_arena_combatant:
		return targets

	for b in GameState.spatial_index.query_buildings_in_radius(center, wild_reach):
		if b.hp <= 0.0 or not GameState.is_hostile(0, b.faction_id):
			continue
		var point: Vector3 = b.global_position + (Vector3.UP * 1.2 if is_first_person else Vector3.ZERO)
		if cleave_reaches(p, center, point, wild_reach):
			targets.append(b)
	return targets


static func can_target_human(_p, unit: Node) -> bool:
	if unit.is_wounded:
		return unit.can_receive_finisher(0)
	return GameState.is_hostile(0, unit.faction_id) or FeralRecruitment.is_wild_feral(unit)


static func cleave_reaches(p, center: Vector3, point: Vector3, radius: float) -> bool:
	var camera: Camera3D = p.camera if is_instance_valid(p.camera) else null
	var is_first_person: bool = p.is_first_person
	if center.distance_squared_to(point) > radius * radius:
		return false
	if not is_first_person:
		return true
	var from_eye := point - camera.global_position
	# Limit the swing to 60 degrees on either side of the 3D look direction.
	return from_eye.dot(-camera.global_basis.z) >= from_eye.length() * 0.5


static func get_first_person_aim_point(p, require_hostile: bool = false, aim_range: float = 32.0) -> Vector3:
	var camera: Camera3D = p.camera if is_instance_valid(p.camera) else null
	var leader_unit: CharacterBody3D = p.leader_unit if is_instance_valid(p.leader_unit) else null
	var ray_orig := camera.global_position
	var ray_dir := -camera.global_basis.z
	var aim_limit := aim_range
	var nav := GameState.get_overhaul_navigation()
	var cave: Node = p._cave_expedition()
	if is_instance_valid(cave) and cave.is_active():
		var rock: Dictionary = cave.rock_hit(ray_orig, ray_orig + ray_dir * aim_limit)
		if not rock.is_empty():
			aim_limit = ray_orig.distance_to(rock["position"])
	elif nav != null:
		var terrain_hit: Variant = nav.ground_ray(ray_orig, ray_dir, aim_limit)
		if terrain_hit is Vector3:
			aim_limit = ray_orig.distance_to(terrain_hit)
	elif ray_dir.y < -0.001 and ray_orig.y > 0.0:
		aim_limit = minf(aim_limit, ray_orig.y / -ray_dir.y)
	var best_t := aim_limit
	var best_point := Vector3.INF if require_hostile else ray_orig + ray_dir * minf(24.0, aim_limit)
	for u in GameState.spatial_index.query_units_in_radius(ray_orig, aim_limit + Projectile3D.UNIT_HIT_RADIUS):
		if not ArenaRules.allows_attack(leader_unit, u) or u == leader_unit or not can_target_human(p, u):
			continue
		var tgt: Vector3 = u.projectile_aim_point()
		var proj := (tgt - ray_orig).dot(ray_dir)
		var radius := Projectile3D.DOWNED_HIT_RADIUS if u.is_wounded else Projectile3D.UNIT_HIT_RADIUS
		if proj > FIRST_PERSON_JAVELIN_RELEASE and proj < best_t:
			if tgt.distance_squared_to(ray_orig + ray_dir * proj) <= radius * radius:
				best_t = proj
				best_point = tgt
	for w in GameState.spatial_index.query_wildlife_in_radius(ray_orig, aim_limit + 2.0):
		if not ArenaRules.allows_attack(leader_unit, w) or w.is_protected_from(0):
			continue
		var tgt_w: Vector3 = w.projectile_hit_center()
		var proj_w := (tgt_w - ray_orig).dot(ray_dir)
		if proj_w > FIRST_PERSON_JAVELIN_RELEASE and proj_w < best_t:
			var radius: float = w.projectile_hit_radius
			if tgt_w.distance_squared_to(ray_orig + ray_dir * proj_w) <= radius * radius:
				best_t = proj_w
				best_point = tgt_w
	return best_point
