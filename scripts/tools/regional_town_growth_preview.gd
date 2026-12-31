extends "res://scripts/tools/capital_city_sandbox.gd"
## Native isolated town/tribal preview with resource- and household-led construction proof.
const Town=preload("res://scripts/tools/regional_town_layout.gd")
const Regional=preload("res://scripts/tools/regional_capital_layout.gd")
const Paving=preload("res://scripts/tools/capital_connected_paving.gd")
const Policy=preload("res://scripts/tools/town_growth_policy.gd")
const Families=preload("res://scripts/core/generations_system.gd")
const Household=preload("res://scripts/tools/regional_household_probe.gd")
var region_id:String
var tier:String
var profile:Dictionary
var yaw:=0.0
var plots:Array=[]
var parent:Node3D
var paving_parent:Node3D
var claim_initial:Dictionary={}
var proof:Dictionary={}
var work_roles:Array=[Data.Role.FORAGER,Data.Role.LUMBERJACK,Data.Role.STONEKNAPPER,Data.Role.BUILDER_CRAFTER,Data.Role.WARRIOR,Data.Role.FORAGER,Data.Role.HUNTER,Data.Role.LUMBERJACK,Data.Role.STONEKNAPPER,Data.Role.BUILDER_CRAFTER,Data.Role.WARRIOR]

