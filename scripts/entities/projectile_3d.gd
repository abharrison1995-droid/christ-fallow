extends Node3D

const UNIT_HIT_RADIUS := 1.15
const DOWNED_HIT_RADIUS := 0.65
const RIDER_CHEST_RADIUS := 0.4
const RIDER_HEAD_RADIUS := 0.22
const PROJECTILE_WEAPONS := {"ARROW": "HUNTING_BOW", "JAVELIN": "BARBED_JAVELIN", "SLING_STONE": "RAWHIDE_SLING"}
const GroundImpacts = preload("res://scripts/entities/ground_impacts.gd")
const ImpactAudio = preload("res://scripts/entities/impact_audio.gd")
const Geometry = preload("res://scripts/entities/weapon_geometry.gd")
const Armour = preload("res://scripts/entities/physical_armour.gd")
const ArenaRules = preload("res://scripts/core/arena_rules.gd")
const CombatVFX = preload("res://scripts/core/combat_vfx.gd")
const ProjectileImpact = preload("res://scripts/entities/projectile_impact.gd")
const MountedCombat = preload("res://scripts/entities/mounted_combat.gd")
const BossMechanics = preload("res://scripts/core/boss_mechanics.gd")

var shooter: Node = null
var faction_id: int = 0
var damage: float = 14.0
var velocity: Vector3 = Vector3.ZERO
var gravity: float = 16.0
var lifetime: float = 4.0
var proj_type: String = "ARROW"
var tier: int = 1
var is_crit: bool = false
var is_arena_shot: bool = false
var _weapon: Dictionary = {}
var mass_kg := 0.085
var _bounced := false
var recovery: RefCounted
var launch_site: Vector3


func _finish() -> void:
	if recovery != null:
		recovery.land(GameState, global_position, velocity)
		recovery = null
	queue_free()


static func spawn(p_shooter: Node, p_faction_id: int, p_origin: Vector3, p_target_pos: Vector3, p_damage: float, p_speed: float = 28.0, p_type: String = "ARROW", p_tier: int = 1, p_crit: bool = false) -> Node3D:
	if GameState.projectiles_container == null:
		return null
	var proj_res: Script = load("res://scripts/entities/projectile_3d.gd") as Script
	var proj := proj_res.new() as Node3D
	GameState.projectiles_container.add_child(proj)
	proj.setup(p_shooter, p_faction_id, p_origin, p_target_pos, p_damage, p_speed, p_type, p_tier, p_crit)
	return proj


func setup(p_shooter: Node, p_faction_id: int, p_origin: Vector3, p_target_pos: Vector3, p_damage: float, p_speed: float = 28.0, p_type: String = "ARROW", p_tier: int = 1, p_crit: bool = false) -> void:
	shooter = p_shooter
	is_arena_shot = ArenaRules.is_in_bout(shooter)
	if is_instance_valid(shooter) and shooter.has_meta("shrine_opponent"):
		set_meta("shrine_shot", true)
	faction_id = p_faction_id
	damage = p_damage
	proj_type = p_type
	_weapon = GameData.WEAPON_DEFS.get(PROJECTILE_WEAPONS.get(proj_type, ""), {})
	if proj_type in ["JAVELIN", "SLING_STONE"]:
		if is_instance_valid(shooter) and shooter.has_method("get_equipped_weapon_id"):
			var id: String = shooter.get_equipped_weapon_id()
			if proj_type == "JAVELIN":
				id = GameData.SPEAR_DART.get(id, id)
			var equipped: Dictionary = GameData.WEAPON_DEFS.get(id, {})
			if equipped.get("projectile_type") == proj_type:
				_weapon = equipped
		mass_kg = float(_weapon.get("shot_kg", 0.72 if proj_type == "JAVELIN" else 0.48))
	if proj_type == "PEBBLE":
		_weapon = GameData.PEBBLE_WEAPON
		lifetime = GameData.PEBBLE_RANGE / maxf(p_speed, 5.0)
	tier = p_tier
	is_crit = p_crit
	global_position = p_origin

	var visual: Node3D
	if proj_type == "JAVELIN" and _weapon.get("id", "") in GameData.SPEAR_DART.values():
		var scene := load(GameData.javelin_model(_weapon.id)) as PackedScene
		visual = scene.instantiate() as Node3D
		visual.rotation.x = -PI * 0.5
		# The swept ray follows the leading tip, not the balance point.
		visual.position.z = Geometry.spec_for(_weapon.id).tip_ahead_m
	else:
		visual = MeshFactory.build_projectile_mesh(proj_type, tier)
	add_child(visual)

	var diff := p_target_pos - p_origin
	# Use the same flight time on every axis, including very close and steep shots.
	var flight_t := maxf(Vector2(diff.x, diff.z).length() / maxf(p_speed, 5.0), 0.05)
	velocity = diff / flight_t + Vector3.UP * (0.5 * gravity * flight_t)
	if proj_type != "PEBBLE":
		var momentum := MountedCombat.momentum(shooter, diff, _weapon)
		damage *= momentum
		_weapon = MountedCombat.with_knockback(_weapon, momentum)

	_orient_along_velocity()
	CombatVFX.spawn_ranged_release(p_origin, velocity, proj_type)


