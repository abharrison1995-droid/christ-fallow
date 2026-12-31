extends "res://scripts/tools/capital_city_sandbox.gd"
## One real seeded Earthroot valley with 3 independent native owners. Opt-in review, not campaign placement.
const Regional = preload("res://scripts/tools/regional_capital_layout.gd")
const Town = preload("res://scripts/tools/regional_town_layout.gd")
const District = preload("res://scripts/tools/regional_home_district.gd")
const Paving = preload("res://scripts/tools/capital_connected_paving.gd")
const Policy = preload("res://scripts/tools/town_growth_policy.gd")
const Families = preload("res://scripts/core/generations_system.gd")
const Upkeep = preload("res://scripts/core/colony_upkeep.gd")
const Intel = preload("res://scripts/core/settlement_map_intel.gd")
var sites: Array = []
var owners: Array = []
var board: Node3D
var observations: Dictionary = {}
var report: Dictionary = {}
var original_claims: Dictionary = {}

func _run() -> void:
	out = _arg("--out-dir", "")
	if not _check(Harness.isolated_user_data() and not out.is_empty() and "--earthroot-settlement-network" in OS.get_cmdline_user_args(), "Opt-in isolated Earthroot review"):
		quit(1); return
	state = root.get_node("GameState")
	housing = load("res://scripts/core/housing_system.gd")
	state.set_meta("household_review_enabled", true)
	seed(SEED)
	var profile: Dictionary = Regional.PROFILES.ridge
	root.add_child(load("res://scenes/main.tscn").instantiate())
	await process_frame
	if not _check(state.start_new_campaign("Preview Chief", "Earthroot Capital", int(profile.lineage), "crown_ridges", true, SEED), "Native seeded valley"):
		quit(1); return
	for i in 1800:
		await process_frame
		if state.valley_nav != null and state.valley_nav.is_ready() and not state.is_pipeline_warmup_pending(): break
	if not _check(state.valley_nav.is_ready(), "Terrain navigation ready"):
		quit(1); return
	state.skip_awakening_guide()
	state.bandit_grace_remaining = 10000.0
	# Prevent faction strategy/campaign raids from affecting selected preview. Native residents still work.
	for fid in state.faction_controllers:
		if int(fid) != 0: state.faction_controllers[fid].set_process(false)
	state.time_of_day = 10.0; state.current_phase = state.get_schedule_phase(10.0); state.day_length_seconds = 36000.0
	centre = state.ground_for_overhaul(Vector3(209.1345, 367.1646, -2775.922))
	var cap_yaw := 1.87593705883452
	var a: Dictionary = Town.anchor(state, "ridge", "town", [centre], centre)
	var b: Dictionary = Town.anchor(state, "ridge", "tribal", [centre, a.centre], centre)
	if not _check(centre.is_finite() and a.centre.is_finite() and b.centre.is_finite(), "Three finite separated provisional anchors"):
		quit(1); return
	var points: Array = [centre, a.centre, b.centre]
	for p in points:
		_check(state.valley_layout.source.region_at(Design.xy(p)) == "ridge", "Native Earthroot site inside region")
	for i in points.size():
		for j in range(i+1, points.size()):
			_check(Design.xy(points[i]).distance_to(Design.xy(points[j])) >= 145.0, "Distinct non-overlapping site centers")
	# Native faction registry supplies independent IDs, balances and controllers. No copied ledger.
	state.factions[0].is_founded = true
	state.factions[0].camp_position = centre
	var town_owner: int = state.faction_registry.create_emergent_faction(state, a.centre, int(profile.lineage), "Town Preview Chief", 1)
	var tribe_owner: int = state.faction_registry.create_emergent_faction(state, b.centre, int(profile.lineage), "Tribal Preview Chief", 2)
	if not _check(town_owner >= 7 and tribe_owner >= 7 and town_owner != tribe_owner, "Native independent dynamic owners"):
		quit(1); return
	owners = [0, town_owner, tribe_owner]
	state.set_meta("earthroot_review_owners", owners)
	board = Node3D.new(); board.name = "EarthrootNetworkReview"; root.add_child(board)
	var names := ["Capital", "Town", "Tribal camp"]
	var populations := [30, 12, 6]
	var angles: Array = [cap_yaw, a.yaw, b.yaw]
	for i in owners.size():
		var fid: int = owners[i]
		var p: Vector3 = points[i]
		var yaw: float = angles[i]
		var faction: Dictionary = state.factions[fid]
		faction.name = "Earthroot " + names[i]
		faction.level = 3-i; faction.tech_tier = 1; faction.is_founded = true
		faction.camp_position = p
		for k in ["food", "wood", "stone", "flint", "hide", "bone", "fiber"]:
			# Distinct review start stores; no generated production credit.
			faction.resources[k] = 300.0 - 70.0*i if k == "food" else 65.0 - 8.0*i
		var chief: Node3D = state.get_faction_leader(fid)
		var site_chief_pos: Vector3 = state.ground_for_overhaul(p + Regional.rot(Vector2(4,4), yaw))
		if not is_instance_valid(chief):
			chief = state.faction_controllers[fid].spawn_colonist(site_chief_pos, int(profile.lineage), 0, Data.Role.WARRIOR, true, false, false, str(faction.leader_name))
		else:
			chief.global_position = site_chief_pos; state.spatial_index.update_unit(chief)
		if fid != 0: state.faction_controllers[fid].set_process(false)
		_check(is_instance_valid(chief) and chief.faction_id == fid, "Local chieftain for " + names[i])
		# Stream for local real terrain before placement. Return to capital after all buildouts.
		for tick in 120:
			await process_frame
			if tick%15 == 0 and is_instance_valid(state.world_node._terrain): state.world_node._terrain.stream(p,p)
		var layout: Dictionary = Regional.build(state,"ridge",p,yaw,false,fid) if i == 0 else Town.build(state,"ridge","town" if i == 1 else "tribal",p,yaw,fid)
		_check(layout.missed.is_empty(), names[i] + " native required structures: " + str(layout.missed))
		for row in layout.buildings:
			if row.id == "hearth": faction.camp_position = row.pos
		if i == 0:
			layout.homes = District.extend_homes(state,layout,"ridge",p,yaw,populations[i])
			_check(layout.homes.actual >= layout.homes.target, "Capital preserves household expansion")
			layout.art = Regional.review_art(state,"ridge",p,yaw,layout,board)
		layout.paving = Paving.build(state,"ridge",p,yaw,layout,board)
		_check(layout.paving.failed.is_empty(), names[i] + " terrain-connected paving")
		_spawn_site_residents(fid,p,yaw,layout,populations[i],int(profile.lineage),int(profile.role))
		var sid: String = state.settlement_registry.ensure_site_for_faction(state,fid)
		# The player's existing site registry entry is moved only inside this provisional scenario.
		state.settlement_registry.sites[sid].pos = faction.camp_position
		var home_data: Dictionary = Policy.homes(state,fid)
		var record := {"fid":fid,"id":sid,"tier":names[i],"centre":p,"yaw":yaw,"expected_pop":populations[i],"layout":layout,"homes":home_data}
		sites.append(record)
		observations[fid] = {"gather":{}, "haul":{}, "delivery":{}, "social":{}, "cargo":{}}
		print("NETWORK SITE ",names[i]," fid=",fid," sid=",sid," position=",p," homes=",home_data)
		_check(state.get_faction_units(fid,true).size() == populations[i], names[i] + " exact starting population")
	for site in sites:
		var fid: int = site.fid
		for u in state.get_faction_units(fid,true): housing.assign_bed(state,u)
		var residents: Array = state.get_faction_units(fid,true).filter(func(u): return not u.is_leader and not u.is_child)
		residents.sort_custom(func(u,v): return int(u.unit_id)<int(v.unit_id))
		for j in range(0,residents.size()-1,2): Families.bond_partners(state,residents[j],residents[j+1])
		var homes: Dictionary = Policy.homes(state,fid)
		_check(homes.capacity >= site.expected_pop + 2 and _claims_valid(fid), site.tier + " distinct accessible assigned homes and spare beds " + str(homes))
		original_claims[fid] = _site_claims(fid)
		_check(state.settlement_registry.site_for_faction(fid) == site.id, site.tier + " stable native site ID")
	_check(sites.map(func(s):return s.id)[0] != sites.map(func(s):return s.id)[1] and sites[1].id != sites[2].id and sites[0].id != sites[2].id,"Three distinct registry IDs")
	_setup_camera(board)
	for site in sites: await _capture_site(site,"initial")
	# Real native work cycle. Observe carrying and drop-off, not scripted income.
	state.time_of_day = 10.0; state.current_phase = state.get_schedule_phase(10.0)
	for tick in 2400:
		await physics_frame
		if tick%30 == 0: _observe_sites()
	for site in sites:
		var o: Dictionary = observations[site.fid]
		_check(not o.haul.is_empty() and not o.delivery.is_empty(), site.tier + " actual hauling and delivery observed")
	# Test each site's exact local food debit in the real daily charge function,
	# pausing frame updates while accounting. This is not a claim of 1:1 whole-day balance.
	var food_before := {}
	var due := {}
	for site in sites:
		var fid: int = site.fid
		food_before[fid] = float(state.factions[fid].resources.food)
		due[fid] = Upkeep.campaign_food_required(state,fid,state.factions[fid],state.get_faction_units(fid,true),[],0.0)
	Upkeep.charge_day(state,0.0)
	for site in sites:
		var fid: int = site.fid
		_check(is_equal_approx(float(state.factions[fid].resources.food),maxf(0.0,food_before[fid]-due[fid])), site.tier + " actual independent ration debit " + str(due[fid]))
	report.rations = {"before":food_before,"due":due}
	# Native sight tests: one scout reveals only the intended nearby town.
	var sight: RefCounted = state.map_exploration
	sight.enabled = true; sight.update_sight([],[])
	var t: Dictionary = sites[1]; var tr: Dictionary = sites[2]
	sight._add_sight(state.factions[t.fid].camp_position, 24.0)
	sight.update_last_known_camps(state)
	_check(not sight.get_last_known_camp(t.fid).get("intel",{}).is_empty(),"Observed town has actual separate intel")
	_check(sight.get_last_known_camp(tr.fid).get("intel",{}).is_empty(),"Unseen tribe does not inherit town intel")
	var old_town: Dictionary = sight.get_last_known_camp(t.fid).intel.duplicate(true) if sight.get_last_known_camp(t.fid).has("intel") else {}
	sight.update_sight([],[]); sight._add_sight(state.factions[tr.fid].camp_position,24.0); sight.update_last_known_camps(state)
	_check(not sight.get_last_known_camp(tr.fid).get("intel",{}).is_empty() and sight.get_last_known_camp(t.fid).get("intel",{}) == old_town,"Tribe sight leaves town record unchanged")
	# Native bed routine twice; preserve original claims, no scripted teleports.
	for night in [1,2]:
		state.time_of_day = 22.0; state.current_phase = state.get_schedule_phase(22.0)
		var result: Dictionary = await _night(night)
		report["night_%d"%night] = result
		for site in sites:
			var fid: int = site.fid
			_check(result[fid].arrived == result[fid].eligible, site.tier + " night %d rest arrivals %s"%[night,str(result[fid])])
			_check(_site_claims(fid) == original_claims[fid],site.tier+" keeps exact home claims")
		state.time_of_day = 10.0; state.current_phase = state.get_schedule_phase(10.0)
		for tick in 600: await physics_frame
	for site in sites:
		await _capture_site(site,"after")
		_check(_claims_valid(site.fid),site.tier+" final valid home claims")
	# Actual native save for separate cold Continue verification.
	_check(state.save_game(),"Native isolated campaign save written")
	report.sites=sites; report.owners=owners; report.observations=observations; report.claims=original_claims; report.checks=checks;report.failures=failures
	var file:=FileAccess.open(out.path_join("network-results.json"),FileAccess.WRITE)
	if file!=null: file.store_string(JSON.stringify(report,"\t"))
	print("EARTHROOT NETWORK checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)

func _spawn_site_residents(fid:int,p:Vector3,yaw:float,layout:Dictionary,pop:int,lineage:int,warrior_class:int)->void:
	var positions:Array[Vector3]=[]
	for z in range(-9,10):
		for x in range(-9,10):
			var at:Vector3=state.ground_for_overhaul(p+Regional.rot(Vector2(x*1.65,z*1.65),yaw))
			if not at.is_finite() or not Regional.Placement.is_dry(state.valley_nav,at) or state.valley_layout.source.region_at(Design.xy(at))!="ridge":continue
			if layout.occupied.any(func(q):return Design.xy(q.pos).distance_to(Design.xy(at))<float(q.radius)+.8):continue
			if not state.world_node.footprint_obstruction(at,.55).is_empty():continue
			positions.append(at)
	if not _check(positions.size()>=pop-1,"Enough clear resident spawn points"):return
	var roles: Array = [Data.Role.FORAGER,Data.Role.LUMBERJACK,Data.Role.STONEKNAPPER,Data.Role.BUILDER_CRAFTER,Data.Role.HUNTER,Data.Role.FORAGER,Data.Role.WARRIOR]
	for i in pop-1:
		var role: int = roles[i%roles.size()]
		var u:Node = state.faction_controllers[fid].spawn_colonist(positions[i],lineage,i%2,role)
		if role==Data.Role.WARRIOR:
			u.set_role_and_class(role,warrior_class);u.squad_order=Data.SquadOrder.GUARD_BASE

func _site_claims(fid:int)->Dictionary:
	var result:Dictionary={}
	for u in state.get_faction_units(fid,true):
		result[str(u.unit_id)]={"home":str(u.home_hut_pos),"slot":u.bed_slot_index}
	return result

func _claims_valid(fid:int)->bool:
	var slots:Dictionary={}
	for u in state.get_faction_units(fid,true):
		if housing.is_homeless(state,u):return false
		var hut:Node3D=housing.find_hut_at(state,fid,u.home_hut_pos)
		var key:=str(u.home_hut_pos)+":"+str(u.bed_slot_index)
		if not is_instance_valid(hut) or hut.faction_id!=fid or slots.has(key):return false
		slots[key]=true
	return true

func _observe_sites()->void:
	for fid in owners:
		var o:Dictionary=observations[fid]
		for u in state.get_faction_units(fid,true):
			var id:=str(u.unit_id)
			var carry_amount:float=u._carry_amount
			if carry_amount>0.0:o.haul[id]=true
			if float(o.cargo.get(id,0.0))>0.0 and carry_amount==0.0:o.delivery[id]=true
			if u._is_working_this_frame:o.gather[id]=true
			o.cargo[id]=carry_amount
			if str(u.relax_activity).begins_with("RELAX_"):o.social[id]=true

func _night(index:int)->Dictionary:
	var results:Dictionary={}
	for tick in 3600:
		await physics_frame
		if tick%60!=0:continue
		var all_arrived:=true
		for fid in owners:
			var natives:Array=state.get_faction_units(fid,true).filter(func(u):return not u.is_leader and not u.is_wounded and u.role!=Data.Role.WARRIOR)
			var arrived:=0
			var failed:Array=[]
			for u in natives:
				var target:Vector3=housing.bed_world_position(state,u)
				var distance:float=Design.xy(u.global_position).distance_to(Design.xy(target))
				if u.relax_activity=="RELAX_SLEEP" and distance<=housing.REST_REACH+.15:arrived+=1
				else:failed.append({"id":u.unit_id,"dist":distance,"activity":u.relax_activity})
			results[fid]={"arrived":arrived,"eligible":natives.size(),"failed":failed,"second":tick/60}
			if arrived!=natives.size():all_arrived=false
		if all_arrived:break
	print("NETWORK NIGHT ",index," ",results)
	return results

func _capture_site(site:Dictionary,label:String)->void:
	if not is_instance_valid(camera):return
	var p:Vector3=site.centre
	var distance:=50.0 if site.fid==0 else 29.0 if site.tier=="Town" else 21.0
	camera.global_position=p+Vector3(distance,distance*.84,distance*1.1)
	camera.look_at(p)
	view_label.text="EARTHROOT  |  "+site.tier+"  •  "+str(state.get_faction_units(site.fid,true).size())+" residents"
	for i in 100:
		await process_frame
		if i%15==0 and is_instance_valid(state.world_node._terrain):state.world_node._terrain.stream(p,p)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join("%s-%d.jpg"%[label,site.fid]),.92)
