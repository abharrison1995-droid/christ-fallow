extends "res://scripts/tools/verify_earthroot_husbandry_review.gd"
const FoodStock=preload("res://scripts/tools/food_stock_review.gd")
var observed:Array=[]
func _pause_loaded_lean()->void:
	state.set_manual_pause(true)
func _run()->void:
	out=_arg("--out-dir","")
	var source:=_arg("--source-save","")
	if not _check(Harness.isolated_user_data() and "--earthroot-lean-days-review" in OS.get_cmdline_user_args() and (source.contains("earthroothunt_food") or source.contains("earthrootlean_")) and FileAccess.file_exists(source),"Opt-in actual generated native preparation source"):quit(1);return
	var raw:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(source))
	state=root.get_node("GameState")
	state.set_meta("household_review_enabled",true);state.set_meta("earthroot_review_owners",[0,7,8])
	if not _check(not FileAccess.file_exists(state.CAMPAIGN_SAVE_PATH) and DirAccess.copy_absolute(source,ProjectSettings.globalize_path(state.CAMPAIGN_SAVE_PATH))==OK,"Fresh isolated native campaign slot"):quit(1);return
	state.campaign_loaded.connect(_pause_loaded_lean,CONNECT_ONE_SHOT)
	var title:Node=load("res://scenes/ui/title_screen.tscn").instantiate();root.add_child(title)
	await _steps(10);title._start.grab_focus();_key(KEY_ENTER);await _steps(30);title._continue.grab_focus();_key(KEY_ENTER)
	if not _check(await Harness.wait_for_launch(self,title),"Actual title Continue"):quit(1);return
	for i in 1800:
		await process_frame
		if state.game_active and state.valley_nav!=null and state.valley_nav.is_ready() and not state.is_pipeline_warmup_pending():break
	if not _check(state.game_active and state.valley_nav.is_ready() and state.has_meta("earthroot_hunt_review"),"Native world and original raw claim ready"):quit(1);return
	hunt=state.get_meta("earthroot_hunt_review");hunt.auto_mode=false
	state.day_length_seconds=36000.0;state.bandit_grace_remaining=10000.0
	for fid in state.faction_controllers:
		if int(fid)!=0:state.faction_controllers[fid].set_process(false)
	state.time_of_day=10.0;state.current_phase=state.get_schedule_phase(10.0)
	var resume:=_arg("--lean-cold","")
	if not resume.is_empty():
		state.set_manual_pause(false)
		await _resume_saved_hunt(raw,resume)
		quit(0 if failures==0 else 1);return
	_setup_view()
	await _lean_days()
	var f:=FileAccess.open(out.path_join("lean-results.json"),FileAccess.WRITE)
	if f!=null:f.store_string(JSON.stringify({"checks":checks,"failures":failures,"observed":observed,"events":hunt.events,"herd":herd.events if herd!=null else []},"\t"))
	print("EARTHROOT LEAN DAYS checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)
func _stage_lean_food(amount:float)->bool:
	var current:float=state.factions[0].resources.food
	if current>amount:return state.spend_resources(0,{"food":current-amount})
	if current<amount:state.add_resource(0,"food",amount-current,"QA_FIXTURE")
	return is_equal_approx(float(state.factions[0].resources.food),amount)
func _midnight()->Array:
	var day:int=state.day_count
	state.time_of_day=23.99;state.day_length_seconds=30.0
	for i in 180:
		await physics_frame
		if state.day_count>day:break
	state.day_length_seconds=36000.0
	var r:Array=hunt.events.filter(func(e):return e.kind=="native_ration" and int(e.owner)==0 and int(e.day)==day)
	_check(state.day_count==day+1 and r.size()==1,"Actual native midnight one ration event")
	if not r.is_empty():_check(is_equal_approx(float(r[0].before)-float(r[0].after),float(r[0].paid)),"Actual native exact paid Food deduction")
	return r

func _lean_days()->void:
	if not _check(hunt.rows.size()==1,"Exact one original existing raw meal claim"):state.set_manual_pause(false);return
	var row:Dictionary=hunt.rows.values()[0]
	var original:Dictionary=hunt.ledger.inspect_claim(row.id,row.site,row.owner)
	if not _check(row.phase=="station" and original.state=="station","Native original station claim not spendable"):state.set_manual_pause(false);return
	var due:float=state.get_daily_food_cost(0)
	_check(_stage_lean_food(due*1.5),"Controlled native stock is below two days, above one")
	var prior:Dictionary=FoodStock.snapshot(state,0)
	_check(prior.valid and int(prior.band)==2 and hunt.prioritize_pending_provision(0),"Unique native credited stock band and actual pending work priority")
	var camp:Vector3=state.factions[0].camp_position
	var slot:=_dry_slot(camp,4.6,[20.0,25.0,30.0])
	if not _check(slot.is_finite(),"Actual native secondary fixture pen ground"):state.set_manual_pause(false);return
	pen=state.faction_controllers[0].spawn_building("ANIMAL_PEN",slot,0.0,true)
	herd=HerdReview.new();herd.setup(state,hunt,pen);herd.species="DEER";state.set_meta("earthroot_husbandry_review",herd)
	for x in [-.6,.6]:
		var a:Node=state.world_node._spawn_animal("BOAR",state.ground_for_overhaul(pen.global_position+Vector3(x,0,0)))
		a.domesticate(0,pen.global_position)
	var wild_at:=_dry_slot(pen.global_position,1.1,[9.0,12.0,15.0])
	var wild:Node=state.world_node._spawn_animal("DEER",wild_at) if wild_at.is_finite() else null
	# Fund exactly above F1 reserve, below two real days.
	_check(_stage_lean_food(maxf(due*1.5,Farm.TAME_COST+herd._reserve_food()+1.0)),"Native stock staged above capture reserve but below two-day stock")
	_check(herd.can_fund_tame() and is_instance_valid(wild) and herd._can_select(wild) and hunt.prioritize_pending_provision(0),"Actual otherwise-affordable eligible capture while lean pending meal")
	herd.capture_enabled=true;herd._try_select()
	_check(not is_instance_valid(herd.target),"Actual optional capture deferred in favor of pending meal")
	herd.capture_enabled=false
	var before:int=herd.events.size()
	pen._feed_and_breed()
	_check(herd.events.slice(before).any(func(e):return e.kind=="lean_optional_breed_deferred") and pen.get_herd().size()==2,"Native optional birth deferred while mandatory feeding runs")
	_check(_stage_lean_food(due*.6),"Controlled actual reserve below one day")
	_check(FoodStock.snapshot(state,0).band==1 and hunt.prioritize_pending_provision(0),"Native low stock excludes pending meal")
	state.set_manual_pause(false)
	var shown:=false
	for i in 3600:
		await physics_frame
		if is_instance_valid(row.get("lean_strips")) and row.lean_strips.visible and row.phase=="station" and float(row.get("cook_time",0.0))<3.0:shown=true;break
	_check(shown,"Actual temporary drying presentation only during native prep")
	if shown:
		await _capture_hunt(row.position,"LEAN DAYS | Actual native prep, temporary strips","lean-prep")
		await _capture_hunt(row.lean_strips.global_position,"LEAN DAYS | Temporary visual strips, no preservation credit","lean-prep-close")
	state.time_of_day=18.3 # Native process enters dusk phase
	for i in 30:
		await process_frame
		if state.current_phase==GameData.SchedulePhase.DUSK_HEARTH:break
	_check(state.current_phase==GameData.SchedulePhase.DUSK_HEARTH,"Actual native dusk transition observed before sampling")
	var partial:float=float(row.get("cook_time",0.0))
	for i in 150:await physics_frame
	_check(row.phase=="station" and is_equal_approx(float(row.get("cook_time",0.0)),partial),"Native dusk interrupts unfinished preparation")
	_check(not is_instance_valid(row.get("lean_strips")) or not row.lean_strips.visible,"Temporary strips hidden while native work interrupted")
	_check(not hunt.events.any(func(e):return e.kind=="native_ration"),"No additional dusk meal charge before midnight")
	var first:Array=await _midnight()
	_check(first.size()==1 and float(first[0].paid)<float(first[0].required),"Actual lean first ration shortfall before pending meal")
	_check(hunt.events.filter(func(e):return e.kind=="deposited").is_empty(),"Unfinished meal credited zero through first ration")
	observed.append({"first_ration":first,"stock":FoodStock.snapshot(state,0)})
	state.time_of_day=10.0 # Native process enters work phase
	for i in 12000:
		await physics_frame
		if row.phase=="delivered":break
	_check(row.phase=="delivered","Native work resumes next day and physical meal delivered")
	var deposits:Array=hunt.events.filter(func(e):return e.kind=="deposited")
	_check(deposits.size()==1 and deposits[0].payload==original.input and deposits[0].credited==original.input,"Exactly one original Food/Hide/Bone payload, no shelf-life bonus")
	_check(not hunt.prioritize_pending_provision(0),"Priority clears after terminal original meal")
	await _capture_hunt(row.position,"LEAN DAYS | Credited meal after next-day work","lean-delivered")
	state.time_of_day=18.3 # Native process enters dusk phase
	for i in 120:await physics_frame
	var second:Array=await _midnight()
	observed.append({"second_ration":second,"stock":FoodStock.snapshot(state,0),"original":original.input})
	_check(state.save_game(),"Native two-day terminal save")