func _orient_along_velocity() -> void:
	if velocity.length_squared() <= 0.01:
		return
	var up_vec := Vector3.UP
	if Vector2(velocity.x, velocity.z).length_squared() < 0.0001:
		up_vec = Vector3.FORWARD
	look_at(global_position + velocity.normalized(), up_vec)


static func _segment_distance_to_point(a: Vector3, b: Vector3, p: Vector3) -> float:
	var ab := b - a
	var ab_len_sq := ab.length_squared()
	if ab_len_sq <= 0.000001:
		return a.distance_to(p)
	var t := clampf((p - a).dot(ab) / ab_len_sq, 0.0, 1.0)
	return (a + ab * t).distance_to(p)


func _physics_process(delta: float) -> void:
	if not GameState.game_active or GameState.is_paused or GameState.campaign_finished or is_queued_for_deletion():
		return
	var attacker: Node = shooter if is_instance_valid(shooter) and shooter.is_inside_tree() and not shooter.is_queued_for_deletion() else null
	var boss_shot := has_meta("boss_target_faction")
	if boss_shot and (attacker == null or attacker.get("is_dead") == true):
		queue_free()
		return
	# A shot stays on the side of the arena boundary where it was fired.
	if is_arena_shot != ArenaRules.is_in_bout(attacker):
		queue_free()
		return
	lifetime -= delta
	if lifetime <= 0.0:
		_finish()
		return

	var prev_pos := global_position
	velocity.y -= gravity * delta
	var next_pos := prev_pos + velocity * delta
	var cave: Node = GameState.interior_at(prev_pos)
	var hit_ground := false
	var rock_contact := {}
	if cave != null:
		if not cave.is_active():
			queue_free()
			return
		var rock: Dictionary = cave.rock_hit(prev_pos, next_pos)
		if not rock.is_empty():
			hit_ground = true
			next_pos = rock["position"]
			rock_contact = rock
	else:
		var nav := GameState.get_overhaul_navigation()
		var floor_y := nav.ground(next_pos).y if nav != null else 0.1
		hit_ground = next_pos.y <= floor_y
		if hit_ground and nav != null:
			var step := next_pos - prev_pos
			var hit: Variant = nav.ground_ray(prev_pos, step.normalized(), step.length())
			if hit is Vector3:
				next_pos = hit
	if boss_shot:
		var cover := BossMechanics.cover_hit(attacker, prev_pos, next_pos)
		if not cover.is_empty():
			hit_ground = true
			next_pos = cover["position"]
	global_position = next_pos
	_orient_along_velocity()

	if _bounced:
		if hit_ground:
			_finish()
		return

	# Candidates come from the spatial index around the swept segment (container scan while the index is empty).
	var indexed: bool = GameState.spatial_index.is_populated()
	var seg_mid: Vector3 = (prev_pos + next_pos) * 0.5
	var seg_r: float = prev_pos.distance_to(next_pos) * 0.5 + 3.5
	var unit_candidates: Array = []
	var wild_candidates: Array = []
	var bld_candidates: Array = []
	if indexed:
		unit_candidates = GameState.spatial_index.query_units_in_radius(seg_mid, seg_r)
		wild_candidates = GameState.spatial_index.query_wildlife_in_radius(seg_mid, seg_r)
		bld_candidates = GameState.spatial_index.query_buildings_in_radius(seg_mid, seg_r)
	else:
		if GameState.units_container != null:
			unit_candidates = GameState.units_container.get_children()
		if GameState.wildlife_container != null:
			wild_candidates = GameState.wildlife_container.get_children()
		if GameState.buildings_container != null:
			bld_candidates = GameState.buildings_container.get_children()

	# Select the first target using the broad swept hit volume.
	var unit_hit: Node3D
	var impact := Vector3.ZERO
	var contact_distance := INF
	var first_surface := {}
	var physical := not boss_shot and proj_type in ["ARROW", "JAVELIN", "SLING_STONE"]
	for unit in unit_candidates:
		if not is_instance_valid(unit) or unit.is_dead or unit.is_dodge_evading() or not ArenaRules.allows_attack(attacker, unit):
			continue
		var feral_wild: bool = faction_id == 0 and unit.faction_id == -1 and str(unit.get("feral_state")) in ["roaming", "wary", "hostile"]
		var hostile: bool = unit.can_receive_finisher(faction_id) if unit.is_wounded else (GameState.is_hostile(faction_id, unit.faction_id) or feral_wild)
		if boss_shot:
			hostile = unit.faction_id == int(get_meta("boss_target_faction")) and BossMechanics.valid_target(attacker, unit) \
				and BossMechanics.line_clear(attacker, prev_pos, unit.projectile_aim_point(), unit)
		if not hostile:
			continue
		var radius := DOWNED_HIT_RADIUS if unit.is_wounded else UNIT_HIT_RADIUS
		var exact := {}
		var contact: Variant
		if physical and not unit.is_wounded and not unit._mounted:
			var body: Node3D = unit._physical_body
			var live: bool = is_instance_valid(body) and body.built == true
			if live:
				exact = ProjectileImpact.physical_contact(unit, prev_pos, next_pos, proj_type)
			var guard := ProjectileImpact.shield_contact(unit, GameState.player_controller, prev_pos, next_pos)
			if not guard.is_empty() and (exact.is_empty() or prev_pos.distance_squared_to(guard.point) <= prev_pos.distance_squared_to(exact.point)):
				exact = guard
			if proj_type != "SLING_STONE":
				var parry := ProjectileImpact.interception(unit, GameState.player_controller, prev_pos, next_pos)
				if not parry.is_empty() and (exact.is_empty() or prev_pos.distance_squared_to(parry.point) < prev_pos.distance_squared_to(exact.point)):
					exact = parry
			if not exact.is_empty():
				contact = exact.point
			elif live:
				continue
		if contact == null:
			contact = ProjectileImpact.sphere_contact(prev_pos, next_pos, unit.projectile_aim_point(), radius)
		if contact != null:
			var distance := prev_pos.distance_squared_to(contact)
			if distance < contact_distance:
				unit_hit = unit
				first_surface = exact
				impact = contact
				contact_distance = distance
	# Capital tower review only. Visible staged mesh is the cover; normal
	# projectile rules are untouched unless a review tower has been tagged.
	if physical and not is_arena_shot and GameState.has_meta("capital_review_cover_enabled"):
		var cover_tower: Node3D
		var cover_pos := Vector3.ZERO
		var cover_dist := contact_distance
		for b in bld_candidates:
			if not is_instance_valid(b) or b.is_destroyed or not b.has_meta("capital_review_tier") or b.building_type!="WATCHTOWER":
				continue
			if not GameState.is_hostile(faction_id,b.faction_id):
				continue
			var stage:Node3D=b._get_active_stage_node()
			var shell:MeshInstance3D=stage.find_child("Base_Structure*",true,false) if stage!=null else null
			if shell==null or shell.mesh==null:
				continue
			var from_local:=shell.to_local(prev_pos)
			var to_local:=shell.to_local(next_pos)
			var faces:=shell.mesh.get_faces()
			for i in range(0,faces.size(),3):
				var hit:Variant=Geometry3D.segment_intersects_triangle(from_local,to_local,faces[i],faces[i+1],faces[i+2])
				if hit!=null:
					var world_hit:=shell.to_global(hit)
					var dist:=prev_pos.distance_squared_to(world_hit)
					if dist<cover_dist:
						cover_dist=dist
						cover_tower=b
						cover_pos=world_hit
		if cover_tower!=null:
			global_position=cover_pos
			cover_tower.set_meta("capital_review_cover_hits",int(cover_tower.get_meta("capital_review_cover_hits",0))+1)
			cover_tower.take_damage(damage,faction_id)
			_play_impact_sfx()
			_finish()
			return
	if unit_hit != null:
		if boss_shot:
			BossMechanics.apply_hit(attacker, unit_hit, damage, _weapon, velocity.normalized())
			queue_free()
			return
		var previous_hp: float = unit_hit.hp
		var was_downed: bool = unit_hit.is_wounded
		# Probe through the body from the surface where the sweep registered the hit.
		var direction := (next_pos - prev_pos).normalized()
		var probe_end := impact + direction * (2.0 * UNIT_HIT_RADIUS)
		var surface: Dictionary = first_surface if not first_surface.is_empty() else unit_hit.projectile_surface(prev_pos, impact, probe_end)
		if surface.has("parry_normal"):
			_deflect(unit_hit, surface.point, velocity.bounce(surface.parry_normal) * 0.45)
			return
		if surface.get("stopped") == true or (physical and surface.has("shield") and unit_hit._npc_guard_remaining > 0.0 and not unit_hit._mounted):
			if proj_type != "SLING_STONE" and recovery == null:
				unit_hit.embed_projectile(surface, proj_type, tier, global_basis)
			if is_instance_valid(unit_hit._physical_body):
				unit_hit._physical_body.apply_shield_block_impulse(direction, mass_kg * velocity.length())
			if surface.has("shield") and "--shield-audio" in OS.get_cmdline_user_args():
				_play_impact_sfx(ImpactAudio.shield(1 if proj_type == "ARROW" else 2))
			else:
				_play_impact_sfx()
			_finish()
			return
		if surface.has("part_index"):
			_weapon = ProjectileImpact.momentum_weapon(_weapon, mass_kg, velocity.length())
			var tangent := Armour.glance(unit_hit, surface, _weapon, _weapon.strength_band == 3, velocity)
			if tangent != Vector3.ZERO:
				_deflect(unit_hit, surface.point, tangent)
				return
		var mount_contact := _mount_contact(unit_hit, surface, prev_pos, probe_end)
		if not mount_contact.is_empty():
			_strike_animal(MountedCombat.mount_of(unit_hit), mount_contact, attacker)
			return
		var zone: GameData.HitZone = surface["zone"]
		if proj_type in ["SLING_STONE", "PEBBLE"]:
			_play_impact_sfx()
		unit_hit.take_damage(damage, attacker, faction_id, _weapon, velocity, zone, surface)
		if proj_type != "PEBBLE" and unit_hit.hp < previous_hp and not unit_hit.is_dead and not unit_hit.is_wounded and not unit_hit.is_out_of_commission():
			if recovery == null:
				unit_hit.embed_projectile(surface, proj_type, tier, global_basis)
			if not surface.has("shield") and not ArenaRules.is_in_bout(unit_hit):
				var tactical: Variant = load("res://scripts/entities/tactical_combat.gd")
				if tactical != null:
					tactical.try_apply_hit_stun(unit_hit, _weapon, zone, proj_type == "JAVELIN", true)
		_award_training(attacker, unit_hit, previous_hp, not was_downed and unit_hit.is_wounded)
		_finish()
		return

	if boss_shot:
		if hit_ground:
			_play_impact_sfx()
			_finish()
		return

	var wild_hit: Node3D
	var wild_contact := {}
	contact_distance = INF
	for w in wild_candidates:
		if not is_instance_valid(w) or w.get("is_dead") == true or w.is_protected_from(faction_id) or not ArenaRules.allows_attack(attacker, w):
			continue
		var contact: Dictionary = w.projectile_contact(prev_pos, next_pos)
		if not contact.is_empty():
			var distance := prev_pos.distance_squared_to(contact.get("entry", contact["point"]))
			if distance < contact_distance:
				contact_distance = distance
				wild_hit = w
				wild_contact = contact
	if wild_hit != null:
		_strike_animal(wild_hit, wild_contact, attacker)
		return

	# Hit detection against hostile buildings
	if not is_arena_shot:
		for b in bld_candidates:
			if not is_instance_valid(b) or float(b.get("hp")) <= 0.0:
				continue
			if not GameState.is_hostile(faction_id, int(b.get("faction_id"))):
				continue
			var b_pos: Vector3 = (b as Node3D).global_position + Vector3(0.0, 1.2, 0.0)
			if _segment_distance_to_point(prev_pos, next_pos, b_pos) < 1.9:
				_play_impact_sfx()
				var previous_hp: float = b.hp
				b.take_damage(damage, faction_id)
				_award_training(attacker, b, previous_hp)
				_finish()
				return

	if hit_ground:
		# An interior can react to the stone or prop that stopped the shot, such as a practice target.
		if not rock_contact.is_empty() and cave.has_method("on_projectile_rock"):
			cave.on_projectile_rock(rock_contact, proj_type, shooter)
		elif recovery == null and cave == null and proj_type in PROJECTILE_WEAPONS:
			var model := get_child(0) as Node3D
			var tip := 0.43 if proj_type == "ARROW" else 0.0
			if proj_type == "JAVELIN":
				tip = model.position.z - 0.12 if model.position.z > 0.0 else 0.74
			GroundImpacts.land(self, model, tip)
		_finish()
		return


