extends RefCounted
## The cave lion and gallery hyenas use Hollow Jaw’s Pounce and Snap profiles, animated strike
## probes, guardable contact and hit-stop. Each stays inside its room under the cavern interior,
## so it is never saved as wildlife. The cavern records each defeat in its optional v5 block instead.

const Layout = preload("res://scripts/systems/opening_cavern_layout.gd")
const Fauna = preload("res://scripts/systems/hollow_jaw_fauna.gd")
const ChieftainCombat = preload("res://scripts/entities/chieftain_combat.gd")
const WildlifeEntity = preload("res://scripts/entities/wildlife_entity.gd")

const LION := "res://assets/models/cave/wildlife/hollow_jaw_cave_lion.glb"
const VISUAL := "res://assets/models/cave/wildlife/hollow_jaw_cave_hyena.glb"
# The reviewed scenes retain the original 26-bone gameplay rigs, six
# hit markers and original strike probe/clip timing. Keep an exact opt-out.
const LION_APPROVED := "res://assets/models/wildlife/review30/hollow_jaw_cave_lion.scn"
const HYENA_APPROVED := "res://assets/models/wildlife/review30/hollow_jaw_cave_hyena.scn"

## The approved meshes' lower hind legs differ from the old skin despite
## matching the legacy gameplay rig. Re-centre only the two hind markers of
## these exact reviewed scenes, using the median of >55%-weighted lower-leg
## vertices in marker-bone rest space. Preserve dimensions, classes, probes,
## clips, damage, and the old fallback untouched.
static func fit_hind_markers(model: Node3D) -> void:
	var lion := model.scene_file_path == LION_APPROVED
	if not lion and model.scene_file_path != HYENA_APPROVED:
		return
	for marker: MeshInstance3D in model.find_children("HitZone_*", "MeshInstance3D", true, false):
		if marker.name == "HitZone_Legs_HindL":
			marker.position = Vector3(0.007467, 0.076726, 0.144956) if lion else Vector3(0.007129, 0.031883, 0.079384)
		elif marker.name == "HitZone_Legs_HindR":
			marker.position = Vector3(0.006699, 0.083274, 0.149715) if lion else Vector3(0.004882, 0.033571, 0.079004)


static func visual_path(lion: bool) -> String:
	var legacy := LION if lion else VISUAL
	var candidate := LION_APPROVED if lion else HYENA_APPROVED
	return candidate if "--legacy-opening-art" not in OS.get_cmdline_user_args() and ResourceLoader.exists(candidate, "PackedScene") else legacy

## Planted ground travel of the hyena's Blender gaits at full scale, in metres per second of clip.
const RUN_GAIT := 2.21
const WALK_GAIT := 0.83
## Half-width of the chieftain's body column that a bite has to reach.
const BODY_RADIUS := 0.24
const ROSTER := {
	"waking_whelp": {"name": "Cave Lion", "at": Vector3(20.8, 0.0, 21.4), "scale": 0.92, "health": 98.0,
		"reach": 1.94, "speed": 3.45, "damage": 12.0, "notice": 10.0, "cooldown": 3.1, "side": 1.0,
		"sectors": ["Whelp Nook"]},
	"waking_gallery_a": {"name": "Gallery Hyena", "at": Vector3(23.0, 0.0, -24.0), "scale": 0.8, "health": 44.0,
		"reach": 1.45, "speed": 2.9, "damage": 4.0, "notice": 13.0, "cooldown": 2.8, "side": 1.0,
		"sectors": ["Trial Gallery", "Gallery Approach"]},
	"waking_gallery_b": {"name": "Gallery Hyena", "at": Vector3(31.0, 0.0, -23.0), "scale": 0.8, "health": 44.0,
		"reach": 1.45, "speed": 2.9, "damage": 4.0, "notice": 13.0, "cooldown": 2.8, "side": -1.0,
		"sectors": ["Trial Gallery", "Gallery Approach"]},
}
const WHELP := ["waking_whelp"]
const GALLERY := ["waking_gallery_a", "waking_gallery_b"]


static func is_foe(actor_id: String) -> bool:
	return ROSTER.has(actor_id)


