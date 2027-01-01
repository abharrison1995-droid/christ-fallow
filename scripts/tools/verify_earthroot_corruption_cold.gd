extends "res://scripts/tools/verify_earthroot_corruption_review.gd"
## Cold title Continue after the all-tier visual test's real save.
## Generic settlement corruption is not saved or inferred from ordinary ownership.
var loaded:Dictionary={}
func _sample()->void:
	for fid in OWNERS:
		loaded[fid]={"site":state.settlement_registry.site_for_faction(fid),"people":state.get_faction_units(fid,true).map(func(u):return u.serialize()),"buildings":state.get_faction_buildings(fid,"",true).map(func(b):return b.serialize())}
func _run()->void:
	out=_arg("--out-dir","")
	var source:=_arg("--source-save","")
	if not _check(Harness.isolated_user_data() and "--earthroot-corruption-review" in OS.get_cmdline_user_args() and source.contains("earthrootcorrupt_05final") and FileAccess.file_exists(source),"Generated all-tier restored native save only"):quit(1);return
	var raw:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(source))
	state=root.get_node("GameState")
	state.set_meta("household_review_enabled",true);state.set_meta("earthroot_review_owners",[0,7,8])
	if not _check(not FileAccess.file_exists(state.CAMPAIGN_SAVE_PATH) and DirAccess.copy_absolute(source,ProjectSettings.globalize_path(state.CAMPAIGN_SAVE_PATH))==OK,"Cold isolated saved restoration state"):quit(1);return
	state.campaign_loaded.connect(_sample,CONNECT_ONE_SHOT)
	var title:Node=load("res://scenes/ui/title_screen.tscn").instantiate();root.add_child(title)
	await _steps(10);title._start.grab_focus();_key(KEY_ENTER);await _steps(30);title._continue.grab_focus();_key(KEY_ENTER)
	if not _check(await Harness.wait_for_launch(self,title),"Actual title Continue"):quit(1);return
	for i in 1800:
		await process_frame
		if state.game_active and state.valley_nav!=null and state.valley_nav.is_ready() and not state.is_pipeline_warmup_pending():break
	if not _check(state.game_active and state.valley_nav.is_ready() and loaded.size()==3,"Real loaded signal with three sites"):quit(1);return
	state.day_length_seconds=36000.0;state.bandit_grace_remaining=10000.0
	for fid in state.faction_controllers:
		if int(fid)!=0:state.faction_controllers[fid].set_process(false)
	_setup_view()
	for i in OWNERS.size():
		var fid:int=OWNERS[i]
		var snapshot:Dictionary=loaded[fid]
		var sid:String=snapshot.site
		_check(raw.settlement_registry.sites.has(sid) and int(raw.settlement_registry.sites[sid].owner_faction_id)==fid,TIERS[i]+" saved site/owner unchanged")
		var old:Array=raw.units.filter(func(u):return int(u.faction_id)==fid)
		var exact:bool=old.size()==snapshot.people.size()
		for unit in old:
			var found:Array=snapshot.people.filter(func(u):return int(u.unit_id)==int(unit.unit_id) and str(u.unit_name)==str(unit.unit_name) and int(u.lineage)==int(unit.lineage) and int(u.bed_slot_index)==int(unit.bed_slot_index) and int(u.appearance_seed)==int(unit.appearance_seed) and str(u.outfit_kit)==str(unit.outfit_kit) and _vec3(u.home_hut_pos).distance_to(_vec3(unit.home_hut_pos))<0.05)
			if found.size()!=1:exact=false
		_check(exact,TIERS[i]+" exact residents and bed slots on load")
		var bs:Array=raw.buildings.filter(func(b):return int(b.faction_id)==fid and bool(b.is_constructed) and not bool(b.get("is_destroyed",false)))
		var positions:bool=bs.size()==snapshot.buildings.size()
		for b in bs:
			var found:Array=snapshot.buildings.filter(func(n):return str(n.building_type)==str(b.building_type) and _vec3(n.pos).distance_to(_vec3(b.pos))<0.05)
			if found.size()!=1:positions=false
		_check(positions,TIERS[i]+" all constructed types and positions retained")
		_check(state.get_faction_buildings(fid,"",true).all(func(b):return not b.has_node("ReviewCorruptionStandard")),TIERS[i]+" normal visuals, no saved review ornament")
		await _frame_site(fid,TIERS[i]+" | Cold Continue normal","cold-%d"%i)
	print("EARTHROOT CORRUPTION COLD checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)
func _vec3(value:Variant)->Vector3:
	if value is Vector3:return value
	if value is Array and value.size()==3:return Vector3(float(value[0]),float(value[1]),float(value[2]))
	if value is Dictionary:return Vector3(float(value.get("x",0)),float(value.get("y",0)),float(value.get("z",0)))
	return Vector3.INF
