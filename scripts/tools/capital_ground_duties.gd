extends RefCounted
## Opt-in real actor ground duties for model-city proof. Movement is native;
## public-space stocks are an isolated civic ledger, not campaign economy.
const Data = preload("res://scripts/core/game_data.gd")
const Eligibility=preload("res://scripts/tools/capital_civic_eligibility.gd")
var state:Node
var duties:Dictionary={}
var records:Array=[]
var alarm:=false
var horn_events:=0
var stocks:Dictionary={"stall_food":8,"stall_fiber":0,"customer_fiber":8,"kitchen_raw":0,"kitchen_meals":0,"carried_meals":0,"tavern_meals":0,"consumed":0}
var traded:=0
var cooked:=0
var served:=0
var patrol_hits:=0
var shelter_arrivals:=0
var arrived_shelter:Dictionary={}
var recovery_steps:=0
var shelter_reroutes:=0
var audiences:=0
var cook_delivery:=0
var gatherings:=0
var serve_point:=Vector3.INF
var shelter_slots:Array=[]
var shelter_assigned:=0
var shelter_eligible:=0

func init(game:Node)->void:
	state=game

func assign(u:Node,kind:String,points:Array,lease:Node=null)->bool:
	if not is_instance_valid(u) or u.is_leader or u.is_child or u.is_dead or u.is_wounded or u.has_meta("capital_guard_duty") or u.has_meta("capital_ground_duty") or points.is_empty():
		return false
	if not Eligibility.refusal(state,u,kind).is_empty():return false
	if float(u._carry_amount)>0.0 and kind!="SHELTER":return false
	if lease!=null and state.activity_registry.reserve(u.unit_id,"CAPITAL_REVIEW_"+kind,lease,5.0,8)<0:return false
	u.set_meta("capital_ground_duty",self)
	if state.has_meta("capital_review_labels") and kind!="SHELTER":
		var label:=Label3D.new()
		label.name="CapitalReviewRole"
		label.text=kind.replace("_"," ")
		label.position=Vector3(0,2.35,0)
		label.font_size=36
		label.outline_size=7
		label.pixel_size=.007
		label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		label.modulate=Color(1.0,.9,.65)
		u.add_child(label)
	if u._overhaul_route!=null:u._overhaul_route.cancel()
	u._solid_target_from=Vector3.INF
	u.relax_activity=""
	duties[u.unit_id]={"unit":u,"kind":kind,"points":points.duplicate(),"index":0,"hold":0.0,"arrived":false,"lease":lease,"done":false,"progress":u.global_position,"stall":0.0,"escape":Vector3.INF,"escape_time":0.0,"escape_start":u.global_position,"escape_failures":[],"failed_targets":[]}
	_event(u,"assigned "+kind)
	return true

func _event(u:Node,event:String)->void:
	records.append({"unit":u.unit_id,"event":event,"position":u.global_position,"frame":Engine.get_physics_frames()})

func release(u:Node)->void:
	if not is_instance_valid(u) or not duties.has(u.unit_id):return
	if u.has_meta("capital_review_food_carry"):
		u.remove_meta("capital_review_food_carry")
		stocks.kitchen_meals+=stocks.carried_meals
		stocks.carried_meals=0
	u.remove_meta("capital_ground_duty")
	var label:Node=u.get_node_or_null("CapitalReviewRole")
	if is_instance_valid(label):label.queue_free()
	u.relax_activity=""
	state.activity_registry.release_unit(u.unit_id)
	duties.erase(u.unit_id)
	_event(u,"native schedule restored")

func cancel_all()->void:
	for row in duties.values().duplicate():release(row.unit)

func call_alarm(sentry:Node,enemy:Node)->bool:
	if alarm or not is_instance_valid(enemy) or enemy.is_dead or not state.is_hostile(sentry.faction_id,enemy.faction_id):return false
	alarm=true
	var sm:=state.get_node_or_null("/root/SoundManager")
	if sm!=null and sm.play_sfx_3d("warhorn",sentry.global_position,0.0,-3.0):horn_events+=1
	_event(sentry,"real hostile detected; shelter alarm")
	var available:=shelter_slots.duplicate()
	for u in state.get_faction_units(sentry.faction_id,true):
		if u.is_leader or u.is_child or u.is_dead or u.is_wounded or u.role==Data.Role.WARRIOR:continue
		shelter_eligible+=1
		if available.is_empty():continue
		if duties.has(u.unit_id):release(u)
		available.sort_custom(func(a,b):return _slot_cost(u,a.at)<_slot_cost(u,b.at))
		var slot:Dictionary=available.pop_front()
		if assign(u,"SHELTER",[slot.at],slot.hut):shelter_assigned+=1
	return true

func stand_down()->void:
	alarm=false
	for row in duties.values().duplicate():
		if row.kind=="SHELTER":release(row.unit)

func _slot_cost(u:Node,p:Vector3)->float:
	var nav:RefCounted=state.valley_nav
	return u.global_position.distance_squared_to(p)+(0.0 if nav.can_start_leg(u.global_position,p) else 400.0)

