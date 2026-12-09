extends "res://scripts/tools/verify_crag_born.gd"
## Review mounted gear and the clips used by live role actions.

# Since the unarmed start, a role change leaves the hands empty: warriors, hunters and the Chieftain take their
# weapon from the stockpile through the armory, and other workers carry their trade's Stone Age (tier 1) tool.
const TRADE_TOOLS := {
	"FORAGER": "seasonal/sickle_worn", "LUMBERJACK": "seasonal/axe_worn", "STONEKNAPPER": "seasonal/pick_worn",
	"TRAINEE": "trainee/sparring_spear", "SHAMAN": "shaman/spirit_staff",
}
# Work actions with an imported GA clip; other work actions use the kit's Work clip.
const GA_WORK_CLIPS := {
	"WORK_CHOP": &"ga/Work_Woodchop", "WORK_MINE": &"ga/Work_Mine", "WORK_FARM": &"ga/Work_Hoe",
	"WORK_FORAGE": &"ga/Work_Harvest", "WORK_FISH": &"ga/Work_Fish", "WORK_CRAFT": &"ga/Work_Craft",
	"WORK_BUILD": &"ga/Work_Build",
}


func _run() -> void:
	_data = root.get_node("GameData")
	_state = root.get_node("GameState")
	_factory = root.get_node("MeshFactory")
	var out_dir := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			out_dir = arg.trim_prefix("--out-dir=")
	await _verify_live_kits()
	if _check(out_dir.is_absolute_path() and DirAccess.make_dir_recursive_absolute(out_dir) == OK,
			"Pass a writable absolute directory for gear captures"):
		await _capture_kits(out_dir, Trial.COMBAT_CLIPS.keys(), "combat-kits.png")
		await _capture_kits(out_dir, Trial.WORKFORCE_KITS, "workforce-kits.png")
		await _capture_kits(out_dir, ["LEADER"], "leader-kit.png")
	if _issues.is_empty():
		print("ROLE KIT VERIFICATION PASSED")
	quit(0 if _issues.is_empty() else 1)


func _verify_live_kits() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	_state.start_new_campaign("Ena", "Kit Review", _data.Lineage.CRAG_BORN)
	var faction: Node = _state.faction_controllers[0]
	var leader: Node3D = _state.get_faction_leader(0)
	var origin := leader.global_position + Vector3(9, 0, 8)
	for _h in range(3):
		faction.spawn_building("SLEEPING_HUT", origin + Vector3(-10, 0, float(_h) * 8.0))
	var stock: Dictionary = _state.factions[0]["stockpile"]
	for weapon_id in ["FLINT_DIRK", "HUNTING_BOW", "WAR_CLUB", "BARBED_JAVELIN", "STONE_SPEAR", "GREAT_SPEAR"]:
		var key: String = _data.WEAPON_DEFS[weapon_id]["stock_key"]
		stock[key] = maxi(int(stock.get(key, 0)), 4)
	var armor_key: String = _data.ARMOR_DEFS["BONE_GUARD"]["stock_key"]
	stock[armor_key] = maxi(int(stock.get(armor_key, 0)), 4)
	var combat_ai: Script = load("res://scripts/entities/unit_combat_ai.gd")
	for warrior_class in [_data.WarriorClass.KNIFE_RAIDER, _data.WarriorClass.ARCHER,
			_data.WarriorClass.BRUTE, _data.WarriorClass.JAVELINEER]:
		var unit: Node = faction.spawn_colonist(origin, _data.Lineage.CRAG_BORN, _data.Gender.FEMALE, _data.Role.FORAGER)
		unit.set_physics_process(false)
		var body := _body_file(unit)
		_check(_state.assign_player_role(unit, _data.Role.WARRIOR, warrior_class), "Select Warrior class through GameState")
		var class_key: String = unit._get_class_key()
		var weapon_id: String = _data.resolve_default_weapon_id(_data.Role.WARRIOR, warrior_class, false, false)
		_check(unit.get_equipped_weapon_id() == "UNARMED", "%s starts its new role unarmed" % class_key)
		_check(_state.equip_unit_weapon(unit, weapon_id) and _state.equip_unit_armor(unit, "BONE_GUARD"),
			"%s equips its class weapon and armor from the stockpile" % class_key)
		var rig := unit._skinned_trial as Trial
		if not _check(rig != null and _body_file(unit) == body, "%s keeps the assigned lineage body" % class_key):
			continue
		_verify_mounts(rig, class_key, _held_items(unit))
		unit.weapon_tier = 3
		unit._refresh_gear_visual()
		_check(rig._armor != null and rig._armor.visible and not rig._tier_surfaces.is_empty(),
			"%s shows equipped armor and edged surfaces" % class_key)
		for surface in rig._tier_surfaces:
			_check(surface.get_shader_parameter("base_color") != surface.get_meta("base_tint"), "%s updates its tier finish" % class_key)
		var ranged := class_key in ["ARCHER", "JAVELINEER"]
		var reach := 7.0 if ranged else 0.72
		var target: Node = _state.faction_controllers[1].spawn_colonist(origin + Vector3(0, 0, -reach),
			_data.Lineage.CRAG_BORN, _data.Gender.MALE, _data.Role.FORAGER)
		target.set_physics_process(false)
		var hp: float = target.hp
		var projectiles: int = _state.projectiles_container.get_child_count()
		unit._engage_target(target)
		unit._update_procedural_animation(0.1)
		var clip := StringName("combat/" + String(Trial.COMBAT_CLIPS[class_key]))
		if ranged:
			# Ranged warriors hold a draw or aim telegraph (RANGED_AIM_TELEGRAPH_SEC) before they release.
			var draw: StringName = &"ga/Combat_BowDraw" if class_key == "ARCHER" else &"v2/RangedThrow"
			_check(unit._ranged_aim_remaining > 0.0 and rig._animation.current_animation == draw
				and _state.projectiles_container.get_child_count() == projectiles, "%s draws and aims before it releases" % class_key)
			for _step in range(60):
				if _state.projectiles_container.get_child_count() > projectiles:
					break
				unit._physics_process(1.0 / 60.0)
			unit._update_procedural_animation(0.02)
		_check(rig._animation.current_animation == clip, "%s plays its own live attack" % class_key)
		var skeleton := rig.find_child("Skeleton3D", true, false) as Skeleton3D
		var index := skeleton.find_bone("UpperArm.R")
		var pose := skeleton.get_bone_pose_rotation(index)
		rig._animation.seek(0.32, true)
		_check(not skeleton.get_bone_pose_rotation(index).is_equal_approx(pose), "%s clip binds and moves the arm" % class_key)
		if not ranged:
			rig._animation.seek(0.1, true)
			for _step in range(45):
				if unit._npc_melee_swing == null or target.hp < hp:
					break
				unit._update_procedural_animation(1.0 / 60.0)
				combat_ai.advance_melee(unit, 1.0 / 60.0)
		_check(_state.projectiles_container.get_child_count() > projectiles if ranged else target.hp < hp,
			"%s launches at its release or hits at action start" % class_key)
		origin.x += 4.0
	_verify_workforce(faction, origin)
	_verify_leaders(leader)
	main.free()
	await process_frame


