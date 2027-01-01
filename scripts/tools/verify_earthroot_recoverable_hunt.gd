extends "res://scripts/tools/verify_earthroot_hunt_review.gd"
## F2 isolated route/daylight selection, then inherited real native hunt/payout.
var chosen_point:=Vector3.INF
var chosen_kind:="DEER"
var observed:Array=[]
var precontact_saved:=false

func _run()->void:
	out=_arg("--out-dir","")
	var source:=_arg("--source-save","")
	if not _check(Harness.isolated_user_data() and "--earthroot-recoverable-hunt-review" in OS.get_cmdline_user_args() and (source.contains("earthrootnet_01") or source.contains("earthrootrecoverable_") or source.contains("earthrootbrokenhaul_")) and FileAccess.file_exists(source),"Opt-in generated Earthroot hunt source"):quit(1);return
	state=root.get_node("GameState")
	state.set_meta("household_review_enabled",true);state.set_meta("earthroot_review_owners",[0,7,8])
	if not _check(not FileAccess.file_exists(state.CAMPAIGN_SAVE_PATH) and DirAccess.copy_absolute(source,ProjectSettings.globalize_path(state.CAMPAIGN_SAVE_PATH))==OK,"Fresh native campaign slot"):quit(1);return
	var title:Node=load("res://scenes/ui/title_screen.tscn").instantiate();root.add_child(title)
	await _steps(10);title._start.grab_focus();_key(KEY_ENTER);await _steps(30);title._continue.grab_focus();_key(KEY_ENTER)
	if not _check(await Harness.wait_for_launch(self,title),"Actual native title Continue"):quit(1);return
	for i in 1800:
		await process_frame
		if state.game_active and state.valley_nav!=null and state.valley_nav.is_ready() and not state.is_pipeline_warmup_pending():break
	if not _check(state.game_active and state.get_overhaul_navigation()!=null and state.get_overhaul_navigation().is_ready(),"Actual overhaul navigation ready"):quit(1);return
	state.day_length_seconds=36000.0;state.bandit_grace_remaining=10000.0
	for fid in state.faction_controllers:
		if int(fid)!=0:state.faction_controllers[fid].set_process(false)
	state.time_of_day=10.0;state.current_phase=state.get_schedule_phase(10.0)
	var cold:=_arg("--recoverable-cold","")
	if not cold.is_empty():
		var raw:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(source))
		if cold=="pre":
			await _cold_pre(raw)
		else:
			await _resume_saved_hunt(raw,cold)
		quit(0 if failures==0 else 1);return
	hunt=Hunt.new();hunt.setup(state);hunt.auto_mode=false;state.set_meta("earthroot_hunt_review",hunt)
	var all:Array=state.get_faction_units(0,true).map(func(u):return int(u.unit_id))
	var workers:Array=[]
	for i in 1200:
		await physics_frame
		workers=hunt._units(0,all)
		if workers.size()>=2:break
	if not _check(workers.size()>=2,"Actual two eligible workers available"):quit(1);return
	state.set_manual_pause(true)
	var ids:Array=workers.map(func(u):return int(u.unit_id))
	var camp:Vector3=state.factions[0].camp_position
	var first:Array=[ids[0]]
	var pair:Array=ids.slice(0,2)
	var deer_slot:=_slot(camp,"DEER",first,1,true)
	var boar_slot:=_slot(camp,"BOAR",pair,2,true)
	var blocked_slot:=_slot(camp,"DEER",first,1,false)
	_check(deer_slot.is_finite(),"Conservative actual one-hunter outward/return ground route")
	_check(boar_slot.is_finite(),"Conservative actual two-hunter outward/lateral laden return route")
	_check(blocked_slot.is_finite(),"Actual mapped blocked direct leg, not fabricated obstacle")
	if not deer_slot.is_finite() or not boar_slot.is_finite() or not blocked_slot.is_finite():state.set_manual_pause(false);quit(1);return
	var boar:Node=state.world_node._spawn_animal("BOAR",boar_slot)
	var blocked:Node=state.world_node._spawn_animal("DEER",blocked_slot)
	_check(is_instance_valid(boar) and is_instance_valid(blocked),"Native unowned subjects at actual ground")
	var bp:Dictionary=hunt._direct_hunt_plan(0,boar,pair,2)
	_check(str(bp.why).is_empty(),"Two real workers can qualify native boar route")
	_check(not hunt.select_prey(0,boar,first,1) and not boar.has_meta("review_hunt_source_token"),"One carrier cannot reserve heavy boar")
	_check(not hunt.select_prey(0,blocked,first,1) and not blocked.has_meta("review_hunt_source_token"),"Mapped blocked route never reserves prey")
	var dplan:Dictionary=hunt._hunt_plan_at(0,"DEER",deer_slot,first,1)
	state.time_of_day=17.999;state.current_phase=state.get_schedule_phase(state.time_of_day)
	var late:Dictionary=hunt._hunt_plan_at(0,"DEER",deer_slot,first,1)
	_check(str(dplan.why).is_empty() and late.why=="daylight","Same actual clear route rejected when daylight insufficient")
	state.time_of_day=10.0;state.current_phase=state.get_schedule_phase(10.0)
	observed.append({"boar":bp,"deer":dplan,"late":late,"blocked":hunt._direct_hunt_plan(0,blocked,first,1)})
	if "--recoverable-negatives" in OS.get_cmdline_user_args():
		await _native_negative_checks(camp,deer_slot,first)
		var nf:=FileAccess.open(out.path_join("recoverable-negative-results.json"),FileAccess.WRITE)
		if nf!=null:nf.store_string(JSON.stringify({"checks":checks,"failures":failures,"observed":observed,"events":hunt.events},"\t"))
		print("EARTHROOT RECOVERABLE NEGATIVES checks=",checks," failures=",failures)
		quit(0 if failures==0 else 1);return
	if "--recoverable-boar" in OS.get_cmdline_user_args():
		chosen_kind="BOAR";chosen_point=boar_slot
		state.set_manual_pause(false)
		_setup_view()
		await _hunt_case("BOAR",pair,2)
		_check(hunt.events.any(func(e):return e.kind=="recoverable_route" and e.type=="BOAR"),"Actual boar reservation used mapped two-handler return")
	else:
		# Native role changes for controlled single-hunter test only.
		for i in range(1,workers.size()):
			_check(state.assign_colony_role(workers[i],GameData.Role.FORAGER),"Fixture uses native assignment for remaining worker")
		_check(hunt._units(0,all).size()==1,"Exactly one actual eligible hunter after native reassignment")
		chosen_point=deer_slot
		state.set_manual_pause(false)
		_setup_view()
		await _hunt_case("DEER",first,1)
		_check(hunt.events.any(func(e):return e.kind=="recoverable_rejected" and e.type=="BOAR" and e.plan.why=="insufficient_hands"),"Native auto-selection explicitly bypassed heavy boar")
		_check(hunt.events.any(func(e):return e.kind=="recoverable_route" and e.type=="DEER"),"Native route-qualified deer selected")
	if failures==0 and "--hunt-stop-mid" not in OS.get_cmdline_user_args():
		_check(state.save_game(),"Native terminal hunt campaign save")
	var f:=FileAccess.open(out.path_join("recoverable-results.json"),FileAccess.WRITE)
	if f!=null:f.store_string(JSON.stringify({"checks":checks,"failures":failures,"observed":observed,"events":hunt.events,"results":results},"\t"))
	print("EARTHROOT RECOVERABLE HUNT checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)

func _slot(camp:Vector3,kind:String,ids:Array,required:int,clear:bool)->Vector3:
	for radius in [24.0,34.0,44.0,50.0,18.0]:
		for i in 32:
			var at:Vector3=state.ground_for_overhaul(camp+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/32.0)*radius)
			if not at.is_finite() or not state.world_node.footprint_obstruction(at,1.6).is_empty():continue
			var plan:Dictionary=hunt._hunt_plan_at(0,kind,at,ids,required)
			if clear and str(plan.why).is_empty():return at
			if not clear and str(plan.why) in ["outward_route","laden_return_route"]:return at
	return Vector3.INF

