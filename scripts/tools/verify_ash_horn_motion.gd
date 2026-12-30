extends "res://scripts/tools/verify_boss_mechanics.gd"
## Isolated rendered, explicitly staged encounters. Exercises the same boss
## owner tick and real damage queries; not a free-input campaign playthrough.

var Opening: Script
var movie := false
var samples := PackedStringArray(["form,move,frame,phase,mode,clip,progress,player_hp,boss_x,boss_y,boss_z"])

func _run() -> void:
	if not Harness.isolated_user_data() or FileAccess.file_exists("user://christ_fallow_save.json"):
		push_error("Use run-case.ps1 with an isolated save slot.")
		quit(1)
		return
	Boss = load("res://scripts/core/boss_mechanics.gd")
	Opening = load("res://scripts/systems/opening_cavern_boss.gd")
	game = root.get_node("GameState")
	prefs = root.get_node("Preferences")
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			out_dir = arg.trim_prefix("--out-dir=")
	movie = "--capture-motion" in OS.get_cmdline_user_args() and not out_dir.is_empty()
	title = load("res://scenes/ui/title_screen.tscn").instantiate()
	root.add_child(title)
	await process_frame
	if await _new_game("Awaken at the Waking Hollow"):
		game.opening_cavern().clear_story()
		await _encounter()
	if not out_dir.is_empty():
		var report := FileAccess.open(out_dir.path_join("motion.csv"), FileAccess.WRITE)
		if report != null:
			report.store_string("\n".join(samples) + "\n")
	print("ASH HORN MOTION %s (%d checks; %d failed)" % ["VERIFICATION PASSED" if failures == 0 else "VERIFICATION FAILED", checks, failures])
	quit(0 if failures == 0 else 1)


func _encounter() -> void:
	var leader: CharacterBody3D = game.get_faction_leader(0)
	var cave: Node = game.opening_cavern()
	var pc: Node = game.player_controller
	_press(prefs.get_keybind("interact"))
	await _frames(4)
	_press(KEY_ENTER)
	await _frames(2)
	cave._teleport(leader, Waking.ORIGIN + cave.CACHE_POINT, pc)
	for i in 2:
		_press(prefs.get_keybind("interact"))
		await _frames(3)
	cave._teleport(leader, Waking.ORIGIN + Waking.DEN_THRESHOLD, pc)
	await _frames(4)
	_press(prefs.get_keybind("interact"))
	await _frames(3)
	var bone: CharacterBody3D = cave._boss
	if not _check(is_instance_valid(bone), "Real shrine activation creates masked form"):
		return
	cave._teleport(leader, _cave_point(Waking.ORIGIN, Vector2(56.0, -24.4)), pc)
	await _frames(4)
	bone.set_physics_process(false)
	var body: Node = bone.get_node("AshHornBody")
	_check(body.motion_enabled, "New motion enabled on approved model")
	_check(body.model.scene_file_path.ends_with("AshHorn_Tribal_Demon.scn"), "Approved masked model")
	# Check authored pose against the real thrust and bash clocks (the complete
	# parry/guard/dodge/whiff contract is covered by verify_opening_cavern).
	for attack in ["THRUST", "BASH"]:
		Boss.stop(bone)
		Opening._cancel_attack(bone)
		# Same clear fight stand/distance as the established physical verifier.
		var stand := Vector2(52.0, -31.0)
		var distance := 1.7 if attack == "THRUST" else 2.0
		pc.reset_cooldowns()
		pc.third_person_combat_look = true
		pc._chieftain_combat.reset()
		leader._stagger_remaining = 0.0
		leader._stun_remaining = 0.0
		leader._stun_immunity_remaining = 0.0
		leader.combat_wounds.erase("daze_seconds")
		leader.heal(leader.max_hp)
		cave._teleport(leader, _cave_point(Waking.ORIGIN, stand), pc, -PI / 2.0)
		leader.rotation.y = -PI / 2.0
		pc.cam_yaw = -90.0
		pc.cam_pitch = 18.0
		pc.target_cam_distance = 5.0
		_place(bone, _cave_point(Waking.ORIGIN, stand + Vector2(distance, 0.0)))
		Opening._face(bone, leader.global_position)
		await _frames(8)
		Opening.start_attack(cave, bone, attack)
		var observed := {}
		var before_hp: float = leader.hp
		var saw_no_early_hit := true
		for i in 180:
			await physics_frame
			Opening.tick(cave, bone, 1.0 / 60.0)
			var phase: String = Opening.phase(bone)
			observed[phase] = body.motion_clip
			if phase.ends_with("_TELL"):
				saw_no_early_hit = saw_no_early_hit and leader.hp == before_hp
			_record(bone, leader, attack, i)
			if movie and i % 5 == 0:
				await _movie_frame("mask-" + attack.to_lower(), i / 5)
			if phase == "STALK" and observed.has("RECOVER"):
				break
		var clip := "Attack_Slash_Combo" if attack == "THRUST" else "Special_Horn_Gore_Lunge"
		_check(observed.get(attack + "_TELL") == clip, attack + " uses the approved telegraph clip")
		_check(observed.get("THRUST" if attack == "THRUST" else "BASH_LUNGE") == clip, attack + " uses the same clip at actual contact")
		_check(observed.get("RECOVER") == clip, attack + " owns recovery")
		_check(saw_no_early_hit and leader.hp < before_hp, attack + " damages only after the tell")
		_check(cave._boss == bone and is_instance_valid(bone), attack + " preserves one live boss")
	# Staged masked special and transformation use the actual encounter owner.
	await _special(cave, bone, leader, "spear", 91.0, 5.6, "Heavy_Magma_Cleave")
	await _special(cave, bone, leader, "leap", 43.0, 5.6, "Special_Horn_Gore_Lunge")
	Opening.start_rise(cave, bone)
	Opening._rise(cave, bone, Opening.state_of(bone), Opening.RISE_SECONDS)
	_check(cave.ascended and bone.hp == 210.0 and body.beast, "Real transformation installs ascendant")
	_check(body.model.scene_file_path.ends_with("AshHorn_Ascendant.scn"), "Approved ascendant model")
	await _special(cave, bone, leader, "slam", 210.0, 2.0, "Heavy_Magma_Ground_Slam")
	await _special(cave, bone, leader, "leap", 210.0, 5.6, "Ultimate_Infernal_Dive_Cataclysm")
	await _special(cave, bone, leader, "shockwave", 120.0, 2.5, "Heavy_Magma_Ground_Slam")
	await _special(cave, bone, leader, "charge", 120.0, 4.0, "Special_Wing_Vortex_Rush")
	# Deliberately leave a ring before impact: a visual strike is not damage.
	await _special(cave, bone, leader, "slam", 210.0, 2.0, "Heavy_Magma_Ground_Slam", true)
	Boss.stop(bone)
	Opening._cancel_attack(bone)
	_check(not Boss.busy(bone), "Warning and transient attack cleared")


