extends RefCounted
## Shared HP phases and committed attacks. Each live actor owns its transient state.

const VFX = preload("res://scripts/core/combat_vfx.gd")
const Arena = preload("res://scripts/core/arena_rules.gd")
const HollowJaw = preload("res://scripts/systems/hollow_jaw_layout.gd")
const WakingHollow = preload("res://scripts/systems/opening_cavern_layout.gd")

const META := &"boss_mechanics"
const HIGH := 0.65
const LOW := 0.30
const SHRINE_BEAR := "cave_bear_alpha"
const WINDUP_COLOR := Color(1.0, 0.42, 0.13)
const IMPACT_WEAPON := {"damage_type": GameData.DamageType.BLUNT, "knockback_chance": 1.0, "knockback_force": 4.5}
const MOVES := {
	"slam": {"label": "Ground slam", "shape": "ring", "windup": 1.0, "travel": 0.0, "reach": 3.5, "width": 3.2, "damage": 1.10},
	"shockwave": {"label": "Shockwave", "shape": "ring", "windup": 1.15, "travel": 0.0, "reach": 4.4, "width": 4.2, "damage": 1.15},
	"leap": {"label": "Leap slam", "shape": "ring", "windup": 1.05, "travel": 0.52, "reach": 6.0, "width": 2.1, "damage": 1.15},
	"charge": {"label": "Charge", "shape": "lane", "windup": 0.95, "travel": 0.44, "reach": 6.0, "width": 1.05, "damage": 1.05},
	"rock": {"label": "Rock throw", "shape": "lane", "windup": 0.95, "travel": 0.0, "reach": 10.0, "width": 0.65, "damage": 0.75},
	"spine": {"label": "Spine volley", "shape": "lane", "windup": 1.05, "travel": 0.0, "reach": 10.0, "width": 1.25, "damage": 0.40},
	"spear": {"label": "Spear throw", "shape": "lane", "windup": 1.05, "travel": 0.0, "reach": 7.0, "width": 0.65, "damage": 0.85},
}

const HEAVY := [["charge"], ["slam", "charge"], ["shockwave", "charge", "slam"]]
const STAG := [["charge"], ["slam", "charge"], ["leap", "slam", "charge"]]
const POUNCER := [["leap"], ["leap", "charge"], ["leap", "charge", "slam"]]
const HURLER := [["charge"], ["rock", "charge"], ["rock", "slam", "charge"]]
const SPITTER := [["charge"], ["spine", "charge"], ["spine", "slam", "charge"]]
const BEAR := [["slam"], ["leap", "slam"], ["leap", "charge", "slam"]]
const CHAMPION := [["charge"], ["slam", "charge"], ["spear", "slam", "leap"]]
const ASH_HORN := [[], ["spear"], ["spear", "leap"]]


## Keep cave bosses inside their arenas at high levels. Normal hits retain
## their damage. Beyond a full heavy blow, only part of the excess transfers.
static func receive_melee(actor: Node, impact: Dictionary) -> void:
	var bear: bool = actor.get("cave_actor_id") == SHRINE_BEAR
	if not bear and not actor.has_meta("opening_boss"):
		return
	var excess := maxf(0.0, float(impact.force) - 1.56)
	impact.force -= excess * (0.50 if bear else 0.25)
	impact.knockback *= 0.42 if bear else 0.70
	impact.stagger *= 0.55 if bear else 0.80


static func profile(actor: Node) -> Array:
	if actor.has_meta("opening_boss"):
		if actor.has_meta("ascendant"):
			return [["slam", "leap"], ["shockwave", "charge", "leap"], ["charge", "slam", "leap", "shockwave"]]
		return ASH_HORN
	if actor.get("is_arena_champion") == true and actor.get("is_arena_opponent") == true:
		return CHAMPION
	if actor.get("owner_faction") != null and int(actor.get("owner_faction")) >= 0:
		return []
	if actor.get("cave_actor_id") == SHRINE_BEAR:
		return BEAR
	if actor.get("regional_apex") != true and actor.get("is_rare_alpha") != true \
			and not (actor.get("is_arena_opponent") == true and actor.get("is_boss") == true):
		return []
	match str(actor.get("animal_type")):
		"CROWNED_STAG":
			return STAG
		"SHADOW_STALKER", "EMBERCREST_RAPTOR", "OCHRE_TERRORBIRD", "SABERTOOTH", "WOLF", "RAPTOR":
			return POUNCER
		"MIRE_LEVIATHAN", "SANDJAW_TYRANNOSAURUS":
			return HURLER
		"BOG_SNAPPER":
			return SPITTER
		_:
			return HEAVY


