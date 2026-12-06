extends "res://scripts/tools/verify_glb_assets.gd"
## Forward+ review of the staged O9 asset contracts and the live building entry points.

const Dressing = preload("res://scripts/core/building_dressing.gd")
const Foundation = preload("res://scripts/core/building_foundation.gd")
const Data = preload("res://scripts/core/game_data.gd")
const Regions := ["home", "forest", "shore", "ridge", "badlands", "canyon", "peaks", "marsh"]
const FACTION_TINT := Color("4e8fab")
var _factory: Node
var _style_count := 0


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			_out_dir = arg.trim_prefix("--out-dir=").replace("\\", "/")
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if not _check(RenderingServer.get_rendering_device() != null and _out_dir.is_absolute_path()
			and DirAccess.dir_exists_absolute(_out_dir) and not scratch.is_empty()
			and OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/"),
			"Use Vulkan, an existing capture directory, and fresh isolated application data"):
		quit(1)
		return
	_factory = root.get_node("MeshFactory")
	await _verify_styles()
	_verify_foundations()
	if _errors == 0:
		await _verify_campaign()
	if _errors == 0:
		await _render_gallery()
	print("O9 BUILDING REVIEW %s | %d checks | %d kit-region combinations | %d renders" % [
		"PASS" if _errors == 0 else "FAIL", _checks, _style_count, _completed_renders])
	quit(0 if _errors == 0 else 1)


func _verify_styles() -> void:
	for kind: String in Data.BUILDINGS:
		var ok := true
		for region: String in Regions:
			for lineage: int in Data.PLAYABLE_LINEAGES:
				var model: Node3D = _factory.build_building_stages(kind, FACTION_TINT, false, lineage, region)
				var valid := _matches_style(model, Dressing.lineage_key(lineage), region)
				if not valid and ok:
					print("  Contract discrepancy: ", kind, " / ", region, " / ", Dressing.lineage_key(lineage))
				ok = valid and ok
				model.free()
				_style_count += 1
		_check(ok, "%s keeps its four stages, one lineage kit, regional slots and exact tint" % kind)
		await process_frame
	var cave: Node3D = _factory.build_building_stages("SLEEPING_HUT", FACTION_TINT, false, Data.Lineage.CAVEMAN, "home")
	_check(_matches_style(cave, "CragBorn", "home"), "Cave-Kin gets the Crag-Born building kit")
	cave.free()
	var outpost: Node3D = _factory.build_building_stages("OUTPOST", FACTION_TINT, true, Data.Lineage.FEN_TIDAL, "marsh")
	var hidden_stock := true
	for name in ["Stock_Empty", "Stock_Half", "Stock_Full"]:
		var pile := outpost.get_node_or_null(name) as Node3D
		hidden_stock = pile != null and not pile.visible and hidden_stock
	_check(hidden_stock and outpost.find_children("*", "Light3D", true, false).is_empty(),
		"Outpost construction hides the three stock visuals and strips lights")
	outpost.free()
	var crops: Node3D = _factory.build_building_stages("CROP_FIELD", FACTION_TINT, false, Data.Lineage.STALKER, "forest")
	for i in range(3):
		var crop: Node = crops.get_node(WorldMeshBuilder.BUILDING_STAGE_NAMES[i]).get_node_or_null("Crops")
		_check(crop != null and crop.get_child_count() > 0, "Crop Field stage %d preserves the growth mesh" % i)
	crops.free()


