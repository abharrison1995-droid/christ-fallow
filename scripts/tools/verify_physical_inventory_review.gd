extends "res://scripts/tools/verify_q5b.gd"

func _run() -> void:
	if not Stroke.isolated_user_data() or not Inventory.physical_review():
		quit(1)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			_out = arg.trim_prefix("--out-dir=")
	_state = root.get_node("GameState")
	_mount()
	await process_frame
	if await _start(false):
		await _exercise()
	_unmount()
	await process_frame
	if _failures == 0:
		print("S1 PHYSICAL INVENTORY PASSED (%d checks)" % _checks)
	quit(int(_failures != 0))


func _exercise() -> void:
	var pack: RefCounted = _state.chieftain_inventory
	hud = _state.hud_controller
	_pc.set_first_person(false)
	var plant := _node("pn:24")
	_shoo_ferals(plant.global_position)
	_place(_leader, plant.global_position)
	await _steps(3)
	var fiber := _stock("fiber")
	var production := float(_state.daily_report.get_daily_production(0).fiber)
	_key(KEY_E)
	await _steps(4)
	_check(pack.material_load() == 4 and _stock("fiber") == fiber and pack.stacks.front().get("uncredited", false), "E gathers four flax into field pack, not treasury")
	_check(float(_state.daily_report.get_daily_production(0).fiber) == production, "Production waits for real delivery")
	_key(KEY_K)
	await _steps(4)
	drawer = hud._drawer_views.PACK
	_check(hud._active_tab == "PACK" and _button("all").disabled and _button("take-food").disabled, "Away from tribal depot transfer controls disabled")
	_check(not pack.deposit_all(_state) and not pack.withdraw(_state, "food", 1), "Authority also refuses remote transfer")
	await _shot("01-field-pack")
	_key(KEY_ESCAPE)
	await _steps(3)
	var before := PlayerGathering.hits_left(_state, "pn:24")
	_check(before == 0, "Picked-up node was depleted")
	_check(pack._store("wood", 16.0, true), "Fixture fills remaining capacity")
	if "--whole-day-interaction-review" in OS.get_cmdline_user_args():
		_check("Material limit" in pack.field_refusal_message(_state,_leader,"stone",1.0,"legacy") and pack.stacks.size()<Inventory.SLOTS,"Full material weight reports its own limit")
		var probe:RefCounted=Inventory.new()
		for key in Inventory.gear().keys():
			if probe.stacks.size()>=Inventory.SLOTS:break
			probe._store(key,1.0)
		_check(probe.stacks.size()==Inventory.SLOTS and probe.material_load()==0 and "slots occupied" in probe.field_refusal_message(_state,_leader,"stone",1.0,"legacy"),"Separate fixture with all gear slots occupied explains slot limit below material cap")
	var other := _node("pn:25")
	_place(_leader, other.global_position)
	_shoo_ferals(other.global_position)
	await _steps(5)
	var other_hits := PlayerGathering.hits_left(_state, "pn:25")
	_key(KEY_E)
	await _steps(4)
	_check(other_hits > 0 and PlayerGathering.hits_left(_state, "pn:25") == other_hits and _stock("fiber") == fiber and pack.material_load() == 20, "Full pack rejects actual second hand node with no depletion")
	_place(_leader, plant.global_position)
	await _steps(3)
	var piece_origin: Vector3 = _leader.global_position + Vector3.RIGHT
	_state.harvest_pieces.drop(_state, "stone", 4.0, piece_origin, _leader.global_position)
	var pieces: int = _state.harvest_pieces.pieces.size()
	var stone := _stock("stone")
	_check(_state.harvest_pieces.take(_state, _leader, true).is_empty() and _state.harvest_pieces.pieces.size() == pieces and _stock("stone") == stone, "Full pack leaves loose material recoverable")
	var cp: Vector3 = _state.ground_for_overhaul(_leader.global_position + Vector3.RIGHT * 8)
	var unfinished: Node3D = _state.faction_controllers[0].spawn_building("STORAGE_PIT", cp + Vector3.RIGHT * 12, 0.0, false)
	_place(_leader, unfinished.global_position + Vector3.RIGHT * 3)
	await _steps(4)
	_check(pack.nearby_depot(_state) == null and not pack.deposit_all(_state), "Unfinished own blueprint cannot accept deliveries")
	var hostile_depot: Node3D = _state.faction_controllers[1].spawn_building("STORAGE_PIT", cp + Vector3.RIGHT * 24)
	_place(_leader, hostile_depot.global_position + Vector3.RIGHT * 3)
	await _steps(4)
	_check(pack.nearby_depot(_state) == null and not pack.withdraw(_state, "food", 1), "Foreign stockpile never grants access")
	var ruined: Node3D = _state.faction_controllers[0].spawn_building("STORAGE_PIT", cp + Vector3.RIGHT * 36)
	_place(_leader, ruined.global_position + Vector3.RIGHT * 3)
	ruined.take_damage(ruined.max_hp + 50, 1)
	await _steps(4)
	_check(ruined.is_destroyed and pack.nearby_depot(_state) == null and not pack.deposit_all(_state), "Destroyed depot refuses delivery")
	var mound: Node3D = _state.faction_controllers[0].spawn_building("STORAGE_PIT", cp)
	_place(_leader, mound.global_position + Vector3.RIGHT * 3)
	await _steps(5)
	_check(pack.nearby_depot(_state) == mound, "Real constructed local mound qualifies")
	_key(KEY_K)
	await _steps(4)
	drawer = hud._drawer_views.PACK
	_check(not _button("all").disabled and "Storage Mound" in _button("all").text, "Near mound native drawer enables deposit")
	await _shot("02-depot")
	var pref := root.get_node("Preferences")
	pref.set_value("ui_scale",1.1)
	root.size = Vector2i(1280,720)
	await _steps(12)
	var bounds:=root.get_visible_rect()
	_check(bounds.encloses(hud._drawer_panel.get_global_rect().grow(-1)) and not _button("all").disabled, "Large-scale 720p pack and depot action fit")
	await _shot("03-large-depot")
	pref.set_value("ui_scale",1.0)
	await _steps(5)
	await _press("all")
	_check(pack.stacks.is_empty() and _stock("fiber") == fiber + 4 and float(_state.daily_report.get_daily_production(0).fiber) == production + 4, "Delivery credits exactly once and counts production")
	_check(not pack.deposit_all(_state), "Repeated deposit cannot duplicate")
	var food := _stock("food")
	var previous_production := float(_state.daily_report.get_daily_production(0).food)
	await _press("take-food")
	_check(pack.material_load() == 5 and _stock("food") == food - 5, "Withdraw physically from depot")
	await _press("all")
	_check(_stock("food") == food and float(_state.daily_report.get_daily_production(0).food) == previous_production, "Returning withdrawn food does not count as production")
	_key(KEY_ESCAPE)
	await _steps(3)
	_place(_leader, piece_origin)
	await _steps(4)
	_check(_state.harvest_pieces.take(_state, _leader, true).size() > 0 and _stock("stone") == stone, "Previously stranded piece now fits pack")
	_check(pack.material_load() > 0 and pack.stacks.front().get("uncredited", false), "Recovery keeps uncredited provenance")
	var total_before: float = pack.material_load()
	_check(pack.act(_state,0,"split") and pack.stacks.size() == 2 and pack.material_load() == total_before and pack.stacks.all(func(i):return i.get("uncredited", false)), "Split conserves quantity and provenance")
	_check(pack.act(_state,0,"drop") and pack.drops.size() == 1 and pack.drops.front().get("uncredited", false), "Dropped field stack retains provenance")
	var path := "user://physical_inventory.json"
	_check(_state.save_game(path), "Save held field supplies")
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	_check(raw.chieftain_inventory.stacks.front().uncredited == true, "Saved provenance")
	_unmount()
	await process_frame
	_mount()
	await process_frame
	_check(_state.load_game(path), "Cold reload held field supplies")
	_check(pack.material_load() > 0 and pack.stacks.front().get("uncredited", false), "Cold load retains field receipt")
	_leader = _state.get_faction_leader(0)
	_check(not pack.deposit_all(_state) and _stock("stone") == stone, "Cold reload away from depot cannot teleport stock")

	_check(pack.drops.size() == 1 and pack.drops.front().get("uncredited", false), "Cold load retains exactly one field bundle")
	var ground_drop: Node3D = pack.drops.front().node
	_place(_leader, ground_drop.global_position)
	await _steps(3)
	_check(pack.recover(_state,_leader) and pack.drops.is_empty() and pack.material_load() == total_before, "Cold dropped bundle is recovered once")
	_check(not pack.recover(_state,_leader), "Recovery cannot repeat")
	_check(_state.save_game(), "Native campaign slot prepared for separate cold title Continue")
	# Start another genuinely fresh valley campaign for the first Campfire.
	if not await _start(false):
		return
	pack = _state.chieftain_inventory
	var initial_wood := _stock("wood")
	var initial_stone := _stock("stone")
	_check(not _state.factions[0].is_founded and pack.nearby_depot(_state) == null, "Fresh opening has no depot before founding")
	_pc.set_first_person(false)
	_pc.enter_build_mode("CAMPFIRE")
	await _steps(4)
	var origin: Vector3 = _state.valley_layout.camp_position(0)
	var spot := Vector3.INF
	for distance in [40.0,60.0,80.0,100.0]:
		for n in 16:
			var angle:=TAU*float(n)/16.0
			var at:Vector3 = _state.ground_for_overhaul(origin+Vector3(cos(angle),0,sin(angle))*distance)
			_pc._blueprint_ghost.global_position=at
			if _pc.blueprint_placement_message().is_empty():
				spot=at
				break
		if spot.is_finite():
			break
	if not _check(spot.is_finite(),"Native placement validator finds a safe first camp"):
		return
	_place(_leader,spot+Vector3.RIGHT*3)
	_pc._blueprint_ghost.global_position=spot
	_pc._try_place_blueprint()
	await _steps(5)
	_check(_state.factions[0].is_founded and _state.has_building(0,"CAMPFIRE",true),"Native first Campfire builds without preexisting storage")
	_check(_stock("wood")==initial_wood-8 and _stock("stone")==initial_stone-6,"Starter treasury pays exact first Campfire once")
	_check(pack.nearby_depot(_state)!=null,"New campfire becomes a real physical depot")
