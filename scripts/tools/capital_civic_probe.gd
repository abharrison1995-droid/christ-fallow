extends RefCounted
## Model city civic qualification. Native actors walk from existing positions
## to actual stations. Transactions are preview-local; not campaign balance.
const Duties=preload("res://scripts/tools/capital_ground_duties.gd")
const Eligibility=preload("res://scripts/tools/capital_civic_eligibility.gd")
const Data=preload("res://scripts/core/game_data.gd")
const Capital=preload("res://scripts/tools/capital_layout.gd")
const Regional=preload("res://scripts/tools/regional_capital_layout.gd")
const Placement=preload("res://scripts/core/world_placement.gd")

static func _point(city:Dictionary,id:String)->Vector3:
	for row in city.paving.approaches:
		if row.id==id:return row.point
	return Vector3.INF

static func _safe(state:Node,p:Vector3)->bool:
	return p.is_finite() and Placement.is_dry(state.valley_nav,p) and not state.valley_nav.is_cell_blocked(state.valley_nav.world_to_cell(p)) and state.world_node.footprint_obstruction(p,.45).is_empty()

static func _partner(state:Node,p:Vector3)->Vector3:
	if not p.is_finite():return Vector3.INF
	for r in [1.65,2.0,2.4]:
		for i in 8:
			var a:=i*TAU/8.0
			var q:Vector3=state.ground_for_overhaul(p+Vector3(cos(a),0,sin(a))*r)
			if _safe(state,q) and state.valley_nav.can_traverse(p,q):return q
	return Vector3.INF

static func _art_approach(state:Node,city:Dictionary,file:String,centre:Vector3)->Vector3:
	for row in city.art.placed:
		if row.asset==file:
			var marker:Array=row.markers.get("Approach_0",[])
			if marker.size()==3:
				var p:Vector3=state.ground_for_overhaul(centre+Vector3(marker[0],marker[1],marker[2]))
				if _safe(state,p):return p
	return Vector3.INF

static func _select_actor(state:Node,candidates:Array,goal:Vector3)->Node:
	# Prefer the nearby available resident with a direct walkable approach;
	# reserve one distinct person for each station instead of taking arbitrary IDs.
	var options:=candidates.filter(func(u):return Eligibility.refusal(state,u,"CIVIC").is_empty())
	options.sort_custom(func(a,b):return _actor_cost(state,a,goal)<_actor_cost(state,b,goal))
	return options[0] if not options.is_empty() else null

static func _actor_cost(state:Node,u:Node,goal:Vector3)->float:
	var dist:float=u.global_position.distance_to(goal)
	return dist+(35.0 if not state.valley_nav.can_start_leg(u.global_position,goal) else 0.0)+(5.0 if dist<1.5 else 0.0)

static func _record(scene:SceneTree,folder:String,n:int)->void:
	await RenderingServer.frame_post_draw
	scene.root.get_texture().get_image().save_jpg(folder.path_join("civic-%05d.jpg"%n),.85)

