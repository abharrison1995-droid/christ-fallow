extends SceneTree
## Native controlled starting-settlement throughput. No gameplay tuning or OS clock speedup.
const Harness=preload("res://scripts/tools/verify_harness.gd")
const Data=preload("res://scripts/core/game_data.gd")
const Layout=preload("res://scripts/tools/capital_layout.gd")
var routines: Script
const Tool=preload("res://scripts/core/worker_tool_review.gd")
const Smith=preload("res://scripts/core/smith_order_review.gd")
const ROLES=[Data.Role.FORAGER,Data.Role.LUMBERJACK,Data.Role.STONEKNAPPER,Data.Role.BUILDER_CRAFTER,Data.Role.FORAGER,Data.Role.LUMBERJACK,Data.Role.FORAGER,Data.Role.STONEKNAPPER,Data.Role.WARRIOR,Data.Role.FORAGER,Data.Role.BUILDER_CRAFTER]
var state:Node
var out:=""
var pop:=6
var world_seed:=424242
var minutes:=60
var checks:=0
var failures:=0
var center:Vector3
var initial:Dictionary={}
var layout_records:Array=[]
var snapshots:Array=[]
var work_samples:=0
var work_counts:Dictionary={}
var carrying_counts:Dictionary={}
var blocked_samples:=0
var last_cargo:Dictionary={}
var observed_loads:Dictionary={}
var observed_terminal:Dictionary={}
var initial_day:=0
var initial_hour:=0.0
var wall_start:=0

func _initialize()->void:
	_run.call_deferred()

func _arg(name:String,fallback:String)->String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name+"="):
			return a.trim_prefix(name+"=")
	return fallback

func _check(ok:bool,description:String)->bool:
	checks+=1
	if not ok:
		failures+=1
	print("PASS " if ok else "FAIL ",description)
	return ok

func _pos(v:Vector3)->Array:
	return [v.x,v.y,v.z]

func _seconds()->float:
	return (float(state.day_count-initial_day)*24.0+float(state.time_of_day)-initial_hour)*float(state.day_length_seconds)/24.0

func _setup()->bool:
	var fc:Node=state.faction_controllers[0]
	var occupied:Array=[]
	center=Layout.find_site(state,state.valley_layout.camp_position(0),2.0,occupied,28.0)
	if not _check(center.is_finite(),"Native dry camp site selected"):
		return false
	var plans:Array=[["CAMPFIRE",Vector2.ZERO],["STORAGE_PIT",Vector2(8,0)],["WEAPON_BENCH",Vector2(8,8)]]
	if pop>=12:
		plans.append(["FORAGER_LODGE",Vector2(-9,4)])
	var houses:=ceili(float(pop-2)/4.0)+1
	for i in houses:
		plans.append(["SLEEPING_HUT",Vector2((i%4-1.5)*7.5,-9-float(i/4)*9)])
	for spec in plans:
		var key:String=spec[0]
		var radius:float=Data.BUILDINGS[key].radius
		var at:Vector3=Layout.find_site(state,center+Vector3(spec[1].x,0,spec[1].y),radius,occupied,28.0)
		if not _check(at.is_finite(),"Dry unobstructed fixture "+key):
			return false
		var b:Node3D=fc.spawn_building(key,at)
		occupied.append({"pos":b.global_position,"radius":radius})
		layout_records.append({"type":key,"pos":_pos(b.global_position)})
		if key=="CAMPFIRE":
			center=b.global_position
	state.factions[0].is_founded=true
	state.factions[0].camp_position=center
	var leader:Node3D=state.get_faction_leader(0)
	leader.global_position=state.ground_for_overhaul(center+Vector3.RIGHT*3)
	state.spatial_index.update_unit(leader)
	var have:int=state.get_faction_units(0,true).size()
	var spawn_points:Array[Vector3]=[]
	for i in 240:
		var ring:=float(i/24)*2.2+6.0
		var a:=TAU*float(i%24)/24.0
		var p:Vector3=state.ground_for_overhaul(center+Vector3(cos(a),0,sin(a))*ring)
		if not p.is_finite() or not state.world_node.footprint_obstruction(p,0.6).is_empty():
			continue
		if occupied.any(func(o):return Layout.xy(o.pos).distance_to(Layout.xy(p))<float(o.radius)+0.8):
			continue
		if spawn_points.any(func(o):return o.distance_to(p)<1.2):
			continue
		spawn_points.append(p)
	if not _check(spawn_points.size()>=pop-have,"Clear native resident spawn spots"):
		return false
	for i in range(pop-have):
		fc.spawn_colonist(spawn_points[i],Data.Lineage.CRAG_BORN,i%2,ROLES[i%ROLES.size()])
	return _check(state.get_faction_units(0,true).size()==pop,"Exact starting population")

func _observe()->void:
	work_samples+=1
	for u in state.get_faction_units(0,true):
		if u.is_leader or u.is_child:
			continue
		var role:String=str(u.role)
		if u._is_working_this_frame:
			work_counts[role]=int(work_counts.get(role,0))+1
		var amount:float=float(u._carry_amount)
		var uid:=str(u.unit_id)
		var previous:Dictionary=last_cargo.get(uid,{"amount":0.0,"type":""})
		if amount>0:
			carrying_counts[role]=int(carrying_counts.get(role,0))+1
			if float(previous.amount)<=0.0:
				var kind:String=u._carry_type
				observed_loads[kind]=float(observed_loads.get(kind,0.0))+amount
		elif float(previous.amount)>0:
			var k:String=previous.type
			observed_terminal[k]=float(observed_terminal.get(k,0.0))+float(previous.amount)
		last_cargo[uid]={"amount":amount,"type":str(u._carry_type)}
		if u._work_activity==routines.WorkActivity.NO_GATHER_TARGET or not u._gather_blocked_until.is_empty():
			blocked_samples+=1