func _verify_leaders(leader: Node) -> void:
	var old_trial := Trial.LAUNCH_FLAG in OS.get_cmdline_user_args()
	var rival: Node = _state.get_faction_leader(1)
	var player_rig := leader._skinned_trial as Trial
	_check((player_rig != null) == (not old_trial), "Player uses the requested leader rig")
	_check(rival._skinned_trial is Trial, "Settled rival uses the default lineage leader kit")
	_check(is_instance_valid(leader._leader_nameplate) and is_instance_valid(rival._leader_nameplate),
		"Player and rival retain their named crests")
	if player_rig != null:
		_check(_state.equip_unit_weapon(leader, "GREAT_SPEAR"), "The Chieftain equips the great spear from the stockpile")
		player_rig = leader._skinned_trial as Trial
		_verify_mounts(player_rig, "LEADER", _held_items(leader))
		leader.play_attack_animation("LEADER_CLEAVE", 0.55)
		leader._update_procedural_animation(0.16)
		_check(player_rig._animation.current_animation == &"leader/LeaderCleave", "Leader plays the promoted cleave clip")
	var old_id: int = leader.unit_id
	leader._die(rival, 1)
	var successor: Node = _state.get_faction_leader(0)
	if _check(successor != null and successor.unit_id != old_id, "The player has an immediate successor"):
		_check((successor._skinned_trial is Trial) == (not old_trial),
			"Succession selects the leader gear for the new body")


