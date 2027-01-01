extends "res://scripts/tools/verify_earthroot_hunt_review.gd"
## Native capture -> pen -> genuine births/maturity -> surplus -> EN3, opt-in.
const HerdReview=preload("res://scripts/core/husbandry_review_coordinator.gd")
const Farm=preload("res://scripts/core/farming_rules.gd")
var herd:HerdReview
var pen:Node3D
var herd_species:String="BOAR"

func _run()->void:
	out=_arg("--out-dir","")
	herd_species=_arg("--herd-species","BOAR")
	var source:=_arg("--source-save","")
	if not _check(Harness.isolated_user_data() and "--earthroot-husbandry-review" in OS.get_cmdline_user_args() and "--earthroot-processing-review" in OS.get_cmdline_user_args() and source.is_absolute_path() and (source.contains("earthrootnet_01") or source.contains("earthroothunt_husbandry")) and FileAccess.file_exists(source),"Opt-in generated husbandry fixture only"):
		quit(1);return
	var raw:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(source))
	state=root.get_node("GameState")
	state.set_meta("household_review_enabled",true);state.set_meta("earthroot_review_owners",[0,7,8])
	if not _check(not FileAccess.file_exists(state.CAMPAIGN_SAVE_PATH) and DirAccess.copy_absolute(source,ProjectSettings.globalize_path(state.CAMPAIGN_SAVE_PATH))==OK,"Fresh isolated generated campaign save"):
		quit(1);return
	var title:Node=load("res://scenes/ui/title_screen.tscn").instantiate();root.add_child(title)
	await _steps(10);title._start.grab_focus();_key(KEY_ENTER);await _steps(30);title._continue.grab_focus();_key(KEY_ENTER)
	if not _check(await Harness.wait_for_launch(self,title),"Native title Continue for husbandry"):quit(1);return
	for i in 1800:
		await process_frame
		if state.game_active and state.valley_nav!=null and state.valley_nav.is_ready() and not state.is_pipeline_warmup_pending():break
	if not _check(state.game_active and state.valley_nav.is_ready(),"Native world and navigation ready"):quit(1);return
	state.time_of_day=10.0;state.current_phase=state.get_schedule_phase(10.0);state.day_length_seconds=36000.0;state.bandit_grace_remaining=10000.0
	for fid in state.faction_controllers:
		if int(fid)!=0:state.faction_controllers[fid].set_process(false)
	_setup_view()
	var resume:=_arg("--husbandry-resume","")
	if not resume.is_empty():
		await _cold_herd(raw,resume);quit(0 if failures==0 else 1);return
	var camp:Vector3=state.factions[0].camp_position
	var slot:=_dry_slot(camp,4.6,[27.0,32.0,38.0,43.0])
	if not _check(slot.is_finite(),"Clear dry actual pen fixture site"):quit(1);return
	pen=state.faction_controllers[0].spawn_building("ANIMAL_PEN",slot,0.0,true)
	if not _check(is_instance_valid(pen) and pen.is_constructed and pen.get_herd().is_empty(),"Native constructed owned test pen (fixture placement)"):quit(1);return
	hunt=Hunt.new();hunt.setup(state);hunt.auto_mode=false;state.set_meta("earthroot_hunt_review",hunt)
	herd=HerdReview.new();herd.setup(state,hunt,pen);herd.species=herd_species;state.set_meta("earthroot_husbandry_review",herd)
	await _capture_hunt(pen.global_position,"HERD | Actual pen and feed trough","pen-open")
	for count in (1 if "--husbandry-capture-only" in OS.get_cmdline_user_args() else 2):
		await _capture_one(count+1)
		if failures>0:break
	herd.capture_enabled=false
	if failures==0 and "--husbandry-capture-only" not in OS.get_cmdline_user_args():await _breed_and_harvest()
	Engine.time_scale=1.0
	var file:=FileAccess.open(out.path_join("husbandry-results.json"),FileAccess.WRITE)
	if file!=null:file.store_string(JSON.stringify({"checks":checks,"failures":failures,"events":herd.events,"hunt":hunt.events,"herd":herd.herd_snapshot(),"ledger":hunt.ledger.to_json()},"\t"))
	print("EARTHROOT HUSBANDRY checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)

func _dry_slot(origin:Vector3,radius:float,rings:Array)->Vector3:
	for r in rings:
		for i in 24:
			var angle:=TAU*float(i)/24.0
			var at:Vector3=state.ground_for_overhaul(origin+Vector3(cos(angle),0,sin(angle))*float(r))
			if not at.is_finite() or not state.world_node.footprint_obstruction(at,radius).is_empty() or state.valley_nav.is_cell_blocked(state.valley_nav.world_to_cell(at)):continue
			return at
	return Vector3.INF

func _capture_one(number:int)->void:
	herd.capture_enabled=false
	for tick in 150:await physics_frame
	var spawn:=_dry_slot(pen.global_position,1.1,[9.0,12.0,16.0])
	if not _check(spawn.is_finite(),"Clear native wild %s %d fixture"%[herd_species,number]):return
	var animal:Node=state.world_node._spawn_animal(herd_species,spawn)
	if not _check(is_instance_valid(animal) and animal.owner_faction<0 and animal.hp>0,"Real unowned healthy %s %d"%[herd_species,number]):return
	var first:int=herd.events.size()
	herd.capture_enabled=true
	var seen:=false
	var attempts:=0
	var replacement_wildlife:=0
	var counted_losses:=0
	var next_replacement:=-1
	for tick in (6500 if "--husbandry-capture-only" in OS.get_cmdline_user_args() else 14000):
		await physics_frame
		if is_instance_valid(herd.target) and not seen:
			seen=true;await _capture_hunt(herd.target.global_position,"HERD | Native hunter selects "+herd_species,"capture-%d-approach"%number)
		var new_events:Array=herd.events.slice(first).filter(func(e):return e.kind=="native_tame")
		if new_events.size()>attempts:
			attempts=new_events.size()
			if is_instance_valid(herd.target):
				await _capture_hunt(herd.target.global_position,"HERD | Actual native taming offer","capture-%d-offer"%number)
		if herd.events.slice(first).any(func(e):return e.kind=="pen_arrival"):break
		var losses:int=herd.events.slice(first).filter(func(e):return e.kind in ["capture_lost","handler_lost","wrong_pen"]).size()
		if losses>counted_losses:
			counted_losses=losses;next_replacement=tick+240
		# QA supplies another healthy wild candidate only after a genuine loss.
		# No forced native tame roll, despawn or alteration to the rejected animal.
		if next_replacement>=0 and tick>=next_replacement and not is_instance_valid(herd.target) and replacement_wildlife<(2 if "--husbandry-capture-only" in OS.get_cmdline_user_args() else 4):
			var new_at:=_dry_slot(pen.global_position,1.1,[12.0+replacement_wildlife*2.0,18.0,22.0])
			if new_at.is_finite():
				var new_animal:Node=state.world_node._spawn_animal(herd_species,new_at)
				if is_instance_valid(new_animal):
					replacement_wildlife+=1;print("HERD FIXTURE new healthy wild candidate after actual loss ",replacement_wildlife," at ",new_at)
			next_replacement=-1
		if tick%600==0:print("HERD DIAGNOSTIC tick=",tick," target=",str(herd.target.global_position) if is_instance_valid(herd.target) else "none"," handler=",herd.handler_id," herd=",herd.herd_snapshot().size())
	herd.capture_enabled=false
	var actual:Array=herd.events.slice(first).filter(func(e):return e.kind=="native_tame")
	var arrivals:Array=herd.events.slice(first).filter(func(e):return e.kind=="pen_arrival")
	_check(actual.any(func(e):return e.success and e.owner==0 and e.id>0 and is_equal_approx(float(e.paid),Farm.TAME_COST)),"Native NPC paid and tamed %s %d"%[herd_species,number])
	_check(not actual.is_empty() and actual.all(func(e):return is_equal_approx(float(e.paid),Farm.TAME_COST)),"Every actual tame roll charged existing cost exactly once")
	_check(arrivals.size()==1 and actual.any(func(e):return e.success and e.id==arrivals[0].id and e.assigned_pen==str(pen.global_position)) and pen.get_herd().any(func(a):return int(a.livestock_id)==int(arrivals[0].id) and a.pen_position.is_equal_approx(pen.global_position)),"Native exact tamed ID actually walked into its assigned pen %d"%number)
	_check(pen.get_herd().size()>=number,"Actual herd grows through capture, no ownership injection")
	await _capture_hunt(pen.global_position,"HERD | "+herd_species+" arrives in owned pen","capture-%d-arrived"%number)

func _breed_and_harvest()->void:
	if not _check(pen.get_herd().size()>=2 and pen.get_herd().all(func(a):return a.owner_faction==0 and a.livestock_id>0),"Two actual native tamed adults with stable IDs"):return
	# Only QA clock speed increases for waiting, not HP/owner/maturity or costs.
	Engine.time_scale=4.0
	var birth:Dictionary={}
	for tick in 18000:
		await physics_frame
		var births:Array=herd.events.filter(func(e):return e.kind=="native_birth")
		if not births.is_empty():birth=births[0];break
		if tick%1200==0:print("HERD BIRTH WAIT tick=",tick," penclock=",pen._pen_clock," herd=",herd.herd_snapshot().size())
	Engine.time_scale=1.0
	if not _check(not birth.is_empty() and birth.new.size()>=1,"Native pen produced a real juvenile after feeding"):return
	var child_id:int=int(birth.new[0].id)
	var child:Node=null
	for a in pen.get_herd():
		if int(a.livestock_id)==child_id:child=a;break
	_check(is_instance_valid(child) and child.maturity_remaining>0.0 and child.owner_faction==0,"Actual same-owner juvenile with native maturity timer")
	var costs:Array=herd.events.filter(func(e):return e.kind=="native_pen_cost")
	var feed_costs:Array=costs.filter(func(e):return e.cost_kind=="feed")
	var breed_costs:Array=costs.filter(func(e):return e.cost_kind=="breed_and_pair_feed")
	_check(not feed_costs.is_empty() and feed_costs.all(func(e):return is_equal_approx(float(e.amount),Farm.FEED_COST)) and not breed_costs.is_empty() and float(breed_costs[0].amount)>=Farm.BREED_COST,"Exact native feed and breed/pair debit events observed")
	await _capture_hunt(pen.global_position,"HERD | Natural juvenile and adults","native-birth")
	_check(state.save_game("user://husbandry-young.json"),"Native juvenile campaign snapshot")
	# Observe native maturation under accelerated fixture clock.
	Engine.time_scale=4.0
	for tick in 24000:
		await physics_frame
		if is_instance_valid(child) and child.maturity_remaining<=0.0:break
		if tick%1200==0:print("HERD MATURITY WAIT tick=",tick," child=",child.maturity_remaining if is_instance_valid(child) else -1," herd=",herd.herd_snapshot().size())
	Engine.time_scale=1.0
	if not _check(is_instance_valid(child) and child.maturity_remaining<=0.0 and child.livestock_id==child_id,"Native juvenile gained maturity without direct mutation"):return
	_check(pen.get_herd().size()<=Farm.PEN_CAPACITY+HerdReview.Perks.get_pen_extra_capacity(state.factions[0]),"Native pen capacity preserved")
	await _capture_hunt(pen.global_position,"HERD | Mature herd at feeding trough","native-maturity")
	herd.auto_harvest=true
	var carrier_capture:=false
	var prep_capture:=false
	var bundle_capture:=false
	for tick in 18000:
		await physics_frame
		if not hunt.rows.is_empty():
			var row:Dictionary=hunt.rows.values()[0]
			if row.phase=="carried" and not carrier_capture:
				carrier_capture=true;await _capture_hunt(row.prop.global_position,"HERD | Surplus animal carried to hearth","harvest-carried-close")
			if row.phase=="station" and float(row.get("cook_time",0.0))>1.0 and not prep_capture:
				prep_capture=true;await _capture_hunt(row.prop.global_position,"HERD | Native surplus prepared","harvest-prep-close")
			if row.phase=="ready" and row.get("ready_held",false) and not bundle_capture:
				bundle_capture=true;await _capture_hunt(row.prop.global_position,"HERD | Prepared herd supplies delivered","harvest-bundle-close")
			if row.phase=="delivered":break
		if tick%1200==0:print("HERD HARVEST WAIT tick=",tick," herd=",herd.herd_snapshot().size()," rows=",hunt.rows.size())
	herd.auto_harvest=false
	var native:Array=herd.events.filter(func(e):return e.kind=="native_harvest")
	_check(native.size()==1 and native[0].herd.filter(func(a):return a.type==herd_species and a.maturity<=0.0 and a.bonded==0 and a.rider==0).size()>=2,"Native surplus harvest retained at least two eligible adults of same species")
	_check(hunt.events.filter(func(e):return e.kind=="native_pen_finish").size()==1,"One exact native pen death delegated into food ledger")
	var deferred:Array=hunt.events.filter(func(e):return e.kind=="native_deferred")
	_check(deferred.size()==1 and deferred[0].delta=={"food":0.0,"hide":0.0,"bone":0.0},"No immediate duplicate slaughter yield")
	var deposited:Array=hunt.events.filter(func(e):return e.kind=="deposited")
	_check(deposited.size()==1 and deposited[0].payload==deposited[0].credited and hunt.events.any(func(e):return e.kind=="cooked"),"Real pen surplus processed and credited once to storage")
	_check(carrier_capture and prep_capture and bundle_capture,"Actual render phases sampled for herd-to-food route")
	await _capture_hunt(pen.global_position,"HERD | Retained breeding stock","herd-after-harvest")
	_check(state.save_game(),"Native terminal campaign save with remaining herd")

func _cold_herd(raw:Dictionary,mode:String)->void:
	var pens:Array=state.get_faction_buildings(0,"ANIMAL_PEN",true)
	if not _check(not pens.is_empty(),"Native pen restored after cold Continue"):return
	pen=pens[0]
	var original:Array=raw.wildlife.filter(func(a):
		var saved_pos:Variant=a.get("pen_position",[])
		return int(a.get("owner_faction",-1))==0 and int(a.get("livestock_id",0))>0 and a.animal_type in ["DEER","BOAR"] and saved_pos is Array and saved_pos.size()==3 and Vector3(float(saved_pos[0]),float(saved_pos[1]),float(saved_pos[2])).distance_to(pen.global_position)<.02)
	var actual:Array=pen.get_herd()
	_check(original.size()==actual.size() and not original.is_empty(),"Exact native owned herd count on cold Continue")
	for saved in original:
		var match_live:Array=actual.filter(func(a):return int(a.livestock_id)==int(saved.livestock_id))
		_check(match_live.size()==1 and match_live[0].owner_faction==0 and match_live[0].pen_position.is_equal_approx(pen.global_position) and match_live[0].animal_type==saved.animal_type and float(match_live[0].maturity_remaining)<=float(saved.maturity_remaining)+.02,"Native livestock %d ID, pen, owner, species, maturity retained"%int(saved.livestock_id))
	if mode in ["young","negative"]:_check(actual.any(func(a):return a.maturity_remaining>0.0),"Cold juvenile remains immature")
	if mode=="terminal":
		_check(state.has_meta("earthroot_hunt_review"),"Terminal pen food claim restored")
		if state.has_meta("earthroot_hunt_review"):
			hunt=state.get_meta("earthroot_hunt_review")
			_check(hunt.rows.size()==1,"Exact one terminal pen food claim restored")
			var last_claims:Array=JSON.parse_string(raw.earthroot_hunt_review.ledger).claims
			for row in hunt.rows.values():
				var c:Dictionary=hunt.ledger.inspect_claim(row.id,row.site,row.owner)
				_check(last_claims.size()==1 and c.source==last_claims[0].source and c.input==last_claims[0].input and c.delivered==last_claims[0].delivered and c.faction==0 and row.phase=="delivered" and hunt.ledger.claim_deposit(row.id,row.site,row.owner).is_empty(),"Exact terminal native pen yield retained and cannot be duplicated")
			await _steps(180)
			_check(not hunt.events.any(func(e):return e.kind=="deposited"),"No new credit after cold terminal herd save")
	await _capture_hunt(pen.global_position,"HERD | Native cold Continue","cold-herd-close")
	if is_instance_valid(review_camera):
		review_camera.global_position=pen.global_position+Vector3(4,7,4);review_camera.look_at(pen.global_position+Vector3.UP*.7)
		review_caption.text="HERD | Native persisted pen, overhead"
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(out.path_join("cold-herd-overhead.jpg"),.92)
	if mode=="negative":await _negative_gates()
	print("EARTHROOT HUSBANDRY CONTINUE checks=",checks," failures=",failures)


## Explicitly staged negative fixtures only, starting from the real juvenile
## save. Nothing saved/published as a positive natural lifecycle outcome.
func _negative_gates()->void:
	var stock:Dictionary=state.factions[0].resources
	var before:Dictionary=stock.duplicate(true)
	var members:Array=pen.get_herd()
	_check(members.size()==3 and members.filter(func(a):return a.maturity_remaining<=0.0).size()==2,"Staged negative uses actual two adults plus juvenile")
	_check(not pen.harvest_surplus_livestock() and pen.get_herd().size()==members.size() and stock==before,"Native young third animal cannot be harvested")
	var feed_counts:Array=members.map(func(a):return int(a.training_feeds))
	stock.food=0.0
	# Synchronous actual native pen method exercised under insufficient-stock setup.
	pen._feed_and_breed()
	_check(pen.get_herd().size()==members.size() and members.map(func(a):return int(a.training_feeds))==feed_counts and float(stock.food)==0.0,"Native empty-food pen neither breeds nor trains")
	var hunter:Node=null
	for u in state.get_faction_units(0,true):
		if u.role==GameData.Role.HUNTER and not u.is_wounded:hunter=u;break
	if not _check(is_instance_valid(hunter),"Real hunter for staged native denial"):return
	var point:Vector3=state.ground_for_overhaul(hunter.global_position+Vector3(2,0,0))
	var wild:Node=state.world_node._spawn_animal("BOAR",point)
	_check(is_instance_valid(wild) and wild.global_position.distance_to(hunter.global_position)<4.2,"Unowned native test boar within native interaction range")
	_check(not wild.attempt_tame(hunter) and wild.owner_faction<0 and float(stock.food)==0.0,"Native no-food tame denied without ownership or payment")
	stock.food=before.food
	var cap:int=Farm.PEN_CAPACITY+HerdReview.Perks.get_pen_extra_capacity(state.factions[0])
	# Test-only fill to native capacity with synthetic juvenile records. Never
	# treat this as positive reproduction or write a save containing it.
	var staged:Array=[]
	while pen.get_herd().size()<cap:
		var a:Node=state.world_node._spawn_animal("BOAR",pen.global_position+Vector3(.6,0,.6))
		a.domesticate(0,pen.global_position,Farm.MATURITY_TIME);staged.append(a)
	var funds:float=stock.food
	_check(pen.get_herd().size()==cap and not wild.attempt_tame(hunter) and wild.owner_faction<0 and is_equal_approx(float(stock.food),funds),"Native full pen rejects tame without debit")
	if not staged.is_empty():
		var third:Node=staged[0];third.maturity_remaining=0.0
		third.bonded_rider_id=hunter.unit_id
		_check(not pen.harvest_surplus_livestock(),"Staged bonded third adult protected from native surplus harvest")
		third.bonded_rider_id=0;third.rider_unit_id=hunter.unit_id
		_check(not pen.harvest_surplus_livestock(),"Staged ridden third adult protected from native surplus harvest")
		third.rider_unit_id=0
		if state.has_meta("earthroot_hunt_review"):
			hunt=state.get_meta("earthroot_hunt_review")
			var young:Node=members.filter(func(a):return a.maturity_remaining>0.0)[0]
			_check(not hunt.register_pen_harvest(young,pen) and not hunt.register_pen_harvest(wild,pen),"Review pen claim rejects young and unowned wild animals")
			_check(hunt.rows.is_empty(),"Staged negative creates no carcass or credit claim")
	_check(stock.hide==before.hide and stock.bone==before.bone,"No native harvest material on denied negative cases")
	print("HERD NEGATIVE staged assertions complete; do not save fixture")