func _deflect(unit: Node3D, point: Vector3, outgoing: Vector3) -> void:
	# A spent deflection remains visible without awarding damage or a second hit.
	_bounced = true
	global_position = point
	velocity = outgoing
	lifetime = minf(lifetime, 0.42)
	_orient_along_velocity()
	CombatVFX.spawn_damage_popup(unit, "Glance", Color("9beafa"))
	_play_impact_sfx()


## The mount's surface wins when the shot reaches it before the rider's body or shield.
func _mount_contact(rider: Node3D, surface: Dictionary, from: Vector3, to: Vector3) -> Dictionary:
	var mount := MountedCombat.mount_of(rider)
	if mount == null or mount.is_protected_from(faction_id):
		return {}
	var contact: Dictionary = mount.projectile_contact(from, to)
	if contact.is_empty():
		return {}
	var mount_distance := from.distance_squared_to(contact.get("entry", contact["point"]))
	var rider_point: Variant = surface["point"] if surface.has("bone") or surface.has("shield") else null
	if rider_point == null and rider._skinned_trial == null:
		# Distant riders have no posed bones, so test the seated chest and head.
		rider_point = ProjectileImpact.sphere_contact(from, to, MountedCombat.chest_point(rider), RIDER_CHEST_RADIUS)
		if rider_point == null:
			rider_point = ProjectileImpact.sphere_contact(from, to, rider.global_position + Vector3.UP * rider.get_eye_height(), RIDER_HEAD_RADIUS)
	if rider_point is Vector3 and from.distance_squared_to(rider_point) <= mount_distance:
		return {}
	return contact