func _prey_ground(camp:Vector3,kind:String)->Vector3:
	return chosen_point if chosen_point.is_finite() and kind==chosen_kind else super._prey_ground(camp,kind)

func _capture_hunt(at:Vector3,label:String,name:String)->void:
	if name.ends_with("-selected") and not precontact_saved:
		precontact_saved=true
		_check(state.save_game(out.path_join("precontact.save")),"Native pre-contact selection saved")
	await super._capture_hunt(at,label,name)

func _cold_pre(raw:Dictionary)->void:
	if not _check(raw.has("earthroot_hunt_review") and state.has_meta("earthroot_hunt_review"),"Native cold precontact restored ledger envelope"):return
	hunt=state.get_meta("earthroot_hunt_review");hunt.auto_mode=false
	var packet:Dictionary=raw.earthroot_hunt_review
	_check(hunt.rows.is_empty() and hunt.selected.is_empty() and hunt.serial==int(packet.next_source),"Unclaimed transient prey reservation not replayed; serial retained")
	_check(is_equal_approx(float(raw.factions["0"].resources.food),float(state.factions[0].resources.food)),"Exact native Food retained before new hunt")
	hunt.auto_mode=true
	for i in 1800:
		await physics_frame
		if hunt.selected.has(0):break
	hunt.auto_mode=false
	_check(hunt.selected.has(0) and hunt.rows.is_empty() and hunt.serial>int(packet.next_source),"Native workers safely reselect a new unclaimed target after Continue")
	if hunt.selected.has(0):
		_setup_view()
		await _capture_hunt(hunt.selected[0].animal.global_position,"HUNT | New native selection after cold Continue","cold-reselected")
	var f:=FileAccess.open(out.path_join("recoverable-cold-results.json"),FileAccess.WRITE)
	if f!=null:f.store_string(JSON.stringify({"checks":checks,"failures":failures,"events":hunt.events,"ledger":hunt.ledger.to_json()},"\t"))
	print("EARTHROOT RECOVERABLE COLD PRE checks=",checks," failures=",failures)
