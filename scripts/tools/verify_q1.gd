extends SceneTree
## Seeded 30v30 plus two chiefs, then a campaign comparison.
const Data = preload("res://scripts/core/game_data.gd")
const Scaling = preload("res://scripts/core/enemy_scaling.gd")

var failures := 0

func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		push_error("FAIL " + label)
		failures += 1


func _run() -> void:
	check(Scaling.level("home", 1, 1) == 1 and Scaling.level("middle", 1, 1) == 2
		and Scaling.level("outer", 1, 1) == 3, "ring progression")
	check(Scaling.level("home", 4, 7) == 3 and Scaling.level("outer", 20, 61) == 10
		and Scaling.level("home", 1, 1, 7) == 7, "day, tribe, arena floor and cap")
	var kit := {"equipped_weapon_id": "WAR_CLUB"}
	Scaling.outfit(kit, 7)
	check(kit.weapon_tier == 3 and kit.equipped_armor_id == "BONE_GUARD"
		and kit.equipped_weapon_id == "WAR_CLUB" and Scaling.tier(4) == 2, "gear progression")
	var registry: Script = load("res://scripts/core/faction_registry.gd")
	var colors := {}
	for banner: Color in Data.FACTION_COLORS.values() + registry.EMERGENT_COLORS:
		check(not colors.has(banner), "unique faction banner " + str(banner))
		colors[banner] = true
	var state := root.get_node("GameState")
	var prefs := root.get_node("Preferences")
	var session: Node = load("res://scripts/systems/custom_battle_session.gd").new()
	root.add_child(session)
	await process_frame
	seed(421)
	var army := {"counts": {"SPEARMAN_T0": 30}, "units": 30, "chieftain_tier": 0, "cap": 1500, "spent": 900}
	if not state._use_campaign_world() or not await session.launch({"cap": 1500, "seed": 421,
			"spectate": true, "player": army, "cpu": army.duplicate(true)}):
		push_error("FAIL launch")
		quit(1)
		return
	var overlay: CanvasLayer = state.hud_controller.get_world_prompts_overlay()
	var out := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			out = arg.trim_prefix("--out-dir=")
	for tick in 160:
		await physics_frame
		if tick not in [12, 159]:
			continue
		paused = true
		for size in [Vector2i(1280,720), Vector2i(1600,900), Vector2i(1920,1080)]:
			root.size = size
			for scale in [1.0, 1.1]:
				prefs.set_value("ui_scale", scale)
				for frame in 6:
					await process_frame
				overlay.refresh_now()
				await RenderingServer.frame_post_draw
				if "--baseline" not in OS.get_cmdline_user_args():
					var sides := [0, 0]
					for pip: Dictionary in overlay.get_battle_pips():
						sides[pip.side] += 1
					check(mini(sides[0], sides[1]) >= 10, "both armies " + str(sides))
					check(overlay.get_visible_nameplates().is_empty() and overlay.get_active_keycap().is_empty(),
						"spectator battle has marks only")
					print("Battle pips ", sides)
				var img := root.get_texture().get_image()
				var label := "%d-%d-%d" % [tick, size.x, roundi(scale * 100)]
				print(label, " ", img.get_size(), " plates=", overlay.get_visible_nameplates().size())
				check(img.get_size() == size and img.save_png(out.path_join(label + ".png")) == OK, label)
		paused = false
	if "--baseline" not in OS.get_cmdline_user_args():
		session.return_to_title()
		await session.title_restored
		await process_frame
		await _campaign(state, out)
	if failures == 0:
		print("Q1 VERIFICATION PASSED")
	quit(int(failures > 0))


func _campaign(state: Node, out: String) -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	if not state.start_new_campaign("Ena", "Sun", Data.Lineage.CRAG_BORN):
		check(false, "start scaling campaign")
		return
	await process_frame
	var chief: Node3D = state.get_faction_leader(0)
	var location: Vector3 = state.ground_for_overhaul(chief.global_position + Vector3.FORWARD * 6.0)
	state.factions[0].level = 13
	state.day_count = 13
	var rival: Node3D = state.faction_controllers[1].spawn_colonist(location, Data.Lineage.CRAG_BORN,
		Data.Gender.MALE, Data.Role.WARRIOR, false, false, false, "Kerr", "",
		{"warrior_class": Data.WarriorClass.SPEARMAN})
	var lv := int(rival.unit_level)
	check(lv == 7 and rival.weapon_tier == 3, "rival uses Tribal Level and day")
	var tactics: Script = load("res://scripts/entities/tactical_combat.gd")
	var duel: Script = load("res://scripts/entities/npc_duel_ai.gd")
	var guard := float(tactics.active_guard_chance(rival))
	var damage := float(rival.attack_damage)
	var health := float(rival.max_hp)
	rival.unit_level = 1
	rival.recalculate_stats(true)
	check(guard > tactics.active_guard_chance(rival) and damage > rival.attack_damage and health > rival.max_hp,
		"same equipment, higher guard chance, damage and HP")
	chief._npc_guard_remaining = 1.0
	check(duel.try_start_feint(rival, chief, {"id": "STONE_SPEAR"}, 0.0).is_empty(), "novice holds attack")
	Scaling.advance_rival(state, rival, lv)
	check(not duel.try_start_feint(rival, chief, {"id": "STONE_SPEAR"}, 0.0).is_empty(), "veteran reads guard")
	var record: RefCounted = load("res://scripts/core/colony_member.gd").from_unit(state, rival)
	Scaling.advance_rival(state, record, 9)
	check(record.snapshot.unit_level == 9 and record.attack_damage > rival.attack_damage,
		"distant warrior uses the same level progression")
	var wolf: Node = state.world_node._spawn_animal("WOLF", location + Vector3.RIGHT * 3.0)
	check(wolf.unit_level == lv, "predator shares level")
	state.weather_system.promote_rare_alpha(wolf)
	check(wolf.unit_level == lv + 2 and wolf.serialize().unit_level == lv, "alpha bonus separate from saved base")
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.global_position = chief.global_position + Vector3.UP * 2.0
	cam.look_at(location + Vector3.UP)
	cam.make_current()
	paused = true
	var hud: Control = state.hud_controller
	var overlay: CanvasLayer = hud.get_world_prompts_overlay()
	overlay.refresh_now()
	var found := false
	for plate: Dictionary in overlay.get_visible_nameplates():
		if plate.id == "unit:%d" % rival.unit_id:
			found = plate.title.contains("Lv. 7") and plate.threat
	check(found, "overlevelled rival nameplate")
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(out.path_join("levels.png")) == OK, "plate capture")
	rival._engage_target(chief)
	overlay.refresh_now()
	check(overlay.get_battle_pips().any(func(pip: Dictionary): return pip.side == 1), "overworld engagement")
	hud.inspect_unit(rival)
	check(hud._inspector_panel._insp_title.text.contains("Lv. 7"), "Inspector level")
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(out.path_join("inspector.png")) == OK, "Inspector capture")
	paused = false
	await process_frame
	root.remove_child(cam)
	cam.queue_free()
	await process_frame