func _matches_style(model: Node3D, lineage: String, region: String) -> bool:
	if model.get_meta("o9_dressing", false) != true or not WorldMeshBuilder.has_building_stages(model) \
			or not model.find_children("*", "CollisionShape3D", true, false).is_empty():
		return false
	var prefix := "Dress_%s_" % lineage
	var saw_tint := false
	for index in range(WorldMeshBuilder.BUILDING_STAGE_NAMES.size()):
		var stage := model.get_node(WorldMeshBuilder.BUILDING_STAGE_NAMES[index]) as Node3D
		var has_base := false
		var has_dress := false
		for child in stage.get_children():
			if child.name.begins_with("Dress_"):
				if not child.name.begins_with(prefix):
					return false
				has_dress = true
			has_base = has_base or child.name.begins_with("Base_")
		if not has_base or (index < 3 and not has_dress) or stage.visible != (index == 0):
			return false
		for mesh in _meshes(stage):
			if mesh.mesh == null:
				continue
			for slot in range(mesh.mesh.get_surface_count()):
				var raw := mesh.mesh.surface_get_material(slot) as StandardMaterial3D
				if raw == null:
					continue
				var painted := mesh.get_surface_override_material(slot) as StandardMaterial3D
				if raw.resource_name == "FactionTrim":
					saw_tint = true
					if painted == null or not painted.albedo_color.is_equal_approx(FACTION_TINT):
						return false
				else:
					var expected := Dressing.material_color(region, raw.resource_name, raw.albedo_color)
					if painted == null or not painted.albedo_color.is_equal_approx(expected):
						return false
	return saw_tint


func _verify_foundations() -> void:
	var box := BoxShape3D.new()
	box.size = Vector3(3.1, 2.47, 1.83)
	var world := Transform3D(Basis(Vector3.UP, 0.37), Vector3(5, 20, 7))
	var mat := StandardMaterial3D.new()
	var level := Foundation.build(world, box, func(_point: Vector2) -> float: return 20.0, mat)
	_check(level == null, "Even ground needs no terrain foundation")
	if level != null:
		level.free()
	var skirt := Foundation.build(world, box, func(point: Vector2) -> float: return 20.0 + (point.x - 5.0) * 0.55, mat)
	if _check(skirt != null, "A rotated building gets a foundation on its downhill side"):
		var bounds := skirt.get_aabb()
		_check(bounds.position.y < -0.5 and bounds.end.y <= Foundation.TOP + 0.001
			and bounds.size.x < box.size.x and bounds.size.z < box.size.z,
			"Foundation stays below the visual and within its existing collider footprint")
		skirt.free()


func _verify_campaign() -> void:
	var state := root.get_node("GameState")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	if not _check(state.start_new_campaign("Ader", "O9 Review", Data.Lineage.STALKER, "crown_ridges", true, 147),
			"Mount a campaign with a Stalker chieftain"):
		root.remove_child(main)
		main.queue_free()
		return
	var player: Node = state.player_controller
	var hud: Control = state.hud_controller
	hud.toggle_drawer("BUILD")
	await process_frame
	await RenderingServer.frame_post_draw
	var drawer: Control = hud._drawer_views.get("BUILD")
	if _check(drawer != null, "Build shortcut opens its normal drawer"):
		var viewports := drawer.find_children("*", "SubViewportContainer", true, false)
		var preview: Node3D = viewports[0]._model if not viewports.is_empty() else null
		var stage := preview.get_node_or_null("Stage_Intact") if preview != null else null
		_check(stage != null and stage.find_child("Dress_Stalker_*", false, false) != null,
			"Build drawer uses the player's lineage kit")
	hud.close_drawer()
	await process_frame
	player.enter_build_mode("SLEEPING_HUT")
	await process_frame
	await RenderingServer.frame_post_draw
	var ghost: Node3D = player._blueprint_ghost
	var intact := ghost.get_node_or_null("Stage_Intact")
	_check(intact != null and intact.get_node_or_null("Dress_Stalker_Perimeter") != null
		and ghost.find_children("*", "Light3D", true, false).is_empty(), "Placement ghost uses the lineage kit and stays unlit")
	var site: Vector3 = state.valley_layout.camp_position(0)
	for resource in ["wood", "stone", "hide", "food"]:
		state.add_resource(0, resource, 120.0)
	player.blueprint_rot_y = PI / 4.0
	var found := false
	for offset in [Vector3(8, 0, 16), Vector3(14, 0, 18), Vector3(-8, 0, 15), Vector3(18, 0, -9)]:
		ghost.global_position = state.ground_for_overhaul(site + offset)
		ghost.rotation.y = player.blueprint_rot_y
		if player.blueprint_placement_message().is_empty():
			found = true
			break
	if _check(found, "Live placement finds a valid site with the unchanged placement rules"):
		player._try_place_blueprint()
		var huts: Array = state.get_faction_buildings(0, "SLEEPING_HUT")
		if _check(huts.size() == 1, "The player places the lineage blueprint through the normal building route"):
			var hut: Node3D = huts.front()
			hut.advance_construction(hut.build_time + 0.1)
			var collider: CollisionShape3D = hut._col_shape
			var shape := collider.shape as CylinderShape3D
			var radius := float(Data.BUILDINGS["SLEEPING_HUT"]["radius"]) * 0.72
			_check(hut.is_constructed and hut._obstacle_registered and not collider.disabled and shape != null
				and is_equal_approx(shape.radius, radius) and is_equal_approx(shape.height, 2.5),
				"Constructed hut uses the existing collider and navigation obstacle")
			hut.take_damage(hut.max_hp * 0.5, 5)
			_check(hut.damage_stage == 1, "Hostile damage moves the completed hut to its damaged kit")
			var save := OS.get_user_data_dir().path_join("o9-style.json")
			if _check(state.save_game(save) and state.load_game(save), "Warm reload restores the damaged imported hut"):
				var restored: Node3D = state.get_faction_buildings(0, "SLEEPING_HUT").front()
				var stage: Node3D = restored._get_active_stage_node()
				_check(restored.damage_stage == 1 and stage != null and stage.find_child("Dress_Stalker_*", false, false) != null
					and is_equal_approx(restored.rotation.y, PI / 4.0), "v5 restores the lineage, damage stage and building orientation")
			DirAccess.remove_absolute(save)
	_check(state.factions[0].get("primary_lineage") == Data.Lineage.STALKER, "O9 uses the saved owning faction lineage")
	state.end_campaign()
	root.remove_child(main)
	main.queue_free()
	await process_frame


