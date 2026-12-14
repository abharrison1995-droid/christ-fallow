extends SceneTree
## Runs the feedback paths in a rendered Crown Ridges campaign.

const Data = preload("res://scripts/core/game_data.gd")
const Marks = preload("res://scripts/ui/combat_marks.gd")

var _state: Node
var _prefs: Node
var _out_dir := ""
var _checks := 0
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if condition:
		print("PASS ", label)
	else:
		_failed += 1
		push_error("FAIL " + label)


func _capture(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	if not _out_dir.is_empty():
		_check(root.get_texture().get_image().save_png(_out_dir.path_join(name + ".png")) == OK, "Capture " + name)


func _run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if scratch.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/"):
		push_error("Set both app data variables to the same isolated directory.")
		quit(1)
		return
	_state = root.get_node("GameState")
	_prefs = root.get_node("Preferences")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			_out_dir = arg.trim_prefix("--out-dir=")
		if arg == "--large-ui":
			_prefs.set_value("ui_scale", 1.1)
	seed(20504)
	var scene: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	if not _state.start_new_campaign("Ada", "Combat Feedback", Data.Lineage.CRAG_BORN):
		push_error("Could not start Crown Ridges.")
		quit(1)
		return
	_state.colony_simulation.auto_hysteresis = false
	await physics_frame
	var leader: Node3D = _state.get_faction_leader(0)
	var controller: Node = _state.player_controller
	var hud: Control = _state.hud_controller
	var origin: Vector3 = _state.ground_for_overhaul(leader.global_position + Vector3(46, 0, 31))
	var companion: Node3D = _state.faction_controllers[0].spawn_colonist(origin,
		Data.Lineage.CRAG_BORN, Data.Gender.FEMALE, Data.Role.WARRIOR)
	if companion._skinned_trial == null:
		push_error("No skinned adult colonist in the fixture.")
		quit(1)
		return
	var foe: Node3D = _state.faction_controllers[5].spawn_colonist(origin + Vector3(0, 0, 18),
		Data.Lineage.CRAG_BORN, Data.Gender.MALE, Data.Role.WARRIOR)
	foe.set_physics_process(false)
	companion.set_physics_process(false)
	companion.global_position = origin
	companion.rotation.y = PI
	companion.equip_loadout("", "NONE")
	var wildlife: Node3D = load("res://scripts/entities/wildlife_entity.gd").new()
	_state.wildlife_container.add_child(wildlife)
	wildlife.setup("SLATEBACK_BOAR", _state.ground_for_overhaul(origin + Vector3(2.6, 0, 0)))
	wildlife.set_physics_process(false)
	wildlife.rotation.y = PI * 0.5
	var frame_center := (origin + wildlife.global_position) * 0.5 + Vector3.UP * 1.25
	var camera := Camera3D.new()
	camera.fov = 42.0
	scene.add_child(camera)
	camera.look_at_from_position(frame_center + Vector3(0, 0.65, 5.2), frame_center)
	camera.make_current()
	_prefs.set_value("reduced_motion", true)
	_prefs.set_value("gore", 2)
	hud.hide()
	await _capture("surfaces-before")
	_hit(companion, foe, "WAR_CLUB", Data.HitZone.HEAD, "Head", 0.24)
	_hit(companion, foe, "OBSIDIAN_CLEAVER", Data.HitZone.TORSO, "Chest", 0.22)
	_hit(companion, foe, "STONE_SPEAR", Data.HitZone.ARMS, "UpperArm.R", 0.25)
	wildlife.take_damage(10.0, foe, 5, Data.WEAPON_DEFS["OBSIDIAN_CLEAVER"])
	var rig: Node = companion._skinned_trial
	var visuals: RefCounted = rig.wound_visuals
	var points: PackedVector4Array = visuals._points
	_check(visuals.count == 3 and [int(points[0].w), int(points[1].w), int(points[2].w)] == [1, 2, 3],
		"Bruise, cut and puncture are tracked as separate rest-space marks")
	_check(wildlife._wound_visuals.count == 1
		and wildlife._wound_visuals._materials[0].get_shader_parameter("wound_surface") == 3,
		"Live Slateback uses the hide response")
	var material: ShaderMaterial = visuals._materials[0]
	_check((visuals._parts[0]["node"].mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_CUSTOM0) != 0,
		"Skinned meshes carry an unposed rest-position vertex channel")
	_check(get_nodes_in_group("combat_spurts").size() == 3, "Visible slash and stab create blood spurts")
	var spurt := get_first_node_in_group("combat_spurts") as MeshInstance3D
	var position := spurt.global_position if spurt != null else Vector3.INF
	var popup: Sprite3D
	for child in _state.world_node.get_children():
		if child.has_node("HitMarks"):
			popup = child.get_node("HitMarks")
			break
	_check(popup != null and popup.texture == Marks.hit(Data.DamageType.BLUNT, Data.HitZone.HEAD),
		"Damage popup contains the correct type and zone marks")
	await _capture("hits-full-static")
	_check(spurt != null and spurt.global_position.is_equal_approx(position) and is_equal_approx(spurt.scale.x, 1.0),
		"Full spurts stay at the impact point under Reduced Motion")
	companion._update_hit_flash(0.2)
	var vfx: Script = load("res://scripts/core/combat_vfx.gd")
	vfx.apply_overlay_recursive(wildlife._visual_root, null)
	await create_timer(1.05).timeout
	await _capture("surfaces-full")
	_prefs.set_value("gore", 0)
	_check(material.get_shader_parameter("wound_gore") == 0 and visuals.count == 3,
		"Gore Off retains the wound mask")
	await _capture("surfaces-off")
	var arm: int = rig._skeleton.find_bone("UpperArm.R")
	var original_pose: Transform3D = rig._skeleton.get_bone_global_pose(arm)
	rig.update_action("WALK", 2.2, 0.22, true)
	var next_pose: Transform3D = rig._skeleton.get_bone_global_pose(arm)
	_check(not original_pose.is_equal_approx(next_pose) and visuals._points == points,
		"Changing the animated pose retains the same rest-space wound coordinates")
	await _capture("surfaces-posed")
	_prefs.set_value("reduced_motion", false)
	_hit(companion, foe, "STONE_SPEAR", Data.HitZone.ARMS, "UpperArm.R", 0.025)
	_check(get_nodes_in_group("combat_spurts").is_empty(), "Gore Off suppresses new spurts")
	_prefs.set_value("gore", 1)
	_hit(companion, foe, "STONE_SPEAR", Data.HitZone.ARMS, "UpperArm.R", 0.025)
	var reduced := get_first_node_in_group("combat_spurts") as MeshInstance3D
	var reduced_start := reduced.global_position if reduced != null else Vector3.INF
	await create_timer(0.10).timeout
	_check(reduced != null and is_equal_approx(reduced.scale.x, 0.62)
		and reduced.global_position.distance_to(reduced_start) > 0.05, "Reduced spurts are smaller and can move")
	_prefs.set_value("gore", 0)
	_check(reduced != null and not reduced.visible, "Switching Gore Off hides existing blood")
	_prefs.set_value("gore", 1)
	for i in 6:
		_hit(companion, foe, "WAR_CLUB", Data.HitZone.TORSO, "Chest", 0.01)
	_check(visuals.count == 8 and visuals._next == 3, "Repeated impacts stay within the eight-mark budget")
	visuals.expire(_state.wound_visual_time + 61.0)
	_check(visuals.count == 0 and material.get_shader_parameter("wound_count") == 0, "Expired cosmetic masks clear")
	camera.queue_free()
	hud.show()
	controller.camera.make_current()
	_hit(leader, foe, "STONE_SPEAR", Data.HitZone.ARMS, "UpperArm.R", 0.48)
	var dash := InputEventKey.new()
	dash.keycode = KEY_SPACE
	dash.pressed = true
	Input.parse_input_event(dash)
	Input.flush_buffered_events()
	hud._update_squad_bar()
	dash = dash.duplicate()
	dash.pressed = false
	Input.parse_input_event(dash)
	Input.flush_buffered_events()
	_check(hud._leader_stamina_bar.value < 100.0 and hud._leader_wound_readout.visible,
		"Normal dash and arm wound update the shared chieftain HUD")
	var short_name: String = leader.unit_name
	leader.unit_name = "Ada of the Ridge and River Ford"
	hud._update_squad_bar()
	_check(hud._leader_name_label.tooltip_text == leader.unit_name
		and hud._leader_hp_label.text == "%d / %d HP" % [ceili(leader.hp), ceili(leader.max_hp)],
		"Long chieftain names keep the full HP number readable")
	leader.unit_name = short_name
	hud._update_squad_bar()
	await _capture("command-hud")
	_check(hud._squad_bar.get_global_rect().end.y <= hud.get_viewport_rect().end.y - 10.0,
		"HUD preserves its bottom margin with both meters")
	controller.toggle_first_person()
	await _capture("first-person-hud")
	_check(hud._leader_wound_readout.is_visible_in_tree() and not leader._wound_indicator.visible,
		"First-person HUD preserves wounds and hides the leader's own overhead marker")
	controller.toggle_first_person()
	hud.inspect_unit(companion)
	var inspector: Node = hud._inspector_panel
	_check(inspector._insp_wound_readout.texture == companion._wound_indicator.texture
		and inspector._insp_wound_readout.is_visible_in_tree(), "Inspector and overhead use the same lasting wound marks")
	await _capture("inspector")
	inspector.close()
	hud.toggle_drawer("COLONY")
	await process_frame
	# An open drawer hides the combat HUD (owner decision 3) rather than sharing the screen with it.
	_check(not hud._squad_bar.is_visible_in_tree()
		or not hud._drawer_panel.get_global_rect().intersects(hud._squad_bar.get_global_rect()),
		"Colony roster stays clear of the combat HUD")
	var roster: Node = hud._drawer_views["COLONY"]
	var wound_icon: TextureRect = roster._roster_rows[companion.unit_id]["wounds"]
	_check(wound_icon.texture == companion._wound_indicator.texture and wound_icon.tooltip_text.contains("Bleeding"),
		"Colony roster shows the matching icon and injury descriptions")
	await _capture("roster")
	companion.treat_bleeding()
	roster.update_live_values()
	_check(wound_icon.texture == companion._wound_indicator.texture and not wound_icon.tooltip_text.contains("Bleeding"),
		"Treatment updates the roster and overhead markers without reopening")
	hud.close_drawer()
	var settings: Control = load("res://scripts/ui/settings_screen.gd").new()
	hud.add_child(settings)
	var option := settings.find_child("Gore", true, false) as OptionButton
	_check(option != null and option.item_count == 3 and option.get_item_text(0) == "Off"
		and option.get_item_text(1) == "Reduced" and option.get_item_text(2) == "Full", "Display offers all three Gore options")
	await _capture("settings")
	option.select(2)
	option.item_selected.emit(2)
	settings._close()
	var config := ConfigFile.new()
	_check(config.load(_prefs.PATH) == OK and config.get_value("interface", "gore") == 2,
		"Selecting Gore and pressing Done writes the preference")
	_state.end_campaign()
	root.remove_child(scene)
	scene.queue_free()
	await process_frame
	print("COMBAT FEEDBACK ", "PASSED" if _failed == 0 else "FAILED", " (%d/%d checks)" % [_checks - _failed, _checks])
	quit(0 if _failed == 0 else 1)


func _hit(target: Node3D, foe: Node3D, weapon_id: String, zone: int, bone: String, ratio: float) -> void:
	var rig: Node = target._skinned_trial
	var direction := Vector3.FORWARD
	var contact := {"bone": rig._skeleton.find_bone(bone),
		"point": rig.melee_zone_aim(bone) - direction * (0.16 if zone == Data.HitZone.TORSO else 0.10)}
	var weapon: Dictionary = Data.WEAPON_DEFS[weapon_id].duplicate()
	weapon["knockback_chance"] = 0.0
	target.take_damage(target.max_hp * ratio, foe, 5, weapon, direction, zone, contact)
