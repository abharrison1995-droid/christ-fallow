extends Node3D
## The den owns one HumanUnit. Its original rig drives weapon contact and the
## matching arm poses. The supplied skins have their own rest axes and proportions.
const MASK := preload("res://assets/models/cave/ash_horn/AshHorn_Tribal_Demon.glb")
const BEAST := preload("res://assets/models/cave/ash_horn/AshHorn_Ascendant.glb")
const CHAINS := [["UpperArm", "Forearm"], ["Forearm", "Hand"], ["Thigh", "Shin"], ["Shin", "Foot"]]

var model: Node3D
var rig: Skeleton3D
var player: AnimationPlayer
var skin: MeshInstance3D
var source: Skeleton3D
var beast := false
var stride := 0.0
var limbs: Array[Vector4i] = []


func mount(unit, ascended: bool) -> void:
	name = "AshHornBody"
	unit.add_child(self)
	# Soft reflected firelight keeps the face legible against the dark wall.
	var light := OmniLight3D.new()
	light.position = Vector3(1.1, 2.55, -2.15)
	light.light_color = Color(1.0, 0.68, 0.46)
	light.light_energy = 2.2
	light.omni_range = 4.5
	add_child(light)
	source = unit._skinned_trial._skeleton
	# Keep the combat rig and its fitted spear and shield in the tree.
	for part: MeshInstance3D in unit._skinned_trial.find_children("*", "MeshInstance3D", true, false):
		var path := str(source.get_path_to(part))
		if not path.begins_with("Weapon/") and not path.begins_with("Offhand/"):
			part.hide()
	_set_form(ascended)


## Share the same approved visual in the prologue and the den. Only the
## two forms with a live actor are eligible. Preserve the original rig.
static func form_scene(ascended: bool) -> PackedScene:
	var fallback := BEAST if ascended else MASK
	if "--legacy-ash-art" in OS.get_cmdline_user_args():
		return fallback
	var form := "AshHorn_Ascendant" if ascended else "AshHorn_Tribal_Demon"
	var path := "res://assets/models/demons/review30/" + form + ".scn"
	if ResourceLoader.exists(path, "PackedScene"):
		var scene := load(path) as PackedScene
		if scene != null:
			return scene
	return fallback


func _set_form(ascended: bool) -> void:
	if is_instance_valid(model):
		remove_child(model)
		model.queue_free()
	beast = ascended
	model = form_scene(beast).instantiate()
	add_child(model)
	model.rotation.y = PI
	rig = model.find_children("*", "Skeleton3D", true, false)[0]
	player = model.find_children("*", "AnimationPlayer", true, false)[0]
	skin = model.find_children("*", "MeshInstance3D", true, false)[0]
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	limbs.clear()
	if beast:
		source.get_parent().hide()
		get_parent()._skinned_trial.ash_horn_body = self
	else:
		for suffix in [".L", ".R"]:
			for chain in CHAINS:
				var a: String = chain[0] + suffix
				var b: String = chain[1] + suffix
				var pair := Vector4i(rig.find_bone(a), rig.find_bone(b), _source_bone(a), _source_bone(b))
				limbs.append(pair)
	_play("Idle_Breathe", 0.0)


func _source_bone(bone: String) -> int:
	return source.find_bone(bone.replace("Forearm", "LowerArm").replace("Thigh", "UpperLeg").replace("Shin", "LowerLeg"))


func _play(clip: String, delta: float) -> void:
	if player.current_animation != clip or player.current_animation_position + delta >= player.current_animation_length:
		player.stop()
		player.play(clip)
	player.advance(delta)


func _joint(skeleton: Skeleton3D, index: int) -> Vector3:
	return skeleton.to_global(skeleton.get_bone_global_pose(index).origin)


## Use the combat elbow as the bend hint. The mask rig has wider shoulders,
## so copying joint angles alone leaves the hands outside the grips.
func _fit_arm(upper: Vector4i, lower: Vector4i) -> void:
	var shoulder := rig.get_bone_global_pose(upper.x).origin
	var target := rig.to_local(_joint(source, lower.w))
	var axis := shoulder.direction_to(target)
	var distance := maxf(shoulder.distance_to(target), 0.001)
	var a := rig.get_bone_rest(upper.y).origin.length()
	var b := rig.get_bone_rest(lower.y).origin.length()
	var along := clampf((a * a - b * b + distance * distance) / (2.0 * distance), 0.0, a)
	var pole := rig.to_local(_joint(source, upper.w)) - shoulder
	var elbow := shoulder + axis * along + pole.slide(axis).normalized() * sqrt(maxf(0.0, a * a - along * along))
	_point_at(upper.x, upper.y, elbow)
	_point_at(lower.x, lower.y, target)
	# Allow the extra reach of a fully extended thrust.
	var wrist := rig.get_bone_global_pose(lower.y)
	wrist.origin = target
	rig.set_bone_global_pose(lower.y, wrist)