func _total()->Dictionary:
	var production:Dictionary=state.daily_report.get_daily_production(0)
	var consumed:Dictionary=state.daily_report._ledgers.get(0,{}).get("consumed",{}).duplicate()
	for day in state.daily_report.history:
		for key in day.economy:
			production[key]=float(production.get(key,0))+float(day.economy[key].produced)
			consumed[key]=float(consumed.get(key,0))+float(day.economy[key].consumed)
	return {"production":production,"consumed":consumed}

func _snapshot(label:String)->void:
	var live:Array=state.get_faction_units(0,true)
	var total:=_total()
	var row:Dictionary={"label":label,"elapsed_native_seconds":_seconds(),"wall_seconds":float(Time.get_ticks_msec()-wall_start)/1000.0,"day":state.day_count,"hour":state.time_of_day,"population":live.size(),"housing":state.get_housing_capacity(0),"hungry_residents":live.filter(func(u):return u.hungry_days>0).size(),"resources":state.factions[0].resources.duplicate(true),"stockpile":state.factions[0].stockpile.duplicate(true),"production":total.production,"consumed":total.consumed,"day_reports":state.daily_report.history.duplicate(true),"sample_count":work_samples,"work_counts":work_counts.duplicate(),"carrying_counts":carrying_counts.duplicate(),"no_target_or_blocked_samples":blocked_samples,"sampled_new_cargo":observed_loads.duplicate(),"sampled_cargo_terminal":observed_terminal.duplicate(),"tool":Tool.row(state).duplicate(true),"smith_order":Smith.order(state).duplicate(true)}
	snapshots.append(row)
	var file:=FileAccess.open(out.path_join("economy-measurement.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify({"seed":world_seed,"initial_population":pop,"target_minutes":minutes,"flags":OS.get_cmdline_user_args(),"day_length_seconds":state.day_length_seconds,"initial":initial,"layout":layout_records,"checkpoints":snapshots}, "  "))
	file.close()
	print("ECONOMY CHECKPOINT ",label," native_s=",row.elapsed_native_seconds," wall_s=",row.wall_seconds," pop=",row.population," food=",row.resources.food," wood=",row.resources.wood," stone=",row.resources.stone," produced=",JSON.stringify(total.production))

func _run()->void:
	out=_arg("--out-dir","")
	pop=int(_arg("--population","6"))
	world_seed=int(_arg("--seed","424242"))
	minutes=int(_arg("--minutes","60"))
	if not _check(Harness.isolated_user_data() and not out.is_empty() and pop in [6,12,30] and minutes in [1,5,15,30,60],"Isolated valid economy measurement"):
		quit(1)
		return
	seed(world_seed)
	state=root.get_node("GameState")
	routines=load("res://scripts/entities/unit_ai_routines.gd")
	root.add_child(load("res://scenes/main.tscn").instantiate())
	await process_frame
	if not _check(state.start_new_campaign("Economy QA","Pacing Fixture",Data.Lineage.CRAG_BORN,"crown_ridges",true,world_seed,false),"Actual native seeded valley campaign"):
		quit(1)
		return
	for i in 2400:
		await process_frame
		if state.valley_nav!=null and state.valley_nav.is_ready() and not state.is_pipeline_warmup_pending():
			break
	if not _check(state.valley_nav.is_ready(),"Native navigation ready"):
		quit(1)
		return
	state.skip_awakening_guide()
	state.bandit_grace_remaining=10000.0
	for k in state.faction_controllers:
		if int(k)!=0:
			state.faction_controllers[k].set_process(false)
	if not _check(is_equal_approx(float(state.day_length_seconds),float(Data.DAY_LENGTH_SECONDS)),"Original native day rate unchanged"):
		quit(1)
		return
	initial={"native_starter_stock":state.factions[0].resources.duplicate(true),"native_starter_affords_fire":state.can_afford(0,Data.BUILDINGS.CAMPFIRE.costs,true),"fixture_note":"Controlled built settlement and residents; no extra resource grants, naturally occurring work nodes, rivals paused for production isolation; not an unassisted campaign."}
	if not _setup():
		quit(1)
		return
	await process_frame
	state.daily_report.reset()
	initial_day=int(state.day_count)
	initial_hour=float(state.time_of_day)
	initial["fixture_stock"]=state.factions[0].resources.duplicate(true)
	wall_start=Time.get_ticks_msec()
	_snapshot("start")
	var marks:Array[int]=[]
	for mark in [1,5,15,30,60]:
		if mark<=minutes:
			marks.append(mark)
	var index:=0
	var ticks:=0
	while index<marks.size() and ticks<minutes*60*90+6000:
		await physics_frame
		ticks+=1
		if ticks%60==0:
			_observe()
		if _seconds()>=float(marks[index])*60.0:
			_snapshot(str(marks[index])+"min")
			index+=1
	_check(index==marks.size(),"All requested normal-time checkpoints reached")
	_check(state.daily_report.get_daily_production(0) is Dictionary,"Native production ledger retained")
	if failures==0:
		print("EARLY ECONOMY MEASUREMENT PASSED (",checks," checks)")
	quit(int(failures!=0))
