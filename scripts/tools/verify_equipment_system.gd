extends SceneTree
## Forward+ verification suite for Phase 7 (Weapons & Armor Equipment System).
## Run with isolated APPDATA and CHRIST_FALLOW_QA_APPDATA.

const Data = preload("res://scripts/core/game_data.gd")
const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const BowPose = preload("res://scripts/entities/hunting_bow_pose.gd")
const Layout = preload("res://scripts/core/world_layout.gd")
const CragBornTrial = preload("res://scripts/entities/crag_born_trial.gd")
const Geometry = preload("res://scripts/entities/weapon_geometry.gd")
const Mobility = preload("res://scripts/entities/combat_mobility.gd")
const APPROVED_KNOCKBACK := {
	"CRUDE_JAVELIN": Vector2(0.06, 4.0),
	"FLINT_JAVELIN": Vector2(0.08, 5.0),
	"ANIMAL_TOOTH_JAVELIN": Vector2(0.13, 6.8),
	"DINO_TOOTH_JAVELIN": Vector2(0.16, 7.5),
	"LEAF_SLING": Vector2(0.08, 3.7),
	"REINFORCED_SLING": Vector2(0.18, 5.8),
	"CRUDE_KNIFE": Vector2(0.0, 0.0),
	"CRAFTED_FLINT_KNIFE": Vector2(0.0, 0.0),
	"BONE_KNIFE": Vector2(0.0, 0.0),
	"OBSIDIAN_KNIFE": Vector2(0.0, 0.0),
	"CRUDE_CLEAVER": Vector2(0.12, 5.5),
	"FLINT_CLEAVER": Vector2(0.14, 6.0),
	"CRAFTED_FLINT_CLEAVER": Vector2(0.16, 6.5),
	"BONE_CLEAVER": Vector2(0.18, 7.0),
	"CRUDE_SPEAR": Vector2(0.06, 4.5),
	"ANIMAL_TOOTH_SPEAR": Vector2(0.12, 6.8),
	"DINO_TOOTH_SPEAR": Vector2(0.18, 7.6),
	"CRUDE_CLUB": Vector2(0.05, 3.6),
	"STONE_CLUB": Vector2(0.21, 7.0),
	"BARBED_BONE_CLUB": Vector2(0.34, 9.2),
	"UNARMED": Vector2.ZERO,
	"WOODEN_CLUB": Vector2(0.08, 4.0),
	"WAR_CLUB": Vector2(0.30, 8.5),
	"OBSIDIAN_CLEAVER": Vector2(0.20, 7.5),
	"GREAT_SPEAR": Vector2(0.15, 7.0),
	"STONE_SPEAR": Vector2(0.10, 6.5),
	"BARBED_JAVELIN": Vector2(0.10, 6.0),
	"RAWHIDE_SLING": Vector2(0.14, 4.8),
	"FLINT_DIRK": Vector2.ZERO,
	"HUNTING_BOW": Vector2.ZERO,
	"DEEP_SHIV": Vector2.ZERO,
	"GLOOM_CLUB": Vector2(0.18, 5.5),
}
const FLINCH_FORCE := 6.5 * 0.25

var _state: Node
var _main: Node
var _unit_ai_routines: Script
var _unit_combat_ai: Script
var _failed := false
var _pass_count := 0
var _fail_count := 0


func _initialize() -> void:
	_run.call_deferred()


func check(condition: bool, caption: String) -> void:
	if condition:
		_pass_count += 1
		print("PASS ", caption)
	else:
		_fail_count += 1
		_failed = true
		push_error("FAIL " + caption)


func frames(count: int = 2) -> void:
	for _i in range(count):
		await process_frame


func key_press(code: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.pressed = true
	root.push_input(ev, true)
	ev = InputEventKey.new()
	ev.keycode = code
	ev.pressed = false
	root.push_input(ev, true)


func _mount() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)


func _unmount() -> void:
	_state.end_campaign()
	root.remove_child(_main)
	_main.queue_free()


func _find_tagged_button(scope: Node, key: String) -> BaseButton:
	for node in scope.find_children("*", "BaseButton", true, false):
		var btn := node as BaseButton
		if btn != null and btn.get_meta("drawer_focus", "") == key and btn.is_visible_in_tree():
			return btn
	return null


func _has_label(scope: Node, fragments: Array[String]) -> bool:
	for label in scope.find_children("*", "Label", true, false):
		if label.is_visible_in_tree() and fragments.all(func(part): return label.text.contains(part)):
			return true
	return false