static func spawn(host: Node3D, foe_id: String, index: int) -> CharacterBody3D:
	var entry: Dictionary = ROSTER[foe_id]
	var actor := WildlifeEntity.new()
	actor.cave_actor_id = foe_id
	var lion := foe_id in WHELP
	actor.cave_visual_path = visual_path(lion)
	actor.name = "WakingFoe_" + foe_id
	host.add_child(actor)
	var local: Vector3 = entry["at"]
	var at := Layout.ORIGIN + Vector3(local.x, Layout.floor_y(Vector2(local.x, local.z)) + 0.06, local.z)
	actor.setup("SABERTOOTH" if lion else "WOLF", at)
	actor.global_position = at
	actor.home_pos = at
	actor.animal_name = str(entry["name"])
	actor.max_hp = float(entry["health"])
	actor.hp = actor.max_hp
	actor.is_aggro = true
	actor.flees_when_hit = false
	var size: float = entry["scale"]
	var pivot := actor.get("_animal_pivot") as Node3D
	if pivot != null:
		pivot.scale = Vector3.ONE * size
		if pivot.get_child_count() > 0 and pivot.get_child(0) is Node3D:
			fit_hind_markers(pivot.get_child(0) as Node3D)
	var collider := actor.get("_collider") as CollisionShape3D
	if collider != null and collider.shape is CapsuleShape3D:
		var capsule := collider.shape as CapsuleShape3D
		capsule.radius *= size
		capsule.height = maxf(capsule.height * size, capsule.radius * 2.0)
		collider.position = Vector3.UP * capsule.height * 0.5
	actor.set("projectile_hit_radius", float(actor.get("projectile_hit_radius")) * size)
	actor.set("_projectile_hit_height", float(actor.get("_projectile_hit_height")) * size)
	actor.rotation.y = PI
	actor.set_meta("cave_actor_id", foe_id)
	# Tutorial foes leave no Food, hide or hunt XP: Ash Horn's loot pays for the captive in Phase 4.
	actor.set_meta("opening_foe", true)
	# The two gallery hyenas open a beat apart, so the first lesson in guarding two foes is readable.
	actor.set_meta("cave_attack_cd", 1.2 + 0.9 * float(index))
	actor.set_meta("cave_mode", "IDLE")
	actor.refresh_health_bar()
	if GameState.spatial_index != null:
		GameState.spatial_index.update_wildlife(actor)
	return actor


## One frame of a living foe: notice the chieftain inside its own room, close in, circle while its bite
## recovers, and snap through Hollow Jaw's windup, commit, contact and recovery stages.
static func tick(cavern, actor: CharacterBody3D, leader: Node3D, delta: float) -> void:
	var entry: Dictionary = ROSTER.get(str(actor.get("cave_actor_id")), {})
	var player := actor.get("_bite_player") as AnimationPlayer
	if entry.is_empty() or player == null:
		return
	var sectors: Array = entry["sectors"]
	apply_knockback(actor, sectors, delta)
	var cooldown := maxf(0.0, float(actor.get_meta("cave_attack_cd", 1.5)) - delta)
	actor.set_meta("cave_attack_cd", cooldown)
	var size: float = entry["scale"]
	var lion: bool = actor.cave_actor_id in WHELP
	var attack: Dictionary = (Fauna.LION if lion else Fauna.HYENA).duplicate()
	attack["radius"] = float(attack["radius"]) * size
	var target := leader.global_position
	var distance := _flat_distance(actor.global_position, target)
	var leader_down: bool = leader.get("is_dead") == true \
		or (leader.has_method("is_out_of_commission") and leader.is_out_of_commission())
	var sees: bool = not leader_down and distance < float(entry["notice"]) and _sector(target) in sectors \
		and cavern.has_line_of_sight(actor, leader)
	_ground_pose(actor)
	if player.current_animation == attack["clip"]:
		_advance_attack(cavern, actor, leader, player, attack, delta, sees, float(entry["damage"]))
		return
	actor.set_meta("cave_attack_committed", false)
	actor.velocity = Vector3.ZERO
	if Fauna._flinching(actor):
		return
	var reach: float = entry["reach"]
	if sees and distance <= reach and cooldown <= 0.0:
		_face(actor, target)
		Fauna._start_attack(actor, player, attack["clip"], float(entry["cooldown"]))
		cavern._play_sfx("cave_distant_growl_a", actor.global_position, 0.12, -11.0)
		if actor.get_meta("warned", false) != true:
			actor.set_meta("warned", true)
			if lion:
				GameState.push_log("The lion coils to pounce. Raise your shield, then strike as it lands.", "warning")
				return
			GameState.push_log("The %s crouches to snap. Block with LMB or [%s] or step clear." % [
				str(entry["name"]).to_lower(), Preferences.keybind_text("arm_left")], "warning")
		return
	var goal: Vector3 = actor.get("home_pos")
	var speed := 1.2
	var running := false
	if sees:
		var away := actor.global_position - target
		away.y = 0.0
		away = away.normalized() if away.length_squared() > 0.0001 else -actor.global_basis.z
		if distance > reach * 0.95:
			goal = target + away * reach * 0.8
			speed = float(entry["speed"])
			running = true
		elif cooldown > 0.0:
			# Circle the chieftain while the bite recovers instead of standing in front of the spear.
			goal = target + away.rotated(Vector3.UP, 0.7 * float(entry["side"])) * reach * 1.05
			speed = float(entry["speed"]) * 0.4
		else:
			goal = actor.global_position
	var moved := 0.0
	if _flat_distance(actor.global_position, goal) > 0.12:
		moved = _ground_step(actor, goal, speed, delta, sectors)
	if sees and moved <= 0.0002:
		Fauna._turn_towards(actor, target, delta * 5.0)
	if moved > 0.0002:
		var gait := (2.90 if running else 1.14) if lion else (RUN_GAIT if running else WALK_GAIT)
		Fauna._play(player, &"GroundedRun" if running else &"GroundedWalk", moved / (gait * size))
	else:
		Fauna._play(player, &"Idle", delta)
	if GameState.spatial_index != null:
		GameState.spatial_index.update_wildlife(actor)


