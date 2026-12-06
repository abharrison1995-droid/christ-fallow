extends RefCounted
## Hollow Jaw's planted ground gaits, peaceful wading fauna and committed predator strikes.

const Layout = preload("res://scripts/systems/hollow_jaw_layout.gd")
const Impact = preload("res://scripts/entities/projectile_impact.gd")
const ChieftainCombat = preload("res://scripts/entities/chieftain_combat.gd")

const CLIP_LEAD := 1.0 / 24.0
const LION := {"clip": &"Pounce", "windup": 14, "begin": 18, "end": 22, "radius": 0.63, "turn_rate": 1.85}
const HYENA := {"clip": &"Snap", "windup": 11, "begin": 14, "end": 17, "radius": 0.55, "turn_rate": 2.30}
const BAT := {"clip": &"Swoop", "windup": 8, "begin": 16, "end": 19, "radius": 0.70, "turn_rate": 6.4}
const FLIGHT_HEIGHT := 1.18
const WING_TIPS := ["CaveProbe_ClearanceWingL", "CaveProbe_ClearanceWingR"]


static func clip_time(frame: int) -> float:
	return CLIP_LEAD + float(frame) / 24.0


static func stage(attack: Dictionary, time: float) -> String:
	if time < clip_time(attack["windup"]):
		return "WINDUP"
	if time < clip_time(attack["begin"]):
		return "COMMIT"
	if time <= clip_time(attack["end"]):
		return "CONTACT"
	return "RECOVERY"


static func tick_predator(expedition, actor: CharacterBody3D, leader: Node3D, profile: Dictionary, delta: float, cooldown: float) -> void:
	var player := actor.get("_bite_player") as AnimationPlayer
	if player == null:
		return
	var lion: bool = profile["type"] == "SABERTOOTH"
	var attack: Dictionary = LION if lion else HYENA
	var target := leader.global_position
	var home: Vector3 = actor.get("home_pos")
	var home_sector := _sector(home)
	var distance := actor.global_position.distance_to(target)
	var sees_leader: bool = distance < float(profile.get("notice", 10.0)) and _sector(target) == home_sector \
		and expedition._has_cave_line_of_sight(actor, leader)
	_ground_pose(actor)
	if player.current_animation == attack["clip"]:
		_advance_attack(expedition, actor, leader, player, attack, delta, sees_leader, float(profile["damage"]))
		return
	actor.set_meta("cave_attack_committed", false)
	actor.velocity = Vector3.ZERO
	if _flinching(actor):
		return
	var reach: float = profile["reach"]
	if sees_leader and distance <= reach and cooldown <= 0.0:
		expedition._face_cave_actor(actor, target)
		_start_attack(actor, player, attack["clip"], 2.1)
		expedition._play_sfx("cave_distant_growl_a", actor.global_position, 0.09, -7.0)
		GameState.push_log("%s is about to strike. Move clear or guard." % str(profile["name"]), "warning")
		return
	var pursuing := sees_leader and distance > reach
	var returning := not sees_leader and actor.global_position.distance_squared_to(home) > 0.42
	if pursuing or returning:
		var speed := float(profile["speed"]) if pursuing else 1.3
		var moved := _ground_step(actor, target if pursuing else home, speed, delta)
		if moved > 0.0002:
			# Distances follow each Blender gait's planted travel divided by its stance time.
			var gait_speed := (2.90 if lion else 2.21) if pursuing else (1.14 if lion else 0.83)
			_play(player, &"GroundedRun" if pursuing else &"GroundedWalk", moved / gait_speed)
			return
	_play(player, &"Idle", delta)


static func tick_salamander(actor: CharacterBody3D, clock: float, delta: float) -> void:
	var player := actor.get("_bite_player") as AnimationPlayer
	if player == null or _flinching(actor):
		return
	var phase := clock * 0.25
	var target := Layout.ORIGIN + Vector3(-14.9 + sin(phase) * 0.22, 0.0, -18.65 + cos(phase) * 1.3)
	var offset := target - actor.global_position
	var moved := 0.0
	if Vector2(offset.x, offset.z).length_squared() > 0.10:
		moved = _ground_step(actor, target, 0.43, delta)
	else:
		actor.velocity = Vector3.ZERO
	if moved > 0.0002:
		_play(player, &"Crawl", moved / 0.42)
	else:
		_play(player, &"Idle", delta)


