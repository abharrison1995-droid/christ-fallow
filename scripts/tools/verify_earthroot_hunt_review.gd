extends "res://scripts/tools/verify_household_homes.gd"
## Real selected hunter arrows -> native kill -> physical cargo, opt-in only.
const Hunt=preload("res://scripts/core/hunt_review_coordinator.gd")
const Design2=preload("res://scripts/tools/capital_layout.gd")
var hunt:Hunt
var results:Array=[]
var review_camera:Camera3D
var review_caption:Label

func _run()->void:
	out=_arg("--out-dir","")
	var source:=_arg("--source-save","")
	if not _check(Harness.isolated_user_data() and "--earthroot-hunt-review" in OS.get_cmdline_user_args() and source.is_absolute_path() and (source.contains("earthrootnet_01") or source.contains("earthroothunt_")) and FileAccess.file_exists(source),"Opt-in generated hunt fixture only"):
		quit(1);return
	var resume_mode:=_arg("--hunt-resume","")
	var raw_source:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(source))
	state=root.get_node("GameState")
	state.set_meta("household_review_enabled",true)
	state.set_meta("earthroot_review_owners",[0,7,8])
	if not _check(not FileAccess.file_exists(state.CAMPAIGN_SAVE_PATH) and DirAccess.copy_absolute(source,ProjectSettings.globalize_path(state.CAMPAIGN_SAVE_PATH))==OK,"Fresh isolated generated settlement save"):
		quit(1);return
	var title:Node=load("res://scenes/ui/title_screen.tscn").instantiate();root.add_child(title)
	await _steps(10);title._start.grab_focus();_key(KEY_ENTER);await _steps(30);title._continue.grab_focus();_key(KEY_ENTER)
	if not _check(await Harness.wait_for_launch(self,title),"Native title Continue launches actual hunt setting"):
		quit(1);return
	for i in 1800:
		await process_frame
		if state.game_active and state.valley_nav!=null and state.valley_nav.is_ready() and not state.is_pipeline_warmup_pending():break
	if not _check(state.game_active and state.valley_nav.is_ready(),"Native game and nav ready"):
		quit(1);return
	state.time_of_day=10.0;state.current_phase=state.get_schedule_phase(10.0);state.day_length_seconds=36000.0;state.bandit_grace_remaining=10000.0
	for fid in state.faction_controllers:
		if int(fid)!=0:state.faction_controllers[fid].set_process(false)
	if not resume_mode.is_empty():
		await _resume_saved_hunt(raw_source,resume_mode)
		quit(0 if failures==0 else 1);return
	hunt=Hunt.new();hunt.setup(state);hunt.auto_mode=false;state.set_meta("earthroot_hunt_review",hunt)
	var owners:Array=state.get_faction_units(0,true).filter(func(u):return u.role==GameData.Role.HUNTER and not u.is_child and not u.is_leader and not u.is_wounded)
	owners.sort_custom(func(a,b):return int(a.unit_id)<int(b.unit_id))
	if not _check(owners.size()>=2,"Two real native hunters available"):
		quit(1);return
	var group:Array=[int(owners[0].unit_id),int(owners[1].unit_id)]
	# Let native existing cargo delivery finish; no artificial deletion or fake payload.
	for tick in 1200:
		await physics_frame
		if owners[0]._carry_amount<=0.0 and owners[1]._carry_amount<=0.0:break
	if not _check(owners[0]._carry_amount<=0.0 and owners[1]._carry_amount<=0.0,"Selected native hunters have emptied old loads"):
		quit(1);return
	_setup_view()
	var wanted:=_arg("--hunt-kind","")
	for animal_type in (["DEER","BOAR"] if wanted.is_empty() else [wanted]):
		await _hunt_case(animal_type,group,1 if animal_type=="DEER" else 2)
		if failures>0 or "--hunt-stop-mid" in OS.get_cmdline_user_args() or not _arg("--hunt-save-phase","").is_empty():break
	if failures==0 and "--hunt-food-cycle" in OS.get_cmdline_user_args():await _food_cycle()
	var file:=FileAccess.open(out.path_join("hunt-results.json"),FileAccess.WRITE)
	if file!=null:file.store_string(JSON.stringify({"checks":checks,"failures":failures,"results":results,"events":hunt.events,"ledger":hunt.ledger.to_json()},"\t"))
	print("EARTHROOT HUNT checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)

func _setup_view()->void:
	if DisplayServer.get_name()=="headless":return
	var parent:=Node3D.new();root.add_child(parent);review_camera=Camera3D.new();parent.add_child(review_camera);review_camera.make_current();review_camera.fov=55.0
	if is_instance_valid(state.hud_controller):state.hud_controller.hide()
	var layer:=CanvasLayer.new();parent.add_child(layer);layer.layer=30;review_caption=Label.new();layer.add_child(review_caption);review_caption.position=Vector2(15,11);review_caption.add_theme_font_size_override("font_size",24)

func _capture_hunt(at:Vector3,label:String,name:String)->void:
	if not is_instance_valid(review_camera):return
	review_camera.global_position=at+(Vector3(3,2.2,3.4) if name.ends_with("-close") else Vector3(9,7,10));review_camera.look_at(at+Vector3.UP*.7);review_caption.text=label
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join(name+".jpg"),.92)