func _native_negative_checks(camp:Vector3,at:Vector3,one:Array)->void:
	var animal:Node=state.world_node._spawn_animal("DEER",at)
	if not _check(is_instance_valid(animal) and animal.owner_faction<0,"Actual wild native negative fixture"):state.set_manual_pause(false);return
	animal.set_meta("review_capture_target",true)
	_check(not hunt.select_prey(0,animal,one,1) and not animal.has_meta("review_hunt_source_token"),"Staged existing capture reservation rejected")
	animal.remove_meta("review_capture_target")
	animal.set_meta("opening_foe",true)
	_check(not hunt.select_prey(0,animal,one,1) and not animal.has_meta("review_hunt_source_token"),"Staged scenario identity excluded")
	animal.remove_meta("opening_foe")
	var former:String=animal.regional_species
	animal.regional_species="review_negative_native"
	_check(not hunt.select_prey(0,animal,one,1) and not animal.has_meta("review_hunt_source_token"),"Staged regional identity excluded")
	animal.regional_species=former
	# Native ownership fixture only: actual built pen and native domesticate transition.
	var pen_at:=Vector3.INF
	for i in 32:
		var candidate:Vector3=state.ground_for_overhaul(camp+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/32.0)*50.0)
		if candidate.is_finite() and candidate.distance_to(at)>12.0 and state.world_node.footprint_obstruction(candidate,4.6).is_empty():
			pen_at=candidate;break
	if _check(pen_at.is_finite(),"Dry real owned pen fixture ground"):
		var owned_pen:Node3D=state.faction_controllers[0].spawn_building("ANIMAL_PEN",pen_at,0.0,true)
		var owned:Node=state.world_node._spawn_animal("DEER",state.ground_for_overhaul(pen_at+Vector3(1.0,0,1.0)))
		if _check(is_instance_valid(owned_pen) and is_instance_valid(owned),"Real native completed pen and deer fixture"):
			owned.domesticate(0,owned_pen.global_position)
			_check(owned.owner_faction==0 and owned in owned_pen.get_herd() and not hunt.select_prey(0,owned,one,1) and not owned.has_meta("review_hunt_source_token"),"Native owned penned deer excluded")
	if not _check(hunt.select_prey(0,animal,one,1),"Actual native acceptable prey selected for deliberate miss"):state.set_manual_pause(false);return
	_check(not hunt.select_prey(0,animal,one,1) and hunt.selected[0].animal==animal,"Duplicate active source rejected, original selection unchanged")
	var workers:Array=hunt._units(0,one)
	if not _check(workers.size()==1,"Genuine native selected hunter for missed arrow"):state.set_manual_pause(false);return
	var shooter:Node3D=workers[0]
	var away:Vector3=(shooter.global_position-animal.global_position).slide(Vector3.UP).normalized()
	var aim:Vector3=state.ground_for_overhaul(shooter.global_position+away*4.0)
	if not _check(aim.is_finite() and aim.distance_to(animal.global_position)>5.0,"Controlled native arrow aimed at ground away from prey"):state.set_manual_pause(false);return
	# Disable only concurrent player Hunter physics briefly, not native projectile
	# physics; direct real release at intentionally off-target ground.
	var paused_workers:Array=state.get_faction_units(0,true).filter(func(u):return u.role==GameData.Role.HUNTER and u.is_physics_processing())
	for u in paused_workers:u.set_physics_process(false)
	var pre:float=animal.hp
	var before:int=state.projectiles_container.get_child_count()
	var originals:Array=state.projectiles_container.get_children()
	state.set_manual_pause(false)
	shooter._fire_arrow_at(aim,float(shooter.ranged_attack_damage))
	var spawned:Array=state.projectiles_container.get_children().filter(func(proj):return not proj in originals)
	_check(spawned.size()==1 and state.projectiles_container.get_child_count()==before+1,"Actual native arrow instantiated for deliberate miss")
	var shot:Node=spawned[0] if spawned.size()==1 else null
	for i in 120:
		await physics_frame
		if not is_instance_valid(shot):break
	_check(not is_instance_valid(shot) and is_instance_valid(animal) and is_equal_approx(float(animal.hp),pre),"Actual native missed arrow resolved without changing target HP")
	_check(hunt.rows.is_empty() and not hunt.events.any(func(e):return e.kind=="native_finish" or e.kind=="native_death_claim"),"Miss does not create or pay cargo")
	for u in paused_workers:
		if is_instance_valid(u):u.set_physics_process(true)
	observed.append({"miss_hp":pre,"target_hp":animal.hp if is_instance_valid(animal) else -1.0,"native_aim":str(aim)})