static func tick_bat(expedition, actor: CharacterBody3D, leader: Node3D, delta: float, cooldown: float) -> void:
	var player := actor.get("_bite_player") as AnimationPlayer
	if player == null:
		return
	var target := leader.global_position
	var mode := str(actor.get_meta("cave_mode", "ORBIT"))
	var timer := float(actor.get_meta("cave_timer", 0.0)) - delta
	var has_torch: bool = expedition.torch_lit and str(leader.get("equipped_offhand_id")) == "TORCH"
	var in_hall := _sector(target) == "Bone Hall"
	var offset := target - actor.global_position
	var distance := Vector2(offset.x, offset.z).length()
	if has_torch and in_hall and distance <= 9.0 and mode != "WARD" and mode != "RETURN":
		mode = "WARD"
		timer = 2.2
		actor.set_meta("cave_attack_committed", false)
		expedition._play_cave_movement_clip("Torch_Ward")
		expedition._play_sfx("cave_bat_flutter_c", actor.global_position, 0.0, -6.0)
		GameState.push_log("The Giant Bat recoils from your torch (Torch Ward).", "info")
		player.play(&"TorchRecoil", 0.07)
		player.advance(0.0)
	elif timer <= 0.0 and (mode == "RETURN" or (mode == "WARD" and (not has_torch or not in_hall))):
		mode = "ORBIT"
	if mode == "ORBIT" and in_hall and distance < 11.0 and cooldown <= 0.0 and not has_torch and not _flinching(actor) \
		and expedition._has_cave_line_of_sight(actor, leader):
		mode = "STARTLE"
		_start_attack(actor, player, BAT["clip"], 5.0)
		expedition._play_cave_movement_clip("Startle")
		expedition._play_sfx("cave_bat_flutter_c", actor.global_position, 0.0, -5.0)
		GameState.push_log("The Giant Bat beats its wings before a low swoop!", "warning")
	if mode in ["STARTLE", "SWOOP"]:
		if player.current_animation == BAT["clip"]:
			var can_strike: bool = in_hall and not has_torch and expedition._has_cave_line_of_sight(actor, leader)
			_advance_attack(expedition, actor, leader, player, BAT, delta, can_strike, 10.0, true)
			mode = "STARTLE" if player.current_animation_position < clip_time(BAT["windup"]) else "SWOOP"
		if player.current_animation != BAT["clip"]:
			mode = "RETURN"
			timer = 1.3
			actor.set_meta("cave_attack_committed", false)
	else:
		_orbit(expedition, actor, player, mode, delta)
	actor.set_meta("cave_mode", mode)
	actor.set_meta("cave_timer", timer)


static func _start_attack(actor: CharacterBody3D, player: AnimationPlayer, clip: StringName, cooldown: float) -> void:
	actor.set_meta("cave_attack_cd", cooldown)
	actor.set_meta("cave_attack_connected", false)
	actor.set_meta("cave_attack_committed", false)
	actor.set_meta("cave_attack_hitstop", 0.0)
	player.play(clip, 0.075)
	player.advance(0.0)


static func _advance_attack(expedition, actor: CharacterBody3D, leader: Node3D, player: AnimationPlayer,
		attack: Dictionary, delta: float, can_strike: bool, damage: float, flying: bool = false) -> void:
	var before_time := player.current_animation_position
	var commit := clip_time(attack["windup"])
	var last_contact := clip_time(attack["end"])
	var tracking := before_time < commit and can_strike
	if tracking:
		_turn_towards(actor, leader.global_position, delta * float(attack["turn_rate"]))
	var step := delta
	var hitstop := float(actor.get_meta("cave_attack_hitstop", 0.0))
	if hitstop > 0.0:
		step = delta * ChieftainCombat.HITSTOP_RATE
		actor.set_meta("cave_attack_hitstop", maxf(0.0, hitstop - delta))
	var after_time := before_time + step
	actor.set_meta("cave_attack_committed", after_time >= commit and before_time <= last_contact)
	if flying and before_time < commit and after_time >= commit:
		var forward := -actor.global_basis.z
		var target_distance := (leader.global_position - actor.global_position).dot(forward)
		# The head leads the aerial body by 0.72 m. Aim the body short of the chieftain
		# so the head reaches their torso after the wings finish the descent.
		var landing := actor.global_position + forward * clampf(target_distance - 0.40, 0.0, 10.6)
		landing.y = Layout.ORIGIN.y + FLIGHT_HEIGHT
		actor.set_meta("cave_dive_start", actor.global_position)
		actor.set_meta("cave_dive_end", landing)
	var can_connect: bool = can_strike and actor.get_meta("cave_attack_connected", false) != true \
		and before_time <= last_contact and after_time >= clip_time(attack["begin"])
	var before := strike_tip(actor) if can_connect else Vector3.INF
	player.advance(step)
	if flying and after_time >= commit:
		_advance_dive(expedition, actor, delta, commit, last_contact, after_time)
	if not before.is_finite():
		return
	var after := strike_tip(actor)
	var chest := leader.global_position + Vector3.UP * (0.65 if leader.get("is_crouching") == true else 0.91)
	if after.is_finite() and Impact.sphere_contact(before, after, chest, float(attack["radius"])) != null \
		and expedition.rock_hit(chest, after).is_empty():
		actor.set_meta("cave_attack_connected", true)
		actor.set_meta("cave_attack_hitstop", ChieftainCombat.HITSTOP_SECONDS)
		expedition._apply_cave_strike(actor, leader, damage)