func _run()->void:
	out=_arg("--out-dir","")
	region_id=_arg("--region","ridge")
	tier=_arg("--tier","town")
	mode="settlement growth"
	population=12 if tier=="town" else 6
	if _arg("--birth-control","")=="full":population=16 if tier=="town" else 8
	if not _check(not out.is_empty() and Harness.isolated_user_data() and Regional.PROFILES.has(region_id) and tier in ["town","tribal"],"Isolated settlement fixture parameters"):
		quit(1);return
	profile=Regional.PROFILES[region_id]
	seed(SEED)
	state=root.get_node("GameState")
	state.set_meta("household_review_enabled",true)
	state.set_meta("regional_town_growth_review",true)
	housing=load("res://scripts/core/housing_system.gd")
	routines=load("res://scripts/entities/unit_ai_routines.gd")
	carry=load("res://scripts/entities/carry_load.gd")
	root.add_child(load("res://scenes/main.tscn").instantiate())
	await process_frame
	if not _check(state.start_new_campaign("Preview Chief","Regional "+tier.capitalize(),int(profile.lineage),"crown_ridges",true,SEED),"Native seeded campaign and regional lineage"):
		quit(1);return
	for i in 1800:
		await process_frame
		if state.valley_nav!=null and state.valley_nav.is_ready() and not state.is_pipeline_warmup_pending():break
	if not _check(state.valley_nav.is_ready(),"Terrain navigation ready"):
		quit(1);return
	state.skip_awakening_guide()
	state.bandit_grace_remaining=10000.0
	for fid in state.faction_controllers:
		if int(fid)!=0:state.faction_controllers[fid].set_process(false)
	var anchor:=Town.anchor(state,region_id,tier)
	centre=anchor.centre;yaw=anchor.yaw
	if not _check(centre.is_finite() and state.valley_layout.source.region_at(Design.xy(centre))==region_id,"Provisional dry regional anchor"):
		quit(1);return
	print("TOWN ANCHOR ",region_id," ",tier," ",anchor)
	var chief:Node3D=state.get_faction_leader(0)
	chief.global_position=state.ground_for_overhaul(centre+Regional.rot(Vector2(4,4),yaw))
	state.spatial_index.update_unit(chief)
	for i in 180:
		await process_frame
		if i%15==0 and is_instance_valid(state.world_node._terrain):state.world_node._terrain.stream(chief.global_position,chief.global_position)
	city=Town.build(state,region_id,tier,centre,yaw)
	proof={"region":region_id,"tier":tier,"profile":profile,"anchor":anchor}
	_check(city.missed.is_empty(),"All required native buildings/fixtures fitted: "+str(city.missed))
	state.factions[0].is_founded=true
	state.factions[0].camp_position=centre
	for row in city.buildings:
		if row.id=="hearth":state.factions[0].camp_position=row.pos
	state.factions[0].level=2 if tier=="town" else 1
	state.factions[0].tech_tier=1
	# Deliberate starting stores for the isolated review, not artificial income during growth.
	for k in ["food","wood","stone","flint","hide","fiber","bone"]:
		state.factions[0].resources[k]=420.0 if k=="food" else 50.0 if k in ["wood","hide","fiber"] else 20.0
	_spawn_residents()
	parent=Node3D.new();parent.name="RegionalTownPreview";root.add_child(parent)
	_pave()
	proof.initial_paving=city.paving
	plots=Town.reserve_plots(state,city,region_id,centre,yaw)
	_check(plots.size()>=2,"At least two native-accessible dry future plots: "+str(plots.size()))
	await _steps(30)
	_check(state.get_faction_units(0,true).size()==population,"Exact starting population")
	for u in state.get_faction_units(0,true):
		housing.assign_bed(state,u)
	if tier=="tribal" and population==6:
		_seed_tribal_households()
	var workers:Array=state.get_faction_units(0,true).filter(func(x):return not x.is_leader and not x.is_child)
	workers.sort_custom(func(a,b):return int(a.unit_id)<int(b.unit_id))
	for i in range(0,workers.size()-1,2):
		Families.bond_partners(state,workers[i],workers[i+1])
		var a:Node=workers[i]
		var b:Node=workers[i+1]
		var hut:Node3D=housing.find_hut_at(state,0,a.home_hut_pos)
		print("PAIR ",a.unit_id,"/",b.unit_id," same_home=",a.home_hut_pos==b.home_hut_pos," free=",housing._free_slots(state,hut,0).size() if is_instance_valid(hut) else -1)
	_check(_claims_valid(),"Initial residents have unique usable home claims")
	var initial_homes:=Policy.homes(state)
	if _arg("--birth-control","")=="full":
		_check(initial_homes.vacancies==0,"Full housing control has no free physical slot: "+str(initial_homes))
	else:
		_check(initial_homes.vacancies>=2,"Physical beds with >=2 spare places: "+str(initial_homes))
	if _arg("--growth","0")=="1" or _arg("--birth-control","")=="full":
		_birth_negative_controls(initial_homes)
	claim_initial=Household.snapshot(state)
	proof.initial_homes=initial_homes
	proof.initial_claims=claim_initial
	proof.initial_buildings=city.buildings.duplicate(true)
	proof.initial_plots=plots.duplicate(true)
	_setup_camera(parent)
	_view("Starting settlement",1)
	state.time_of_day=10.0;state.current_phase=state.get_schedule_phase(10.0);state.day_length_seconds=36000.0
	for i in 1800:
		await process_frame
		if i%30==0:samples.append(_observe())
	_view("Starting settlement",1)
	await _shot("initial-overview")
	_check(participants.gather.size()>0 and participants.haul.size()>0 and participants.delivery.size()>0,"Native working, hauling and delivered load observed")
	proof.initial_workers=participants.duplicate(true)
	if _arg("--growth","0")=="1":
		await _growth()
	proof.final_claims=Household.snapshot(state)
	proof.final_homes=Policy.homes(state)
	proof.final_buildings=city.buildings
	proof.final_resources=state.factions[0].resources.duplicate(true)
	proof.final_paving=city.paving
	proof.checks=checks;proof.failures=failures
	var file:=FileAccess.open(out.path_join("town-results.json"),FileAccess.WRITE)
	if file!=null:file.store_string(JSON.stringify(proof,"\t"))
	print("TOWN VERIFICATION ",region_id," ",tier," checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)

func _spawn_residents()->void:
	var fc:Node=state.faction_controllers[0]
	var positions:Array[Vector3]=[]
	for row in range(-8,9):
		for col in range(-8,9):
			var p:Vector3=state.ground_for_overhaul(centre+Regional.rot(Vector2(col*1.65,row*1.65),yaw))
			if not p.is_finite() or not Regional.Placement.is_dry(state.valley_nav,p) or state.valley_layout.source.region_at(Design.xy(p))!=region_id:continue
			if city.occupied.any(func(x):return Design.xy(x.pos).distance_to(Design.xy(p))<float(x.radius)+.8):continue
			if not state.world_node.footprint_obstruction(p,.55).is_empty():continue
			positions.append(p)
	if not _check(positions.size()>=population-1,"Enough dry clear spawn points"):return
	for i in population-1:
		var role:int=work_roles[i%work_roles.size()]
		var unit:Node=fc.spawn_colonist(positions[i],int(profile.lineage),i%2,role)
		if role==Data.Role.WARRIOR:
			unit.set_role_and_class(role,int(profile.role)); unit.squad_order=Data.SquadOrder.GUARD_BASE

# Seed the two founding households explicitly, not via artificial later
# population changes. All claims use actual finite native rest slots.
func _seed_tribal_households()->void:
	var residents:Array=state.get_faction_units(0,true)
	var adults:Array=residents.filter(func(u):return not u.is_leader)
	adults.sort_custom(func(a,b):return int(a.unit_id)<int(b.unit_id))
	var huts:Array=state.get_faction_buildings(0,"SLEEPING_HUT",true)
	if huts.size()!=2 or adults.size()!=5:return
	for u in residents:
		u.home_hut_pos=Vector3.ZERO;u.bed_slot_index=-1
	for i in 2:
		var hut:Node3D=huts[i]
		var group:Array=[adults[i*2],adults[i*2+1],state.get_faction_leader(0) if i==0 else adults[4]]
		var slots:Array=housing._free_slots(state,hut,0)
		if slots.size()<3:continue
		for u in group:housing._claim(u,hut,slots.pop_front())
	for u in residents:housing.assign_bed(state,u)


func _birth_negative_controls(homes:Dictionary)->void:
	var units:Array=state.get_faction_units(0,true)
	var day:=0
	for d in range(2,61):
		var inspected:Dictionary={}
		for u in units:
			if int(u.partner_id)<=0 or u.is_child or inspected.has(int(u.unit_id)):continue
			inspected[int(u.unit_id)]=true;inspected[int(u.partner_id)]=true
			var hut:Node3D=housing.find_hut_at(state,0,u.home_hut_pos)
			if _arg("--birth-control","")!="full" and (not is_instance_valid(hut) or housing._free_slots(state,hut,0).is_empty()):continue
			if abs((d*7919+int(u.unit_id)*104729+int(u.partner_id)*31)%1000)<65:
				day=d;break
		if day>0:break
	if not _check(day>0,"Negative birth control has a favourable deterministic roll"):return
	var f:Dictionary=state.factions[0]
	var food:float=f.resources.food
	var old_stock:Variant=f.stockpile.get("food")
	f.stockpile.food=100.0
	if _arg("--birth-control","")=="full":
		_check(homes.vacancies==0 and Families._try_household_birth(state,0,units,day)==0 and state.get_faction_units(0,true).size()==units.size(),"Full physical housing blocks otherwise favourable birth")
	else:
		f.resources.food=0.0
		_check(Families._try_household_birth(state,0,units,day)==0 and state.get_faction_units(0,true).size()==units.size(),"No real food blocks favourable birth despite old stockpile field")
	f.resources.food=food
	if old_stock==null:f.stockpile.erase("food")
	else:f.stockpile.food=old_stock


func _view_house(house:Node3D,label:String)->void:
	if not is_instance_valid(camera) or not is_instance_valid(house):return
	camera.global_position=house.global_position+Regional.rot(Vector2(8,9),yaw)+Vector3.UP*6
	camera.look_at(house.global_position+Vector3.UP)
	camera.fov=55
	if is_instance_valid(view_label):view_label.text=region_id.capitalize()+" / "+tier.capitalize()+" | "+label


func _pave()->void:
	if is_instance_valid(paving_parent):paving_parent.free()
	paving_parent=Node3D.new();paving_parent.name="TownConnectedPaving";parent.add_child(paving_parent)
	city.paving=Paving.build(state,region_id,centre,yaw,city,paving_parent)
	_check(city.paving.failed.is_empty() and city.paving.connected_cells>0,"All required native approaches connected: "+str(city.paving.failed))

func _claims_valid()->bool:
	var found:Dictionary={}
	for u in state.get_faction_units(0,true):
		var key:=str(u.home_hut_pos)+":"+str(u.bed_slot_index)
		if housing.is_homeless(state,u) or found.has(key):return false
		found[key]=true
	return true

func _stable(before:Dictionary)->bool:
	var now:=Household.snapshot(state)
	for id in before:
		if not now.has(id) or now[id].home!=before[id].home or now[id].slot!=before[id].slot:return false
	return true

func _view(label:String,overview:int)->void:
	if not is_instance_valid(camera):return
	var distance:=35.0 if tier=="town" else 23.0
	if overview==1:
		camera.global_position=centre+Regional.rot(Vector2(distance,distance),yaw)+Vector3.UP*distance
	else:
		camera.global_position=centre+Regional.rot(Vector2(-distance*.55,distance*.82),yaw)+Vector3.UP*distance*.45
	camera.look_at(centre+Vector3.UP)
	camera.fov=55.0
	if is_instance_valid(view_label):view_label.text=region_id.capitalize()+" / "+tier.capitalize()+" | "+label

func _shot(id:String)->void:
	if is_instance_valid(camera):
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(out.path_join(id+".jpg"),.94)

func _growth()->void:
	var initial_pop:int=state.get_faction_units(0,true).size()
	var f:Dictionary=state.factions[0]
	var history:Array=[]
	var queued:Dictionary={}
	for day in 28:
		# Advance the actual clock through midnight; the real ration, generation
		# and day hooks run. Work samples occur between each accelerated day.
		var previous_day:int=state.day_count
		state.day_length_seconds=30.0
		state.time_of_day=23.99
		for i in 30:
			await physics_frame
			if state.day_count>previous_day:break
		state.day_length_seconds=36000.0
		state.time_of_day=10.0;state.current_phase=state.get_schedule_phase(10.0)
		await _steps(15)
		for u in state.get_faction_units(0,true):housing.assign_bed(state,u)
		var now:int=state.get_faction_units(0,true).size()
		var homes:=Policy.homes(state)
		history.append({"day":state.day_count,"pop":now,"homes":homes,"food":f.resources.food})
		print("GROWTH DAY ",history[-1])
		if now>initial_pop and (homes.vacancies<2 or homes.vacant_homes==0):
			var food:float=f.resources.food
			var wood:float=f.resources.wood
			f.resources.food=0.0
			_check(Policy.queue_house(state,city,plots,region_id,centre,yaw).status=="ration reserve","No build when next ration cannot be covered")
			f.resources.food=food
			f.resources.wood=0.0
			_check(Policy.queue_house(state,city,plots,region_id,centre,yaw).status=="materials","No build with insufficient materials")
			f.resources.wood=wood
			_check(Policy.queue_house(state,city,[],region_id,centre,yaw).status=="no dry connected plot","No build without a dry connected plot")
			queued=Policy.queue_house(state,city,plots,region_id,centre,yaw)
			if queued.status=="queued":break
		for i in 600:
			await physics_frame
			if i%30==0:samples.append(_observe())
	proof.growth_days=history
	var children:Array=state.get_faction_units(0,true).filter(func(u):return u.is_child and not u.parent_ids.is_empty())
	_check(not children.is_empty() and state.get_faction_units(0,true).size()>initial_pop,"Real parent-linked births increased population")
	_check(_stable(claim_initial), "Existing residents retain exact home and slot through growth")
	if not _check(queued.get("status","")=="queued","Reserve threshold caused one affordable native blueprint"):return
	var house:Node3D=queued.house
	proof.build_position=str(house.global_position)
	var capacity_before:int=Policy.homes(state).capacity
	var paid:=true
	for key in queued.costs:
		var required:float=float(queued.costs[key])
		if key=="wood" or key=="stone":required=ceilf(required*state.building_cost_multiplier(0))
		if not is_equal_approx(float(queued.before[key])-float(f.resources[key]),required):paid=false
	_check(paid,"Native construction cost charged exactly once")
	_check(Policy.queue_house(state,city,plots,region_id,centre,yaw).status=="already building","No duplicate blueprint whilst one is pending")
	_view_house(house,"Growth blueprint");await _shot("growth-blueprint")
	var mid_saved:=false
	for i in 7200:
		await physics_frame
		if not is_instance_valid(house):break
		if not mid_saved and house.build_progress>0.1 and not house.is_constructed:
			mid_saved=state.save_game("user://town_mid.save")
			proof.mid={"position":str(house.global_position),"progress":house.build_progress,"resources":f.resources.duplicate(true),"claims":Household.snapshot(state)}
			_view_house(house,"Builder at work");await _shot("growth-midbuild")
		if house.is_constructed:break
		if i%30==0:samples.append(_observe())
	_check(mid_saved,"Native partial construction save written")
	_check(is_instance_valid(house) and house.is_constructed,"Actual builder completed blueprint")
	await _steps(20)
	var final_homes:=Policy.homes(state)
	_check(final_homes.capacity>capacity_before,"New house increases real accessible bed capacity")
	_pave()
	_check(_stable(claim_initial) and _claims_valid(),"Existing home claims stable and newborns uniquely housed after construction")
	_view("Growth complete",1);await _shot("growth-complete")
	_view_house(house,"New family dwelling");await _shot("growth-house-close")
	proof.nights=[]
	for n in [1,2]:
		var night:=await Household._night(self,state,n)
		proof.nights.append(night)
		_check(night.arrived==night.eligible,"Night %d: all %d/%d eligible sleep at assigned slots"%[n,night.arrived,night.eligible])
		_check(_stable(claim_initial) and _claims_valid(),"Night %d: home/slot claims stable"%n)
		_view("Night %d"%n,0);await _shot("night-%d"%n)
		state.time_of_day=10.0;state.current_phase=state.get_schedule_phase(10.0)
		for i in 900:await physics_frame
	_check(state.save_game("user://town_after.save"),"Native complete-growth save written")