static func run(scene:SceneTree,state:Node,city:Dictionary,defence:Dictionary,camera:Camera3D,folder:String)->Dictionary:
	var result:Dictionary={"checks":[],"events":[],"captures":0}
	var duty:=Duties.new()
	duty.init(state)
	var units:Array=state.get_faction_units(0,true)
	var civilians:Array=units.filter(func(u):return not u.is_leader and not u.is_child and not u.is_dead and not u.is_wounded and u.role!=Data.Role.WARRIOR and float(u._carry_amount)<=0.0)
	var military:Array=units.filter(func(u):return not u.is_leader and not u.is_dead and u.role==Data.Role.WARRIOR)
	if civilians.size()<6 or military.size()<2:
		result.checks.append(["actual distinct available residents",false])
		return result
	var market:=_point(city,"storage")
	var merchant:=_partner(state,market)
	var cook:=_point(city,"hearth")
	var tavern:=_art_approach(state,city,"tribal_tavern_stages.glb",city.anchor)
	var court:=_art_approach(state,city,"chief_residence_stages.glb",city.anchor)
	var chief_spot:=_partner(state,court)
	var host:=_partner(state,tavern)
	var serve:=_partner(state,host)
	duty.serve_point=serve
	var positions:=[market,merchant,cook,tavern,court,chief_spot,host,serve]
	result.checks.append(["native path-accessible civic stations",positions.all(func(p):return _safe(state,p))])
	if not positions.all(func(p):return _safe(state,p)):return result
	var leader:Node3D=state.get_faction_leader(0)
	# Player chief is staged at the court; visitor must genuinely walk there.
	leader.global_position=chief_spot
	state.spatial_index.update_unit(leader)
	var arts:=Node3D.new()
	arts.name="CapitalCivicStationDressing"
	scene.root.add_child(arts)
	var table:PackedScene=load("res://assets/models/environment/settlement/feast_table.glb")
	var display:=table.instantiate() as Node3D
	arts.add_child(display)
	# Only use this visual stall if it fits outside the two actor slots.
	var prop_site:=Capital.find_site(state,market+Vector3(2.5,0,1.5),1.05,city.occupied,5.0)
	if prop_site!=Vector3.INF and prop_site.distance_to(market)>1.35 and prop_site.distance_to(merchant)>1.35:
		display.global_position=prop_site
	else:display.queue_free()
	var assigned:=0
	for spec in [["COOK",cook],["COURT",court],["TAVERN",tavern],["TAVERN_HOST",host],["MARKET",market],["MERCHANT",merchant]]:
		var chosen:Node=_select_actor(state,civilians,spec[1])
		if is_instance_valid(chosen) and duty.assign(chosen,spec[0],[spec[1]]):
			assigned+=1
			civilians.erase(chosen)
	result.checks.append(["six different actual residents assigned civic roles",assigned==6])
	# Patrol along an existing native gate leg and sentry at a different
	# position outside the civilian access lane.
	var gate:Dictionary=city.defence.gate_checks[0]
	var inside:Vector3=gate.a if gate.a.distance_to(city.anchor)<gate.b.distance_to(city.anchor) else gate.b
	var gate_candidates:Array=city.paving.approaches.filter(func(row):return str(row.id).begins_with("gate_0"))
	gate_candidates.sort_custom(func(a,b):return a.point.distance_to(city.anchor)<b.point.distance_to(city.anchor))
	if not gate_candidates.is_empty():inside=gate_candidates[0].point
	var patrol_b:=_partner(state,inside)
	var patrol_c:=_partner(state,patrol_b)
	var sentry_pos:=_partner(state,patrol_c)
	var patrol_actor:Node=_select_actor(state,military,inside)
	military.erase(patrol_actor)
	var sentry_actor:Node=_select_actor(state,military,sentry_pos)
	var patrol_ok:=_safe(state,inside) and _safe(state,patrol_b) and _safe(state,patrol_c) and duty.assign(patrol_actor,"PATROL",[inside,patrol_b,patrol_c])
	var sentry_ok:=_safe(state,sentry_pos) and duty.assign(sentry_actor,"SENTRY",[sentry_pos],defence.gates[0])
	result.checks.append(["patrol and gate sentry duties assigned",patrol_ok and sentry_ok])
	if is_instance_valid(camera):
		camera.global_position=city.anchor+Vector3(19,19,25)
		camera.look_at(city.anchor)
	var closeups:Dictionary={}
	for i in 3600:
		await scene.process_frame
		if is_instance_valid(camera):
			for spec in [["barter",duty.traded,market],["cook",duty.cooked,cook],["delivery",duty.cook_delivery,serve],["tavern",duty.gatherings,tavern],["court",duty.audiences,court]]:
				if int(spec[1])>0 and not closeups.has(spec[0]):
					var old:Transform3D=camera.global_transform
					var point:Vector3=spec[2]
					camera.global_position=point+Vector3(5,3.6,7)
					camera.look_at(point+Vector3.UP*.65)
					await RenderingServer.frame_post_draw
					scene.root.get_texture().get_image().save_jpg(folder.path_join("civic-"+str(spec[0])+".jpg"),.94)
					if state.has_meta("capital_review_labels"):
						camera.global_position=point+Vector3(-5,5.2,4)
						camera.look_at(point+Vector3.UP*.8)
						await RenderingServer.frame_post_draw
						scene.root.get_texture().get_image().save_jpg(folder.path_join("civic-"+str(spec[0])+"-alternate.jpg"),.94)
					camera.global_transform=old
					closeups[spec[0]]=true
		if i%6==0 and is_instance_valid(camera):
			await _record(scene,folder,result.captures)
			result.captures+=1
		if duty.traded>0 and duty.cooked>0 and duty.cook_delivery>0 and duty.served>0 and duty.gatherings>0 and duty.audiences>0 and duty.patrol_hits>=4:break
	result.station_diagnostics=duty.duties.values().map(func(row):return {"kind":row.kind,"unit":row.unit.unit_id,"at":row.unit.global_position,"goal":row.points[row.index],"arrived":row.arrived})
	result.checks.append(["actual paired barter completed",duty.traded>0])
	result.checks.append(["one input converted to cooked meal and actually served",duty.cooked>0 and duty.cook_delivery>0 and duty.served>0])
	result.checks.append(["two actual residents gathered at tavern for meal",duty.gatherings>0])
	result.checks.append(["conserved review goods and fiber",duty.stocks.stall_food+duty.stocks.kitchen_raw+duty.stocks.kitchen_meals+duty.stocks.carried_meals+duty.stocks.tavern_meals+duty.stocks.consumed==8 and duty.stocks.stall_fiber+duty.stocks.customer_fiber==8])
	result.checks.append(["visited occupied chief court",duty.audiences>0])
	result.checks.append(["actual multi-point patrol",duty.patrol_hits>=4])
	# Huts are native solid buildings, not enterable shelters. Select four
	# distinct ground slots on their leeward/protected side where possible.
	# Broader angle/radius search prevents a rock or slope from deleting a
	# resident's shelter assignment; never teleport or disable collision.
	var threat:Vector3=gate.at
	var shelter_covered:=0
	for hut in state.get_faction_buildings(0,"SLEEPING_HUT",true):
		var away:Vector3=hut.global_position-threat
		away.y=0.0
		away=away.normalized()
		var added:=0
		for angle in [0.0,24.0,-24.0,48.0,-48.0,72.0,-72.0,105.0,-105.0,150.0,-150.0,180.0]:
			if added>=4:break
			for radius in [3.8,4.8,5.6]:
				var at:Vector3=state.ground_for_overhaul(hut.global_position+away.rotated(Vector3.UP,deg_to_rad(angle))*radius)
				if not _safe(state,at) or duty.shelter_slots.any(func(slot):return slot.at.distance_to(at)<1.25):continue
				var delta:Vector2=Vector2(at.x-threat.x,at.z-threat.z)
				var to_hut:=Vector2(hut.global_position.x-threat.x,hut.global_position.z-threat.z)
				var t:=clampf(to_hut.dot(delta)/maxf(delta.length_squared(),.001),0.0,1.0)
				var leeward:=t>0.0 and t<1.0 and (delta*t-to_hut).length()<1.35
				duty.shelter_slots.append({"at":at,"hut":hut,"leeward":leeward})
				if leeward:shelter_covered+=1
				added+=1
				if added>=4:break
	result.shelter_slots=duty.shelter_slots.size()
	result.leeward_slots=shelter_covered
	var fid:=1
	state.set_diplomatic_state(0,fid,Data.DiplomaticState.AT_WAR)
	var hostile_at:=_partner(state,sentry_actor.global_position)
	var hostile:Node=state.faction_controllers[fid].spawn_colonist(hostile_at,Data.Lineage.STALKER,0,Data.Role.WARRIOR)
	hostile.set_role_and_class(Data.Role.WARRIOR,Data.WarriorClass.SPEARMAN)
	hostile.set_physics_process(false) # reproducible visible aggressor fixture
	for i in 2700:
		await scene.process_frame
		if i%6==0 and is_instance_valid(camera):
			await _record(scene,folder,result.captures)
			result.captures+=1
		if duty.alarm and duty.shelter_assigned>0 and duty.shelter_arrivals>=duty.shelter_assigned:break
	result.checks.append(["actual hostile detection and independent horn cue",duty.alarm and duty.horn_events==1])
	result.shelter_station_diagnostics=duty.duties.values().filter(func(row):return row.kind=="SHELTER").map(func(row):return {"unit":row.unit.unit_id,"at":row.unit.global_position,"goal":row.points[row.index],"arrived":row.arrived})
	result.checks.append(["adult civilians moved to native hut shelter sites",duty.shelter_assigned>0 and duty.shelter_arrivals==duty.shelter_assigned and duty.shelter_assigned==duty.shelter_eligible])
	var before_count:=duty.duties.size()
	duty.stand_down()
	result.checks.append(["stand-down releases shelter actors",duty.duties.values().all(func(row):return row.kind!="SHELTER") and duty.duties.size()<before_count])
	duty.cancel_all()
	result.checks.append(["all review duties and leases removed",duty.duties.is_empty() and units.all(func(u):return not u.has_meta("capital_ground_duty"))])
	result.events=duty.records
	result.stocks=duty.stocks
	result.patrol_hits=duty.patrol_hits
	result.shelter_eligible=duty.shelter_eligible
	result.shelter_assigned=duty.shelter_assigned
	result.shelter_arrivals=duty.shelter_arrivals
	result.horn_events=duty.horn_events
	result.recovery_steps=duty.recovery_steps
	result.shelter_reroutes=duty.shelter_reroutes
	result.cook_delivery=duty.cook_delivery
	result.gatherings=duty.gatherings
	result.closeups=closeups.keys()
	if is_instance_valid(hostile):hostile.queue_free()
	return result