func _point_at(parent: int, child: int, target: Vector3) -> void:
	var pose := rig.get_bone_global_pose(parent)
	var axis := pose.basis * rig.get_bone_rest(child).origin
	var aim := target - pose.origin
	if aim.length_squared() > 0.0001:
		pose.basis = Basis(Quaternion(axis.normalized(), aim.normalized())) * pose.basis
		rig.set_bone_global_pose(parent, pose)


func _follow_limb(pair: Vector4i) -> void:
	var aim := _joint(source, pair.w) - _joint(source, pair.z)
	var pose := rig.get_bone_global_pose(pair.x)
	var axis := rig.get_bone_global_pose(pair.y).origin - pose.origin
	var local := rig.global_basis.inverse() * aim
	if local.length_squared() > 0.0001 and axis.length_squared() > 0.0001:
		pose.basis = Basis(Quaternion(axis.normalized(), local.normalized())) * pose.basis
		rig.set_bone_global_pose(pair.x, pose)


func advance(unit, delta: float, phase: String, move: Dictionary) -> void:
	if not beast:
		_play("Idle_Breathe", delta)
		for i in range(0, limbs.size(), CHAINS.size()):
			_fit_arm(limbs[i], limbs[i + 1])
			_follow_limb(limbs[i + 2])
			_follow_limb(limbs[i + 3])
		return
	var flying: bool = move.get("mode") == "travel" and move.get("move") == "leap"
	var warning: bool = move.get("mode") == "windup"
	_play("Flight_Flap" if flying else ("Ascendant_Roar" if warning else "Idle_Breathe"), delta)
	var speed: float = unit.velocity.length() if not flying else 0.0
	stride += speed * delta * 3.4
	var weight := clampf(speed / 2.8, 0.0, 1.0)
	if not flying:
		for side in [".L", ".R"]:
			var swing := sin(stride) * weight * (1.0 if side == ".L" else -1.0)
			_bend("Thigh" + side, swing * 0.44)
			_bend("Shin" + side, maxf(0.0, cos(stride) * swing) * 0.42)
			_bend("UpperArm" + side, -swing * 0.36)
			_bend("Forearm" + side, -absf(swing) * 0.25)
	var crouch := 0.19 if warning else (0.12 if phase == "RECOVER" else 0.0)
	position.y = move_toward(position.y, -crouch + 0.048 * absf(sin(stride)) * weight, delta * 1.7)


func _bend(bone: String, angle: float) -> void:
	var i := rig.find_bone(bone)
	rig.set_bone_pose_rotation(i, rig.get_bone_rest(i).basis.get_rotation_quaternion() * Quaternion(Vector3.RIGHT, angle))


func rise(progress: float, delta: float) -> void:
	source.get_parent().hide()
	if progress < 0.3:
		_play("Roar", delta)
		model.position.y = -0.56 * progress / 0.3
		model.rotation.x = -0.55 * progress / 0.3
		skin.transparency = smoothstep(0.16, 0.3, progress)
		return
	if not beast:
		_set_form(true)
	var growth := smoothstep(0.3, 0.72, progress)
	model.scale = Vector3.ONE * lerpf(0.5, 1.0, growth)
	skin.transparency = 1.0 - smoothstep(0.3, 0.39, progress)
	_play("Ascendant_Roar", delta)


func collapse(progress: float) -> void:
	position.y = -smoothstep(0.0, 0.85, progress) * 0.78
	rotation.z = smoothstep(0.0, 0.75, progress) * 0.6
	skin.transparency = smoothstep(0.45, 1.0, progress)


## The beast's head, chest and hindquarters can each stop a physical stroke.
## Thin wing membranes and the tip of the tail are outside the damage volumes.
func contact(start: Vector3, end: Vector3, pad: float) -> Dictionary:
	var hit := {}
	var nearest := INF
	for part in ["Head", "Chest", "Pelvis"]:
		var centre := _joint(rig, rig.find_bone(part))
		var radius := (0.48 if part == "Head" else 0.72) + pad
		var at := start
		if start.distance_squared_to(centre) > radius * radius:
			var points := Geometry3D.segment_intersects_sphere(start, end, centre, radius)
			if points.is_empty():
				continue
			at = points[0]
		var d := start.distance_squared_to(at)
		if d < nearest:
			nearest = d
			hit = {"zone": GameData.HitZone.HEAD if part == "Head" else GameData.HitZone.TORSO,
				"bone": source.find_bone("Head" if part == "Head" else "Chest"),
				"point": at, "normal": (at - centre).normalized()}
	return hit