func _bow_mouse(position: Vector2, button: MouseButton, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	event.position = position
	event.global_position = position
	root.push_input(event, true)


func _verify_hunting_bow(leader: CharacterBody3D, player: Node, first_person: bool) -> void:
	var label := "First-person" if first_person else "Third-person"
	var cursor := root.get_visible_rect().size * 0.5
	if first_person:
		player.fp_pitch = 0.0
		player._update_camera(0.0)
	else:
		var ahead: Vector3 = -player.camera.global_basis.z
		ahead.y = 0.0
		var ground: Vector3 = _state.ground_for_overhaul(leader.global_position + ahead.normalized() * 8.0)
		cursor = player.camera.unproject_position(ground)
	var aim_motion := InputEventMouseMotion.new()
	aim_motion.position = cursor
	aim_motion.global_position = cursor
	root.push_input(aim_motion, true)
	var trial: Node3D = leader._skinned_trial
	var sound: Node = root.get_node("SoundManager")
	var nearby: Array[Node] = []
	for group: Node in [_state.units_container, _state.wildlife_container]:
		for body: Node3D in group.get_children():
			if body != leader and body.global_position.distance_squared_to(leader.global_position) <= 32.0 ** 2 and body.is_physics_processing():
				nearby.append(body)
				body.set_physics_process(false)
	player._attack_cd = 0.0
	var shots: Array[Node] = _state.projectiles_container.get_children()
	leader._stun_remaining = 0.0
	leader._stagger_remaining = 0.0
	leader._knockback_vel = Vector3.ZERO
	player._chieftain_combat.cancel()
	_bow_mouse(cursor, MOUSE_BUTTON_LEFT, true)
	print("Hunting Bow ", label, " cursor=", cursor, " allow=", player._can_use_melee(), " hover=", player._is_pointer_over_ui(),
		" drawing=", player._bow_drawing, " dash=", player._dash_timer, " weapon=", leader.get_equipped_weapon_id())
	for i in range(31):
		await physics_frame
	check(player._bow_drawing and leader.bow_draw_ratio >= 0.99 and _new_bow_shots(leader, shots).is_empty(),
		label + " LMB draws to full tension without spawning a shot")
	var bow: Node3D = trial._held_bow
	var arrow: Node3D = trial._held_arrow
	var string_nock: Vector3 = bow.get_meta("nock", BowPose.REST_NOCK)
	var world_nock := bow.to_global(string_nock)
	var left: Vector3 = trial._skeleton.to_global(trial._skeleton.get_bone_global_pose(trial._skeleton.find_bone("Hand.L")).origin)
	var right: Vector3 = trial._skeleton.to_global(trial._skeleton.get_bone_global_pose(trial._skeleton.find_bone("Hand.R")).origin)
	var shaft := (arrow.to_global(BowPose.ARROW_TIP) - world_nock).normalized()
	var desired: Vector3 = (leader.bow_aim_point - world_nock).normalized()
	print("Hunting Bow ", label, " nock=", world_nock.distance_to(arrow.to_global(BowPose.ARROW_NOCK)),
		" side=", string_nock.z, " dot=", shaft.dot(desired), " vertical=", bow.global_basis.y.normalized().dot(Vector3.UP))
	check(world_nock.distance_to(arrow.to_global(BowPose.ARROW_NOCK)) < 0.025 and absf(string_nock.z - BowPose.ARROW_REST.z) < 0.02
		and absf(string_nock.y - BowPose.ARROW_REST.y) < 0.02
		and shaft.dot(desired) > 0.98 and bow.global_basis.y.normalized().dot(Vector3.UP) > 0.8,
		label + " arrow follows the string through the upright bow and along aim")
	check(left.distance_to(bow.global_position) < 0.025 and right.distance_to(world_nock) < 0.03,
		label + " world rig keeps the bow grip and string nock in their respective hands")
	if first_person:
		var vm: Node3D = player._fp_viewmodel
		var screen_bow: Node3D = vm._spear_mount
		var screen_arrow: Node3D = vm._bow_arrow
		var fp_nock: Vector3 = screen_bow.to_global(screen_bow.get_meta("nock"))
		check(screen_bow.get_parent() == vm._left_pivot and screen_arrow.get_parent() == vm._right_pivot
			and vm._right_pivot.to_global(Vector3(0.0, 0.008, -0.02)).distance_to(fp_nock) < 0.02
			and screen_arrow.to_global(BowPose.ARROW_NOCK).distance_to(fp_nock) < 0.02,
			"Camera viewmodel places the nocked arrow in the right hand and bow in the left")
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(arg.trim_prefix("--out-dir=").path_join("bow-%s.png" % label.to_lower()))
			break
	_bow_mouse(cursor, MOUSE_BUTTON_RIGHT, true)
	_bow_mouse(cursor, MOUSE_BUTTON_RIGHT, false)
	_bow_mouse(cursor, MOUSE_BUTTON_LEFT, false)
	check(not player._bow_drawing and leader.bow_draw_ratio < 0.0 and _new_bow_shots(leader, shots).is_empty(),
		label + " right-click cancels a full draw without releasing a projectile")
	_bow_mouse(cursor, MOUSE_BUTTON_LEFT, true)
	_bow_mouse(cursor, MOUSE_BUTTON_LEFT, false)
	check(_new_bow_shots(leader, shots).is_empty() and player._bow_release_queued,
		label + " tap queues a release while the arrow is drawn")
	sound.reset_telemetry()
	player._update_hunting_bow(BowPose.MINIMUM_DRAW_SECONDS + 0.01)
	var after := _new_bow_shots(leader, shots)
	var projectile: Node3D = after.front() if not after.is_empty() else null
	print("Hunting Bow ", label, " new shots=", after.size(), " recoil=", leader.bow_recoil_time,
		" hidden=", not arrow.visible, " sound=", sound.get_cue_play_count("bow_release"),
		" release offset=", projectile.global_position.distance_to(arrow.global_position) if projectile != null else INF)
	check(after.size() == 1 and projectile != null and projectile.proj_type == "ARROW" and projectile.shooter == leader
		and projectile.global_position.distance_to(arrow.global_position) < 0.07
		and leader.bow_recoil_time == 0.0 and not arrow.visible and sound.get_cue_play_count("bow_release") == 1,
		label + " release hides the held arrow, spawns it at the shaft and plays one cue on the same frame")
	player._update_hunting_bow(1.0)
	check(_new_bow_shots(leader, shots).size() == 1, label + " recovery cannot produce a second shot")
	if projectile != null:
		projectile.queue_free()
	for body: Node in nearby:
		if is_instance_valid(body):
			body.set_physics_process(true)
	await frames(2)


func _new_bow_shots(leader: Node, old_shots: Array[Node]) -> Array[Node]:
	return _state.projectiles_container.get_children().filter(func(projectile: Node) -> bool:
		return projectile.shooter == leader and projectile.proj_type == "ARROW" and projectile not in old_shots)


func _verify_curated_gear() -> void:
	var ctrl: Node = _state.faction_controllers[0]
	var camp: Vector3 = _state.valley_layout.camp_position(0)
	var elder: CharacterBody3D = ctrl.spawn_colonist(camp + Vector3(8, 0, 4), GameData.Lineage.CRAG_BORN,
		GameData.Gender.MALE, GameData.Role.FORAGER, false, false, false, "Curated Elder", "",
		{"curated_outfit_id": "cinder_veil", "appearance_seed": 14, "age_years": 64})
	var rig: Node3D = elder._skinned_trial
	# Members wear the tribal uniform on their lineage body (Job 10); the curated family stays on record.
	check(rig != null and elder.curated_outfit_id == "cinder_veil" and rig.get_child(0).scene_file_path.get_file().begins_with("crag_born_")
		and rig._attire == _state.tribal_attire()
		and rig._skeleton.has_node("Fringe") and rig._skeleton.has_node("ElderMedallion") and rig._skeleton.has_node("ElderStaff"),
		"Curated living elder wears the tribal uniform with the fringe and ordinary insignia")
	elder.is_shaman = true
	elder.set_role_and_class(GameData.Role.SHAMAN)
	rig = elder._skinned_trial
	check(rig != null and not rig._skeleton.has_node("ElderStaff") and not rig._skeleton.has_node("ElderMedallion")
		and rig._skeleton.has_node("Weapon"), "Consecrated presentation keeps the Shaman's own staff and insignia")
	elder.get_parent().remove_child(elder)
	elder.queue_free()


func _verify_profession_gear() -> void:
	var faction: Node = _state.faction_controllers[0]
	var camp: Vector3 = _state.valley_layout.camp_position(0)
	var previous: int = _state.factions[0]["tech_tier"]
	var fixtures := [
		[GameData.Role.FORAGER, "Weapon", ["sickle_worn", "flint_sickle_t2", "sickle_repaired"]],
		[GameData.Role.LUMBERJACK, "Weapon", ["axe_worn", "axe_repaired", "axe_repaired"]],
		[GameData.Role.STONEKNAPPER, "Weapon", ["pick_worn", "pick_repaired", "pick_repaired"]],
		[GameData.Role.HUNTER, "Chestwear", ["", "pelt_capelet_t2", "pelt_capelet_t2"]],
		[GameData.Role.SHAMAN, "Weapon", ["", "spirit_staff_t2", "spirit_staff_t2"]],
		[GameData.Role.TRAINEE, "Weapon", ["", "sparring_spear_t2", "sparring_spear_t3"]],
	]
	for fixture: Array in fixtures:
		_state.factions[0]["tech_tier"] = 1
		var worker: CharacterBody3D = faction.spawn_colonist(camp + Vector3(7, 0, 6), GameData.Lineage.CRAG_BORN,
			GameData.Gender.MALE, fixture[0], false, false, false, "", "", {"appearance_seed": 15, "age_years": 31})
		for i in range(3):
			var id: String = fixture[2][i]
			if id.is_empty():
				continue
			_state.factions[0]["tech_tier"] = i + 1
			worker._refresh_gear_visual()
			var slot := worker._skinned_trial._skeleton.get_node_or_null(fixture[1]) as Node3D
			var item := slot.get_child(0) if slot != null and slot.get_child_count() > 0 else null
			var original := "res://assets/models/gear/seasonal/" + id + ".glb"
			var group := "wearables30" if id == "pelt_capelet_t2" else "weapons30"
			var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://scripts/entities/" + group + ".json"))
			var expected_path: String = original if ("--legacy-" + group) in OS.get_cmdline_user_args() else table[original].path
			check(item != null and item.scene_file_path == expected_path and FileAccess.get_sha256(table[original].path) == table[original].sha256,
				"Tier %d equips the live worker with %s" % [i + 1, id])
		if fixture[0] == GameData.Role.TRAINEE:
			check(worker._skinned_trial._skeleton.has_node("PracticeMask"), "A seeded trainee carries the approved practice mask")
		worker.get_parent().remove_child(worker)
		worker.queue_free()
	_state.factions[0]["tech_tier"] = previous


func _select_option_by_meta(opt: OptionButton, target_meta: String) -> bool:
	for i in range(opt.item_count):
		if str(opt.get_item_metadata(i)) == target_meta:
			opt.grab_focus()
			opt.select(i)
			opt.item_selected.emit(i)
			return true
	return false


func _verify_fp_meshes_hidden(leader: Node, label: String) -> void:
	var meshes: Array = leader.get("_cached_fp_meshes")
	var smalls: Array = leader.get("_cached_fp_small_meshes")
	check(not meshes.is_empty(), "%s: FP mesh cache populated (%d)" % [label, meshes.size()])
	var all_hidden := true
	for rig in [leader._visual_root, leader._skinned_trial]:
		if is_instance_valid(rig):
			for mesh in rig.find_children("*", "MeshInstance3D", true, false):
				if mesh not in meshes:
					all_hidden = false
	for mi in meshes:
		if not is_instance_valid(mi):
			continue
		var m := mi as MeshInstance3D
		if m == null:
			continue
		if m in smalls:
			if m.layers != 0 or m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				all_hidden = false
				break
		else:
			if m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
				all_hidden = false
				break
	check(all_hidden, "%s: all 3rd-person meshes hidden in FP POV" % label)


func _verify_tp_meshes_restored(leader: Node, label: String) -> void:
	var meshes: Array = leader.get("_cached_fp_meshes")
	var smalls: Array = leader.get("_cached_fp_small_meshes")
	var all_visible := true
	for mi in meshes:
		if not is_instance_valid(mi):
			continue
		var m := mi as MeshInstance3D
		if m == null:
			continue
		if m in smalls:
			if m.layers == 0:
				all_visible = false
				break
		else:
			if m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
				all_visible = false
				break
	check(all_visible, "%s: 3rd-person meshes restored on POV exit" % label)


func _run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if scratch.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/"):
		push_error("Set APPDATA and CHRIST_FALLOW_QA_APPDATA to the same isolated directory.")
		quit(1)
		return

	_state = root.get_node("GameState")
	_unit_ai_routines = load("res://scripts/entities/unit_ai_routines.gd")
	_unit_combat_ai = load("res://scripts/entities/unit_combat_ai.gd")
	_mount()
	await frames(3)
	_state.start_new_campaign("Kaelen", "Iron Flints", GameData.Lineage.CRAG_BORN, Layout.DEFAULT_ID)
	await frames(4)

	var leader: Node = _state.get_faction_leader(0)
	var fc: Node = _state.faction_controllers[0]
	var hud: Node = _state.hud_controller
	var pc: Node = _state.player_controller
	check(leader != null and fc != null and hud != null and pc != null, "Campaign bootstrapped for equipment suite")
	var leader_rig: Node3D = leader.get("_skinned_trial")
	check(leader_rig is CragBornTrial and not leader_rig._skeleton.has_node("Weapon") and not leader_rig._skeleton.has_node("Offhand"),
		"The starting skinned Chieftain has no weapon or offhand")
	leader.equip_loadout("GREAT_SPEAR")
	check(leader_rig._skeleton.has_node("Weapon") and not leader_rig._skeleton.has_node("Offhand"),
		"Equipping the Great-Spear adds the weapon and leaves the empty off-hand slot available")
	leader.equip_loadout("UNARMED")
	check(not leader_rig._skeleton.has_node("Weapon") and not leader_rig._skeleton.has_node("Offhand"),
		"Switching back to fists removes both skinned attachments immediately")
	var meshes := root.get_node("MeshFactory")
	var human_mesh_builder: Script = load("res://scripts/core/human_mesh_builder.gd")
	var procedural: Node3D = meshes.build_human_mesh(GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, Color.WHITE, true, false)
	var fallback_chest: Node3D = human_mesh_builder.find_chest(procedural)
	var fallback_weapon := fallback_chest.get_node("ShoulderR/ElbowR/WeaponMount") as Node3D
	var fallback_offhand := fallback_chest.get_node("ShoulderL/ElbowL/OffhandMount") as Node3D
	human_mesh_builder.update_human_gear(meshes, procedural, "SPEAR", 1, false, false, "LEADER", "UNARMED", "NONE")
	check(not fallback_weapon.visible and not fallback_offhand.visible, "Fists hide both procedural hand mounts")
	human_mesh_builder.update_human_gear(meshes, procedural, "SPEAR", 1, false, false, "LEADER", "WOODEN_CLUB", "NONE")
	check(fallback_weapon.visible and fallback_weapon.get_node("WOODEN_CLUB").visible, "The procedural Wooden Club is visible after re-equipping")
	procedural.free()

	# ------------------------------------------------------------------
	# (a) Crafting Pit recipes, tier gating, and crafting completion
	# ------------------------------------------------------------------
	var f0: Dictionary = _state.factions[0]
	for res_k in ["food", "wood", "stone", "flint", "hide", "bone"]:
		f0["resources"][res_k] = 300.0
	var bench: Node3D = fc.spawn_building("WEAPON_BENCH", leader.global_position + Vector3(-2.0, 0.0, 0.0), 0.0, true)
	var basic_stock: Dictionary = f0["stockpile"]
	var materials: Dictionary = f0["resources"]
	var old_wood: float = materials["wood"]
	var old_stone: float = materials["stone"]
	var old_flint: float = materials["flint"]
	check(fc.queue_craft("spears", bench) and basic_stock["spears"] == 1 and f0["craft_queue"].is_empty()
		and materials["wood"] == old_wood - 5.0 and materials["stone"] == old_stone - 3.0 and materials["flint"] == old_flint - 2.0,
		"The solo Chieftain handcrafts a Stone Spear at the bench for 5 wood, 3 stone and 2 flint")
	check(not fc.queue_craft("bows", bench) and not fc.queue_craft("armor", bench),
		"The Weapon Crafting Station cannot craft bows or pit armour")
	check(fc.queue_craft("wood_shields", bench) and fc.queue_craft("hide_wraps", bench),
		"Weapon Crafting Station handcrafts a Wood Shield and Hide Wraps")
	var bench_pos := bench.global_position
	_place_combat_unit(leader, bench_pos + Vector3(0.0, 0.0, 7.0))
	check(not fc.queue_craft("wooden_clubs", bench) and int(basic_stock["wooden_clubs"]) == 0,
		"The station cannot handcraft for a distant Chieftain")
	_place_combat_unit(leader, bench_pos + Vector3.RIGHT * 2.0)

	var pit: Node = fc.spawn_building("CRAFTING_PIT", leader.global_position + Vector3(4.0, 0.0, 0.0), 1.0, true)
	var crafter: Node = fc.spawn_colonist(pit.global_position + Vector3(0.5, 0.0, 0.5), GameData.Lineage.CRAG_BORN, GameData.Gender.FEMALE, GameData.Role.BUILDER_CRAFTER)
	check(pit != null and crafter != null, "Spawned Crafting Pit and Crafter")

	check(not fc.queue_craft("obsidian_cleavers"), "Tier 3 weapon blocked at Tier 1")
	check(not fc.queue_craft("pelt_mantle"), "Tier 2 armor blocked at Tier 1")
	check(not fc.queue_craft("obsidian_plate"), "Tier 3 armor blocked at Tier 1")

	check(fc.queue_craft("hide_tunic"), "Tier 1 hide_tunic queues")
	check(fc.queue_craft("great_spears"), "Tier 1 great_spears queues")
	check(fc.queue_craft("clubs"), "Tier 1 clubs queues")
	check(fc.queue_craft("knives"), "Tier 1 knives queues")
	check(fc.queue_craft("bows"), "Tier 1 bows queues")
	check(fc.queue_craft("wooden_clubs") and fc.queue_craft("spears"), "The Crafting Pit also queues both basic recipes")

	var stock: Dictionary = f0["stockpile"]
	stock["obsidian_cleavers"] = 1
	stock["pelt_mantle"] = 1
	var locked_stock: Dictionary = stock.duplicate()
	check(not _state.equip_unit_weapon(leader, "OBSIDIAN_CLEAVER") and not _state.equip_unit_armor(leader, "PELT_MANTLE") and stock == locked_stock,
		"Tier I equip rejects stocked Tier II and III gear without consuming or refunding anything")
	stock["obsidian_cleavers"] = 0
	stock["pelt_mantle"] = 0
	var before_t1 := {
		"hide_tunic": int(stock.get("hide_tunic", 0)),
		"great_spears": int(stock.get("great_spears", 0)),
		"clubs": int(stock.get("clubs", 0)),
		"knives": int(stock.get("knives", 0)),
		"bows": int(stock.get("bows", 0)),
		"wooden_clubs": int(stock.get("wooden_clubs", 0)),
		"spears": int(stock.get("spears", 0)),
	}
	for _step in range(30):
		if f0["craft_queue"].is_empty():
			break
		_unit_ai_routines.run_day_work_routine(crafter, 1.5)
	check(f0["craft_queue"].is_empty(), "Tier 1 craft queue completes")
	for k in before_t1.keys():
		check(int(stock.get(k, 0)) == int(before_t1[k]) + 1, "Crafted 1x %s into stockpile" % k)

	f0["level"] = 3
	check(not fc.upgrade_stone_age_tier(), "Tier 2 is locked until Tribal Level 4")
	f0["level"] = 4
	check(fc.upgrade_stone_age_tier() and int(f0["tech_tier"]) == 2, "Upgraded to Tier 2 at Level 4")
	check(fc.queue_craft("pelt_mantle"), "Tier 2 pelt_mantle queues at Tier 2")
	check(not fc.queue_craft("obsidian_cleavers"), "Tier 3 weapon still blocked at Tier 2")
	for _step in range(10):
		if f0["craft_queue"].is_empty():
			break
		_unit_ai_routines.run_day_work_routine(crafter, 1.5)
	check(int(stock.get("pelt_mantle", 0)) >= 1, "Crafted pelt_mantle at Tier 2")

	f0["level"] = 7
	f0["resources"]["obsidian"] = 1.0
	check(not fc.upgrade_stone_age_tier() and f0["resources"]["obsidian"] == 1.0, "Tier 3 waits for Tribal Level 8")
	f0["level"] = 8
	f0["resources"]["obsidian"] = 0.0
	check(not fc.upgrade_stone_age_tier(), "Tier 3 requires Obsidian at Level 8")
	f0["resources"]["obsidian"] = 1.0
	check(fc.upgrade_stone_age_tier() and int(f0["tech_tier"]) == 3 and f0["resources"]["obsidian"] == 0.0,
		"Tier 3 consumes Obsidian in addition to normal materials")
	check(not fc.queue_craft("obsidian_cleavers") and not fc.queue_craft("obsidian_plate"),
		"Tier 3 recipes need additional regional Obsidian")
	f0["resources"]["obsidian"] = 2.0
	check(fc.queue_craft("obsidian_cleavers"), "Tier 3 obsidian_cleavers queues at Tier 3")
	check(fc.queue_craft("obsidian_plate"), "Tier 3 obsidian_plate queues at Tier 3")
	check(f0["resources"]["obsidian"] == 0.0, "Each Tier 3 recipe consumes one Obsidian")
	for _step in range(20):
		if f0["craft_queue"].is_empty():
			break
		_unit_ai_routines.run_day_work_routine(crafter, 1.5)
	check(int(stock.get("obsidian_cleavers", 0)) >= 1 and int(stock.get("obsidian_plate", 0)) >= 1, "Crafted Tier 3 weapon & armor")

	# ------------------------------------------------------------------
	# (b) Stockpile math: no dupes on defaults, refund on swap, no negative stock, NONE unequip
	# ------------------------------------------------------------------
	var warrior: Node = fc.spawn_colonist(leader.global_position + Vector3(-3.0, 0.0, 2.0), GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.WARRIOR)
	warrior.set_role_and_class(GameData.Role.WARRIOR, GameData.WarriorClass.SPEARMAN)
	check(warrior != null, "Spawned player Spearman warrior")
	# Reset warrior raw gear & stockpile counts deterministically AFTER set_role_and_class auto-equip
	warrior.equip_loadout("", "NONE")
	for sk in ["spears", "great_spears", "clubs", "knives", "bows", "javelins", "obsidian_cleavers", "armor", "hide_tunic", "pelt_mantle", "obsidian_plate"]:
		stock[sk] = 1

	check(leader.equipped_weapon_id == "UNARMED" and not leader.has_equipped_weapon, "Leader begins with an explicit unarmed loadout")
	check(_state.equip_unit_weapon(leader, "WAR_CLUB"), "Equip WAR_CLUB onto fresh Leader")
	check(int(stock["clubs"]) == 0 and int(stock["great_spears"]) == 1, "Equipping from fists consumes a club without refunding imaginary gear")

	check(_state.equip_unit_weapon(leader, "FLINT_DIRK"), "Equip FLINT_DIRK onto Leader")
	check(int(stock["knives"]) == 0 and int(stock["clubs"]) == 1, "Swapping WAR_CLUB -> FLINT_DIRK consumes knives and refunds clubs")

	check(_state.equip_unit_weapon(warrior, "WAR_CLUB"), "Warrior equips WAR_CLUB from stockpile")
	check(int(stock["clubs"]) == 0, "clubs decremented to 0")
	check(not _state.equip_unit_weapon(leader, "WAR_CLUB"), "Cannot equip WAR_CLUB when clubs == 0")
	check(int(stock["clubs"]) == 0, "Stockpile never goes negative on failed equip")

	# Armor stockpile math & NONE unequip
	check(leader.equipped_armor_id == "NONE" and not leader.has_armor, "Leader begins with an explicit unarmored loadout")
	check(_state.equip_unit_armor(leader, "HIDE_TUNIC"), "Equip HIDE_TUNIC onto fresh Leader")
	check(int(stock["hide_tunic"]) == 0 and int(stock["armor"]) == 1, "Equipping from NONE consumes a hide tunic without refunding imaginary armor")
	check(_state.equip_unit_armor(leader, "NONE"), "Unequip Leader armor to NONE")
	check(int(stock["hide_tunic"]) == 1 and not leader.has_armor and leader.get_equipped_armor_id() == "NONE", "Unequipping HIDE_TUNIC refunds hide_tunic and sets NONE")
	check(_state.equip_unit_armor(leader, "NONE") and int(stock["hide_tunic"]) == 1, "Re-applying NONE is a no-op with no dupe")
	var sound := root.get_node("SoundManager")
	sound.reset_telemetry()
	leader.take_damage(3.0, null, 0)
	check(sound.get_cue_play_count("melee_hit") == 1 and sound.get_cue_play_count("shield_block") == 0,
		"The unarmored leader's dirk loadout uses the ordinary hit cue")

	# Replenish stockpile for stat, projectile, visual, and UI tests
	for sk in ["spears", "great_spears", "clubs", "knives", "bows", "javelins", "obsidian_cleavers", "armor", "hide_tunic", "pelt_mantle", "obsidian_plate"]:
		stock[sk] = 5

	# ------------------------------------------------------------------
	# (c) UnitStats stat changes & Bow shooting Arrow projectiles
	# ------------------------------------------------------------------
	_state.equip_unit_armor(leader, "NONE")
	var base_none_hp: float = float(leader.max_hp)
	var base_none_arm: float = float(leader.armor)
	var base_none_spd: float = float(leader.move_speed)

	check(_state.equip_unit_armor(leader, "HIDE_TUNIC"), "Leader equips HIDE_TUNIC")
	check(is_equal_approx(float(leader.max_hp), base_none_hp + 10.0), "HIDE_TUNIC grants +10 HP")
	check(is_equal_approx(float(leader.armor), base_none_arm + 5.0), "HIDE_TUNIC grants +5 armor")

	check(_state.equip_unit_armor(leader, "PELT_MANTLE"), "Leader equips PELT_MANTLE")
	check(is_equal_approx(float(leader.max_hp), base_none_hp + 25.0), "PELT_MANTLE grants +25 HP")
	check(is_equal_approx(float(leader.armor), base_none_arm + 10.0), "PELT_MANTLE grants +10 armor")
	check(leader.move_speed < base_none_spd, "PELT_MANTLE applies 0.98 move multiplier")

	check(_state.equip_unit_armor(leader, "OBSIDIAN_PLATE"), "Leader equips OBSIDIAN_PLATE")
	check(is_equal_approx(float(leader.max_hp), base_none_hp + 40.0), "OBSIDIAN_PLATE grants +40 HP")
	check(is_equal_approx(float(leader.armor), base_none_arm + 18.0), "OBSIDIAN_PLATE grants +18 armor")
	check(leader.move_speed < base_none_spd * 0.98, "OBSIDIAN_PLATE applies 0.95 move multiplier")

	check(_state.equip_unit_armor(leader, "BONE_GUARD"), "Leader equips BONE_GUARD")
	# At Tier 3, BONE_GUARD grants +8 + 4*(3-1) = +16 armor, +0 HP
	check(is_equal_approx(float(leader.max_hp), base_none_hp), "BONE_GUARD grants +0 HP")
	check(is_equal_approx(float(leader.armor), base_none_arm + 16.0), "BONE_GUARD grants Tier-scaled +16 armor at T3")

	# Weapons stat verification
	check(_state.equip_unit_weapon(leader, "GREAT_SPEAR"), "Leader equips GREAT_SPEAR")
	var gs_dmg: float = float(leader.attack_damage)
	var gs_cd: float = float(leader.attack_cooldown_max)
	var gs_arm: float = float(leader.armor)

	# Return clubs from warrior so Leader can test WAR_CLUB
	_state.equip_unit_weapon(warrior, "STONE_SPEAR")
	check(_state.equip_unit_weapon(leader, "WAR_CLUB"), "Leader equips WAR_CLUB")
	check(float(leader.attack_damage) > gs_dmg and is_equal_approx(float(leader.attack_range), 2.45) and float(leader.attack_cooldown_max) > gs_cd,
		"WAR_CLUB increases damage, sets 2.45m reach, and slows cooldown")

	check(_state.equip_unit_weapon(leader, "FLINT_DIRK"), "Leader equips FLINT_DIRK")
	check(float(leader.attack_damage) < gs_dmg and is_equal_approx(float(leader.attack_range), 1.9) and float(leader.attack_cooldown_max) < gs_cd,
		"FLINT_DIRK sets 1.9m reach and faster cooldown")

	check(_state.equip_unit_weapon(leader, "OBSIDIAN_CLEAVER"), "Leader equips OBSIDIAN_CLEAVER")
	check(float(leader.attack_damage) > gs_dmg and is_equal_approx(float(leader.armor), gs_arm + 1.0),
		"OBSIDIAN_CLEAVER grants high damage and +1 armor")

	check(_state.equip_unit_weapon(leader, "HUNTING_BOW"), "Leader equips HUNTING_BOW")
	check(leader.is_ranged_weapon and leader.projectile_type == "ARROW" and float(leader.attack_range) >= 17.5,
		"HUNTING_BOW sets ranged ARROW mode with >=17.5m range")

	await _verify_hunting_bow(leader, pc, false)
	_verify_curated_gear()
	_verify_profession_gear()

	# Warrior fires BOW via UnitCombatAI
	_state.equip_unit_weapon(leader, "GREAT_SPEAR")
	check(_state.equip_unit_weapon(warrior, "HUNTING_BOW"), "Warrior equips HUNTING_BOW")
	check(warrior.is_ranged_weapon and warrior.projectile_type == "ARROW", "Warrior switches to ranged ARROW mode")
	var dummy_enemy: Node = _state.faction_controllers[1].spawn_colonist(warrior.global_position + Vector3(8.0, 0.0, 0.0), GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.WARRIOR)
	check(_unit_combat_ai.can_shoot_or_reach(warrior, dummy_enemy), "Warrior with HUNTING_BOW can shoot enemy at 8m")
	var w_proj_before: int = _state.projectiles_container.get_child_count()
	_unit_combat_ai.execute_attack_on(warrior, dummy_enemy)
	var w_proj_after: int = _state.projectiles_container.get_child_count()
	check(w_proj_after == w_proj_before + 1 and str(_state.projectiles_container.get_child(w_proj_after - 1).get("proj_type")) == "ARROW",
		"Warrior with HUNTING_BOW fires ARROW projectile via UnitCombatAI")
	if is_instance_valid(dummy_enemy):
		dummy_enemy.queue_free()
	check(warrior.weapon_tier == 3, "Manual weapon assignment uses the faction's unlocked crafting tier")
	_state.equip_unit_armor(warrior, "PELT_MANTLE")
	warrior.weapon_tier = 2
	check(_state.assign_player_role(warrior, GameData.Role.FORAGER), "Reassigned equipped warrior to foraging")
	check(_has_bow_and_pelt(warrior), "Forager preserves its bow and pelt visually")
	key_press(KEY_H)
	check(_state.warhorn_active and warrior.equipped_weapon_id == "HUNTING_BOW"
		and warrior.equipped_armor_id == "PELT_MANTLE" and not warrior.is_ranged_weapon,
		"H raises tool militia while the chosen bow and pelt remain assigned")
	hud._warhorn_btn.pressed.emit()
	check(not _state.warhorn_active and _has_bow_and_pelt(warrior), "Warhorn button stands down militia with its loadout intact")
	var spears_before: int = stock["spears"]
	_state.assign_player_role(warrior, GameData.Role.WARRIOR, GameData.WarriorClass.JAVELINEER)
	check(_has_bow_and_pelt(warrior) and stock["spears"] == spears_before, "Returning to warrior keeps explicit equipment across an automatic tier upgrade")
	check(warrior.projectile_type == "ARROW" and is_equal_approx(warrior.attack_damage, warrior.ranged_attack_damage),
		"A Javelineer with a Hunting Bow uses the arrow damage formula")
	_state.assign_player_role(warrior, GameData.Role.WARRIOR, GameData.WarriorClass.SPEARMAN)

	# ------------------------------------------------------------------
	# (d) 3rd-person (CragBornTrial) & 1st-person (FirstPersonViewmodel)
	# ------------------------------------------------------------------
	var trial: Node = leader.get("_skinned_trial")
	check(trial is CragBornTrial and leader.get("_visual_root") == null, "Leader uses CragBornTrial without procedural visual_root")
	for wid in ["WAR_CLUB", "FLINT_DIRK", "HUNTING_BOW", "OBSIDIAN_CLEAVER", "GREAT_SPEAR"]:
		_state.equip_unit_weapon(leader, wid)
		var skel: Skeleton3D = trial.get("_skeleton")
		var has_w: bool = skel != null and skel.get_node_or_null("Weapon") != null
		var has_o: bool = skel != null and skel.get_node_or_null("Offhand") != null
		var expect_o: bool = str(GameData.WEAPON_DEFS[wid].get("offhand_glb", "")) != ""
		check(trial.get("_equipped_weapon_id") == wid and has_w and (has_o == expect_o),
			"CragBornTrial mounts 3rd-person weapon/offhand for %s" % wid)
	for aid in ["NONE", "HIDE_TUNIC", "PELT_MANTLE", "OBSIDIAN_PLATE", "BONE_GUARD"]:
		_state.equip_unit_armor(leader, aid)
		var armor_node: Node3D = trial.get("_armor")
		var armor_ok: bool = (armor_node == null or not armor_node.visible) if aid == "NONE" else (armor_node != null and armor_node.visible)
		check(trial.get("_equipped_armor_id") == aid and armor_ok, "CragBornTrial updates 3rd-person armor for %s" % aid)

	# First-Person POV mid-POV gear swaps & body occlusion check
	_state.equip_unit_weapon(leader, "GREAT_SPEAR")
	_state.equip_unit_armor(leader, "BONE_GUARD")
	key_press(KEY_Z)
	await frames(4)
	check(pc.is_first_person, "Z enters First-Person POV")
	var vm: Node = pc.get("_fp_viewmodel")
	check(vm != null and vm.get("_built_weapon_id") == "GREAT_SPEAR" and vm.get("_built_armor_id") == "BONE_GUARD",
		"FirstPersonViewmodel builds initial GREAT_SPEAR + BONE_GUARD")
	_verify_fp_meshes_hidden(leader, "Initial FP")

	# Swap mid-POV to HUNTING_BOW + OBSIDIAN_PLATE and fire an arrow
	_state.equip_unit_weapon(leader, "HUNTING_BOW")
	_state.equip_unit_armor(leader, "OBSIDIAN_PLATE")
	await frames(4)
	check(vm.get("_built_weapon_id") == "HUNTING_BOW" and vm.get("_built_armor_id") == "OBSIDIAN_PLATE",
		"FirstPersonViewmodel updates mid-POV to HUNTING_BOW + OBSIDIAN_PLATE")
	_verify_fp_meshes_hidden(leader, "Mid-POV Bow + Obsidian Plate")
	await _verify_hunting_bow(leader, pc, true)

	# Swap mid-POV to WAR_CLUB + NONE, then FLINT_DIRK + PELT_MANTLE, then OBSIDIAN_CLEAVER + HIDE_TUNIC
	for pair in [["WAR_CLUB", "NONE"], ["FLINT_DIRK", "PELT_MANTLE"], ["OBSIDIAN_CLEAVER", "HIDE_TUNIC"]]:
		_state.equip_unit_weapon(leader, pair[0])
		_state.equip_unit_armor(leader, pair[1])
		await frames(4)
		check(vm.get("_built_weapon_id") == pair[0] and vm.get("_built_armor_id") == pair[1],
			"FirstPersonViewmodel swaps mid-POV to %s + %s" % [pair[0], pair[1]])
		_verify_fp_meshes_hidden(leader, "Mid-POV %s + %s" % [pair[0], pair[1]])

	# Exit First-Person POV -> verify 3rd-person meshes restore cleanly
	key_press(KEY_Z)
	await frames(4)
	check(not pc.is_first_person, "Z exits First-Person POV back to Third-Person")
	_verify_tp_meshes_restored(leader, "Post-swap exit FP")
	_state.equip_unit_weapon(leader, "HUNTING_BOW")
	_state.equip_unit_armor(leader, "OBSIDIAN_PLATE")
	key_press(KEY_Z)
	await frames(1)
	_verify_fp_meshes_hidden(leader, "Re-entering FP with gear equipped in third person")
	key_press(KEY_Z)
	_verify_tp_meshes_restored(leader, "Exiting FP after a third-person gear swap")

	# ------------------------------------------------------------------
	# (e) UI controls: ColonyDrawer Crafting tab & UnitInspector
	# ------------------------------------------------------------------
	# Ensure stockpile has items to select in UI
	stock["great_spears"] = maxi(1, int(stock.get("great_spears", 0)))
	stock["clubs"] = maxi(1, int(stock.get("clubs", 0)))
	stock["obsidian_plate"] = maxi(1, int(stock.get("obsidian_plate", 0)))

	key_press(KEY_TAB)
	await frames(4)
	var colony_drawer: Control = hud._drawer_views["COLONY"]
	var craft_tab_btn := _find_tagged_button(colony_drawer, "section:Crafting")
	check(craft_tab_btn != null, "ColonyDrawer has Crafting tab")
	if craft_tab_btn != null:
		craft_tab_btn.pressed.emit()
		await frames(3)

	var lw_opt := _find_tagged_button(colony_drawer, "leader-weapon") as OptionButton
	var la_opt := _find_tagged_button(colony_drawer, "leader-armor") as OptionButton
	check(lw_opt != null and la_opt != null, "ColonyDrawer Crafting tab exposes leader-weapon and leader-armor OptionButtons")
	if lw_opt != null:
		check(_select_option_by_meta(lw_opt, "GREAT_SPEAR"), "ColonyDrawer equips GREAT_SPEAR onto Leader")
		await frames(2)
		check(leader.get_equipped_weapon_id() == "GREAT_SPEAR", "Leader equipped GREAT_SPEAR via ColonyDrawer")
		check(root.gui_get_focus_owner() == null, "ColonyDrawer leader-weapon releases focus")
	check(_has_label(colony_drawer, ["Knockback 15%"]),
		"Colony loadout lists the equipped weapon's knockback chance")
	lw_opt = _find_tagged_button(colony_drawer, "leader-weapon") as OptionButton
	var great_spears_before: int = stock["great_spears"]
	check(lw_opt != null and _select_option_by_meta(lw_opt, "UNARMED")
		and leader.get_equipped_weapon_id() == "UNARMED" and stock["great_spears"] == great_spears_before + 1,
		"Selecting Fists in Colony returns the previously equipped Great-Spear to stock")
	la_opt = _find_tagged_button(colony_drawer, "leader-armor") as OptionButton
	var club_recipe := _find_tagged_button(colony_drawer, "craft:clubs")
	check(club_recipe != null and _has_label(club_recipe.get_parent(), ["Knockback 30%"]),
		"Crafting lists Knockback 30% on the War Club recipe")
	if la_opt != null:
		check(_select_option_by_meta(la_opt, "OBSIDIAN_PLATE"), "ColonyDrawer equips OBSIDIAN_PLATE onto Leader")
		await frames(2)
		check(leader.get_equipped_armor_id() == "OBSIDIAN_PLATE", "Leader equipped OBSIDIAN_PLATE via ColonyDrawer")
		check(root.gui_get_focus_owner() == null, "ColonyDrawer leader-armor releases focus")

	var craft_btn := _find_tagged_button(colony_drawer, "craft:hide_tunic")
	check(craft_btn != null and not craft_btn.disabled, "ColonyDrawer craft:hide_tunic button available")
	if craft_btn != null:
		var q_before: int = f0["craft_queue"].size()
		craft_btn.grab_focus()
		craft_btn.pressed.emit()
		await frames(2)
		check(f0["craft_queue"].size() == q_before + 1, "ColonyDrawer craft button queues recipe")
		check(root.gui_get_focus_owner() == null, "ColonyDrawer craft button releases focus")

	hud.close_drawer()
	await frames(2)

	# UnitInspector on Warrior
	var insp: Control = hud._inspector_panel
	insp.inspect_unit(warrior)
	await frames(3)
	check(insp.visible, "UnitInspector opens on Warrior")
	var insp_rect: Rect2 = insp.get_global_rect()
	var squad_rect: Rect2 = hud._squad_bar.get_global_rect()
	check(not insp_rect.intersects(squad_rect) and insp_rect.end.y <= squad_rect.position.y,
		"UnitInspector fits cleanly above squad bar (bottom %.1f <= squad top %.1f)" % [insp_rect.end.y, squad_rect.position.y])

	var iw_opt: OptionButton = insp.get("_insp_weapon_opt")
	var ia_opt: OptionButton = insp.get("_insp_armor_opt")
	check(iw_opt != null and ia_opt != null and iw_opt.visible and ia_opt.visible, "UnitInspector shows Weapon and Armor selectors")
	if iw_opt != null:
		check(_select_option_by_meta(iw_opt, "WAR_CLUB"), "UnitInspector equips WAR_CLUB onto Warrior")
		await frames(2)
		check(warrior.get_equipped_weapon_id() == "WAR_CLUB", "Warrior equipped WAR_CLUB via UnitInspector")
		check(root.gui_get_focus_owner() == null, "UnitInspector weapon OptionButton releases focus")
		check(insp._insp_stats_lbl.text.get_slice("\n", 0).contains("Knockback 30%"),
			"Unit Inspector lists Knockback 30% on the equipped weapon line")
		check(_select_option_by_meta(iw_opt, "UNARMED") and warrior.get_equipped_weapon_id() == "UNARMED",
			"Unit Inspector can switch an armed Warrior back to fists")
	if ia_opt != null:
		check(_select_option_by_meta(ia_opt, "NONE"), "UnitInspector unequips Warrior armor to NONE")
		await frames(2)
		check(warrior.get_equipped_armor_id() == "NONE", "Warrior unarmored via UnitInspector")
		check(root.gui_get_focus_owner() == null, "UnitInspector armor OptionButton releases focus")
		warrior.try_equip_from_stockpile()
		check(warrior.get_equipped_armor_id() == "NONE", "Automatic equipment respects the player's unarmored choice")
	insp.close()
	await frames(2)
	_verify_zoned_damage(leader)
	await _verify_knockback(leader, pc)

	# ------------------------------------------------------------------
	# (f) Save & Load persistence (in-session + cold reload)
	# ------------------------------------------------------------------
	_state.equip_unit_weapon(leader, "OBSIDIAN_CLEAVER")
	_state.equip_unit_armor(leader, "OBSIDIAN_PLATE")
	_state.equip_unit_weapon(warrior, "HUNTING_BOW")
	_state.equip_unit_armor(warrior, "PELT_MANTLE")
	var saved_leader_id: int = int(leader.unit_id)
	var saved_warrior_id: int = int(warrior.unit_id)
	var new_stock: Array[String] = []
	for item: Dictionary in GameData.WEAPON_DEFS.values():
		if item.has("model_id"):
			new_stock.append(item.stock_key)
			f0.stockpile[item.stock_key] = new_stock.size()
	var saved_stock: Dictionary = f0["stockpile"].duplicate(true)
	var save_path := "user://equip_verify_%d.json" % Time.get_ticks_usec()
	check(_state.save_game(save_path), "Saved campaign with custom equipment")

	# Exercise the v5 reader on copies only. The disk snapshot stays intact.
	var legacy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	for faction: Dictionary in legacy.factions.values():
		for key in new_stock:
			faction.stockpile.erase(key)
	var malformed := legacy.duplicate(true)
	malformed.factions["0"].stockpile["bone_knives"] = 0.5
	check(CampaignSave.unpack(malformed).is_empty(), "Reject fractional blade stock")
	check(not CampaignSave.unpack(legacy).is_empty(), "Accept v5 without the new recipe counts")

	# In-session reload preserves the chosen gear and stockpile.
	check(_state.load_game(save_path), "In-session load succeeded")
	var r_leader: Node = _state.get_faction_leader(0)
	var r_warrior: Node = null
	for u in _state.get_faction_units(0):
		if int(u.unit_id) == saved_warrior_id:
			r_warrior = u
			break
	check(r_leader != null and int(r_leader.unit_id) == saved_leader_id, "In-session reload restores Leader")
	for key in new_stock:
		check(_state.factions[0].stockpile.get(key) == saved_stock[key], "Warm load restores " + key)
	check(not r_leader.is_staggered(), "Campaign reload clears the live knockback stagger")
	check(r_leader.get_equipped_weapon_id() == "OBSIDIAN_CLEAVER" and r_leader.get_equipped_armor_id() == "OBSIDIAN_PLATE",
		"In-session reload preserves Leader OBSIDIAN_CLEAVER + OBSIDIAN_PLATE")
	check(r_warrior != null and r_warrior.get_equipped_weapon_id() == "HUNTING_BOW" and r_warrior.get_equipped_armor_id() == "PELT_MANTLE",
		"In-session reload preserves Warrior HUNTING_BOW + PELT_MANTLE")
	check(r_warrior.is_ranged_weapon and r_warrior.projectile_type == "ARROW",
		"In-session reload restores Warrior ranged ARROW stats")

	# Cold reload
	_unmount()
	await frames(2)
	_mount()
	await frames(2)
	check(_state.load_game(save_path), "Cold load succeeded")
	var c_leader: Node = _state.get_faction_leader(0)
	var c_warrior: Node = null
	for u in _state.get_faction_units(0):
		if int(u.unit_id) == saved_warrior_id:
			c_warrior = u
			break
	check(c_leader != null and c_leader.get_equipped_weapon_id() == "OBSIDIAN_CLEAVER" and c_leader.get_equipped_armor_id() == "OBSIDIAN_PLATE",
		"Cold reload preserves Leader OBSIDIAN_CLEAVER + OBSIDIAN_PLATE")
	check(c_warrior != null and c_warrior.get_equipped_weapon_id() == "HUNTING_BOW" and c_warrior.get_equipped_armor_id() == "PELT_MANTLE",
		"Cold reload preserves Warrior HUNTING_BOW + PELT_MANTLE")
	var c_stock: Dictionary = _state.factions[0]["stockpile"]
	for opt_k in new_stock + ["great_spears", "obsidian_cleavers", "hide_tunic", "pelt_mantle", "obsidian_plate"]:
		check(int(c_stock.get(opt_k, -1)) == int(saved_stock.get(opt_k, -2)),
			"Cold reload preserves stockpile key %s (%d)" % [opt_k, int(c_stock.get(opt_k, -1))])

	_verify_six_slots(c_leader)
	_verify_tribesman_upgrades(c_leader)
	DirAccess.remove_absolute(save_path)
	if _failed:
		push_error("EQUIPMENT SYSTEM VERIFICATION FAILED (%d passed, %d failed)" % [_pass_count, _fail_count])
		quit(1)
		return
	print("EQUIPMENT SYSTEM VERIFICATION PASSED (%d checks)" % _pass_count)
	quit(0)


func _verify_six_slots(leader: Node) -> void:
	var stats: Script = load("res://scripts/entities/unit_stats.gd")
	var combat: Script = load("res://scripts/entities/tactical_combat.gd")
	var stock: Dictionary = _state.factions[0]["stockpile"]
	var kit := {"equipped_weapon_id": "WOODEN_CLUB", "equipped_offhand_id": "WOOD_SHIELD",
		"equipped_head_id": "BONE_HELM", "equipped_armor_id": "BONE_GUARD",
		"equipped_legs_id": "BONE_GREAVES", "equipped_feet_id": "PELT_BOOTS"}
	for field: String in kit:
		var item_id: String = kit[field]
		var def: Dictionary = GameData.EQUIPMENT_SLOTS[field]["defs"][item_id]
		stock[def["stock_key"]] = 1
		check(_state.equip_unit_item(leader, field, item_id) and leader.get_equipment_id(field) == item_id,
			"Chieftain equips %s in %s" % [item_id, field])
	var skel: Skeleton3D = leader._skinned_trial._skeleton
	for mount: Array in [["Weapon", "Hand.R"], ["Offhand", "Hand.L"], ["Headgear", "Head"],
			["Armor", "Chest"], ["LegwearL", "LowerLeg.L"], ["LegwearR", "LowerLeg.R"],
			["FootwearL", "Foot.L"], ["FootwearR", "Foot.R"]]:
		var attachment := skel.get_node_or_null(mount[0]) as BoneAttachment3D
		check(attachment != null and attachment.bone_name == mount[1], "Gear mounts to %s" % mount[1])
	var armor: Dictionary = leader.zone_armor
	for zone: int in [GameData.HitZone.HEAD, GameData.HitZone.TORSO, GameData.HitZone.ARMS, GameData.HitZone.LEGS]:
		check(stats.zoned_damage(42.0, 0.0, armor, GameData.DamageType.STAB, zone)
			< stats.zoned_damage(42.0, 0.0, {}, GameData.DamageType.STAB, zone),
			"Equipped pieces reduce damage on %s" % GameData.HitZone.keys()[zone])
	check(armor[GameData.HitZone.LEGS]["armor"] == 8.0 and combat.has_shield(leader),
		"Boot and greave protection stack on the legs and a club can carry a shield")
	stock["bows"] = 1
	stock["wood_shields"] = 0
	check(_state.equip_unit_weapon(leader, "HUNTING_BOW") and stock["wood_shields"] == 1
		and not _state.equip_unit_item(leader, "equipped_offhand_id", "WOOD_SHIELD")
		and not combat.has_shield(leader) and skel.has_node("Offhand"),
		"Bow takes both hands, returns the shield and shows its own off-hand mesh")
	for w_id: String in ["GREAT_SPEAR", "STONE_SPEAR", "FLINT_DIRK", "WAR_CLUB", "OBSIDIAN_CLEAVER", "BARBED_JAVELIN"]:
		leader.equip_loadout(w_id)
		var hand := skel.get_node_or_null("Weapon") as BoneAttachment3D
		var model := hand.get_child(0) as Node3D
		var rest := skel.get_bone_global_rest(skel.find_bone("Hand.R")).basis
		var expected: Vector3 = CragBornTrial.WEAPON_MOUNT_TRANSFORMS[w_id]["rot"]
		check((rest * model.basis).is_equal_approx(Basis.from_euler(expected)), "Live %s mount uses the approved rotation" % w_id)
		check(leader._skinned_trial.measure_melee_weapon() and leader._skinned_trial.weapon_segment().size() == 2,
			"%s has measurable live contact geometry" % w_id)


func _verify_tribesman_upgrades(leader: Node) -> void:
	var faction: Dictionary = _state.factions[0]
	var stock: Dictionary = faction["stockpile"]
	var held_stock := stock.duplicate()
	var resources: Dictionary = faction["resources"]
	for key in ["wood", "stone", "flint", "hide", "bone", "obsidian"]:
		resources[key] = 0.0
	var fc: Node = _state.faction_controllers[0]
	var unit: Node = fc.spawn_colonist(leader.global_position + Vector3(2.0, 0.0, 0.0),
		GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.FORAGER)
	unit.equip_loadout("UNARMED", "NONE")
	unit.warrior_class = GameData.WarriorClass.SPEARMAN
	check(not _state.can_upgrade_tribesman_gear(unit)["ok"] and not _state.upgrade_tribesman_gear(unit),
		"An untrained tribesman is gated by level or rank")
	unit.melee_rank = 1
	check(not _state.upgrade_tribesman_gear(unit) and unit.get_equipped_weapon_id() == "UNARMED",
		"A resource shortfall leaves the starter kit intact")
	var tier1: Dictionary = _state.can_upgrade_tribesman_gear(unit)
	for key: String in tier1["costs"]:
		resources[key] = tier1["costs"][key]
	var hud: Node = _state.hud_controller
	hud.inspect_unit(unit)
	var inspector: Control = hud._inspector_panel
	var inspect_action := inspector.find_child("UpgradeGear", true, false) as Button
	check(inspect_action != null and inspect_action.is_visible_in_tree() and not inspect_action.disabled
		and inspect_action.tooltip_text.contains("8 Wood"), "Inspector shows the eligible upgrade and exact resource cost")
	if inspect_action != null:
		inspect_action.pressed.emit()
	inspector.close()
	check(unit.gear_upgrade_tier == 1
		and unit.get_equipped_weapon_id() == "STONE_SPEAR" and unit.get_equipped_offhand_id() == "WOOD_SHIELD"
		and unit.equipped_feet_id == "HIDE_WRAPS" and resources["wood"] == 0.0 and stock == held_stock,
		"A direct rank-gated upgrade spends the exact resources and does not change crafted stock")
	unit.unit_level = 7
	faction["tech_tier"] = 1
	check(not _state.can_upgrade_tribesman_gear(unit)["ok"]
		and str(_state.can_upgrade_tribesman_gear(unit)["reason"]).contains("tech tier"), "Tier II requires Tier II tribal technology")
	faction["tech_tier"] = 3
	for person: Node in _state.get_faction_units(0):
		if person != unit and person != leader:
			person.gear_upgrade_tier = 3
	for key: String in _state.can_upgrade_tribesman_gear(unit)["costs"]:
		resources[key] = 40.0
	hud._open_colony_section("Roster")
	var drawer: Control = hud._drawer_views["COLONY"]
	var roster_action := _find_tagged_button(drawer, "upgrade-gear:%d" % unit.unit_id)
	var batch := _find_tagged_button(drawer, "upgrade-all-eligible")
	check(roster_action != null and not roster_action.disabled and batch != null and not batch.disabled,
		"Roster exposes a working per-unit action and an eligible batch shortcut")
	if batch != null:
		batch.pressed.emit()
	check(unit.gear_upgrade_tier == 2 and unit.equipped_head_id == "BONE_HELM",
		"Batch upgrades each eligible tribesman by one tier")
	resources["obsidian"] = 2.0
	var household := _find_tagged_button(drawer, "section:Households")
	if household != null:
		household.pressed.emit()
	var profile := _find_tagged_button(drawer, "profile_member:%d" % unit.unit_id)
	if profile != null:
		profile.pressed.emit()
	var household_action := _find_tagged_button(drawer, "upgrade-gear:%d" % unit.unit_id)
	check(household_action != null and not household_action.disabled and household_action.tooltip_text.contains("Obsidian Greaves"),
		"Household profile offers the eligible upgrade and lists the next kit")
	if household_action != null:
		household_action.pressed.emit()
	hud.close_drawer()
	check(unit.gear_upgrade_tier == 3 and unit.equipped_legs_id == "OBSIDIAN_GREAVES"
		and unit.get_equipped_offhand_id() == "BONE_SHIELD" and not _state.upgrade_tribesman_gear(unit) and stock == held_stock,
		"Tier III grants the elite kit, keeps crafted stock intact and caps progression")


func _has_bow_and_pelt(unit: Node) -> bool:
	if unit.equipped_weapon_id != "HUNTING_BOW" or unit.equipped_armor_id != "PELT_MANTLE":
		return false
	var trial: Node3D = unit.get("_skinned_trial")
	if trial is CragBornTrial:
		var offhand: Node3D = trial._skeleton.get_node_or_null("Offhand")
		return trial._equipped_weapon_id == "HUNTING_BOW" and trial._equipped_armor_id == "PELT_MANTLE" and offhand != null and offhand.is_visible_in_tree() and trial._armor.is_visible_in_tree()
	if unit._visual_root != null:
		var offhand: Node3D = unit._visual_root.find_child("OffhandMount", true, false)
		var bow: Node3D = offhand.get_node("BOW")
		var armor: Node3D = unit._visual_root.find_child("ArmorMount", true, false)
		return bow.is_visible_in_tree() and armor.is_visible_in_tree()
	return false


func _verify_zoned_damage(attacker: Node) -> void:
	var origin: Vector3 = _state.valley_layout.camp_position(0) + Vector3(38.0, 0.0, 28.0)
	var defender: Node = _state.faction_controllers[5].spawn_colonist(origin, GameData.Lineage.CRAG_BORN,
		GameData.Gender.FEMALE, GameData.Role.WARRIOR)
	defender.set_physics_process(false)
	defender.equip_loadout("", "BONE_GUARD")
	_place_combat_unit(defender, origin)

	var at: Vector3 = defender.global_position
	var eye: float = defender.get_eye_height()
	check(defender.projectile_hit_zone(at + Vector3.UP * eye) == GameData.HitZone.HEAD
		and defender.projectile_hit_zone(at + Vector3.UP * eye * 0.75) == GameData.HitZone.TORSO
		and defender.projectile_hit_zone(at + Vector3.UP * eye * 0.75 + defender.global_basis.x * eye * 0.3) == GameData.HitZone.ARMS
		and defender.projectile_hit_zone(at + Vector3.UP * eye * 0.25) == GameData.HitZone.LEGS,
		"Body-local projectile contact distinguishes head, torso, arms and legs")

	var guarded_stab := _melee_loss(attacker, defender, "STONE_SPEAR")
	var guarded_blunt := _melee_loss(attacker, defender, "WAR_CLUB")
	var guarded_slash := _melee_loss(attacker, defender, "OBSIDIAN_CLEAVER")
	check(guarded_stab < guarded_blunt and guarded_stab < guarded_slash,
		"Equal-force broad melee strikes use individual armour resistances")

	var torso_contact := at + Vector3.UP * eye * 0.72
	var head_contact := at + Vector3.UP * eye
	var guarded_torso := _arrow_loss(attacker, defender, torso_contact)
	var guarded_head := _arrow_loss(attacker, defender, head_contact)
	defender.equip_loadout("", "NONE")
	var bare_torso := _arrow_loss(attacker, defender, torso_contact)
	var bare_head := _arrow_loss(attacker, defender, head_contact)
	check(guarded_torso > 0.0 and guarded_torso < bare_torso and bare_head > bare_torso
		and is_equal_approx(guarded_head, bare_head), "A live arrow applies Bone Guard on the torso and full head damage through the uncovered zone")

	check(defender._skinned_trial != null, "Posed projectile test uses the skinned roster")
	if defender._skinned_trial != null:
		var skeleton: Skeleton3D = defender._skinned_trial._skeleton
		var head := skeleton.find_bone("Head")
		var parent_pose := skeleton.get_bone_global_pose(skeleton.get_bone_parent(head))
		var shift := parent_pose.basis.inverse() * Vector3(0.62, -0.34, 0.0)
		skeleton.set_bone_pose_position(head, skeleton.get_bone_pose_position(head) + shift)
		var moved_head := skeleton.to_global(skeleton.get_bone_global_pose(head) * Vector3(0.0, 0.12, 0.0))
		check(defender.projectile_hit_zone(moved_head) != GameData.HitZone.HEAD,
			"The posed head is outside the upright head zone")
		var moved_loss := _arrow_loss(attacker, defender, moved_head)
		check(moved_loss > 0.0 and is_equal_approx(moved_loss, bare_head),
			"A live arrow applies the same head damage to the moved head (%.2f vs %.2f)" % [moved_loss, bare_head])
	defender.queue_free()


func _melee_loss(attacker: Node, defender: Node, weapon_id: String) -> float:
	defender.hp = defender.max_hp
	_unit_combat_ai.apply_melee_damage(attacker, defender, 30.0, 0, GameData.WEAPON_DEFS[weapon_id], false, -2.0)
	return defender.max_hp - defender.hp


func _arrow_loss(attacker: Node, defender: Node, contact: Vector3) -> float:
	defender.hp = defender.max_hp
	var start: Vector3 = contact + defender.global_basis.z * 4.0
	var before: int = _state.projectiles_container.get_child_count()
	var projectile: Script = load("res://scripts/entities/projectile_3d.gd")
	projectile.spawn(attacker, 0, start, contact, 30.0, 28.0)
	_fly_new_projectile(before)
	return defender.max_hp - defender.hp


func _verify_knockback(leader: Node, pc: Node) -> void:
	# Use the distant melee path for exact O13 impulse checks. Nearby animated contact
	# has its own trajectory verifier.
	var origin: Vector3 = _state.ground_for_overhaul(leader.global_position + Vector3(82.0, 0.0, 46.0))
	var attacker: Node = _state.faction_controllers[0].spawn_colonist(origin, GameData.Lineage.CRAG_BORN,
		GameData.Gender.MALE, GameData.Role.WARRIOR)
	var defender: Node = _state.faction_controllers[5].spawn_colonist(origin + Vector3.RIGHT * 5.0,
		GameData.Lineage.SWIFT_KIN, GameData.Gender.MALE, GameData.Role.WARRIOR)
	attacker.set_physics_process(false)
	defender.set_physics_process(false)
	attacker.base_melee_stat = 11.0
	attacker.recalculate_stats(false)
	defender.base_hp_stat = 108.0
	defender.recalculate_stats(false)
	var low_roll := _seed_for_roll(0.0, 0.05)
	var high_roll := _seed_for_roll(0.5, 1.0)
	var faction: Dictionary = _state.factions[0]
	var patron: int = faction["patron_god"]
	faction["patron_god"] = GameData.PatronGod.NONE
	check(GameData.WEAPON_DEFS.size() == APPROVED_KNOCKBACK.size(), "The approved table covers every weapon")
	for weapon_id in APPROVED_KNOCKBACK:
		var approved: Vector2 = APPROVED_KNOCKBACK[weapon_id]
		var weapon: Dictionary = GameData.WEAPON_DEFS[weapon_id]
		check(is_equal_approx(float(weapon["knockback_chance"]), approved.x)
			and is_equal_approx(float(weapon["knockback_force"]), approved.y), weapon_id + " uses the approved values")
		attacker.equip_loadout(weapon_id)
		for roll in [low_roll, high_roll]:
			attacker._npc_stamina = 100.0
			_reset_hit(defender, roll)
			var before: int = _state.projectiles_container.get_child_count()
			var prior_training: float = attacker.training_xp
			_unit_combat_ai.execute_attack_on(attacker, defender)
			var impact_direction := Vector3.RIGHT
			if weapon["is_ranged"]:
				if weapon_id == "HUNTING_BOW" and _state.projectiles_container.get_child_count() > before:
					var shot: Node3D = _state.projectiles_container.get_child(before)
					var flight: Vector3 = shot.velocity
					impact_direction = Vector3(flight.x, 0.0, flight.z).normalized()
				check(attacker.training_xp == prior_training, "%s launch leaves Training XP pending" % weapon_id)
				_fly_new_projectile(before)
				check(attacker.training_xp > prior_training, "%s contact awards Training XP" % weapon_id)
			var full_push: bool = roll == low_roll and approved.x > 0.0
			_check_push(defender, approved.y if full_push else FLINCH_FORCE, full_push,
				"%s on a %s roll" % [weapon_id, "low" if roll == low_roll else "high"], impact_direction)

	_place_combat_unit(defender, origin + Vector3.RIGHT * 1.4)
	_reset_hit(defender, low_roll)
	attacker._attack_cd = 0.0
	_unit_combat_ai.engage_unarmed_self_defense(attacker, defender)
	_check_push(defender, FLINCH_FORCE, false, "An unarmed punch even while carrying a weapon")

	attacker.equip_loadout("WAR_CLUB")
	var club: Dictionary = GameData.WEAPON_DEFS["WAR_CLUB"]
	var sample_state := _state._knockback_rng as RandomNumberGenerator
	sample_state.seed = 17394
	var knockbacks := 0
	var old_world_children: Array = _state.world_node.get_children()
	for _i in range(1000):
		defender.hp = defender.max_hp
		defender._stagger_remaining = 0.0
		defender._stun_remaining = 0.0
		defender._stun_immunity_remaining = 5.0
		_unit_combat_ai.apply_melee_damage(attacker, defender, 3.0, 0, club, false, -2.0)
		knockbacks += int(defender.is_staggered())
	check(knockbacks >= 270 and knockbacks <= 330, "War Club knocks back %d of 1,000 seeded hits" % knockbacks)
	for child in _state.world_node.get_children():
		if child is Label3D and child not in old_world_children:
			child.queue_free()

	defender.lineage = GameData.Lineage.GOLIATH
	_reset_hit(defender, _seed_for_roll(0.13, 0.29))
	_unit_combat_ai.execute_attack_on(attacker, defender)
	_check_push(defender, FLINCH_FORCE * 0.4, false, "Goliath resistance rejects a roll the unresisted club would win")
	_reset_hit(defender, low_roll)
	defender.play_attack_animation("SPEAR_THRUST", 0.38)
	defender.velocity = Vector3.LEFT * 3.0
	_unit_combat_ai.execute_attack_on(attacker, defender)
	_check_push(defender, 8.5 * 0.4, true, "Goliath resistance also scales the full force")
	check(not defender._animator.is_attacking() and defender._swing_timer == 0.0 and defender.velocity.x == 0.0,
		"Knockback cancels the defender's attack and steering immediately")
	var from: Vector3 = defender.global_position
	defender._physics_process(1.0 / 60.0)
	check(defender.global_position.x > from.x and defender.is_staggered(), "The live defender moves away from the hit while staggered")

	_place_combat_unit(defender, origin + Vector3.RIGHT * 1.4)
	var beast: Node = _state.world_node._spawn_animal("SANDJAW_TYRANNOSAURUS", origin)
	_reset_hit(defender, high_roll)
	defender.take_damage(4.0, beast, -1)
	_check_push(defender, 6.5 * (1.0 - 0.6 * 0.7) * 1.45, false, "The creature boss retains its always-on push")
	beast.queue_free()

	defender.lineage = GameData.Lineage.SWIFT_KIN
	attacker.warrior_class = GameData.WarriorClass.BRUTE
	_reset_hit(defender, low_roll)
	_unit_combat_ai.execute_attack_on(attacker, defender)
	_check_push(defender, 8.5 * 1.45, true, "A Club Brute retains its force multiplier")
	attacker.warrior_class = GameData.WarriorClass.SPEARMAN

	var valk_roll := _seed_for_roll(0.16, 0.19)
	for weapon_id in ["GREAT_SPEAR", "STONE_SPEAR", "BARBED_JAVELIN", "FLINT_DIRK"]:
		attacker.equip_loadout(weapon_id)
		for god in [GameData.PatronGod.NONE, GameData.PatronGod.VALK_TOR]:
			attacker._npc_stamina = 100.0
			faction["patron_god"] = god
			_reset_hit(defender, valk_roll)
			_unit_combat_ai.execute_attack_on(attacker, defender)
			var full_push: bool = Data.FAITH_ENABLED and god == GameData.PatronGod.VALK_TOR and weapon_id != "FLINT_DIRK"
			_check_push(defender, APPROVED_KNOCKBACK[weapon_id].y * 1.25 if full_push else FLINCH_FORCE, full_push,
				"%s with %s" % [weapon_id, "Valk-Tor" if god == GameData.PatronGod.VALK_TOR else "no patron"])
	faction["patron_god"] = patron

	attacker.queue_free()
	await process_frame
	var player_origin: Vector3 = _state.ground_for_overhaul(leader.global_position + Vector3(46.0, 0.0, 31.0))
	await _verify_chieftain_knockback(leader, pc, defender, player_origin, low_roll, club)
	defender.queue_free()


func _seed_for_roll(minimum: float, maximum: float) -> int:
	var rng := RandomNumberGenerator.new()
	for candidate in range(1000):
		rng.seed = candidate
		var roll := rng.randf()
		if roll >= minimum and roll < maximum:
			return candidate
	check(false, "Find a deterministic seed for the required knockback roll")
	return 0


func _reset_hit(defender: Node, roll_seed: int) -> void:
	defender.hp = defender.max_hp
	defender._knockback_vel = Vector3.ZERO
	defender._stagger_remaining = 0.0
	defender._stun_remaining = 0.0
	defender._stun_immunity_remaining = 5.0
	_state._knockback_rng.seed = roll_seed


func _check_push(defender: Node, mps: float, staggered: bool, caption: String, direction: Vector3 = Vector3.RIGHT) -> void:
	var push: Vector3 = defender._knockback_vel
	var expected_stagger := 0.4 if staggered else 0.0
	check(defender.hp < defender.max_hp and push.is_equal_approx(direction * mps)
		and is_equal_approx(defender._stagger_remaining, expected_stagger),
		"%s pushes %.3f m/s (expected %.3f) with %.2fs stagger" % [caption, push.length(), mps, defender._stagger_remaining])


func _fly_new_projectile(previous_count: int) -> void:
	var container: Node = _state.projectiles_container
	check(container.get_child_count() == previous_count + 1, "The ranged attack launches exactly one projectile")
	if container.get_child_count() <= previous_count:
		return
	var shot := container.get_child(previous_count)
	for _i in range(36):
		shot._physics_process(1.0 / 60.0)
		if shot.is_queued_for_deletion():
			return


func _place_combat_unit(unit: Node3D, point: Vector3) -> void:
	unit.global_position = _state.ground_for_overhaul(point)
	_state.spatial_index.update_unit(unit)


func _verify_chieftain_knockback(leader: Node, pc: Node, defender: Node, origin: Vector3, low_roll: int, club: Dictionary) -> void:
	var original_pos: Vector3 = leader.global_position
	var original_yaw: float = pc.cam_yaw
	var original_weapon: String = leader.equipped_weapon_id
	_place_combat_unit(leader, origin)
	_place_combat_unit(defender, origin + Vector3.RIGHT * 5.0)
	pc.set_first_person(true)
	pc.cam_yaw = -90.0
	pc.fp_pitch = 0.0
	pc._update_camera(0.0)
	leader.equip_loadout("WOODEN_CLUB")
	_reset_hit(defender, low_roll)
	pc._javelin_cd = 0.0
	var before: int = _state.projectiles_container.get_child_count()
	key_press(KEY_F)
	leader.equip_loadout("GREAT_SPEAR")
	_fly_new_projectile(before)
	_check_push(defender, FLINCH_FORCE, false, "F with the Wooden Club throws a flinching pebble even through a weapon swap")
	await process_frame

	_reset_hit(defender, low_roll)
	pc._javelin_cd = 0.0
	before = _state.projectiles_container.get_child_count()
	key_press(KEY_F)
	check(pc.is_javelin_held() and _state.projectiles_container.get_child_count() == before,
		"The spear throw holds its projectile before release")
	# Step only the release clock so the hit still uses the fixture's exact knockback roll.
	for frame in 20:
		if pc._advance_javelin_throw(1.0 / 60.0):
			pc._release_throw(true)
			break
	leader.equip_loadout("WOODEN_CLUB")
	_fly_new_projectile(before)
	_check_push(defender, 6.0, true, "F with a spear throws a Barbed Javelin even through a weapon swap during flight")
	await process_frame

	_place_combat_unit(defender, origin + Vector3.RIGHT * 1.48)
	leader.equip_loadout("WAR_CLUB")
	_reset_hit(defender, low_roll)
	pc.reset_cooldowns()
	# Offset the aim for the right-hand purchase at 1.48 m.
	pc.cam_yaw = -81.0
	pc._update_camera(0.0)
	var strike_origin: Vector3 = pc.camera.global_position - Vector3.UP * 0.19
	var target_point: Vector3 = defender._skinned_trial.melee_zone_aim("Chest") if defender._skinned_trial != null else defender.projectile_aim_point()
	var line := target_point - strike_origin
	pc.fp_pitch = rad_to_deg(atan2(line.y, Vector2(line.x, line.z).length()))
	pc._update_camera(0.0)
	var click := InputEventMouseButton.new()
	click.position = root.get_visible_rect().size * 0.5
	click.global_position = click.position
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	var release := click.duplicate() as InputEventMouseButton
	release.pressed = false
	# K1f retired the automatic on-foot tap. Chamber the equipped club,
	# then verify the impulse transferred from a real two-handed thrust.
	await frames(3)
	var thrust := InputEventKey.new()
	thrust.keycode = KEY_T
	thrust.pressed = true
	root.push_input(click, true)
	var right := click.duplicate() as InputEventMouseButton
	right.button_index = MOUSE_BUTTON_RIGHT
	root.push_input(right, true)
	root.push_input(thrust, true)
	for tick in 5:
		await physics_frame
	var solid: RefCounted = pc._chieftain_combat.solid
	check(solid != null and solid.two_handed and solid.thrust_held and defender.hp == defender.max_hp,
		"Holding the War Club in both hands with T chambers without a hit")
	for tick in 26:
		var motion := InputEventMouseMotion.new()
		motion.relative = Vector2(0, 14 if tick < 4 else -34)
		motion.screen_relative = motion.relative
		root.push_input(motion, true)
		await physics_frame
		if defender.hp < defender.max_hp:
			break
	var landed: bool = solid != null and solid.hit_count == 1 and defender.hp < defender.max_hp
	check(landed, "Held War Club thrust lands once")
	if landed:
		var impact := Geometry.evaluate_impact("WAR_CLUB", solid.last_head_speed, true, true, solid.stroke_supply[1], solid.last_level)
		var push: Vector3 = defender._knockback_vel
		# The shove follows the incoming sweep, including camera motion.
		var motion: Vector3 = pc._chieftain_combat.swing_basis * solid.tip_vel_local[1]
		var alignment := push.normalized().dot(motion.slide(Vector3.UP).normalized())
		print("Club thrust speed ", solid.last_head_speed, " push ", push.length(), " alignment ", alignment, " stagger ", defender._stagger_remaining)
		check(impact.knockback > 0.0 and is_equal_approx(push.length(), impact.knockback)
			and alignment > 0.999 and push.x > 0.0
			and is_equal_approx(defender._stagger_remaining, impact.stagger),
			"Chieftain club thrust transfers the measured physical push and stagger")
	root.push_input(release, true)
	right.pressed = false
	root.push_input(right, true)
	thrust.pressed = false
	root.push_input(thrust, true)

	pc._dash_cd = 0.0
	pc._try_dash()
	pc._attack_cd = 0.0
	pc._javelin_cd = 0.0
	pc._blessing_cd = 0.0
	_state._knockback_rng.seed = low_roll
	leader._stun_remaining = 0.0
	leader._stun_immunity_remaining = 5.0
	# Job 15b: the roll's opening dodge frames ignore the hit; a hit after them cancels the rest of the roll.
	var hp_before_roll: float = leader.hp
	leader.take_damage(4.0, defender, 5, club)
	check(pc.is_dodge_evading() and leader.hp == hp_before_roll and not leader.is_staggered(),
		"A hit inside the roll's dodge frames is evaded without a stagger")
	pc._dash_timer = Mobility.ROLL_DURATION - Mobility.EVADE_SECONDS - 0.02
	_state._knockback_rng.seed = low_roll
	leader.take_damage(4.0, defender, 5, club)
	key_press(KEY_F)
	key_press(KEY_Q)
	key_press(KEY_SPACE)
	root.push_input(click, true)
	root.push_input(release, true)
	check(leader.is_staggered() and pc._dash_timer == 0.0 and not leader._animator.is_attacking()
		and pc._fp_viewmodel._action_timer == 0.0 and pc._attack_cd == 0.0 and pc._javelin_cd == 0.0 and pc._blessing_cd == 0.0,
		"Stagger cancels the Chieftain's dash and viewmodel action and blocks new attacks")
	for _i in range(23):
		leader._physics_process(1.0 / 60.0)
	check(leader.is_staggered(), "Stagger remains active before 0.4 seconds")
	leader._physics_process(1.0 / 60.0)
	leader._physics_process(1.0 / 60.0)
	check(not leader.is_staggered(), "The Chieftain recovers after 0.4 seconds")
	_state._knockback_rng.seed = low_roll
	leader._stun_remaining = 0.0
	leader._stun_immunity_remaining = 5.0
	leader.take_damage(4.0, defender, 5, club)
	check(leader.is_staggered(), "The Chieftain is staggered immediately before the save")
	pc.set_first_person(false)
	pc.cam_yaw = original_yaw
	_place_combat_unit(leader, original_pos)
	leader.equip_loadout(original_weapon)