func _verify_workforce(faction: Node, origin: Vector3) -> void:
	var roles := [_data.Role.HUNTER, _data.Role.LUMBERJACK, _data.Role.STONEKNAPPER,
		_data.Role.BUILDER_CRAFTER, _data.Role.SHAMAN, _data.Role.TRAINEE, _data.Role.FARMER]
	for role in roles:
		var unit: Node = faction.spawn_colonist(origin, _data.Lineage.FEN_TIDAL, _data.Gender.MALE, _data.Role.FORAGER)
		unit.set_physics_process(false)
		var body := _body_file(unit)
		_check(_state.assign_player_role(unit, role), "Assign workforce role through GameState")
		var rig := unit._skinned_trial as Trial
		var class_key: String = unit._get_class_key()
		if not _check(rig != null and _body_file(unit) == body, "%s preserves the lineage body" % class_key):
			continue
		if role == _data.Role.HUNTER:
			_check(_state.equip_unit_weapon(unit, "HUNTING_BOW"), "The Hunter equips a bow from the stockpile")
			rig = unit._skinned_trial as Trial
		var hands := _held_items(unit)
		if role == _data.Role.FARMER:
			var sickle := rig.find_child("Weapon", true, false)
			_check(sickle != null and sickle.get_child(0).scene_file_path == hands["Weapon"][1],
				"Farmer carries the Forager's worn sickle")
		else:
			_verify_mounts(rig, class_key, hands)
		var work_anim: String = unit._get_class_def().get("work_anim", "WORK_FORAGE")
		unit.play_attack_animation(work_anim, 0.45)
		unit._update_procedural_animation(0.12)
		var expected: StringName = &"combat/BowRelease" if role == _data.Role.HUNTER else GA_WORK_CLIPS.get(work_anim, &"Work")
		_check(rig._animation.has_animation(expected) and rig._animation.current_animation == expected and unit._visual_root == null,
			"%s plays the intended skinned work clip" % class_key)
		if role == _data.Role.SHAMAN:
			unit.play_attack_animation("SHAMAN_CAST", 0.5)
			unit._update_procedural_animation(0.12)
			_check(rig._animation.current_animation == &"specialist/ShamanCast", "Shaman casts with the specialist pose")
		origin.z += 3.0


## What each hand should hold: the equipped weapon and its offhand, or the trade tool of an unarmed worker.
func _held_items(unit: Node) -> Dictionary:
	var hands := {}
	var weapon_id: String = unit.get_equipped_weapon_id()
	if _data.WEAPON_DEFS.has(weapon_id) and weapon_id != "UNARMED":
		var wdef: Dictionary = _data.WEAPON_DEFS[weapon_id]
		hands["Weapon"] = ["Hand.R", str(wdef["glb_path"])]
		var offhand_path := str(wdef.get("offhand_glb", "")) if wdef.get("uses_both_hands") == true else str(
			_data.OFFHAND_DEFS.get(_data.resolve_offhand_id(weapon_id, str(unit.equipped_offhand_id)), {}).get("glb_path", ""))
		if offhand_path != "":
			hands["Offhand"] = ["Hand.L", offhand_path]
	elif TRADE_TOOLS.has(unit._get_class_key()):
		hands["Weapon"] = ["Hand.R", "%s/%s.glb" % [Trial.GEAR, TRADE_TOOLS[unit._get_class_key()]]]
	return hands


func _verify_mounts(rig: Trial, class_key: String, hands: Dictionary) -> void:
	var skeleton := rig.find_child("Skeleton3D", true, false) as Skeleton3D
	var expected := hands.duplicate()
	for item in Trial.KIT_ITEMS[class_key]:
		if not item[1] in ["Weapon", "Offhand"]:
			expected[item[1]] = [item[0], "%s/%s.glb" % [Trial.GEAR, item[2]]]
	for slot in ["Weapon", "Offhand"]:
		if not expected.has(slot):
			var empty := skeleton.get_node_or_null(slot) as BoneAttachment3D
			_check(empty == null or empty.get_child_count() == 0, "%s leaves the %s slot empty" % [class_key, slot])
	for slot: String in expected:
		var bone: String = expected[slot][0]
		var path: String = expected[slot][1]
		var attachment := skeleton.get_node_or_null(slot) as BoneAttachment3D
		_check(attachment != null and attachment.bone_name == bone and attachment.get_child_count() > 0
			and attachment.get_child(0).scene_file_path == path,
			"%s mounts %s on %s" % [class_key, path.get_file(), bone])


func _capture_kits(out_dir: String, class_keys: Array, filename: String) -> void:
	_setup_stage()
	var columns := 3 if class_keys.size() == 6 else mini(class_keys.size(), 4)
	var sheet := Image.create(SNAPSHOT.x * columns, SNAPSHOT.y * ceili(float(class_keys.size()) / columns), false, Image.FORMAT_RGB8)
	for i in range(class_keys.size()):
		var model := Trial.new()
		var tint: Color = _data.FACTION_COLORS[0]
		if _check(model.setup_kit(_factory, tint, "broad", class_keys[i]), "Preview %s" % class_keys[i]):
			_stage.add_child(model)
			model.sync_equipment(2, true)
			var portrait := await _capture_model(model, false, 0.0, -37.0)
			portrait.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(portrait, Rect2i(Vector2i.ZERO, SNAPSHOT),
				Vector2i((i % columns) * SNAPSHOT.x, floori(float(i) / columns) * SNAPSHOT.y))
		model.free()
	_check(sheet.save_png(out_dir.path_join(filename)) == OK, "Write the kit comparison sheet")
	_stage.free()