func _strike_animal(animal: Node3D, contact: Dictionary, attacker: Node) -> void:
	global_position = contact["point"]
	if proj_type != "ARROW":
		_play_impact_sfx()
	var previous_hp: float = animal.hp
	animal.take_damage(damage, attacker, faction_id, _weapon, contact["zone"], contact)
	if proj_type == "ARROW" and animal.hp < previous_hp:
		var sm: Node = GameState.get_node_or_null("/root/SoundManager")
		if sm != null:
			var cue := ImpactAudio.cue("arrow", _weapon, false, previous_hp - animal.hp, animal.max_hp)
			sm.play_sfx_3d(cue, global_position, 0.05, 0.0)
	if recovery == null and proj_type != "PEBBLE" and animal.hp < previous_hp and not animal.is_dead:
		animal.embed_projectile(contact, proj_type, tier, global_basis)
	_award_training(attacker, animal, previous_hp)
	_finish()


func _award_training(attacker: Node, target: Node3D, previous_hp: float, downed: bool = false) -> void:
	if target.has_meta("shrine_opponent"):
		return
	if is_instance_valid(attacker) and attacker.has_method("award_combat_training") \
			and is_instance_valid(target) and (target.hp < previous_hp or downed):
		attacker.award_combat_training()


func _play_impact_sfx(override_cue: String = "") -> void:
	var sm: Node = GameState.get_node_or_null("/root/SoundManager")
	if sm != null:
		var cue := "sling_impact" if proj_type in ["SLING_STONE", "PEBBLE"] else "melee_hit"
		sm.play_sfx_3d(cue if override_cue.is_empty() else override_cue, global_position, 0.08, -1.0)
