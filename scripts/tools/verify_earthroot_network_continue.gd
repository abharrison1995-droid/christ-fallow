extends "res://scripts/tools/verify_household_homes.gd"
## Real title Continue from a generated three-settlement review fixture only.
const Policy=preload("res://scripts/tools/town_growth_policy.gd")
const Regional=preload("res://scripts/tools/regional_capital_layout.gd")
var growth_results:Dictionary={}
var owners: Array = []
var loaded: Dictionary = {}

func _sample_loaded()->void:
	loaded = {"factions":{},"sites":state.settlement_registry.serialize(),"units":{},"buildings":{}}
	for fid in owners:
		loaded.factions[fid] = state.factions[fid].resources.duplicate(true)
		loaded.units[fid] = state.get_faction_units(fid,true).map(func(u):return u.serialize())
		loaded.buildings[fid] = state.get_faction_buildings(fid,"",false).map(func(b):return b.serialize())

func _run()->void:
	out = _arg("--out-dir", "")
	var source:=_arg("--source-save", "")
	if not _check(Harness.isolated_user_data() and "--earthroot-settlement-network" in OS.get_cmdline_user_args() and source.is_absolute_path() and source.contains("earthrootnet_") and FileAccess.file_exists(source),"Isolated Earthroot generated fixture only"):
		quit(1);return
	state=root.get_node("GameState")
	var saved:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(source))
	for key in saved.factions:
		var f:Dictionary=saved.factions[key]
		if str(f.name) in ["Earthroot Capital","Earthroot Town","Earthroot Tribal camp"]: owners.append(int(key))
	if not _check(owners.size()==3 and 0 in owners,"Saved three distinct named review owners"):
		quit(1);return
	state.set_meta("household_review_enabled",true)
	state.set_meta("earthroot_review_owners",owners)
	if not _check(not FileAccess.file_exists(state.CAMPAIGN_SAVE_PATH) and DirAccess.copy_absolute(source,ProjectSettings.globalize_path(state.CAMPAIGN_SAVE_PATH))==OK,"Fresh isolated Continue slot from generated save"):
		quit(1);return
	state.campaign_loaded.connect(_sample_loaded,CONNECT_ONE_SHOT)
	var title:Node=load("res://scenes/ui/title_screen.tscn").instantiate()
	root.add_child(title)
	await _steps(10)
	title._start.grab_focus();_key(KEY_ENTER)
	await _steps(30)
	if not _check(not title._continue.disabled and title._continue.is_visible_in_tree(),"Native title recognizes network save"):
		quit(1);return
	title._continue.grab_focus();_key(KEY_ENTER)
	if not _check(await Harness.wait_for_launch(self,title),"Actual title Continue launches loaded campaign"):
		quit(1);return
	for i in 1800:
		await process_frame
		if state.game_active and state.valley_nav!=null and state.valley_nav.is_ready() and not state.is_pipeline_warmup_pending():break
	if not _check(state.game_active and state.valley_nav.is_ready() and not loaded.is_empty(),"Native loaded signal and nav ready"):
		quit(1);return
	for fid in owners:
		var expected:Dictionary=saved.factions[str(fid)].resources
		var balances:Dictionary=loaded.factions[fid]
		var ok:=true
		for k in expected:
			if not is_equal_approx(float(expected[k]),float(balances.get(k,-99999))):ok=false
		_check(ok,"Owner %d exact balance at load"%fid)
		var old:Array=saved.units.filter(func(u):return int(u.faction_id)==fid)
		var now:Array=loaded.units[fid]
		var faults:Array=[]
		for u in old:
			var match:Array=now.filter(func(m):return int(m.unit_id)==int(u.unit_id))
			if match.size()!=1 or str(match[0].unit_name)!=str(u.unit_name) or int(match[0].bed_slot_index)!=int(u.bed_slot_index) or not _vec(match[0].home_hut_pos).is_equal_approx(_vec(u.home_hut_pos)):faults.append(u.unit_id)
		_check(old.size()==now.size() and faults.is_empty(),"Owner %d identity and exact rest claims"%fid)
		var old_buildings:Array=saved.buildings.filter(func(b):return int(b.faction_id)==fid)
		var now_buildings:Array=loaded.buildings[fid]
		var wrong:=0
		for b in old_buildings:
			var match:Array=now_buildings.filter(func(m):return str(m.building_type)==str(b.building_type) and _vec(m.pos).distance_to(_vec(b.pos))<.05)
			if match.size()!=1 or bool(match[0].is_constructed)!=bool(b.is_constructed) or not is_equal_approx(float(match[0].build_progress),float(b.build_progress)):wrong+=1
		_check(old_buildings.size()==now_buildings.size() and wrong==0,"Owner %d exact buildings and progress"%fid)
		var sid:String=state.settlement_registry.site_for_faction(fid)
		var raw:Dictionary=saved.settlement_registry.sites.get(sid,{})
		_check(not sid.is_empty() and int(raw.get("owner_faction_id",-9))==fid and str(state.settlement_registry.sites[sid].status)==str(raw.status),"Owner %d same stable registry ID"%fid)
		_check(state.get_faction_units(fid,true).all(func(u):return not Houses.is_homeless(state,u)),"Owner %d native usable rest claims after cold load"%fid)
	if _arg("--network-growth","0")=="1": await _growth()
	if _arg("--network-postgrowth-sleep","0")=="1": await _postgrowth_sleep()
	print("NETWORK CONTINUE checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)

func _vec(v:Variant)->Vector3:
	if v is Vector3:return v
	return Vector3(float(v[0]),float(v[1]),float(v[2]))

func _growth()->void:
	state.bandit_grace_remaining=10000.0
	state.day_length_seconds=36000.0
	state.time_of_day=10.0;state.current_phase=state.get_schedule_phase(10.0)
	for fid in state.faction_controllers:
		if int(fid)!=0:state.faction_controllers[fid].set_process(false)
	var initial_counts:Dictionary={}
	var initial_claims:Dictionary={}
	var queued:Dictionary={}
	var capacity:Dictionary={}
	var initial_building_counts:Dictionary={}
	for fid in owners:
		initial_counts[fid]=state.get_faction_units(fid,true).size()
		capacity[fid]=Policy.homes(state,fid).capacity
		initial_building_counts[fid]=state.get_faction_buildings(fid,"SLEEPING_HUT",false).size()
		var claim:Dictionary={}
		for u in state.get_faction_units(fid,true):claim[str(u.unit_id)]=[str(u.home_hut_pos),u.bed_slot_index]
		initial_claims[fid]=claim
	for fid in owners:
		var faction:Dictionary=state.factions[fid]
		var p:Vector3=faction.camp_position
		var layout:Dictionary={"occupied":[],"buildings":[]}
		for building in state.get_faction_buildings(fid,"",false):
			var radius:float=float(GameData.BUILDINGS[building.building_type].radius)
			layout.occupied.append({"pos":building.global_position,"radius":5.4 if building.building_type=="SLEEPING_HUT" else radius})
		var plots:Array=[]
		for rad in [19.0,24.0,29.0,34.0,39.0]:
			for angle_index in 40:
				var local:Vector2=Vector2.from_angle(TAU*float(angle_index)/40.0)*rad
				var at:Vector3=Design.find_site(state,p+Regional.rot(local,0.0),5.4,layout.occupied,0.0)
				if not at.is_finite() or state.valley_layout.source.region_at(Design.xy(at))!="ridge":continue
				var access:=Vector3.INF
				for d in [Vector3.RIGHT,Vector3.LEFT,Vector3.BACK,Vector3.FORWARD]:
					var candidate:Vector3=state.ground_for_overhaul(at+d*7.0)
					if candidate.is_finite() and state.valley_nav.can_traverse(at,candidate) and state.valley_nav.can_traverse(candidate,p+Vector3(4,0,4)):
						access=candidate;break
				if access.is_finite():plots.append({"position":at,"offset":local,"access":access})
				if plots.size()>=3:break
			if plots.size()>=3:break
		if fid==0:
			_check(Policy.queue_house(state,layout,plots,"ridge",p,0.0,fid).status=="reserve sufficient","Capital sufficient reserve avoids needless build")
			continue
		var before_other:Dictionary={}
		for other in owners:
			if other!=fid:before_other[other]=state.factions[other].resources.duplicate(true)
		var native_food:float=faction.resources.food
		faction.resources.food=0.0
		_check(Policy.queue_house(state,layout,plots,"ridge",p,0.0,fid).status=="ration reserve","Owner %d cannot borrow other site's food for house"%fid)
		faction.resources.food=native_food
		var native_wood:float=faction.resources.wood
		faction.resources.wood=0.0
		_check(Policy.queue_house(state,layout,plots,"ridge",p,0.0,fid).status=="materials","Owner %d cannot borrow another site's wood"%fid)
		faction.resources.wood=native_wood
		_check(not plots.is_empty(),"Owner %d dry connected expansion plots %d"%[fid,plots.size()])
		var result:Dictionary=Policy.queue_house(state,layout,plots,"ridge",p,0.0,fid)
		if not _check(result.status=="queued","Owner %d actual native blueprint %s"%[fid,str(result.status)]):continue
		queued[fid]=result.house
		var paid:=true
		for k in result.costs:
			var cost:float=float(result.costs[k])
			if k in ["wood","stone"]:cost=ceilf(cost*state.building_cost_multiplier(fid))
			if not is_equal_approx(float(result.before[k])-float(faction.resources[k]),cost):paid=false
		_check(paid,"Owner %d exactly one local material cost"%fid)
		_check(owners.all(func(other):return other==fid or before_other[other]==state.factions[other].resources),"Owner %d build leaves every other local store untouched"%fid)
		_check(Policy.queue_house(state,layout,plots,"ridge",p,0.0,fid).status=="already building","Owner %d duplicate blueprint refused"%fid)
	for tick in 7200:
		await physics_frame
		if queued.values().all(func(h):return is_instance_valid(h) and h.is_constructed):break
	for fid in queued:
		_check(is_instance_valid(queued[fid]) and queued[fid].is_constructed,"Owner %d actual native workers complete house"%fid)
		_check(Policy.homes(state,fid).capacity>capacity[fid],"Owner %d physical usable spare beds expanded"%fid)
		_check(state.get_faction_buildings(fid,"SLEEPING_HUT",false).size()==initial_building_counts[fid]+1,"Owner %d exactly one new home"%fid)
	# Actual midnight hooks; no injected births. Existing game economy/ration applies.
	var history:Array=[]
	for d in 14:
		var prior_day:int=state.day_count
		state.day_length_seconds=30.0;state.time_of_day=23.99
		for tick in 30:
			await physics_frame
			if state.day_count>prior_day:break
		state.day_length_seconds=36000.0;state.time_of_day=10.0;state.current_phase=state.get_schedule_phase(10.0)
		var row:Dictionary={"day":state.day_count,"owners":{}}
		for fid in owners:
			for u in state.get_faction_units(fid,true): Houses.assign_bed(state,u)
			row.owners[fid]={"population":state.get_faction_units(fid,true).size(),"homes":Policy.homes(state,fid),"food":state.factions[fid].resources.food}
		history.append(row)
		print("NETWORK GROWTH ",row)
		if owners.all(func(fid):return state.get_faction_units(fid,true).size()>initial_counts[fid]):break
		for tick in 600:await physics_frame
	var moves:Dictionary={}
	var post_growth_claims:Dictionary={}
	for fid in owners:
		var adults:Array=state.get_faction_units(fid,true)
		var new_children:Array=adults.filter(func(u):return not initial_claims[fid].has(str(u.unit_id)) and u.is_child and not u.parent_ids.is_empty())
		_check(not new_children.is_empty() and adults.size()>initial_counts[fid],"Owner %d actual parent-linked native growth"%fid)
		var stable:=true
		var seen:Dictionary={}
		var current:Dictionary={}
		var relocations:Array=[]
		for u in adults:
			var key:=str(u.unit_id)
			current[key]=[str(u.home_hut_pos),u.bed_slot_index]
			if initial_claims[fid].has(key) and initial_claims[fid][key]!=current[key]:
				# A birth may move a whole family out of a shared home into the new
				# vacant dwelling. Reject every other move, including split couples.
				var parent:bool=new_children.any(func(c):return int(u.unit_id) in c.parent_ids and c.home_hut_pos==u.home_hut_pos)
				var moved_to_new:bool=queued.has(fid) and is_instance_valid(queued[fid]) and queued[fid].is_constructed and u.home_hut_pos.is_equal_approx(queued[fid].global_position)
				var partner:Node=null
				for member in adults:
					if int(member.unit_id)==int(u.partner_id):partner=member;break
				var together:bool=is_instance_valid(partner) and partner.home_hut_pos==u.home_hut_pos and initial_claims[fid].has(str(partner.unit_id)) and initial_claims[fid][str(partner.unit_id)][0]==initial_claims[fid][key][0]
				if not (parent and moved_to_new and together):stable=false
				relocations.append({"id":u.unit_id,"from":initial_claims[fid][key],"to":current[key],"whole_family":parent and moved_to_new and together})
			var bed:=str(u.home_hut_pos)+":"+str(u.bed_slot_index)
			if seen.has(bed) or Houses.is_homeless(state,u):stable=false
			seen[bed]=true
		moves[fid]=relocations;post_growth_claims[fid]=current
		_check(stable,"Owner %d only complete newborn family moves to completed new home; all rest claims unique"%fid)
		print("NETWORK FAMILY RELOCATIONS ",fid," ",relocations)
	state.time_of_day=22.0;state.current_phase=state.get_schedule_phase(22.0)
	var night:Dictionary={}
	for tick in 3600:
		await physics_frame
		if tick%60!=0:continue
		var ready:=true
		for fid in owners:
			var eligible:Array=state.get_faction_units(fid,true).filter(func(u):return not u.is_leader and not u.is_wounded and u.role!=GameData.Role.WARRIOR)
			var arrived:=0
			for u in eligible:
				var target:Vector3=Houses.bed_world_position(state,u)
				if u.relax_activity=="RELAX_SLEEP" and Vector2(u.global_position.x-target.x,u.global_position.z-target.z).length()<=Houses.REST_REACH+.15:arrived+=1
			if arrived!=eligible.size():ready=false
			night[fid]={"arrived":arrived,"eligible":eligible.size()}
		if ready:break
	for fid in owners:
		var same:=true
		for u in state.get_faction_units(fid,true):
			if post_growth_claims[fid].get(str(u.unit_id),[])!=[str(u.home_hut_pos),u.bed_slot_index]:same=false
		_check(same and night[fid].arrived==night[fid].eligible,"Owner %d after growth stable sleep at actual assigned home %s"%[fid,str(night[fid])])
	_check(state.save_game(),"Grown fixture native save")
	growth_results={"history":history,"initial_pop":initial_counts,"initial_capacity":capacity,"family_relocations":moves,"night":night,"checks":checks,"failures":failures}
	var file:=FileAccess.open(out.path_join("network-growth-results.json"),FileAccess.WRITE)
	if file!=null:file.store_string(JSON.stringify(growth_results,"\t"))

func _postgrowth_sleep()->void:
	state.bandit_grace_remaining=10000.0
	for fid in state.faction_controllers:
		if int(fid)!=0:state.faction_controllers[fid].set_process(false)
	var claims:Dictionary={}
	for fid in owners:
		claims[fid]={}
		for u in state.get_faction_units(fid,true):claims[fid][str(u.unit_id)]=[str(u.home_hut_pos),u.bed_slot_index]
	# Day 12 is the native harvest festival and player-faction leisure overrides
	# the normal sleep routine. Advance via actual midnight, not disabling festival logic.
	var prior_day:int=state.day_count
	state.day_length_seconds=30.0;state.time_of_day=23.99
	for tick in 30:
		await physics_frame
		if state.day_count>prior_day:break
	state.day_length_seconds=36000.0;state.time_of_day=6.1;state.current_phase=state.get_schedule_phase(6.1)
	state.sync_festival_dawn()
	for i in 120:await physics_frame
	_check(state.day_count>prior_day and not state.is_festival_day(),"Native next day is an ordinary non-festival day")
	state.time_of_day=22.0;state.current_phase=state.get_schedule_phase(22.0)
	var latest:Dictionary={}
	var arrivals:Dictionary={}
	for fid in owners:arrivals[fid]={}
	for tick in 5400:
		await physics_frame
		if tick%60!=0:continue
		var ready:=true
		for fid in owners:
			var eligible:Array=state.get_faction_units(fid,true).filter(func(u):return not u.is_leader and not u.is_wounded and u.role!=GameData.Role.WARRIOR)
			var arrived:=0
			var missing:Array=[]
			for u in eligible:
				var target:Vector3=Houses.bed_world_position(state,u)
				var d:float=Vector2(u.global_position.x-target.x,u.global_position.z-target.z).length()
				if u.relax_activity=="RELAX_SLEEP" and d<=Houses.REST_REACH+.15:
					arrived+=1;arrivals[fid][str(u.unit_id)]=true
				else:missing.append({"id":u.unit_id,"child":u.is_child,"pos":str(u.global_position),"target":str(target),"distance":d,"activity":u.relax_activity,"morale":u.morale,"hp":u.hp,"home_assigned":not Houses.is_homeless(state,u),"party_duty":u.has_meta("personal_party_duty"),"outpost":str(u.assigned_outpost_id)})
			if arrived!=eligible.size():ready=false
			latest[fid]={"arrived":arrived,"eligible":eligible.size(),"missing":missing,"ever_arrived":arrivals[fid].size(),"sec":tick/60}
		if ready:break
	for fid in owners:
		var stable:=true
		for u in state.get_faction_units(fid,true):
			var key:=str(u.unit_id)
			if claims[fid].has(key) and claims[fid][key]!=[str(u.home_hut_pos),u.bed_slot_index]:stable=false
		_check(stable,"Owner %d existing homes stable after grown cold Continue"%fid)
		_check(latest[fid].arrived==latest[fid].eligible,"Owner %d ordinary night native rest results %s"%[fid,str(latest[fid])])
	var file:=FileAccess.open(out.path_join("postgrowth-sleep-results.json"),FileAccess.WRITE)
	if file!=null:file.store_string(JSON.stringify(latest,"\t"))
