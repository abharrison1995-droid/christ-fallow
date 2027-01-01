extends "res://scripts/tools/verify_earthroot_broken_haul.gd"
## Native F2 mid-carry save; isolate locomotion to let actual hostile AI contact carrier.
func _pause_on_loaded()->void:
	state.set_manual_pause(true)

func _run()->void:
	out=_arg("--out-dir","")
	var source:=_arg("--source-save","")
	if not _check(Harness.isolated_user_data() and source.contains("earthrootrecoverable_02boarmid") and FileAccess.file_exists(source),"Actual isolated native raw boar source"):quit(1);return
	state=root.get_node("GameState")
	state.set_meta("household_review_enabled",true);state.set_meta("earthroot_review_owners",[0,7,8])
	if not _check(not FileAccess.file_exists(state.CAMPAIGN_SAVE_PATH) and DirAccess.copy_absolute(source,ProjectSettings.globalize_path(state.CAMPAIGN_SAVE_PATH))==OK,"Fresh native campaign slot"):quit(1);return
	state.campaign_loaded.connect(_pause_on_loaded,CONNECT_ONE_SHOT)
	var title:Node=load("res://scenes/ui/title_screen.tscn").instantiate();root.add_child(title)
	await _steps(10);title._start.grab_focus();_key(KEY_ENTER);await _steps(30);title._continue.grab_focus();_key(KEY_ENTER)
	if not _check(await Harness.wait_for_launch(self,title),"Actual native title Continue"):quit(1);return
	for i in 1800:
		await process_frame
		if state.game_active and state.valley_nav!=null and state.valley_nav.is_ready() and not state.is_pipeline_warmup_pending():break
	if not _check(state.game_active and state.valley_nav.is_ready(),"Native world and nav ready"):quit(1);return
	state.day_length_seconds=36000.0;state.bandit_grace_remaining=10000.0
	for fid in state.faction_controllers:
		if int(fid)!=0:state.faction_controllers[fid].set_process(false)
	state.time_of_day=10.0;state.current_phase=state.get_schedule_phase(10.0)
	if not _check(state.has_meta("earthroot_hunt_review"),"Actual native raw claim restored"):quit(1);return
	hunt=state.get_meta("earthroot_hunt_review");hunt.auto_mode=false
	if not _check(hunt.rows.size()==1,"Exactly one original native raw claim"):quit(1);return
	var row:Dictionary=hunt.rows.values()[0]
	var group:Array=row.party.duplicate()
	if not _check(row.type=="BOAR" and row.phase in ["pickup","carried"] and int(row.required)==2,"Original raw pair not yet arrived"):quit(1);return
	var all:Array=state.get_faction_units(0,true).map(func(u):return int(u.unit_id))
	var extras:Array=hunt._units(0,all).filter(func(u):return int(u.unit_id) not in group)
	if not _check(not extras.is_empty(),"Real local reserve resident"):quit(1);return
	reserve_worker=extras[0]
	for u in extras:_check(state.assign_colony_role(u,GameData.Role.FORAGER),"Native role controls isolate available replacement")
	state.set_manual_pause(false)
	for i in 900:
		await physics_frame
		if row.phase=="carried":break
	if not _check(row.phase=="carried","Native restored pair physically picks up raw cargo"):quit(1);return
	_setup_view()
	await _test_raw_interruption()
	for i in 9000:
		await physics_frame
		if row.phase=="delivered":break
		if failures>0 and row.phase=="pickup":break
	var deposits:Array=hunt.events.filter(func(e):return e.kind=="deposited")
	_check(row.phase=="delivered" and deposits.size()==1 and deposits[0].payload==deposits[0].credited,"Actual same raw cargo processed/credited once")
	_check(hunt.ledger.claim_deposit(row.id,row.site,row.owner).is_empty(),"Duplicate payout rejected")
	var f:=FileAccess.open(out.path_join("broken-melee-results.json"),FileAccess.WRITE)
	if f!=null:f.store_string(JSON.stringify({"checks":checks,"failures":failures,"observations":f3_data,"events":hunt.events},"\t"))
	print("EARTHROOT BROKEN HAUL CONTROLLED MELEE checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)