func _special(cave: Node, bone: CharacterBody3D, leader: CharacterBody3D, move: String, hp: float, distance: float, clip: String, evade := false) -> void:
	Boss.stop(bone)
	Opening._cancel_attack(bone)
	bone.hp = hp
	Boss.restore_phase(bone)
	var data: Dictionary = Opening.state_of(bone)
	data.phase = "STALK"
	data.engaged = true
	data.staggered = true
	data.cd = 99.0
	_place(bone, _cave_point(Waking.ORIGIN, Vector2(56.0, -30.0)))
	cave._teleport(leader, _cave_point(Waking.ORIGIN, Vector2(56.0, -30.0 + distance)), game.player_controller)
	leader.hp = leader.max_hp
	leader._stun_remaining = 0.0
	leader._stagger_remaining = 0.0
	await _frames(2)
	var body: Node = bone.get_node("AshHornBody")
	if not _check(Boss.begin(bone, leader, move), move + " begins on actual phase profile"):
		return
	var start_hp: float = leader.hp
	var seen := {}
	var monotonic := true
	var previous_mode := ""
	var previous := 0.0
	var before_damage := true
	var captured := false
	var camera: Node = game.player_controller
	var toward := bone.global_position - leader.global_position
	camera.cam_yaw = rad_to_deg(atan2(-toward.x, -toward.z))
	camera.target_cam_distance = 5.5
	var moved_out := false
	var root_anchored := true
	for i in 210:
		await physics_frame
		Opening.tick(cave, bone, 1.0 / 60.0)
		var special: Dictionary = Boss.state(bone)
		var mode: String = special.mode
		if mode.is_empty():
			break
		seen[mode] = body.motion_clip
		var pelvis: int = body.rig.find_bone("Pelvis")
		var rest: Vector3 = body.rig.get_bone_rest(pelvis).origin
		var actual: Vector3 = body.rig.get_bone_pose_position(pelvis)
		root_anchored = root_anchored and absf(actual.x - rest.x) < 0.0001 and absf(actual.z - rest.z) < 0.0001 and actual.y <= rest.y + 0.241
		if previous_mode == mode:
			monotonic = monotonic and body.motion_progress >= previous - 0.001
		previous = body.motion_progress
		previous_mode = mode
		_record(bone, leader, move, i)
		if movie and i % 5 == 0:
			await _movie_frame(("beast-" if body.beast else "mask-") + move + ("-miss" if evade else ""), i / 5)
		if mode == "windup":
			before_damage = before_damage and leader.hp == start_hp
			if evade and not moved_out and i > 12:
				cave._teleport(leader, _cave_point(Waking.ORIGIN, Vector2(56.0, -24.4)), game.player_controller)
				moved_out = true
		if mode == "recover" and not captured:
			captured = true
			if not out_dir.is_empty():
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(out_dir.path_join(("beast" if body.beast else "mask") + "-" + move + ("-miss" if evade else "") + ".png"))
	_check(seen.get("windup") == clip and seen.get("recover") == clip, move + " authored tell and recovery")
	if float(Boss.MOVES[move].travel) > 0.0:
		_check(seen.get("travel") == clip, move + " authored travel")
	_check(before_damage and monotonic, move + " no windup damage; phase-locked pose time")
	_check(root_anchored, move + " root stays on actual actor travel")
	_check(captured and Boss.state(bone).last_move == move, move + " actual special resolved")
	if evade:
		_check(leader.hp == start_hp, move + " moved out of ring avoids damage")
	else:
		_check(leader.hp < start_hp, move + " actual damage reached exposed player")


func _record(bone: CharacterBody3D, leader: CharacterBody3D, move: String, index: int) -> void:
	var body: Node = bone.get_node("AshHornBody")
	var at := bone.global_position - Waking.ORIGIN
	samples.append("%s,%s,%d,%s,%s,%s,%.5f,%.4f,%.4f,%.4f,%.4f" % [
		"beast" if body.beast else "mask", move, index, Opening.phase(bone), Boss.state(bone).mode,
		body.motion_clip, body.motion_progress, leader.hp, at.x, at.y, at.z])


func _movie_frame(take: String, index: int) -> void:
	var folder := out_dir.path_join(take)
	DirAccess.make_dir_recursive_absolute(folder)
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	frame.resize(800, 450, Image.INTERPOLATE_LANCZOS)
	frame.save_png(folder.path_join("%04d.png" % index))