func _prey_ground(camp:Vector3,kind:String)->Vector3:
	for radius in ([46.0,50.0,42.0,36.0] if kind=="BOAR" else [23.0,28.0,32.0,18.0]):
		for i in 28:
			var angle:=TAU*float(i)/28.0
			var p:Vector3=state.ground_for_overhaul(camp+Vector3(cos(angle),0,sin(angle))*radius)
			if not p.is_finite() or not state.world_node.footprint_obstruction(p,2.0).is_empty():continue
			if state.valley_nav.is_cell_blocked(state.valley_nav.world_to_cell(p)):continue
			if kind=="BOAR" and state.get_faction_buildings(0,"",true).any(func(b):return b.global_position.distance_to(p)<10.0):continue
			return p
	return Vector3.INF

func rows_for_kind(kind:String)->Array:
	return hunt.rows.values().filter(func(row):return row.type==kind)

func _hunt_case(kind:String,group:Array,required:int)->void:
	var camp:Vector3=state.factions[0].camp_position
	var at:=_prey_ground(camp,kind)
	if not _check(at.is_finite(),kind+" clear native prey fixture ground"):return
	var animal:Node=state.world_node._spawn_animal(kind,at)
	if not _check(is_instance_valid(animal) and animal.hp>0 and animal.owner_faction<0,kind+" real healthy unowned native animal"):return
	if "--earthroot-hunt-auto" in OS.get_cmdline_user_args():
		hunt.auto_mode=true
		for tick in 1800:
			await physics_frame
			if hunt.selected.has(0):break
		hunt.auto_mode=false # qualification samples one native choice and route only
		if not _check(hunt.selected.has(0),"Native work ticks autonomously selected prey"):return
		var pick:Dictionary=hunt.selected[0]
		animal=pick.animal;kind=str(pick.type);required=int(pick.required);group=hunt.party[0].duplicate()
		_check(hunt.events.any(func(e):return e.kind=="auto_selection" and e.owner==0),"Native choice provenance")
	else:
		if not _check(hunt.select_prey(0,animal,group,required),kind+" native party reservation"):return
	var baseline_hp:float=animal.hp
	var actual_hit:=false
	var captured:Dictionary={}
	var first_event:int=hunt.events.size()
	await _capture_hunt(at,"HUNT | "+kind+" â€” native prey selected",kind+"-selected")
	for tick in 14400:
		await physics_frame
		if tick%600==0:
			var members:Array=state.get_faction_units(0,true).filter(func(u):return int(u.unit_id) in group).map(func(u):return {"id":u.unit_id,"hp":u.hp,"pos":str(u.global_position),"role":u.role,"activity":u._work_activity})
			print("HUNT DIAGNOSTIC ",kind," tick=",tick," prey=",str(animal.global_position) if is_instance_valid(animal) else "gone"," hp=",animal.hp if is_instance_valid(animal) else -1," members=",members)
		if is_instance_valid(animal) and animal.hp<baseline_hp and not actual_hit:
			actual_hit=true
			await _capture_hunt(animal.global_position,"HUNT | "+kind+" â€” native hit",kind+"-hit")
		if tick%30!=0:continue
		for id in hunt.rows.keys():
			var row:Dictionary=hunt.rows[id]
			if row.type!=kind:continue
			var phase:String=row.phase
			if not captured.has(phase):
				captured[phase]=true
				await _capture_hunt(row.position,"HUNT | "+kind+" â€” "+phase.to_upper(),kind+"-"+phase)
			if phase=="station" and float(row.get("cook_time",0.0))>1.0 and not captured.has("cooking_close"):
				captured.cooking_close=true
				await _capture_hunt(row.prop.global_position,"FOOD | Raw carcass at hearth, native work pose",kind+"-cooking-close")
			if phase=="station" and row.get("at_spit",false) and float(row.get("cook_time",0.0))>3.5 and not captured.has("spit_close"):
				captured.spit_close=true
				await _capture_hunt(row.spit_site.focus,"FOOD | Native worker at roasting spit",kind+"-spit-close")
			if phase=="station" and float(row.get("cook_time",0.0))>1.0 and "--hunt-interrupt-cook" in OS.get_cmdline_user_args() and not captured.has("interrupted_cook"):
				captured.interrupted_cook=true
				var partial:float=row.cook_time
				state.time_of_day=18.3;state.current_phase=state.get_schedule_phase(18.3)
				for pause_tick in 180:await physics_frame
				_check(row.phase=="station" and is_equal_approx(float(row.cook_time),partial),"Native dusk interruption stops actual preparation")
				state.time_of_day=10.0;state.current_phase=state.get_schedule_phase(10.0)
			if phase=="ready" and row.get("ready_held",false) and not captured.has("prepared_close"):
				captured.prepared_close=true
				await _capture_hunt(row.prop.global_position,"FOOD | Wrapped prepared supplies in transit",kind+"-prepared-close")
			if (phase=="station" and captured.has("cooking_close") or phase=="ready" and captured.has("prepared_close")) and _arg("--hunt-save-phase","")==phase:
				var pending:Dictionary=hunt.ledger.inspect_claim(row.id,row.site,row.owner)
				_check(pending.state==phase,"Actual "+phase+" cargo prior to save")
				_check(state.save_game(),"Native intermediate processing campaign save")
				var checked:Dictionary=state.read_campaign_save()
				_check(checked.has("data") and checked.data.has("earthroot_hunt_review"),"Native save accepts intermediate processing envelope")
				results.append({"kind":kind,"claim":pending,"captured":captured,"actual_hit":actual_hit})
				return
			if phase=="carried" and captured.get("carried_close",false)==false and tick>=int(captured.get("carry_tick",tick))+90:
				captured["carried_close"]=true
				await _capture_hunt(row.prop.global_position,"HUNT | "+kind+" - shared load close",kind+"-carried-close")
				if is_instance_valid(review_camera):
					var center:Vector3=row.prop.global_position
					var side:Vector3=row.prop.global_transform.basis.x.normalized()
					review_camera.global_position=center+side*4.0+Vector3.UP*2.5
					review_camera.look_at(center);review_caption.text="HUNT | "+kind+" - side view of carriers"
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_jpg(out.path_join(kind+"-carried-side.jpg"),.92)
			if phase=="carried" and not captured.has("carry_tick"):captured["carry_tick"]=tick
			if phase=="carried" and "--hunt-stop-mid" in OS.get_cmdline_user_args() and captured.has("carried_close"):
				var pending:Dictionary=hunt.ledger.inspect_claim(row.id,row.site,row.owner)
				_check(pending.state=="carried" and pending.carriers.size()==required,kind+" actual moving cargo prior to save")
				_check(state.save_game(),"Native mid-carry campaign save")
				var checked:Dictionary=state.read_campaign_save()
				_check(checked.has("data") and checked.data.has("earthroot_hunt_review"),"Native save accepts validated cargo envelope")
				results.append({"kind":kind,"claim":pending,"captured":captured,"actual_hit":actual_hit})
				return
			if phase=="delivered":break
		if captured.has("delivered"):break
		if not is_instance_valid(animal) and not hunt.selected.has(0) and rows_for_kind(kind).is_empty():break
	_check(actual_hit,kind+" actual native HP change from hunter combat")
	var rows:Array=rows_for_kind(kind)
	if not _check(rows.size()==1,kind+" one native death claim"):return
	var claim:Dictionary=hunt.ledger.inspect_claim(rows[0].id,rows[0].site,rows[0].owner)
	var finishes:Array=hunt.events.slice(first_event).filter(func(e):return e.kind=="native_finish")
	_check(finishes.size()==1 and not finishes[0].contributors.is_empty(),kind+" real selected party damage and actual native finish")
	_check(claim.required==required,kind+" correct shared carrier requirement")
	var deferred:Array=hunt.events.slice(first_event).filter(func(e):return e.kind=="native_deferred" and int(e.id)==int(rows[0].id))
	_check(deferred.size()==1 and deferred[0].delta=={"food":0.0,"hide":0.0,"bone":0.0},kind+" no native early material credit")
	_check(claim.state=="claimed",kind+" actual native party delivers to own storage")
	var matched:Array=hunt.events.slice(first_event).filter(func(e):return e.kind=="deposited" and int(e.id)==int(rows[0].id))
	_check(matched.size()==1 and matched[0].payload==matched[0].credited,kind+" material amounts credited exactly once")
	if hunt.processing_enabled():
		var phases:Array=hunt.events.slice(first_event).filter(func(e):return e.kind in ["raw_hearth","cook_started","raw_prepared","spit_started","cooked","prepared_picked_up","prepared_arrived","deposited"])
		var names:Array=phases.map(func(e):return str(e.kind))
		var cooked:Array=phases.filter(func(e):return e.kind=="cooked")
		_check(names.has("raw_hearth") and names.has("cook_started") and names.has("raw_prepared") and names.has("spit_started") and names.has("cooked") and names.has("prepared_picked_up") and names.has("prepared_arrived") and names.back()=="deposited",kind+" real hearth work and prepared cargo stages")
		_check(cooked.size()==1 and float(cooked[0].seconds)>=Hunt.COOK_SECONDS and cooked[0].output==claim.input,kind+" one timed identity preparation, all materials conserved")
		_check(names.find("raw_hearth")<names.find("cooked") and names.find("cooked")<names.find("prepared_arrived") and names.find("prepared_arrived")<names.find("deposited"),kind+" no store credit until after cooking and physical delivery")
		_check(captured.has("cooking_close") and captured.has("spit_close") and captured.has("prepared_close"),kind+" actual cooking and prepared carrying sampled")
		if "--hunt-interrupt-cook" in OS.get_cmdline_user_args():_check(hunt.events.any(func(e):return e.kind=="cook_reset"),"Interrupted cooking restarts rather than double-processing")
	_check(hunt.ledger.claim_deposit(rows[0].id,rows[0].site,rows[0].owner).is_empty(),kind+" repeat deposit rejected")
	results.append({"kind":kind,"claim":claim,"captured":captured,"actual_hit":actual_hit})


