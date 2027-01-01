extends "res://scripts/tools/verify_earthroot_hunt_review.gd"
## Real three-site saved fixture, presentation-only quality and restoration test.
const Art = preload("res://scripts/tools/settlement_corruption_art.gd")
const OWNERS := [8,7,0]
const TIERS := ["Tribal camp","Town","Capital"]

func _run() -> void:
	out = _arg("--out-dir","")
	var source := _arg("--source-save","")
	if not _check(Harness.isolated_user_data() and "--earthroot-corruption-review" in OS.get_cmdline_user_args() and source.is_absolute_path() and (source.contains("earthrootnet_01") or source.contains("earthrootcorrupt_")) and FileAccess.file_exists(source),"Opt-in generated review save only"):
		quit(1);return
	state = root.get_node("GameState")
	state.set_meta("household_review_enabled",true)
	state.set_meta("earthroot_review_owners",[0,7,8])
	if not _check(not FileAccess.file_exists(state.CAMPAIGN_SAVE_PATH) and DirAccess.copy_absolute(source,ProjectSettings.globalize_path(state.CAMPAIGN_SAVE_PATH))==OK,"Fresh isolated save"):
		quit(1);return
	var title:Node = load("res://scenes/ui/title_screen.tscn").instantiate()
	root.add_child(title)
	await _steps(10)
	title._start.grab_focus();_key(KEY_ENTER)
	await _steps(30)
	title._continue.grab_focus();_key(KEY_ENTER)
	if not _check(await Harness.wait_for_launch(self,title),"Native title Continue"):
		quit(1);return
	for i in 1800:
		await process_frame
		if state.game_active and state.valley_nav!=null and state.valley_nav.is_ready() and not state.is_pipeline_warmup_pending():break
	if not _check(state.game_active and state.valley_nav.is_ready(),"Native terrain/nav ready"):
		quit(1);return
	state.day_length_seconds=36000.0;state.bandit_grace_remaining=10000.0
	for fid in state.faction_controllers:
		if int(fid)!=0: state.faction_controllers[fid].set_process(false)
	_setup_view()
	var art := Art.new()
	var record := {}
	for index in OWNERS.size():
		var fid:int = OWNERS[index]
		var tier:String = TIERS[index]
		var b:Array = state.get_faction_buildings(fid,"",true)
		var baseline := _signature(fid)
		var other_fid:int = OWNERS[(index+1)%OWNERS.size()]
		var other_baseline := _signature(other_fid)
		_check(not b.is_empty() and not baseline.sid.is_empty(),tier+" real native site")
		var samples := []
		for cycle in [0,1]:
			state.time_of_day=12.0 if cycle==0 else 18.2
			state.current_phase=state.get_schedule_phase(state.time_of_day)
			state.time_changed.emit(state.time_of_day,state.day_count,state.current_phase)
			var prefix := "%d-%d-"%[index,cycle]
			await _frame_site(fid,tier+" | Normal",prefix+"normal")
			for stage in [Art.TAINTED,Art.POSSESSED]:
				var count := art.apply(b,stage,tier)
				_check(count>0 and art.ornaments.size()>0,tier+" material and shape cues "+str(stage))
				var after := _signature(fid)
				_check(after.geometry==baseline.geometry and after.id==baseline.id and after.sid==baseline.sid,tier+" native geometry/identity unchanged")
				_check(_signature(other_fid)==other_baseline,tier+" adjacent settlement untouched")
				_check(after.material!=baseline.material,tier+" visible isolated material changed")
				_check(art.palette_cache.size() <= count,tier+" bounded shared palette copies")
				samples.append({"cycle":cycle,"state":stage,"material_overrides":count,"material_copies":art.palette_cache.size(),"ornaments":art.ornaments.size()})
				await _frame_site(fid,tier+(" | Tainted" if stage==1 else " | Possessed"),prefix+("tainted" if stage==1 else "possessed"))
			art.restore()
			_check(art.saved.is_empty() and art.ornaments.is_empty() and art.palette_cache.is_empty() and _signature(fid)==baseline,tier+" exact visual restoration "+str(cycle))
			await _frame_site(fid,tier+" | Restored (visual test)",prefix+"restored")
		record[tier]=samples
		if "--tribal-only" in OS.get_cmdline_user_args(): break
	_check(state.save_game(),"Native save after presentation restoration")
	var file:=FileAccess.open(out.path_join("corruption-results.json"),FileAccess.WRITE)
	if file!=null:file.store_string(JSON.stringify({"checks":checks,"failures":failures,"tiers":record,"scope":"Visual selector only; native general corruption authority unavailable on pinned base."},"\t"))
	print("EARTHROOT CORRUPTION checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)

func _signature(fid:int)->Dictionary:
	var geometry:=[];var material:=[];var ids:=[]
	for b in state.get_faction_buildings(fid,"",true):
		geometry.append([b.get_instance_id(),b.global_transform,b.physics_reach,b.collision_layer,b.collision_mask,b._col_shape.shape.get_instance_id() if is_instance_valid(b._col_shape) and b._col_shape.shape!=null else 0])
		_materials(b._visual_root,material)
	for u in state.get_faction_units(fid,true):ids.append([u.unit_id,u.unit_name,u.lineage,u.faction_id])
	ids.sort_custom(func(a,b):return int(a[0])<int(b[0]))
	return {"geometry":geometry,"material":material,"id":ids,"sid":state.settlement_registry.site_for_faction(fid)}

func _materials(node:Node, result:Array)->void:
	if not is_instance_valid(node):return
	if node is MeshInstance3D:
		var m:=node as MeshInstance3D
		var o:=m.material_override
		result.append([m.get_instance_id(),o.get_instance_id() if o!=null else 0])
		if m.mesh!=null:
			for i in m.mesh.get_surface_count():
				var a:=m.get_active_material(i)
				result.append([i,a.get_instance_id() if a!=null else 0])
	for child in node.get_children():_materials(child,result)

func _frame_site(fid:int,label:String,name:String)->void:
	if not is_instance_valid(review_camera):return
	var at:Vector3=state.factions[fid].camp_position
	var distance:=47.0 if fid==0 else 28.0 if fid==7 else 19.0
	review_camera.global_position=at+Vector3(distance,distance*.8,distance*1.1)
	review_camera.look_at(at+Vector3.UP*.8)
	review_caption.text=label
	for i in 75:
		await process_frame
		if i%15==0 and is_instance_valid(state.world_node._terrain):state.world_node._terrain.stream(at,at)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join(name+".jpg"),.93)
	# Matched gameplay-scale view of the hearth and its removable standard.
	review_camera.global_position=at+Vector3(5.4,3.5,6.2)
	review_camera.look_at(at+Vector3.UP*.8)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join(name+"-close.jpg"),.94)
