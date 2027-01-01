extends "res://scripts/tools/verify_earthroot_husbandry_review.gd"
## F4 explicit pen preference and healthy surplus; actual native timed births/maturity.
var observed:Array=[]
const SaveRules=preload("res://scripts/core/campaign_save.gd")
var loaded_food:float=-1.0
var loaded_clock:float=-1.0
var loaded_preference:String=""
var loaded_herd:Array=[]

func _loaded_mixed()->void:
	var pens:Array=state.get_faction_buildings(0,"ANIMAL_PEN",true)
	if pens.size()!=1:return
	var actual:Node3D=pens[0]
	loaded_clock=float(actual._pen_clock);loaded_preference=str(actual.review_preferred_breed_species);loaded_food=float(state.factions[0].resources.food)
	loaded_herd=actual.get_herd().map(func(a):return {"id":int(a.livestock_id),"type":str(a.animal_type),"maturity":float(a.maturity_remaining),"feeds":int(a.training_feeds)})

func _run()->void:
	out=_arg("--out-dir","")
	var source:=_arg("--source-save","")
	if not _check(Harness.isolated_user_data() and ("--earthroot-mixed-herd-review" in OS.get_cmdline_user_args() or "--mixed-off-cold" in OS.get_cmdline_user_args()) and (source.contains("earthrootnet_01") or source.contains("earthrootmixed_") or source.contains("earthrootsafecapture_") or source.contains("earthrootprovisions_")) and FileAccess.file_exists(source),"Opt-in generated mixed herd source only"):quit(1);return
	var raw:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(source))
	state=root.get_node("GameState")
	state.set_meta("household_review_enabled",true);state.set_meta("earthroot_review_owners",[0,7,8])
	if not _check(not FileAccess.file_exists(state.CAMPAIGN_SAVE_PATH) and DirAccess.copy_absolute(source,ProjectSettings.globalize_path(state.CAMPAIGN_SAVE_PATH))==OK,"Fresh isolated native campaign slot"):quit(1);return
	state.campaign_loaded.connect(_loaded_mixed,CONNECT_ONE_SHOT)
	var title:Node=load("res://scenes/ui/title_screen.tscn").instantiate();root.add_child(title)
	await _steps(10);title._start.grab_focus();_key(KEY_ENTER);await _steps(30);title._continue.grab_focus();_key(KEY_ENTER)
	if not _check(await Harness.wait_for_launch(self,title),"Actual title Continue"):quit(1);return
	for i in 1800:
		await process_frame
		if state.game_active and state.valley_nav!=null and state.valley_nav.is_ready() and not state.is_pipeline_warmup_pending():break
	if not _check(state.game_active and state.valley_nav.is_ready(),"Native world/nav ready"):quit(1);return
	state.day_length_seconds=36000.0;state.bandit_grace_remaining=10000.0
	for fid in state.faction_controllers:
		if int(fid)!=0:state.faction_controllers[fid].set_process(false)
	state.time_of_day=10.0;state.current_phase=state.get_schedule_phase(10.0)
	hunt=state.get_meta("earthroot_hunt_review") if state.has_meta("earthroot_hunt_review") else Hunt.new()
	hunt.setup(state);hunt.auto_mode=false;state.set_meta("earthroot_hunt_review",hunt)
	_setup_view()
	if "--mixed-cold" in OS.get_cmdline_user_args() or "--mixed-off-cold" in OS.get_cmdline_user_args():
		await _cold_mixed(raw)
	else:
		await _fresh_mixed()
	var f:=FileAccess.open(out.path_join("mixed-results.json"),FileAccess.WRITE)
	if f!=null:f.store_string(JSON.stringify({"checks":checks,"failures":failures,"observed":observed,"events":herd.events if herd!=null else [],"hunt":hunt.events},"\t"))
	print("EARTHROOT MIXED HERDS checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)

func _staged_adult(kind:String,offset:Vector3)->Node:
	var a:Node=state.world_node._spawn_animal(kind,state.ground_for_overhaul(pen.global_position+offset))
	if is_instance_valid(a):a.domesticate(0,pen.global_position)
	return a

func _fresh_mixed()->void:
	var camp:Vector3=state.factions[0].camp_position
	var slot:=_dry_slot(camp,4.6,[20.0,25.0,30.0,35.0])
	if not _check(slot.is_finite(),"Actual dry native pen fixture"):return
	pen=state.faction_controllers[0].spawn_building("ANIMAL_PEN",slot,0.0,true)
	if not _check(is_instance_valid(pen) and pen.is_constructed and pen.get_herd().is_empty(),"Actual native empty constructed pen"):return
	herd=HerdReview.new();herd.setup(state,hunt,pen);state.set_meta("earthroot_husbandry_review",herd)
	state.set_manual_pause(true)
	var boar:Node=_staged_adult("BOAR",Vector3(-.8,0,0))
	var deer:Node=_staged_adult("DEER",Vector3(.8,0,0))
	if not _check(is_instance_valid(boar) and is_instance_valid(deer) and pen.get_herd().size()==2,"Staged native domestication: one boar and one deer, true owner/pen IDs"):state.set_manual_pause(false);return
	herd.preferred_breed_species="DEER"
	var begin:int=herd.events.size()
	pen._feed_and_breed()
	_check(pen.get_herd().size()==2 and not herd.events.slice(begin).any(func(e):return e.get("cost_kind","")=="breed_and_pair_feed"),"Native same-species rules reject cross-species singles")
	var singles:Dictionary=herd.surplus_preview()
	_check(int(singles.DEER.selected)==0 and int(singles.BOAR.selected)==0,"Mixed singles provide neither eligible surplus")
	_check(state.save_game(out.path_join("mixed-singles.save")),"Native pen-clock/preference snapshot before next capture")
	observed.append({"singles":singles})
	state.set_manual_pause(false)
	herd.species="DEER";herd_species="DEER"
	await _capture_one(3)
	if not _check(pen.get_herd().filter(func(a):return a.animal_type=="DEER").size()==2,"Actual mixed capture grows deer while original boar retained"):return
	state.set_manual_pause(true)
	var second_boar:Node=_staged_adult("BOAR",Vector3(0,0,-.85))
	_check(is_instance_valid(second_boar) and pen.get_herd().size()==4,"Actual two native adults per species, second boar staged")
	herd.preferred_breed_species="DEER"
	_check(state.save_game(out.path_join("mixed-before-birth.save")),"Native preferred pen saved before scheduled birth")
	var first:int=herd.events.size()
	state.set_manual_pause(false)
	Engine.time_scale=4.0
	var births:Array=[]
	for i in 18000:
		await physics_frame
		births=herd.events.slice(first).filter(func(e):return e.kind=="native_birth")
		if not births.is_empty():break
	Engine.time_scale=1.0
	if not _check(not births.is_empty() and births[0].new[0].type=="DEER","Actual paid scheduled birth honors deer preference"):return
	herd.preferred_breed_species="BOAR"
	_check(state.save_game(out.path_join("mixed-juvenile.save")),"Actual native mixed juvenile save and boar preference")
	Engine.time_scale=4.0
	for i in 18000:
		await physics_frame
		births=herd.events.slice(first).filter(func(e):return e.kind=="native_birth")
		if births.size()>=2:break
	Engine.time_scale=1.0
	if not _check(births.size()>=2 and births[1].new[0].type=="BOAR","Actual second scheduled paid birth honors changed boar preference"):return
	_check(pen.get_herd().size()==Farm.PEN_CAPACITY,"Actual native capacity filled, no extra artificial stock")
	var juveniles:Array=pen.get_herd().filter(func(a):return a.maturity_remaining>0.0).map(func(a):return int(a.livestock_id))
	_check(juveniles.size()==2 and not herd.request_harvest(),"Actual juvenile surplus rejected")
	await _capture_hunt(pen.global_position,"MIXED | Two genuine juvenile births, both species retained","mixed-juveniles")
	Engine.time_scale=4.0
	for i in 24000:
		await physics_frame
		if pen.get_herd().filter(func(a):return int(a.livestock_id) in juveniles and a.maturity_remaining<=0.0).size()==2:break
	Engine.time_scale=1.0
	if not _check(pen.get_herd().size()==6 and pen.get_herd().filter(func(a):return int(a.livestock_id) in juveniles and a.maturity_remaining<=0.0).size()==2,"Both native juveniles mature naturally and capacity stays six"):return
	herd.species="BOAR"
	var preview:Dictionary=herd.surplus_preview()
	var candidate:Node=herd.surplus_candidate()
	if not _check(is_instance_valid(candidate) and preview.BOAR.retain.size()==2 and preview.DEER.retain.size()==2,"Explicit stable surplus preview retains two healthy per species"):return
	var candidate_id:int=candidate.livestock_id
	var old_bond:int=candidate.bonded_rider_id
	candidate.bonded_rider_id=int(state.get_faction_leader(0).unit_id)
	_check(not is_instance_valid(herd.surplus_candidate()) and not herd.request_harvest(),"Staged bonded surplus protected through native request")
	candidate.bonded_rider_id=old_bond
	var old_rider:int=candidate.rider_unit_id
	candidate.rider_unit_id=int(state.get_faction_leader(0).unit_id)
	_check(not is_instance_valid(herd.surplus_candidate()) and not herd.request_harvest(),"Staged ridden surplus protected")
	candidate.rider_unit_id=old_rider
	observed.append({"births":births,"surplus_preview":preview,"selected_id":candidate_id})
	await _capture_hunt(pen.global_position,"MIXED | Boar surplus "+str(candidate_id)+"; retain 2 per species","mixed-preview")
	if not _check(herd.request_harvest(),"Exact native surplus preview admitted by existing harvest path"):return
	for i in 18000:
		await physics_frame
		if not hunt.rows.is_empty() and hunt.rows.values()[0].phase=="delivered":break
	var deposits:Array=hunt.events.filter(func(e):return e.kind=="deposited")
	var selected:Array=hunt.events.filter(func(e):return e.kind=="pen_harvest_selected")
	_check(selected.size()==1 and int(selected[0].livestock)==candidate_id,"Actual preview ID matches native slaughter")
	_check(deposits.size()==1 and deposits[0].payload==deposits[0].credited and hunt.events.any(func(e):return e.kind=="native_pen_finish"),"Native exact one surplus payload delivered")
	_check(pen.get_herd().filter(func(a):return a.animal_type=="BOAR").size()==2 and pen.get_herd().filter(func(a):return a.animal_type=="DEER").size()==3,"Other species and two native breeding stock retained")
	_check(state.save_game(),"Actual native mixed terminal save")
	await _capture_hunt(pen.global_position,"MIXED | Two retained boars and three deer","mixed-retained")

func _cold_mixed(raw:Dictionary)->void:
	var buildings:Array=raw.buildings.filter(func(b):return b.building_type=="ANIMAL_PEN" and int(b.faction_id)==0)
	if not _check(buildings.size()==1 and loaded_clock>=0.0,"Actual saved native pen restored"):return
	var bp:Dictionary=buildings[0]
	_check(absf(loaded_clock-float(bp.get("pen_clock",0.0)))<.1 and loaded_preference==str(bp.get("review_preferred_breed_species","")),"Native exact saved pen clock and breeding preference")
	_check(is_equal_approx(loaded_food,float(raw.factions["0"].resources.food)),"Exact credited native Food at native load")
	if "--mixed-invalid-preference" in OS.get_cmdline_user_args():
		var bad:Dictionary=bp.duplicate(true);bad.review_preferred_breed_species="INVALID_SPECIES"
		_check(not SaveRules._unpack_farm_building(bad,false),"Native preference validator rejects unsupported species")
		bad=bp.duplicate(true);bad.review_preferred_breed_species=42
		_check(not SaveRules._unpack_farm_building(bad,false),"Native preference validator rejects non-string")
		bad=bp.duplicate(true);bad.faction_id=7
		_check(not SaveRules._unpack_farm_building(bad,false),"Native preference validator rejects nonpilot owner")
		bad=bp.duplicate(true);bad.building_type="STORAGE_PIT"
		_check(not SaveRules._unpack_farm_building(bad,false),"Native preference validator rejects nonpen")
	if "--mixed-off-cold" in OS.get_cmdline_user_args():
		_check(not "--earthroot-mixed-herd-review" in OS.get_cmdline_user_args() and not state.has_meta("earthroot_husbandry_review"),"Saved optional preference dormant with new flag off")
	var expected:Array=raw.wildlife.filter(func(a):return int(a.get("owner_faction",-1))==0 and int(a.get("livestock_id",0))>0)
	_check(expected.size()==loaded_herd.size(),"Actual mixed herd size retained")
	for a in expected:
		var actual:Array=loaded_herd.filter(func(b):return int(b.id)==int(a.livestock_id))
		_check(actual.size()==1 and actual[0].type==a.animal_type and absf(float(actual[0].maturity)-float(a.get("maturity_remaining",0.0)))<.1 and int(actual[0].feeds)==int(a.get("training_feeds",0)),"Exact native livestock identity/species/maturity/feeds retained")
	observed.append({"clock":loaded_clock,"preference":loaded_preference,"herd":loaded_herd})