func _resume_saved_hunt(raw:Dictionary,mode:String)->void:
	if not _check(raw.has("earthroot_hunt_review") and state.has_meta("earthroot_hunt_review"),"Native cold Continue restored hunt coordinator"):return
	hunt=state.get_meta("earthroot_hunt_review")
	var packet:Dictionary=raw.earthroot_hunt_review
	var expected:Array=JSON.parse_string(packet.ledger).claims
	if not _check(expected.size()==1 and hunt.rows.size()==1,"Exact one original claim on cold Continue"):return
	var original:Dictionary=expected[0]
	var id:int=int(original.id)
	var row:Dictionary=hunt.rows[id]
	var actual:Dictionary=hunt.ledger.inspect_claim(id,row.site,row.owner)
	_check(hunt.serial==int(packet.next_source) and actual.source==original.source and actual.input==original.input and actual.required==int(original.required),"Original source serial, payload and required carrier count retained")
	_check(hunt.events.any(func(e):return e.kind=="cargo_restored"),"Actual restoration event recorded")
	_setup_view()
	if mode=="terminal":
		_check(original.state=="claimed" and actual.state=="claimed","Terminal claim retained on cold Continue")
		_check(hunt.ledger.claim_deposit(id,row.site,row.owner).is_empty(),"Cold terminal duplicate deposit rejected")
		await _steps(180)
		_check(not hunt.events.any(func(e):return e.kind=="deposited"),"No repeated native cargo payout after terminal Continue")
		if "--hunt-heal" in OS.get_cmdline_user_args():
			var injured:Array=state.get_faction_units(0,true).filter(func(u):return int(u.unit_id) in row.party and float(u.hp)<float(u.max_hp)-1.0)
			if _check(not injured.is_empty(),"Actual previous hunt injury survived save and Continue"):
				var patient:Node=injured[0]
				var before:float=patient.hp
				state.time_of_day=18.3;state.current_phase=state.get_schedule_phase(18.3)
				for tick in 5400:
					await physics_frame
					if not is_instance_valid(patient) or float(patient.hp)>before+0.5:break
				_check(is_instance_valid(patient) and float(patient.hp)>before+0.5 and patient._dusk_eaten_today==state.day_count,"Actual native dusk healing after hunt injury")
				if is_instance_valid(patient):
					print("HUNT HEAL before=",before," after=",patient.hp," max=",patient.max_hp)
					await _capture_hunt(patient.global_position,"HUNT | Injured hunter recovers at hearth","hunter-healed")
	else:
		_check(original.state in ["carried","station","ready"] and actual.state in ["acquired","carried","station","ready","claimed"],"Intermediate cargo restored without discarding material")
		for tick in 14400:
			await physics_frame
			if row.phase=="delivered":break
			if tick%600==0:print("COLD CARGO tick=",tick," phase=",row.phase," location=",row.position)
		_check(row.phase=="delivered","Restored physical cargo reaches own store")
		var deposits:Array=hunt.events.filter(func(e):return e.kind=="deposited" and int(e.id)==id)
		_check(deposits.size()==1 and deposits[0].payload==deposits[0].credited and deposits[0].payload==original.input,"Restored native cargo credited once and exact")
		_check(hunt.ledger.claim_deposit(id,row.site,row.owner).is_empty(),"Repeat credit rejected after restored delivery")
		if original.state=="station":_check(hunt.events.filter(func(e):return e.kind=="cooked").size()==1,"Cold station resumes cooking once")
		if original.state=="ready":_check(not hunt.events.any(func(e):return e.kind=="cooked"),"Cold ready cargo not cooked again")
		await _capture_hunt(row.position,"HUNT | Cold Continue delivered","cold-delivered")
		_check(state.save_game(),"Native terminal save after recovered cargo")
	var file:=FileAccess.open(out.path_join("hunt-results.json"),FileAccess.WRITE)
	if file!=null:file.store_string(JSON.stringify({"checks":checks,"failures":failures,"events":hunt.events,"ledger":hunt.ledger.to_json()},"\t"))
	print("EARTHROOT HUNT CONTINUE checks=",checks," failures=",failures)


