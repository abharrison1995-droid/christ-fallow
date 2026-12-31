extends RefCounted
const Housing=preload("res://scripts/core/housing_system.gd")
const Data=preload("res://scripts/core/game_data.gd")

static func snapshot(state:Node)->Dictionary:
	var claims:Dictionary={}
	for u in state.get_faction_units(0,true):
		claims[str(u.unit_id)]={"home":str(u.home_hut_pos),"slot":u.bed_slot_index,"target":str(Housing.bed_world_position(state,u))}
	return claims

static func _night(tree:SceneTree,state:Node,index:int)->Dictionary:
	state.time_of_day=22.0
	state.current_phase=state.get_schedule_phase(state.time_of_day)
	var eligible:Array=state.get_faction_units(0,true).filter(func(u):return not u.is_leader and not u.is_wounded and u.role!=Data.Role.WARRIOR)
	var latest:Array=[]
	var arrived:=0
	var seconds:=0
	for tick in 3600:
		await tree.physics_frame
		if tick%60!=0:continue
		latest=[]
		arrived=0
		seconds=tick/60
		for u in eligible:
			if not is_instance_valid(u):continue
			var target:Vector3=Housing.bed_world_position(state,u)
			var dist:=Vector2(u.global_position.x-target.x,u.global_position.z-target.z).length()
			var ok:bool=u.relax_activity=="RELAX_SLEEP" and dist<=Housing.REST_REACH+.15
			if ok:arrived+=1
			latest.append({"id":u.unit_id,"distance":dist,"activity":u.relax_activity,"arrived":ok,"position":str(u.global_position),"target":str(target)})
		if tick%600==0:print("REGIONAL NIGHT ",index," ",seconds,"s ",arrived,"/",eligible.size())
		if arrived==eligible.size():break
	# Read-only diagnostics on the failed arrival cases after the timed sample.
	for row in latest:
		if row.arrived:continue
		for u in eligible:
			if not is_instance_valid(u) or int(u.unit_id)!=int(row.id):continue
			row["role"]=int(u.role)
			row["knocked_down"]=bool(u.knocked_down)
			row["wounded"]=bool(u.is_wounded)
			row["work_activity"]=int(u._work_activity)
			row["velocity"]=str(u.velocity)
			row["solid_target"]=str(u._solid_target)
			row["nav_revision"]=state.valley_nav.revision
			var route:Variant=u._overhaul_route
			if route!=null:
				row["route"]={"target":str(route._target),"path":str(route._path),"index":route._index,"request":route._request,"revision":route._revision}
			print("REGIONAL REST DIAGNOSTIC ",row)
	return {"index":index,"arrived":arrived,"eligible":eligible.size(),"seconds":seconds,"latest":latest}

static func run(tree:SceneTree,state:Node,city:Dictionary,region:String,camera:Camera3D,out:String)->Dictionary:
	var checks:Array=[]
	var before:=snapshot(state)
	var unique:Dictionary={}
	var vacant:=0
	for hut in state.get_faction_buildings(0,"SLEEPING_HUT",true):
		if Housing.occupants_of_hut(state,0,hut).is_empty() and Housing.rest_slots(state,hut,0).any(func(p):return p.is_finite()):vacant+=1
	for u in state.get_faction_units(0,true):
		if not Housing.is_homeless(state,u):unique[str(u.home_hut_pos)+":"+str(u.bed_slot_index)]=true
	checks.append(["Unique usable rest claims before dusk",unique.size()==before.size()])
	checks.append(["Vacant usable houses at first night: %d"%vacant,vacant>=3])
	state.day_length_seconds=36000.0
	var nights:Array=[]
	var new_homes:Array=[]
	for i in [1,2]:
		var n:=await _night(tree,state,i)
		nights.append(n)
		checks.append(["Night %d: simultaneous native arrivals %d/%d"%( [i,n.arrived,n.eligible] ),n.arrived==n.eligible])
		var after:=snapshot(state)
		checks.append(["Night %d: original residents keep exact home/slot/target"%i,before.keys().all(func(uid):return after.get(uid,{})==before[uid])])
		var current_claims:Dictionary={}
		var current_valid:=true
		for u in state.get_faction_units(0,true):
			var claim:=str(u.home_hut_pos)+":"+str(u.bed_slot_index)
			if Housing.is_homeless(state,u) or current_claims.has(claim):current_valid=false
			current_claims[claim]=true
		new_homes.append({"night":i,"new_residents":after.size()-before.size(),"unique_valid_claims":current_valid})
		checks.append(["Night %d: all current residents including newborns have unique usable claims"%i,current_valid])
		for uid in before:
			if after.get(uid,{})!=before[uid]:print("REGIONAL REST CLAIM CHANGED ",uid," ",before[uid]," -> ",after.get(uid,{}))
		if is_instance_valid(camera):
			await RenderingServer.frame_post_draw
			tree.root.get_texture().get_image().save_jpg(out.path_join("household-night-%d.jpg"%i),.90)
		state.time_of_day=10.0
		state.current_phase=state.get_schedule_phase(state.time_of_day)
		for tick in 900:await tree.physics_frame
	var save_path:="user://regional_household_"+region+".save"
	var saved:bool=state.save_game(save_path)
	checks.append(["Actual isolated regional save",saved])
	# The separate cold Continue verifier will compare exact stored identities.
	return {"checks":checks,"vacant_homes":vacant,"before":before,"nights":nights,"new_homes":new_homes,"save_path":save_path,"saved":saved}