static func hp_phase(actor: Node) -> int:
	var ratio := float(actor.get("hp")) / maxf(float(actor.get("max_hp")), 1.0)
	return 3 if ratio <= LOW else (2 if ratio <= HIGH else 1)


static func state(actor: Node) -> Dictionary:
	if not actor.has_meta(META):
		actor.set_meta(META, {"phase": 1, "engaged": false, "mode": "", "move": "", "timer": 0.0,
			"cooldown": 2.4, "step": 0, "target_id": 0, "transitions": 0, "last_move": "", "last_hits": 0})
	return actor.get_meta(META)


## Snapshots preserve HP. Resume from that phase in a neutral stance.
static func restore_phase(actor: Node) -> void:
	if profile(actor).is_empty():
		return
	var data := state(actor)
	data["phase"] = hp_phase(actor)


static func engaged(actor: Node) -> bool:
	if not is_instance_valid(actor) or actor.is_queued_for_deletion() or actor.get("is_dead") == true or float(actor.get("hp")) <= 0.0:
		return false
	if actor.has_meta("opening_boss"):
		var opening: Dictionary = actor.get_meta("opening_boss")
		return opening.get("engaged") == true and opening.get("phase") not in ["IDLE", "RETURN", "DOWNED", "RISING"]
	var data: Dictionary = actor.get_meta(META, {})
	return data.get("engaged") == true


static func display_name(actor: Node) -> String:
	if actor.get("animal_type") != null:
		var title := str(actor.get("animal_name"))
		return "Winter Alpha · " + title if actor.get("is_rare_alpha") == true else title
	return str(actor.get("unit_name"))


static func active_tell(actor: Node) -> String:
	if actor.has_meta("opening_boss") and actor.get_meta("opening_boss").get("phase") == "VOW":
		return MOVES.shockwave.label
	var data: Dictionary = actor.get_meta(META, {})
	return str(MOVES[data["move"]]["label"]) if data.get("mode") == "windup" else ""


static func is_recovering(actor: Node) -> bool:
	var data: Dictionary = actor.get_meta(META, {})
	return data.get("mode") == "recover"


## The nearest escape direction from a live warning, for the combat AI's response to the final beat.
static func mobility_escape(actor: Node3D, position: Vector3) -> Vector3:
	var data: Dictionary = actor.get_meta(META, {})
	if data.get("mode") != "windup" or float(data["timer"]) > 0.23:
		return Vector3.ZERO
	var spec: Dictionary = MOVES[data["move"]]
	var end: Vector3 = data["destination"]
	var start: Vector3 = data["start"] if spec["shape"] == "lane" else end
	var here := Vector2(position.x, position.z)
	var edge := Geometry2D.get_closest_point_to_segment(here, Vector2(start.x, start.z), Vector2(end.x, end.z))
	var away := here - edge
	if away.length() > float(spec["width"]) + 0.15:
		return Vector3.ZERO
	if away.length_squared() < 0.01:
		away = Vector2(end.z - start.z, start.x - end.x).normalized()
		if away.is_zero_approx():
			away = Vector2.RIGHT
	return Vector3(away.x, 0.0, away.y).normalized()


static func busy(actor: Node) -> bool:
	var data: Dictionary = actor.get_meta(META, {})
	return not str(data.get("mode", "")).is_empty()


static func active_boss(leader: Node3D) -> Node3D:
	var opening := GameState.opening_cavern()
	if is_instance_valid(opening) and opening.is_active() and engaged(opening._boss):
		return opening._boss
	var candidates: Array = GameState.arena_bout.get("opponent_nodes", []).duplicate()
	if GameState.spatial_index != null:
		candidates.append_array(GameState.spatial_index.query_wildlife_in_radius(leader.global_position, 28.0))
	var best: Node3D
	var closest := 28.0 * 28.0
	for actor in candidates:
		if not engaged(actor):
			continue
		var distance: float = actor.global_position.distance_squared_to(leader.global_position)
		if distance < closest:
			best = actor
			closest = distance
	return best