## Test the full body column so both a low snap and a higher pounce can connect.
static func _advance_attack(cavern, actor: CharacterBody3D, leader: Node3D, player: AnimationPlayer,
		attack: Dictionary, delta: float, can_strike: bool, damage: float) -> void:
	var before_time := player.current_animation_position
	var commit := Fauna.clip_time(attack["windup"])
	var last_contact := Fauna.clip_time(attack["end"])
	if before_time < commit and can_strike:
		Fauna._turn_towards(actor, leader.global_position, delta * float(attack["turn_rate"]))
	# Give a beginner time to read the coil and counter the landing. The
	# contact interval runs at full speed with the original animated strike probe.
	var step := delta
	if attack.clip == &"Pounce" and (before_time < commit or before_time > last_contact):
		step *= 0.72
	var hitstop := float(actor.get_meta("cave_attack_hitstop", 0.0))
	if hitstop > 0.0:
		step = delta * ChieftainCombat.HITSTOP_RATE
		actor.set_meta("cave_attack_hitstop", maxf(0.0, hitstop - delta))
	var after_time := before_time + step
	actor.set_meta("cave_attack_committed", after_time >= commit and before_time <= last_contact)
	var can_connect: bool = can_strike and actor.get_meta("cave_attack_connected", false) != true \
		and before_time <= last_contact and after_time >= Fauna.clip_time(attack["begin"])
	var before := Fauna.strike_tip(actor) if can_connect else Vector3.INF
	player.advance(step)
	if not before.is_finite():
		return
	var after := Fauna.strike_tip(actor)
	if not after.is_finite():
		return
	var base := leader.global_position + Vector3.UP * 0.25
	var top := leader.global_position + Vector3.UP * (1.05 if leader.get("is_crouching") == true else 1.45)
	var closest := Geometry3D.get_closest_points_between_segments(before, after, base, top)
	if closest[0].distance_to(closest[1]) <= float(attack["radius"]) + BODY_RADIUS and cavern.rock_hit(closest[1], after).is_empty():
		actor.set_meta("cave_attack_connected", true)
		actor.set_meta("cave_attack_hitstop", ChieftainCombat.HITSTOP_SECONDS)
		cavern._apply_cave_strike(actor, leader, damage)


## Strike knockback slides against the rock and never carries a foe out of its own room.
static func apply_knockback(actor: CharacterBody3D, sectors: Array, delta: float) -> void:
	var push: Vector3 = actor.get("_knockback_vel")
	push.y = 0.0
	if push.length_squared() <= 0.04:
		actor.set("_knockback_vel", Vector3.ZERO)
		return
	var before := actor.global_position
	actor.move_and_collide(push * delta)
	var local := actor.global_position - Layout.ORIGIN
	var xz := Vector2(local.x, local.z)
	if not Layout.walkable_sector_at(xz) in sectors:
		actor.global_position = before
		actor.set("_knockback_vel", Vector3.ZERO)
		return
	actor.global_position.y = Layout.ORIGIN.y + Layout.floor_y(xz) + 0.06
	actor.set("_knockback_vel", push.lerp(Vector3.ZERO, minf(1.0, 10.0 * delta)))


static func _ground_step(actor: CharacterBody3D, target: Vector3, speed: float, delta: float, sectors: Array) -> float:
	Fauna._turn_towards(actor, target, delta * 4.5)
	var from := actor.global_position
	var offset := Vector2(target.x - from.x, target.z - from.z)
	var direction := Vector3(offset.x, 0.0, offset.y).normalized()
	var alignment := clampf(direction.dot(-actor.global_basis.z), 0.0, 1.0)
	var xz := Vector2(from.x - Layout.ORIGIN.x, from.z - Layout.ORIGIN.z) + offset.limit_length(speed * delta * alignment)
	if not Layout.walkable_sector_at(xz) in sectors:
		return 0.0
	var destination := Layout.ORIGIN + Vector3(xz.x, Layout.floor_y(xz) + 0.06, xz.y)
	actor.move_and_collide(destination - from)
	var moved := actor.global_position - from
	actor.velocity = moved / maxf(delta, 0.001)
	return Vector2(moved.x, moved.z).length()


static func _ground_pose(actor: CharacterBody3D) -> void:
	var visual := actor.get("_animal_pivot") as Node3D
	if visual == null:
		return
	var at := actor.global_position - Layout.ORIGIN
	var forward := -actor.global_basis.z
	var xz := Vector2(at.x, at.z)
	visual.rotation.x = atan(Layout.floor_y(xz + Vector2(forward.x, forward.z)) - Layout.floor_y(xz))


static func _face(actor: Node3D, point: Vector3) -> void:
	var flat := point - actor.global_position
	if Vector2(flat.x, flat.z).length_squared() > 0.01:
		actor.rotation.y = atan2(-flat.x, -flat.z)


static func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


static func _sector(at: Vector3) -> String:
	return Layout.walkable_sector_at(Vector2(at.x - Layout.ORIGIN.x, at.z - Layout.ORIGIN.z))