func _food_cycle()->void:
	var capital:Vector3=state.factions[0].camp_position
	state.time_of_day=18.3;state.current_phase=state.get_schedule_phase(18.3)
	var meal:Node=null
	var original_day:int=state.day_count
	for tick in 5400:
		await physics_frame
		for actor in state.get_faction_units(0,true):
			if actor.relax_activity=="RELAX_EAT" and actor.global_position.distance_to(capital)<6.5 and actor._dusk_eaten_today==original_day and Vector2(actor.velocity.x,actor.velocity.z).length()<.2:
				meal=actor;break
		if is_instance_valid(meal):break
	_check(is_instance_valid(meal),"Actual resident eating at own hearth during native dusk")
	if is_instance_valid(meal):
		await _capture_hunt(capital,"FOOD | Native communal evening meal","communal-meal")
		var eater:Dictionary={"id":int(meal.unit_id),"activity":str(meal.relax_activity),"day":int(meal._dusk_eaten_today),"hunger":float(meal.hunger)}
		print("FOOD MEAL ",eater)
	_check(not hunt.events.any(func(e):return e.kind=="native_ration"),"No extra daily ration payment during visual meal before midnight")
	state.time_of_day=23.99;state.day_length_seconds=30.0
	for tick in 180:
		await physics_frame
		if state.day_count>original_day:break
	state.day_length_seconds=36000.0
	_check(state.day_count==original_day+1 and state.last_settled_day==original_day,"Actual native midnight settled one day")
	var rations:Array=hunt.events.filter(func(e):return e.kind=="native_ration")
	for owner in [0,7,8]:
		var entries:Array=rations.filter(func(e):return int(e.owner)==owner and int(e.day)==original_day)
		_check(entries.size()==1 and is_equal_approx(float(entries[0].before)-float(entries[0].after),float(entries[0].paid)) and is_equal_approx(float(entries[0].required),float(entries[0].paid)),"Owner %d exact one fully funded native daily food ration"%owner)
	await _steps(180)
	_check(hunt.events.filter(func(e):return e.kind=="native_ration").size()==rations.size(),"No repeat daily ration in same day")