func _reset_route(u:Node)->void:
	if u._overhaul_route!=null:u._overhaul_route.cancel()
	u._solid_target_from=Vector3.INF

func _direct_escape(u:Node,target:Vector3)->void:
	# Native CharacterBody/OverhaulMotion still owns actual movement and
	# collision. Skip route-worker latency ONLY for a prevalidated short leg.
	var diff:Vector3=target-u.global_position
	diff.y=0.0
	var dir:=diff.normalized()
	var speed:float=u.move_speed*.85*u.hit_movement_multiplier()
	u.velocity.x=dir.x*speed
	u.velocity.z=dir.z*speed
	u.solid_goal_distance=diff.length()

func _alternate_shelter(u:Node,row:Dictionary)->bool:
	var nav:RefCounted=state.valley_nav
	var occupied:Array=[]
	for other in duties.values():
		if other!=row and other.kind=="SHELTER":occupied.append(other.points[other.index])
	var old:Vector3=row.points[row.index]
	row.failed_targets.append(old)
	var options:Array=[]
	for slot in shelter_slots:
		if not is_instance_valid(slot.hut) or slot.hut.is_destroyed:continue
		if occupied.any(func(p):return p.distance_to(slot.at)<.5):continue
		if row.failed_targets.any(func(p):return p.distance_to(slot.at)<.5):continue
		if not nav.can_start_leg(u.global_position,slot.at):continue
		options.append(slot)
	options.sort_custom(func(a,b):return _slot_cost(u,a.at)<_slot_cost(u,b.at))
	for slot in options:
		state.activity_registry.release_unit(u.unit_id)
		if state.activity_registry.reserve(u.unit_id,"CAPITAL_REVIEW_SHELTER",slot.hut,5.0,8)<0:
			state.activity_registry.reserve(u.unit_id,"CAPITAL_REVIEW_SHELTER",row.lease,5.0,8)
			continue
		row.points=[slot.at]
		row.index=0
		row.lease=slot.hut
		row.escape=Vector3.INF
		row.escape_failures.clear()
		row.stall=0.0
		row.arrived=false
		_reset_route(u)
		shelter_reroutes+=1
		_event(u,"alternate unused walkable hut shelter reserved")
		return true
	return false

func _walk_duty(u:Node,row:Dictionary,goal:Vector3,dt:float)->void:
	var nav:RefCounted=state.valley_nav
	# A crowded hearth can pin actors behind stationary NPCs. Use an actual
	# nearby open walkable sidestep, then resume the original native route.
	# No teleport, collider disable, forced hit or global movement changes.
	if u.global_position.distance_squared_to(row.progress)>.16:
		row.progress=u.global_position
		row.stall=0.0
	else:row.stall+=dt
	var escape:Vector3=row.escape
	if escape.is_finite():
		row.escape_time+=dt
		if u.global_position.distance_to(escape)<.65 or row.escape_time>3.0:
			if u.global_position.distance_to(escape)>=.65 and u.global_position.distance_to(row.escape_start)<.7:
				row.escape_failures.append(escape)
			row.escape=Vector3.INF
			row.stall=0.0
			_reset_route(u)
		else:
			_direct_escape(u,escape)
			return
	if row.stall>1.5:
		row.stall=0.0
		if row.kind=="SHELTER" and row.escape_failures.size()>=2 and _alternate_shelter(u,row):
			return
		var direction:Vector3=goal-u.global_position
		direction.y=0
		direction=direction.normalized()
		var best:=Vector3.INF
		var score:=INF
		for angle in [65.0,-65.0,105.0,-105.0,145.0,-145.0,0.0]:
			for dist in [2.0,3.0]:
				var p:Vector3=state.ground_for_overhaul(u.global_position+direction.rotated(Vector3.UP,deg_to_rad(angle))*dist)
				if not p.is_finite() or nav.is_cell_blocked(nav.world_to_cell(p)) or not nav.can_start_leg(u.global_position,p) or not state.world_node.footprint_obstruction(p,.46).is_empty():continue
				if row.escape_failures.any(func(q):return q.distance_to(p)<.75):continue
				var people:Array=state.spatial_index.query_units_in_radius(p,1.15)
				var cost:float=p.distance_to(goal)+float(people.size())*12.0
				if cost<score:
					best=p
					score=cost
		_reset_route(u)
		if best.is_finite():
			row.escape=best
			row.escape_time=0.0
			row.escape_start=u.global_position
			recovery_steps+=1
			_event(u,"crowd sidestep toward unoccupied walkable space")
			_direct_escape(u,best)
			return
	u._steer_toward(goal,u.move_speed*(1.0 if row.kind=="SHELTER" else .88),true)