static func stop(actor: Node) -> void:
	if not actor.has_meta(META):
		return
	var data := state(actor)
	_clear_warning(data)
	_clear_pose(actor, data)
	data["mode"] = ""
	data["engaged"] = false
	data["cooldown"] = 2.4


## True while a special owns this actor's movement. Basic attack controllers keep their normal cooldowns.
static func tick(actor: CharacterBody3D, target: Node3D, delta: float, can_start: bool = true) -> bool:
	var moves := profile(actor)
	if moves.is_empty():
		return false
	var data := state(actor)
	if not valid_target(actor, target):
		if data["mode"] == "travel":
			_settle(actor)
		stop(actor)
		return false
	data["engaged"] = true
	var new_phase := hp_phase(actor)
	if new_phase > int(data["phase"]):
		var previous: int = data["phase"]
		data["phase"] = new_phase
		data["step"] = 0
		for entered in range(previous + 1, new_phase + 1):
			data["transitions"] = int(data["transitions"]) + 1
			GameState.push_log("%s enters Phase %d." % [display_name(actor), entered], "warning")
		_cue(actor, "animal_roar")
		var leader := GameState.get_faction_leader(0) as Node3D
		if not is_instance_valid(leader) or active_boss(leader) != actor:
			VFX.spawn_damage_popup(actor, "PHASE %d" % new_phase, WINDUP_COLOR, 1.2, 2.9)
		# Ash Horn keeps his dedicated third-phase stagger and its recovery.
		if not actor.has_meta("opening_boss"):
			if data["mode"] == "travel":
				_settle(actor)
			_recover(actor, data, 0.7)
	var mode: String = data["mode"]
	if mode.is_empty():
		data["cooldown"] = maxf(0.0, float(data["cooldown"]) - delta)
		if can_start and float(data["cooldown"]) <= 0.0:
			return _choose_move(actor, target, moves[new_phase - 1], data)
		return false
	if mode != "recover" and int(data["target_id"]) != target.get_instance_id():
		var committed_target := instance_from_id(int(data["target_id"])) as Node3D
		if not valid_target(actor, committed_target):
			if mode == "travel":
				_settle(actor)
			_recover(actor, data, 0.6)
			return true
		target = committed_target
	actor.velocity = Vector3.ZERO
	data["timer"] = maxf(0.0, float(data["timer"]) - delta)
	match mode:
		"windup":
			var spec: Dictionary = MOVES[data["move"]]
			var progress := 1.0 - float(data["timer"]) / float(spec["windup"])
			VFX.update_boss_warning(data.get("warning"), progress)
			_pose_windup(actor, data, progress)
			if float(data["timer"]) <= 0.0:
				_commit(actor, target, data, spec)
		"travel":
			_travel(actor, target, data)
		"recover":
			if float(data["timer"]) <= 0.0:
				data["mode"] = ""
	return true


static func valid_target(actor: Node3D, target: Node3D) -> bool:
	if not is_instance_valid(target) or target.is_queued_for_deletion() or target.get("is_dead") == true \
			or target.get("is_wounded") == true or target.get("airborne") == true or not Arena.allows_attack(actor, target):
		return false
	return target.global_position.distance_squared_to(actor.global_position) < 28.0 * 28.0 and _within(actor, target.global_position)


static func _choose_move(actor: CharacterBody3D, target: Node3D, choices: Array, data: Dictionary) -> bool:
	for i in choices.size():
		var index := (int(data["step"]) + i) % choices.size()
		if begin(actor, target, str(choices[index])):
			data["step"] = index + 1
			return true
	return false