static func _advance_dive(expedition, actor: CharacterBody3D, delta: float, commit: float, last_contact: float, time: float) -> void:
	var start: Vector3 = actor.get_meta("cave_dive_start")
	var end: Vector3 = actor.get_meta("cave_dive_end")
	var target := start.lerp(end, clampf((time - commit) / (last_contact - commit), 0.0, 1.0))
	if time > last_contact:
		var climb := time - last_contact
		target += Vector3.UP * (climb * 8.6) - actor.global_basis.z * (climb * 3.1)
	_fly_toward(expedition, actor, target, delta, 28.0)


static func _orbit(expedition, actor: CharacterBody3D, player: AnimationPlayer, mode: String, delta: float) -> void:
	var angle := float(actor.get_meta("cave_orbit_angle", 0.0)) + delta * 0.45
	actor.set_meta("cave_orbit_angle", angle)
	var offset := Vector3(sin(angle) * 5.0, sin(angle * 1.9) * 0.6, cos(angle) * 5.0)
	if mode == "WARD":
		offset = Vector3(-3.9 + sin(angle), 1.45, -1.0 + cos(angle))
	var target := Layout.ORIGIN + Layout.BAT_PERCH + offset
	_turn_towards(actor, target, delta * 3.8)
	if not _flinching(actor):
		var clip := &"TorchRecoil" if player.current_animation == &"TorchRecoil" else &"FlightLoop"
		_play(player, clip, delta)
	_fly_toward(expedition, actor, target, delta, 6.5 if mode == "RETURN" else 4.9)


static func _fly_toward(expedition, actor: CharacterBody3D, target: Vector3, delta: float, speed: float) -> void:
	var from := actor.global_position
	var motion := (target - from).limit_length(delta * speed)
	var destination := from + motion
	actor.velocity = Vector3.ZERO
	if _sector(destination) != "Bone Hall":
		return
	var skeleton := actor.get("cave_skeleton") as Skeleton3D
	if skeleton != null:
		skeleton.force_update_all_bone_transforms()
		for label: String in WING_TIPS:
			var tip := _posed_probe(skeleton, label)
			if tip.is_finite():
				var wing := tip + motion
				if not expedition.rock_hit(destination, wing).is_empty() or not expedition.rock_hit(tip, wing).is_empty():
					return
	actor.move_and_collide(motion)
	actor.velocity = (actor.global_position - from) / maxf(delta, 0.001)


static func _ground_step(actor: CharacterBody3D, target: Vector3, speed: float, delta: float) -> float:
	_turn_towards(actor, target, delta * 4.5)
	var from := actor.global_position
	var offset := Vector2(target.x - from.x, target.z - from.z)
	var direction := Vector3(offset.x, 0.0, offset.y).normalized()
	var alignment := clampf(direction.dot(-actor.global_basis.z), 0.0, 1.0)
	var xz := Vector2(from.x - Layout.ORIGIN.x, from.z - Layout.ORIGIN.z) + offset.limit_length(speed * delta * alignment)
	var sector := Layout.sector_at(xz)
	if sector.is_empty() or sector == "Squeeze":
		return 0.0
	var destination := Layout.ORIGIN + Vector3(xz.x, Layout.floor_y(xz) + 0.04, xz.y)
	actor.move_and_collide(destination - from)
	var moved := actor.global_position - from
	actor.velocity = moved / maxf(delta, 0.001)
	_ground_pose(actor)
	return Vector2(moved.x, moved.z).length()


static func _ground_pose(actor: CharacterBody3D) -> void:
	var visual := actor.get("_animal_pivot") as Node3D
	if visual == null:
		return
	var at := actor.global_position - Layout.ORIGIN
	var forward := -actor.global_basis.z
	var xz := Vector2(at.x, at.z)
	var slope := Layout.floor_y(xz + Vector2(forward.x, forward.z)) - Layout.floor_y(xz)
	visual.rotation.x = atan(slope)


static func _turn_towards(actor: CharacterBody3D, target: Vector3, radians: float) -> void:
	var offset := target - actor.global_position
	if Vector2(offset.x, offset.z).length_squared() > 0.001:
		actor.rotation.y = rotate_toward(actor.rotation.y, atan2(-offset.x, -offset.z), radians)


static func _sector(at: Vector3) -> String:
	return Layout.sector_at(Vector2(at.x - Layout.ORIGIN.x, at.z - Layout.ORIGIN.z))


static func _flinching(actor: CharacterBody3D) -> bool:
	return float(actor.get_meta("cave_hit_anim_remaining", 0.0)) > 0.0


static func _play(player: AnimationPlayer, clip: StringName, delta: float) -> void:
	if player.current_animation != clip:
		player.play(clip, 0.12)
	player.advance(delta)


static func strike_tip(actor: CharacterBody3D) -> Vector3:
	var skeleton := actor.get("cave_skeleton") as Skeleton3D
	if skeleton == null:
		return Vector3.INF
	skeleton.force_update_all_bone_transforms()
	return _posed_probe(skeleton, "CaveProbe_StrikeTip")


static func _posed_probe(skeleton: Skeleton3D, name: String) -> Vector3:
	var index := skeleton.find_bone(name)
	return skeleton.to_global(skeleton.get_bone_global_pose(index).origin) if index >= 0 else Vector3.INF