func think(u:Node,dt:float)->bool:
	if not duties.has(u.unit_id):return false
	var row:Dictionary=duties[u.unit_id]
	if u.is_dead or u.is_wounded or u.is_out_of_commission():
		release(u)
		return false
	if row.lease!=null and (not is_instance_valid(row.lease) or row.lease.get("is_destroyed")==true):
		release(u)
		return false
	if row.lease!=null:state.activity_registry.reserve(u.unit_id,"CAPITAL_REVIEW_"+str(row.kind),row.lease,5.0,8)
	if row.kind in ["SENTRY","PATROL"]:
		var enemy:Node=u._find_nearest_enemy_unit(12.0)
		if is_instance_valid(enemy) and state.is_hostile(u.faction_id,enemy.faction_id):
			call_alarm(u,enemy)
			var combat:Script=load("res://scripts/entities/unit_combat_ai.gd")
			combat.fight(u,enemy)
			return true
	var goal:Vector3=row.points[row.index]
	var distance:=Vector2(goal.x-u.global_position.x,goal.z-u.global_position.z).length()
	if distance>1.05:
		u.relax_activity=""
		row.arrived=false
		_walk_duty(u,row,goal,dt)
		return true
	u.velocity.x=0.0
	u.velocity.z=0.0
	if not row.arrived:
		row.arrived=true
		row.hold=0.0
		_event(u,"arrived "+str(row.kind)+" waypoint "+str(row.index))
		if row.kind=="PATROL":patrol_hits+=1
		elif row.kind=="SHELTER" and not arrived_shelter.has(u.unit_id):
			arrived_shelter[u.unit_id]=true
			shelter_arrivals=arrived_shelter.size()
	row.hold+=dt
	match row.kind:
		"PATROL":
			u.relax_activity="RELAX_SCAN"
			if row.hold>=.6:
				row.index=(int(row.index)+1)%row.points.size()
				_reset_route(u)
				row.arrived=false
		"SENTRY":u.relax_activity="RELAX_SCAN"
		"SHELTER":
			u.relax_activity="RAIN_SHELTER"
			if not alarm:release(u)
		"MARKET":
			u.relax_activity="RELAX_GESTURE"
			for other in duties.values():
				if other.kind=="MERCHANT" and other.arrived and not row.done and other.unit.global_position.distance_to(u.global_position)<3.2 and row.hold>=1.0 and stocks.stall_food>0 and stocks.customer_fiber>0:
					stocks.stall_food-=1
					stocks.stall_fiber+=1
					stocks.customer_fiber-=1
					stocks.kitchen_raw+=1
					traded+=1
					row.done=true
					_event(u,"paired barter transfer; local review stock")
					break
			if row.done and row.hold>=2.0:release(u)
		"MERCHANT":u.relax_activity="RELAX_GESTURE"
		"COOK":
			u.relax_activity="WORK_CRAFT"
			if row.hold>=2.0 and stocks.kitchen_raw>0 and serve_point.is_finite() and not row.done:
				stocks.kitchen_raw-=1
				stocks.kitchen_meals+=1
				cooked+=1
				_event(u,"communal meal prepared (review stock)")
				stocks.kitchen_meals-=1
				stocks.carried_meals+=1
				row.kind="MEAL_DELIVERY"
				var label:Label3D=u.get_node_or_null("CapitalReviewRole")
				if is_instance_valid(label):label.text="MEAL DELIVERY"
				row.points=[serve_point]
				row.index=0
				row.arrived=false
				row.hold=0.0
				row.done=false
				u.set_meta("capital_review_food_carry",true)
				_reset_route(u)
		"MEAL_DELIVERY":
			if not row.done and stocks.carried_meals>0:
				stocks.tavern_meals+=stocks.carried_meals
				stocks.carried_meals=0
				u.remove_meta("capital_review_food_carry")
				cook_delivery+=1
				row.done=true
				_event(u,"meal physically carried to tavern")
			u.relax_activity="RELAX_GESTURE"
			if row.done and row.hold>=1.2:release(u)
		"TAVERN_HOST":
			u.relax_activity="RELAX_GESTURE"
		"TAVERN":
			u.relax_activity="RELAX_GESTURE"
			for other in duties.values():
				if other.kind=="TAVERN_HOST" and other.arrived and other.unit.global_position.distance_to(u.global_position)<3.3:
					u._face_point(other.unit.global_position)
					other.unit._face_point(u.global_position)
					if row.hold>=2.0 and not row.done and stocks.tavern_meals>0:
						stocks.tavern_meals-=1
						stocks.consumed+=1
						served+=1
						gatherings+=1
						row.done=true
						_event(u,"host and patron exchange communal meal")
					break
			if row.done and row.hold>=4.0:release(u)
		"COURT":
			u.relax_activity="RELAX_GESTURE"
			var leader:Node3D=state.get_faction_leader(u.faction_id)
			if is_instance_valid(leader) and leader.global_position.distance_to(u.global_position)<3.2 and row.hold>=1.2 and not row.done:
				u._face_point(leader.global_position)
				row.done=true
				audiences+=1
				_event(u,"chief physically present for audience")
			if row.done and row.hold>=3.0:release(u)
		_:release(u)
	return true