static func begin(actor: CharacterBody3D, target: Node3D, move: String) -> bool:
	var phases := profile(actor)
	var data := state(actor)
	if phases.is_empty() or not move in phases[hp_phase(actor) - 1] or not str(data["mode"]).is_empty() or not valid_target(actor, target):
		return false
	var spec: Dictionary = MOVES[move]
	var start := _ground(actor, actor.global_position)
	var toward := (target.global_position - start) * Vector3(1, 0, 1)
	if toward.length() > float(spec["reach"]) or not line_clear(actor, start + Vector3.UP, target.global_position + Vector3.UP, target):
		return false
	var ranged := _ranged(move)
	if ranged and toward.length() < 2.8:
		return false
	if move == "leap" and toward.length() < 2.5:
		return false
	var destination := start
	if move in ["leap", "charge"]:
		# Check the whole corridor before committing, and keep checking swept motion while moving.
		var length := toward.length() if move == "leap" else minf(float(spec["reach"]), toward.length() + 0.9)
		destination = _landing(actor, start, toward.normalized() * length)
		if destination.distance_squared_to(start) < 1.0:
			return false
	elif ranged:
		destination = _ground(actor, target.global_position)
	var warning := VFX.spawn_boss_warning(actor, start, destination, float(spec["width"]), str(spec["shape"]),
		func(at: Vector3) -> Vector3: return _warning_point(actor, destination if move == "leap" else start, at))
	if warning == null:
		return false
	_face(actor, toward)
	data["engaged"] = true
	data["move"] = move
	data["mode"] = "windup"
	data["timer"] = spec["windup"]
	if actor.has_meta("opening_boss"):
		data["motion_timing"] = {"windup": spec["windup"], "travel": spec["travel"]}
		data["motion_committed"] = false
	data["target_id"] = target.get_instance_id()
	data["start"] = start
	data["destination"] = destination
	data["aim"] = target.projectile_aim_point()
	data["warning"] = warning
	_cue(actor, "animal_roar" if actor.get("animal_type") != null else "club_smash")
	VFX.spawn_damage_popup(actor, str(spec["label"]), WINDUP_COLOR, 1.0, 2.6)
	return true


static func _commit(actor: CharacterBody3D, target: Node3D, data: Dictionary, spec: Dictionary) -> void:
	_clear_pose(actor, data)
	var move: String = data["move"]
	if float(spec["travel"]) > 0.0:
		data["mode"] = "travel"
		data["timer"] = spec["travel"]
		return
	if _ranged(move):
		if actor.has_meta("opening_boss"):
			data["motion_committed"] = true
		_fire(actor, target, data, spec)
		_recover(actor, data)
	else:
		_impact(actor, target, data, data["start"])


static func _travel(actor: CharacterBody3D, target: Node3D, data: Dictionary) -> void:
	var spec: Dictionary = MOVES[data["move"]]
	var progress := 1.0 - float(data["timer"]) / float(spec["travel"])
	var start: Vector3 = data["start"]
	var destination: Vector3 = data["destination"]
	var at := _ground(actor, start.lerp(destination, progress)) + Vector3.UP * 0.045
	if data["move"] == "leap":
		at.y += 4.0 * progress * (1.0 - progress) * 1.25
	if not _within(actor, at) or actor.move_and_collide(at - actor.global_position) != null or progress >= 1.0:
		_settle(actor)
		_impact(actor, target, data, _ground(actor, actor.global_position))


static func _impact(actor: CharacterBody3D, target: Node3D, data: Dictionary, center: Vector3) -> void:
	if actor.has_meta("opening_boss"):
		data["motion_committed"] = true
	var spec: Dictionary = MOVES[data["move"]]
	var start: Vector3 = data["start"] if data["move"] == "charge" else center
	var radius := float(spec["width"])
	var candidates := GameState.spatial_index.query_units_in_radius((start + center) * 0.5, start.distance_to(center) * 0.5 + radius + 1.0)
	data["last_hits"] = 0
	for unit in candidates:
		if unit == actor or unit.get("faction_id") != target.get("faction_id") or not valid_target(actor, unit):
			continue
		var at: Vector3 = unit.global_position
		var edge := Geometry2D.get_closest_point_to_segment(Vector2(at.x, at.z), Vector2(start.x, start.z), Vector2(center.x, center.z))
		if Vector2(at.x, at.z).distance_to(edge) <= radius and absf(at.y - center.y) < 2.2 \
				and line_clear(actor, Vector3(edge.x, at.y + 0.9, edge.y), at + Vector3.UP * 0.9, unit):
			data["last_hits"] = int(data["last_hits"]) + 1
			apply_hit(actor, unit, _damage(actor, spec), IMPACT_WEAPON, (at - center).normalized())
	VFX.spawn_heavy_impact(center, -1.0)
	_recover(actor, data)