func _render_gallery() -> void:
	_setup_stage()
	for kind: String in Data.BUILDINGS:
		var spacing := maxf(4.9, float(Data.BUILDINGS[kind]["radius"]) * 2.25)
		for i in range(Data.PLAYABLE_LINEAGES.size()):
			var lineage: int = Data.PLAYABLE_LINEAGES[i]
			var model: Node3D = _factory.build_building_mesh(kind, FACTION_TINT, false, 0, lineage, "home")
			_stage.add_child(model)
			model.position.x = (float(i) - 2.5) * spacing
			_label(Dressing.lineage_key(lineage), model.position + Vector3(0, 0.12, spacing * 0.51), 0.021)
		await _capture("o9-%s.png" % kind.to_lower(), Vector3(0, spacing * 2.4, spacing * 4.8),
			Vector3(0, 1.0, 0), spacing * 6.15)
		_clear()
	for i in range(4):
		var stage: Node3D = _factory.build_building_mesh("SLEEPING_HUT", FACTION_TINT, false, i, Data.Lineage.ASH_WALKER, "badlands")
		_stage.add_child(stage)
		stage.position.x = (float(i) - 1.5) * 6.0
		_label(WorldMeshBuilder.BUILDING_STAGE_NAMES[i].trim_prefix("Stage_"), stage.position + Vector3(0, 0.12, 3.0), 0.022)
	await _capture("o9-hut-damage.png", Vector3(0, 10, 19), Vector3(0, 1.25, 0), 24.2)
	_clear()
	for i in range(Regions.size()):
		var region: String = Regions[i]
		var model: Node3D = _factory.build_building_mesh("SLEEPING_HUT", FACTION_TINT, false, 0, Data.Lineage.CRAG_BORN, region)
		_stage.add_child(model)
		model.position = Vector3((float(i % 4) - 1.5) * 6.0, 0, -4.0 if i < 4 else 4.0)
		_label(region.capitalize(), model.position + Vector3(0, 0.12, 2.8), 0.021)
	await _capture("o9-hut-regions.png", Vector3(0, 22, 24), Vector3(0, 0.8, 0), 25.5)
	_clear()


func _check(condition: bool, message: String) -> bool:
	# The parent counts the check in its shared _checks.
	if condition:
		print("PASS ", message)
	return super._check(condition, message)