static func _ranged(move: String) -> bool:
	return move in ["rock", "spine", "spear"]


static func _fire(actor: CharacterBody3D, target: Node3D, data: Dictionary, spec: Dictionary) -> void:
	var projectile: Script = load("res://scripts/entities/projectile_3d.gd")
	var aim: Vector3 = data["aim"]
	var start := actor.global_position + Vector3.UP * 1.25
	var move: String = data["move"]
	var right := (aim - start).cross(Vector3.UP).normalized()
	var spread: Array = [-1.0, 0.0, 1.0] if move == "spine" else [0.0]
	var kind := "PEBBLE" if move == "rock" else ("ARROW" if move == "spine" else "JAVELIN")
	data["last_hits"] = 0
	for offset: float in spread:
		var shot: Node3D = projectile.spawn(actor, _attacker_faction(actor), start, aim + right * offset, _damage(actor, spec), 20.0, kind)
		if shot != null:
			shot.set_meta("boss_target_faction", int(target.get("faction_id")))
			shot.lifetime = 0.9


static func _damage(actor: Node, spec: Dictionary) -> float:
	var base := 13.0 if actor.has_meta("opening_boss") else float(actor.get("damage") if actor.get("damage") != null else 18.0)
	return base * float(spec["damage"]) * (1.0 + 0.08 * (hp_phase(actor) - 1))


static func _attacker_faction(actor: Node) -> int:
	return int(actor.get("faction_id")) if actor.get("faction_id") != null else -1


static func apply_hit(actor: Node3D, target: Node3D, damage: float, weapon: Dictionary, direction: Vector3) -> void:
	if target.has_method("is_dodge_evading") and target.is_dodge_evading():
		return
	var controller: Node = GameState.player_controller
	if is_instance_valid(controller) and controller.leader_unit == target:
		damage *= controller.defend_melee(actor, {"point": target.global_position + Vector3.UP}, true)
	if damage <= 0.0:
		return
	if actor.has_meta("opening_boss") and float(target.get("hp")) - damage <= 1.0:
		var cavern := GameState.opening_cavern()
		if is_instance_valid(cavern) and cavern.is_active():
			cavern.on_chieftain_bested()
		return
	target.take_damage(damage, actor, _attacker_faction(actor), weapon, direction, GameData.HitZone.TORSO)


static func _recover(actor: CharacterBody3D, data: Dictionary, duration: float = 1.15) -> void:
	_clear_warning(data)
	_clear_pose(actor, data)
	data["last_move"] = data["move"]
	data["mode"] = "recover"
	data["timer"] = duration
	if actor.has_meta("opening_boss"):
		data["motion_recover"] = duration
	data["cooldown"] = [3.1, 2.4, 1.7][hp_phase(actor) - 1]
	actor.velocity = Vector3.ZERO


static func _pose_windup(actor: CharacterBody3D, data: Dictionary, progress: float) -> void:
	var move: String = data["move"]
	if actor.get("animal_type") != null:
		var pivot: Node3D = actor.get("_animal_pivot")
		if is_instance_valid(pivot):
			data["posed"] = true
			pivot.rotation_degrees.x = progress * (12.0 if move in ["slam", "shockwave"] or _ranged(move) else -14.0)
			pivot.position.y = -0.14 * progress if move == "leap" or move == "charge" else 0.09 * progress
	elif move == "spear":
		data["posed"] = true
		actor.set("_ranged_aim_remaining", maxf(float(data["timer"]), 0.02))
	elif move in ["leap", "charge"]:
		data["posed"] = true
		actor.set("is_crouching", true)


static func _clear_pose(actor: Node, data: Dictionary) -> void:
	if data.get("posed") != true:
		return
	data.erase("posed")
	if actor.get("animal_type") != null:
		var pivot: Node3D = actor.get("_animal_pivot")
		if is_instance_valid(pivot):
			pivot.rotation_degrees.x = 0.0
			pivot.position.y = 0.0
	else:
		actor.set("is_crouching", false)
		actor.set("_ranged_aim_remaining", 0.0)


static func _clear_warning(data: Dictionary) -> void:
	var warning: Variant = data.get("warning")
	if is_instance_valid(warning):
		warning.hide()
		warning.queue_free()
	data.erase("warning")


static func _within(actor: Node3D, at: Vector3) -> bool:
	if actor.has_meta("opening_boss"):
		var local := at - WakingHollow.ORIGIN
		return WakingHollow.walkable_sector_at(Vector2(local.x, local.z)) == "Ash Horn's Den"
	if actor.get("cave_actor_id") == SHRINE_BEAR:
		var local := at - HollowJaw.ORIGIN
		return HollowJaw.sector_at(Vector2(local.x, local.z)) == "Shrine Cavern"
	if Arena.is_opponent(actor):
		var center: Vector3 = GameState.arena_bout.get("arena_pos", Vector3.INF)
		return Vector2(at.x - center.x, at.z - center.z).length() <= Arena.RING_LEASH_RADIUS
	return not actor.has_method("_in_home_range") or actor._in_home_range(at)


static func _ground(actor: Node3D, at: Vector3) -> Vector3:
	if actor.has_meta("opening_boss"):
		var local := at - WakingHollow.ORIGIN
		return Vector3(at.x, WakingHollow.ORIGIN.y + WakingHollow.floor_y(Vector2(local.x, local.z)), at.z)
	if actor.get("cave_actor_id") == SHRINE_BEAR:
		var local := at - HollowJaw.ORIGIN
		return Vector3(at.x, HollowJaw.ORIGIN.y + HollowJaw.floor_y(Vector2(local.x, local.z)), at.z)
	return GameState.ground_for_overhaul(at)


static func _settle(actor: CharacterBody3D) -> void:
	var foot := _ground(actor, actor.global_position) + Vector3.UP * 0.045
	actor.move_and_collide(foot - actor.global_position)


static func _landing(actor: Node3D, start: Vector3, delta: Vector3) -> Vector3:
	var landing := start
	var count := maxi(1, ceili(delta.length() / 0.35))
	var nav := GameState.get_overhaul_navigation()
	var interior := GameState.interior_at(start)
	var in_cave: bool = is_instance_valid(interior) and interior.is_cave_position(start)
	for index in range(1, count + 1):
		var at := _ground(actor, start + delta * (float(index) / count))
		if not _within(actor, at) or (not in_cave and nav != null and not nav.can_traverse(landing, at)) \
				or not line_clear(actor, landing + Vector3.UP * 0.75, at + Vector3.UP * 0.75):
			break
		landing = at
	return landing


static func _warning_point(actor: Node3D, origin: Vector3, at: Vector3) -> Vector3:
	return _ground(actor, at) if _within(actor, at) and line_clear(actor, origin + Vector3.UP * 0.55, at + Vector3.UP * 0.55) else Vector3.INF


static func line_clear(actor: Node3D, from: Vector3, to: Vector3, target: Node3D = null) -> bool:
	if from.distance_squared_to(to) < 0.001:
		return true
	return cover_hit(actor, from, to, target).is_empty()


static func cover_hit(actor: Node3D, from: Vector3, to: Vector3, target: Node3D = null) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, 1 | 2 | 16, [(actor as CollisionObject3D).get_rid()])
	if target is CollisionObject3D:
		query.exclude = query.exclude + [target.get_rid()]
	query.hit_back_faces = true
	var space := actor.get_world_3d().direct_space_state
	for i in 8:
		var hit := space.intersect_ray(query)
		if hit.is_empty() or hit.get("collider") is StaticBody3D:
			return hit
		query.exclude = query.exclude + [hit["rid"]]
	return {}


static func _face(actor: Node3D, direction: Vector3) -> void:
	if direction.length_squared() > 0.001:
		actor.rotation.y = atan2(-direction.x, -direction.z)


static func _cue(actor: Node3D, cue: String) -> void:
	SoundManager.play_sfx_3d(cue, actor.global_position, 0.04, -4.0)
