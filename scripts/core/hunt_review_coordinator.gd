extends RefCounted
## EN2 opt-in native hunt coordinator.
## No combat/damage authority; actual wildlife death calls claim_native_death.
const Ledger = preload("res://scripts/core/hunt_claim_ledger.gd")
const Envelope = preload("res://scripts/core/hunt_save_envelope.gd")
const CargoVisual = preload("res://scripts/entities/carry_load.gd")
const COOK_SECONDS := 6.0
const NATIVE_WORK_CRAFT := 3 # UnitAIRoutines.WorkActivity.CRAFT
var ledger:Ledger=Ledger.new()
var state:Node
var party:Dictionary={}
var selected:Dictionary={}
var rows:Dictionary={}
var serial:=1
var events:Array=[]
var auto_mode:=false
var auto_next:Dictionary={}
var raw_replacement_routes:Dictionary={}

func setup(game_state:Node)->void:
	state=game_state
	auto_mode="--earthroot-hunt-auto" in OS.get_cmdline_user_args()

func enabled()->bool:
	return is_instance_valid(state) and "--earthroot-hunt-review" in OS.get_cmdline_user_args()

func _event(kind:String,extra:Dictionary={}) -> void:
	var e:=extra.duplicate(true);e.kind=kind;e.tick=Engine.get_physics_frames();events.append(e)
	print("HUNT REVIEW ",e)

func _units(fid:int,ids:Array)->Array:
	return state.get_faction_units(fid,true).filter(func(u):return not u.has_meta("personal_party_duty") and int(u.unit_id) in ids and not u.is_dead and not u.is_child and not u.is_wounded and not u.is_leader and not u._mounted and int(u.role)==GameData.Role.HUNTER and float(u.hp)>=float(u.max_hp)*.22 and float(u._carry_amount)<=0.0 and not u.has_meta("hunt_review_retreat"))

func _eligible_ids(fid:int,ids:Array)->Array:
	return _units(fid,ids).map(func(u):return int(u.unit_id))

func select_prey(fid:int,animal:Node,ids:Array,required:int)->bool:
	if not enabled() or not state.factions.has(fid) or selected.has(fid) or not is_instance_valid(animal):return false
	if fid not in state.get_meta("earthroot_review_owners",[]):return false
	for row in rows.values():
		if row.owner==fid and row.phase!="delivered":return false
	if animal.has_meta("review_hunt_source_token") or animal.has_meta("review_capture_target") or animal.is_dead or animal.is_boss or animal.is_raiding or animal.is_arena_opponent or animal.owner_faction>=0 or animal.has_meta("shrine_opponent") or animal.has_meta("opening_foe") or not animal.cave_actor_id.is_empty():return false
	if str(animal.animal_type) not in ["DEER","BOAR"] or not str(animal.regional_species).is_empty():return false
	var site:String=state.settlement_registry.site_for_faction(fid)
	if processing_enabled():
		var hearth:Node3D=_hearth(fid)
		if not is_instance_valid(hearth):return false
		var prep:Vector3=_prep_site(hearth)
		if not prep.is_finite() or not (_cook_site(hearth,prep).position as Vector3).is_finite():return false
	if site.is_empty() or required<1 or ids.size()<required or _eligible_ids(fid,ids).size()!=ids.size():return false
	if animal.global_position.distance_to(state.factions[fid].camp_position)>55.0:return false
	if recoverable_enabled():
		var plan:Dictionary=_direct_hunt_plan(fid,animal,ids,required)
		if not str(plan.why).is_empty():
			_event("recoverable_rejected",{"owner":fid,"type":str(animal.animal_type),"plan":plan})
			return false
		_event("recoverable_route",{"owner":fid,"type":str(animal.animal_type),"plan":plan,"party":ids})
	var token:="review_hunt_%d"%serial;serial+=1
	party[fid]=ids.duplicate();selected[fid]={"animal":animal,"token":token,"site":site,"required":required,"type":str(animal.animal_type),"party_damage":{}}
	animal.set_meta("review_hunt_source_token",token)
	for u in _units(fid,ids):u.set_meta("hunt_review_member",true)
	_event("selected",{"owner":fid,"source":token,"type":str(animal.animal_type),"party":ids})
	return true

func target_for(u:Node)->Node:
	if not enabled() or not selected.has(int(u.faction_id)) or int(u.unit_id) not in party.get(int(u.faction_id),[]):return null
	var animal:Variant=selected[int(u.faction_id)].get("animal")
	return animal if is_instance_valid(animal) and not animal.is_dead else null

## Must be called exactly at the real death material credit path. True means
## material payload belongs to ledger, so native instant payout is suppressed.
## Dedicated review owner path only for the actual selected native surplus
## adult in a constructed pen. The native pen still chooses and kills the animal.
func register_pen_harvest(animal:Node,pen:Node3D)->bool:
	if not processing_enabled() or "--earthroot-husbandry-review" not in OS.get_cmdline_user_args() or not is_instance_valid(animal) or not is_instance_valid(pen):return false
	var fid:int=pen.faction_id
	if fid!=0 or selected.has(fid) or pen.building_type!="ANIMAL_PEN" or not pen.is_constructed or animal.owner_faction!=fid or animal.is_dead or animal.animal_type not in ["DEER","BOAR"] or not str(animal.regional_species).is_empty():return false
	if animal.maturity_remaining>0.0 or animal.rider_unit_id!=0 or animal.bonded_rider_id!=0 or not animal in pen.get_herd() or animal.global_position.distance_to(pen.global_position)>4.0:return false
	var adults:Array=pen.get_herd().filter(func(a):return a.animal_type==animal.animal_type and a.maturity_remaining<=0.0 and a.rider_unit_id==0 and a.bonded_rider_id==0 and a.global_position.distance_to(pen.global_position)<=4.0)
	if adults.size()<3:return false
	if "--earthroot-mixed-herd-review" in OS.get_cmdline_user_args() and state.has_meta("earthroot_husbandry_review"):
		var mixed:Variant=state.get_meta("earthroot_husbandry_review")
		if mixed.pen==pen and mixed.mixed_herd_enabled() and not mixed.validates_mixed_harvest(animal,pen):return false
	for row in rows.values():
		if row.owner==fid and row.phase!="delivered":return false
	var ids:Array=state.get_faction_units(fid,true).map(func(u):return int(u.unit_id))
	var eligible:Array=_units(fid,ids)
	var required:int=2 if animal.animal_type=="BOAR" else 1
	if eligible.size()<required:return false
	eligible.sort_custom(func(a,b):return a.global_position.distance_squared_to(animal.global_position)<b.global_position.distance_squared_to(animal.global_position))
	var group:Array=eligible.slice(0,mini(2,eligible.size())).map(func(u):return int(u.unit_id))
	var site:String=state.settlement_registry.site_for_faction(fid)
	if site.is_empty() or not is_instance_valid(_hearth(fid)) or not is_instance_valid(_station(fid)):return false
	var token:="review_hunt_%d"%serial;serial+=1
	party[fid]=group;selected[fid]={"animal":animal,"token":token,"site":site,"required":required,"type":str(animal.animal_type),"party_damage":{},"pen_harvest":true}
	animal.set_meta("review_hunt_source_token",token)
	for u in _units(fid,group):u.set_meta("hunt_review_member",true)
	_event("pen_harvest_selected",{"owner":fid,"source":token,"livestock":int(animal.livestock_id),"party":group})
	return true

func note_native_hit(animal:Node,attacker:Node,fid:int,applied:float)->void:
	if not enabled() or applied<=0.0 or not is_instance_valid(attacker) or not selected.has(fid):return
	var who:Variant=attacker.get("unit_id")
	if who==null or int(who) not in party.get(fid,[]):return
	var h:Dictionary=selected[fid]
	if h.animal!=animal or animal.get_meta("review_hunt_source_token","")!=h.token:return
	var contributors:Dictionary=h.party_damage
	contributors[int(who)]=float(contributors.get(int(who),0.0))+applied
	_event("party_native_hit",{"source":h.token,"unit":int(who),"damage":applied})

func claim_native_death(animal:Node,killer:Node,fid:int,payload:Dictionary)->bool:
	if not enabled() or not is_instance_valid(animal):return false
	if animal.has_meta("review_hunt_paid_claim"):return true
	if not selected.has(fid):return false
	var h:Dictionary=selected[fid]
	if h.animal!=animal or animal.get_meta("review_hunt_source_token","")!=h.token:return false
	if h.get("pen_harvest",false):
		if is_instance_valid(killer) or animal.owner_faction!=fid:return false
		_event("native_pen_finish",{"source":h.token,"livestock":int(animal.livestock_id),"owner":fid})
	else:
		if not is_instance_valid(killer):return false
		var who:Variant=killer.get("unit_id")
		if who==null or h.party_damage.is_empty():
			_event("unqualified_death",{"source":h.token,"faction":fid,"killer":int(who) if who!=null else -1})
			return false
		var assisted:bool=int(who) not in party.get(fid,[])
		_event("native_finish",{"source":h.token,"killer":int(who),"assisted":assisted,"contributors":h.party_damage.duplicate(true)})
	var claim:int=ledger.acquire(h.token,h.site,fid,payload,h.required)
	if claim<1:return false
	animal.set_meta("review_hunt_paid_claim",claim)
	var at:Vector3=animal.global_position
	var prop:=_make_carcass(str(h.type),at)
	var native_visual:Variant=animal.get("_visual_root")
	if is_instance_valid(native_visual):prop.hide()
	rows[claim]={"id":claim,"owner":fid,"site":h.site,"type":h.type,"position":at,"prop":prop,"phase":"pickup","carriers":[],"required":h.required,"party":party[fid].duplicate(),"native_visual":native_visual}
	selected.erase(fid)
	_event("native_death_claim",{"id":claim,"owner":fid,"payload":payload,"position":str(at),"before":state.factions[fid].resources.duplicate(true)})
	return true

func note_deferred(animal:Node,fid:int)->void:
	var id:int=int(animal.get_meta("review_hunt_paid_claim",0))
	if id<1 or not rows.has(id):return
	var before:Dictionary={}
	for e in events:
		if e.kind=="native_death_claim" and int(e.id)==id:before=e.before;break
	if before.is_empty():return
	var material_delta:Dictionary={}
	for key in ["food","hide","bone"]:material_delta[key]=float(state.factions[fid].resources[key])-float(before[key])
	_event("native_deferred",{"id":id,"delta":material_delta})

func _make_carcass(kind:String,at:Vector3)->Node3D:
	var parent:=Node3D.new();parent.name="HuntCargo_"+kind
	state.world_node.add_child(parent)
	parent.global_position=at
	var mesh:Node3D=state.get_node("/root/MeshFactory").build_wildlife_mesh(kind,"","")
	parent.add_child(mesh);mesh.rotation.z=PI/2.0;mesh.position.y=.32
	# Imported marker meshes are hidden by normal wildlife binding. Cargo is
	# purely visual, so hide the same markers without creating a hit-zone rig.
	for marker in mesh.find_children("HitZone_*","MeshInstance3D",true,false):marker.hide()
	var anim:=mesh.find_child("BiteAnimation",true,false) as AnimationPlayer
	if anim!=null:
		if anim.has_animation(&"Death"):
			anim.play(&"Death");anim.advance(0.0);anim.seek(anim.get_animation(&"Death").length,true);anim.pause()
		else:anim.stop()
	# A shared wooden litter makes the two grips readable without adding physics
	# or a second carcass. It is shown only once the actual group carries it.
	if kind=="BOAR":
		var litter:=Node3D.new();litter.name="CarryLitter";parent.add_child(litter)
		var mat:=StandardMaterial3D.new();mat.albedo_color=Color("#705033");mat.roughness=.93
		for x in [-.28,.28]:
			var pole:=CylinderMesh.new();pole.top_radius=.033;pole.bottom_radius=.045;pole.height=2.0;pole.radial_segments=6;pole.material=mat
			var mi:=MeshInstance3D.new();mi.mesh=pole;litter.add_child(mi);mi.rotation.x=PI/2.0;mi.position=Vector3(x,-.10,0)
		litter.hide()
	# Collision is deliberately not created. Native original dead animal cleans up normally.
	return parent

func lean_review_enabled()->bool:
	return enabled() and processing_enabled() and "--earthroot-lean-days-review" in OS.get_cmdline_user_args()

## Existing credited native Food only, unique active owner site, one pending real load.
func prioritize_pending_provision(fid:int)->bool:
	if not lean_review_enabled() or not state.factions.has(fid):return false
	var active:Array=state.settlement_registry.sites.values().filter(func(site):return int(site.owner_faction_id)==fid and site.status=="ACTIVE")
	if active.size()!=1:return false
	var demand:float=state.get_daily_food_cost(fid)
	if demand<=0.0 or float(state.factions[fid].resources.food)>=2.0*demand:return false
	for row in rows.values():
		if int(row.owner)==fid and row.site==active[0].id and row.phase!="delivered":
			var claim:Dictionary=ledger.inspect_claim(row.id,row.site,row.owner)
			if not claim.is_empty() and claim.state!=Ledger.CLAIMED:return true
	return false

## Small presentation-only drying strips at existing raw prep location; visible
## only during the first actual native timed preparation, never spendable food.
func _lean_strips(row:Dictionary)->void:
	if not lean_review_enabled():return
	var existing:Variant=row.get("lean_strips")
	var active:bool=row.phase=="station" and int(row.get("cook_step",0))==0 and float(row.get("cook_time",0.0))>0.0 and Engine.get_physics_frames()-int(row.get("last_cook_tick",0))<20
	if not active:
		if is_instance_valid(existing):existing.hide()
		return
	if not is_instance_valid(existing):
		var frame:=Node3D.new();frame.name="LeanPrepVisual"
		state.world_node.add_child(frame);frame.global_position=row.position+Vector3(0,0,-.85)
		var wood:=StandardMaterial3D.new();wood.albedo_color=Color("#5d4630");wood.roughness=.94
		var meat:=StandardMaterial3D.new();meat.albedo_color=Color("#935b43");meat.roughness=.9
		for i in 2:
			var pole:=BoxMesh.new();pole.size=Vector3(.045,.8,.045);pole.material=wood
			var part:=MeshInstance3D.new();part.mesh=pole;frame.add_child(part);part.position=Vector3(-.35+.7*i,.4,0)
		var cross:=BoxMesh.new();cross.size=Vector3(.85,.04,.045);cross.material=wood
		var rail:=MeshInstance3D.new();rail.mesh=cross;frame.add_child(rail);rail.position.y=.78
		for i in 3:
			var strip:=BoxMesh.new();strip.size=Vector3(.11,.25,.035);strip.material=meat
			var piece:=MeshInstance3D.new();piece.mesh=strip;frame.add_child(piece);piece.position=Vector3(-.23+.23*i,.63,0);piece.rotation.z=.12*float(i-1)
		row["lean_strips"]=frame
		existing=frame
	existing.show()

func processing_enabled()->bool:
	return enabled() and "--earthroot-processing-review" in OS.get_cmdline_user_args()

func _hearth(fid:int)->Node3D:
	var fires:Array=state.get_faction_buildings(fid,"CAMPFIRE",true)
	return fires[0] if not fires.is_empty() else null

## Choose a real dry, unobstructed prep point adjacent to the existing hearth
## dressing. Do not park a carcass across the roast-spit or social seats.
func _prep_site(hearth:Node3D,approach:Vector3=Vector3.INF)->Vector3:
	var props:Variant=hearth.get("_settlement_props")
	var dressing:Array=props.get_children() if is_instance_valid(props) else []
	var roast:Vector3=hearth.global_position
	if is_instance_valid(props) and is_instance_valid(props.get_node_or_null("roast_spit")):roast=props.get_node("roast_spit").global_position
	var best:=Vector3.INF
	var best_score:=INF
	for radius in [4.8,5.5,6.2,6.8]:
		for i in 20:
			var angle:=TAU*float(i)/20.0
			var pos:Vector3=state.ground_for_overhaul(hearth.global_position+Vector3(cos(angle),0,sin(angle))*radius)
			if not pos.is_finite() or not state.world_node.footprint_obstruction(pos,1.0).is_empty():continue
			if state.valley_nav.is_cell_blocked(state.valley_nav.world_to_cell(pos)):continue
			if approach.is_finite():
				var nav=state.get_overhaul_navigation()
				if nav==null or not nav.can_traverse(approach,pos):continue
			if dressing.any(func(d):return d is Node3D and d.global_position.distance_to(pos)<float(d.get_meta("dressing_radius",.8))+1.15):continue
			var score:float=pos.distance_to(roast)+.3*radius
			if score<best_score:best_score=score;best=pos
	return best

func _cook_site(hearth:Node3D,raw:Vector3,approach:Vector3=Vector3.INF)->Dictionary:
	var props:Variant=hearth.get("_settlement_props")
	var roast:Node3D=props.get_node_or_null("roast_spit") if is_instance_valid(props) else null
	var focus:Vector3=roast.global_position if is_instance_valid(roast) else hearth.global_position
	var dressing:Array=props.get_children() if is_instance_valid(props) else []
	var best:=Vector3.INF;var score:=INF
	for radius in ([1.45,1.8,2.1] if is_instance_valid(roast) else [3.0,3.4]):
		for i in 16:
			var angle:=TAU*float(i)/16.0
			var at:Vector3=state.ground_for_overhaul(focus+Vector3(cos(angle),0,sin(angle))*radius)
			if not at.is_finite() or not state.world_node.footprint_obstruction(at,.45).is_empty() or state.valley_nav.is_cell_blocked(state.valley_nav.world_to_cell(at)):continue
			if approach.is_finite():
				var nav=state.get_overhaul_navigation()
				if nav==null or not nav.can_traverse(approach,at):continue
			if dressing.any(func(d):return d is Node3D and d.global_position.distance_to(at)<float(d.get_meta("dressing_radius",.8))+.4):continue
			var cost:float=at.distance_to(raw)+radius*.35
			if cost<score:score=cost;best=at
	return {"position":best,"focus":focus}

func _bundle(at:Vector3)->Node3D:
	# Use existing native wrapped cargo geometry, not a fake new resource.
	var node:Node3D=CargoVisual.build("bundle")
	node.name="PreparedHuntBundle"
	state.world_node.add_child(node);node.global_position=at+Vector3.UP*.12
	return node

## Observer of the actual synchronous daily debit; no extra payment.
func note_ration(fid:int,before:float,after:float,required:float,paid:float)->void:
	if processing_enabled() and fid in state.get_meta("earthroot_review_owners",[]):
		_event("native_ration",{"owner":fid,"day":int(state.day_count)-1,"before":before,"after":after,"required":required,"paid":paid})

func _deposit(row:Dictionary)->bool:
	var id:int=row.id;var fid:int=row.owner
	var material:Dictionary=ledger.claim_deposit(id,row.site,fid)
	if material.is_empty():return false
	var before:Dictionary=state.factions[fid].resources.duplicate(true)
	for key in material:state.add_resource(fid,key,float(material[key]))
	var credited:Dictionary={}
	for key in material:credited[key]=float(state.factions[fid].resources[key])-float(before[key])
	_clear_pose(row.party,fid)
	var strips:Variant=row.get("lean_strips")
	if is_instance_valid(strips):strips.queue_free()
	row.phase="delivered";_event("deposited",{"id":id,"owner":fid,"payload":material,"credited":credited})
	if is_instance_valid(row.prop):row.prop.queue_free()
	return true

func hearth_recovery_enabled()->bool:
	return processing_enabled() and "--whole-day-hearth-recovery-review" in OS.get_cmdline_user_args()

func _hold_raw(u:Node,row:Dictionary,reason:String)->bool:
	u.velocity.x=0.0;u.velocity.z=0.0
	if str(row.get("recovery_hold",""))!=reason:
		row.recovery_hold=reason
		_event("raw_recovery_hold",{"id":row.id,"owner":row.owner,"reason":reason})
		if int(row.owner)==0:state.push_log("Hunt cargo waiting: "+reason,"warning")
	return true

func _clear_raw_hold(row:Dictionary)->void:
	if not row.has("recovery_hold"):return
	_event("raw_recovery_resumed",{"id":row.id,"owner":row.owner,"reason":row.recovery_hold})
	row.erase("recovery_hold")

func _reset_raw_station(row:Dictionary)->void:
	for key in ["prep_point","spit_site","prep_cache","spit_cache","station_hearth"]:
		row.erase(key)
	row.cook=0;row.cook_time=0.0;row.cook_step=0;row.at_spit=false
	var strips:Variant=row.get("lean_strips")
	if is_instance_valid(strips):strips.hide()

func hearth_route_review_enabled()->bool:
	return hearth_recovery_enabled() and "--whole-day-hearth-route-review" in OS.get_cmdline_user_args()

func _hearth_route_reason(row:Dictionary)->String:
	return "Clear a reachable hearth route" if hearth_route_review_enabled() and row.get("hearth_route_blocked",false) else "Rebuild a nearby hearth"

func _reachable_hearth(row:Dictionary,fires:Array)->Node3D:
	var nav=state.get_overhaul_navigation()
	if nav==null or not nav.is_ready():return null
	var ids:Array=fires.map(func(f):return f.get_instance_id())
	ids.sort()
	var tick:int=Engine.get_physics_frames()
	var current:Dictionary=row.get("hearth_route_plan",{})
	var same:bool=not current.is_empty() and current.ids==ids and int(current.revision)==int(nav.revision) and current.phase==row.phase
	if same:
		var chosen:Variant=instance_from_id(int(current.get("hearth",0))) if int(current.get("hearth",0))>0 else null
		if is_instance_valid(chosen) and chosen in fires:return chosen
		if tick-int(current.tick)<120:return null
	var local:Array=fires.filter(func(f):return f.global_position.distance_to(row.position)<55.0)
	local.sort_custom(func(a,b):return a.global_position.distance_squared_to(row.position)<b.global_position.distance_squared_to(row.position))
	row.hearth_route_blocked=not local.is_empty()
	var result:Dictionary={"ids":ids,"revision":int(nav.revision),"phase":row.phase,"tick":tick,"hearth":0}
	for fire:Node3D in local:
		var prep:Vector3=row.position if row.phase=="station" and fire.global_position.distance_to(row.position)<=9.0 else _prep_site(fire,row.position)
		if not prep.is_finite():continue
		var cook:Dictionary=_cook_site(fire,prep,prep)
		if not (cook.position as Vector3).is_finite():continue
		result.hearth=fire.get_instance_id();result.prep=prep;result.spit=cook
		row.hearth_route_plan=result;row.hearth_route_blocked=false
		_event("raw_hearth_route_proven",{"id":row.id,"owner":row.owner,"hearth":str(fire.global_position),"prep":str(prep),"spit":str(cook.position),"revision":int(nav.revision)})
		return fire
	row.hearth_route_plan=result
	return null

func _local_recovery_hearth(row:Dictionary)->Node3D:
	var fid:int=row.owner
	# Same active site only: never hand the original claim to another owner.
	if state.settlement_registry.site_for_faction(fid)!=str(row.site):return null
	var fires:Array=state.get_faction_buildings(fid,"CAMPFIRE",true)
	if hearth_route_review_enabled():return _reachable_hearth(row,fires)
	var closest:Node3D=null
	var distance:float=55.0
	for fire:Node3D in fires:
		var d:float=fire.global_position.distance_to(row.position)
		if d<distance:distance=d;closest=fire
	return closest

func _review_site_cache(row:Dictionary,hearth:Node3D,spit:bool)->Vector3:
	var name:String="spit_cache" if spit else "prep_cache"
	var nav=state.get_overhaul_navigation()
	var revision:int=int(nav.revision) if nav!=null else -1
	var tick:int=Engine.get_physics_frames()
	var cache:Dictionary=row.get(name,{})
	var changed:bool=cache.is_empty() or int(cache.get("hearth",0))!=hearth.get_instance_id() or int(cache.get("revision",-1))!=revision
	var invalid:bool=cache.is_empty() or not (cache.get("position",Vector3.INF) as Vector3).is_finite()
	if changed or (invalid and tick-int(cache.get("tick",0))>=120):
		var plan:Dictionary=row.get("hearth_route_plan",{})
		var use_plan:bool=hearth_route_review_enabled() and int(plan.get("hearth",0))==hearth.get_instance_id() and int(plan.get("revision",-2))==revision
		var point:Dictionary=(plan.spit if spit else {"position":plan.prep}) if use_plan else (_cook_site(hearth,row.position) if spit else {"position":_prep_site(hearth)})
		cache=point.duplicate();cache.hearth=hearth.get_instance_id();cache.revision=revision;cache.tick=tick
		row[name]=cache
		if spit:row.spit_site=point
		else:row.prep_point=point.position
	return cache.get("position",Vector3.INF)

func _processing_work(u:Node,row:Dictionary,delta:float)->bool:
	var fid:int=row.owner;var id:int=row.id
	var available:Array=_eligible_ids(fid,row.party)
	if row.phase=="station":
		var recovery:bool=hearth_recovery_enabled()
		var hearth:Node3D=_local_recovery_hearth(row) if recovery else _hearth(fid)
		if not is_instance_valid(hearth):
			if recovery:
				_reset_raw_station(row)
				return _hold_raw(u,row,_hearth_route_reason(row))
			return true
		if recovery:
			if hearth.global_position.distance_to(row.position)>9.0:
				if not ledger.reopen_raw_station(id,row.site,fid):
					return _hold_raw(u,row,"Raw claim cannot be moved")
				_reset_raw_station(row);row.phase="pickup";row.carriers=[]
				_event("raw_station_reopened",{"id":id,"owner":fid,"position":str(row.position),"hearth":str(hearth.global_position)})
				_clear_raw_hold(row)
				return true
			if int(row.get("station_hearth",0))!=hearth.get_instance_id():
				_reset_raw_station(row);row.station_hearth=hearth.get_instance_id()
		if int(row.get("cook",0)) not in available:
			row.cook=int(available[0]) if not available.is_empty() else 0
			row.cook_time=0.0;row.cook_step=0
		if int(u.unit_id)!=int(row.cook):u.velocity.x=0.0;u.velocity.z=0.0;return true
		var tick:int=Engine.get_physics_frames()
		if tick-int(row.get("last_cook_tick",tick))>90 and float(row.get("cook_time",0.0))>0.0:
			_event("cook_reset",{"id":id,"partial_seconds":row.cook_time});row.cook_time=0.0;row.cook_step=0
		row.last_cook_tick=tick
		var at:Vector3=row.position
		var toward:Vector3=at-hearth.global_position;toward.y=0.0
		var target:Vector3=state.ground_for_overhaul(at+(toward.normalized() if toward.length()>.1 else Vector3.RIGHT)*.95)
		var look:Vector3=at
		var cooking:bool=int(row.get("cook_step",0))==1
		if cooking:
			if recovery:_review_site_cache(row,hearth,true)
			elif not row.has("spit_site"):row.spit_site=_cook_site(hearth,at)
			target=row.spit_site.position;look=row.spit_site.focus
		if recovery:
			if not target.is_finite() or state.valley_nav.is_cell_blocked(state.valley_nav.world_to_cell(target)):
				return _hold_raw(u,row,"Clear a safe preparation or cooking spot")
			_clear_raw_hold(row)
		elif not target.is_finite():return true
		u.is_crouching=false
		if u.global_position.distance_to(target)>1.20:
			u._steer_toward(target,u.move_speed*.7,true);return true
		u.velocity.x=0.0;u.velocity.z=0.0;u._face_point(look)
		u._is_working_this_frame=true;u._work_activity=NATIVE_WORK_CRAFT
		if float(row.get("cook_time",0.0))<=0.0:_event("cook_started",{"id":id,"unit":int(u.unit_id),"hearth":str(hearth.global_position)})
		if cooking and not row.get("at_spit",false):
			row.at_spit=true;_event("spit_started",{"id":id,"unit":int(u.unit_id),"focus":str(look),"actual":str(u.global_position)})
		row.cook_time=float(row.get("cook_time",0.0))+delta
		_lean_strips(row)
		if not cooking and row.cook_time>=COOK_SECONDS*.5:
			row.cook_step=1;row.at_spit=false
			_event("raw_prepared",{"id":id,"unit":int(u.unit_id),"seconds":row.cook_time})
			return true
		if cooking and row.cook_time>=COOK_SECONDS and ledger.process_claim(id,row.site,fid):
			# 1:1 review conversion; no food stock until actual store.
			if is_instance_valid(row.prop):row.prop.hide();row.prop.queue_free()
			row.position=state.ground_for_overhaul(u.global_position)
			if not row.position.is_finite():row.position=u.global_position
			row.prop=_bundle(row.position);row.phase="ready";row.ready_carrier=0;row.ready_held=false
			_event("cooked",{"id":id,"seconds":row.cook_time,"unit":int(u.unit_id),"output":ledger.preview_deposit(id,row.site,fid)})
		return true
	if row.phase=="ready":
		var store:Node3D=_station(fid)
		if not is_instance_valid(store):return true
		if int(row.get("ready_carrier",0)) not in available:
			_clear_pose(row.party,fid)
			row.ready_carrier=int(available[0]) if not available.is_empty() else 0
			row.ready_held=false
			row.erase("shelter")
			if is_instance_valid(row.prop):row.prop.global_position=row.position+Vector3.UP*.12
		if int(u.unit_id)!=int(row.ready_carrier):u.velocity.x=0.0;u.velocity.z=0.0;return true
		if _finish_shelter(u,row,delta):return true
		u.is_crouching=false
		if not row.get("ready_held",false):
			if u.global_position.distance_to(row.position)>1.4:u._steer_toward(row.position,u.move_speed*.7,true);return true
			row.ready_held=true;u.set_meta("hunt_review_carry",true)
			_event("prepared_picked_up",{"id":id,"unit":int(u.unit_id)})
		row.position=u.global_position
		if is_instance_valid(row.prop):
			row.prop.global_position=(u as Node3D).to_global(Vector3(0,.98,-.34))
			row.prop.rotation.y=u.rotation.y
		if u.global_position.distance_to(store.global_position)>3.4:u._steer_toward(store.global_position,u.move_speed*.75,true)
		else:
			u.velocity.x=0.0;u.velocity.z=0.0
			_event("prepared_arrived",{"id":id,"owner":fid,"store":str(store.global_position)})
			_deposit(row)
		return true
	return false

func _station(fid:int)->Node3D:
	var candidates:Array=state.get_faction_buildings(fid,"STORAGE_PIT",true)
	return candidates[0] if not candidates.is_empty() else null

func _row_for_unit(u:Node)->Dictionary:
	for row in rows.values():
		if row.owner==int(u.faction_id) and row.phase!="delivered" and int(u.unit_id) in party.get(row.owner,[]):return row
	return {}

func _clear_pose(ids:Array,fid:int)->void:
	for u in state.get_faction_units(fid,true):
		if int(u.unit_id) in ids and u.has_meta("hunt_review_carry"):u.remove_meta("hunt_review_carry")

func broken_haul_enabled(row:Dictionary)->bool:
	return enabled() and "--earthroot-broken-haul-review" in OS.get_cmdline_user_args() and row.type=="BOAR" and int(row.required)==2 and row.phase in ["pickup","carried"]

func raw_approach_review_enabled(row:Dictionary)->bool:
	return broken_haul_enabled(row) and row.phase=="pickup" and "--whole-day-haul-route-review" in OS.get_cmdline_user_args()

func _raw_approach_proven(row:Dictionary,worker:Node3D)->bool:
	if not raw_approach_review_enabled(row):return true
	var nav=state.get_overhaul_navigation()
	if nav==null or not nav.is_ready():return false
	if worker.global_position.distance_to(state.factions[int(row.owner)].camp_position)>100.0 or worker.global_position.distance_to(row.position)>55.0:return false
	var cache:Dictionary=row.get("pickup_route_proof",{})
	var uid:int=worker.unit_id
	var prior:Dictionary=cache.get(uid,{})
	if not prior.is_empty() and int(prior.revision)==int(nav.revision) and (prior.start as Vector3).distance_to(worker.global_position)<.75 and (prior.goal as Vector3).distance_to(row.position)<.25:
		return bool(prior.ok)
	# Conservative local proof, not a full detour solver. Both possible paired
	# handoff positions must be accessible on native ground navigation.
	var ok:bool=nav.can_traverse(worker.global_position,row.position-Vector3.RIGHT*.55) and nav.can_traverse(worker.global_position,row.position+Vector3.RIGHT*.55)
	cache[uid]={"revision":int(nav.revision),"start":worker.global_position,"goal":row.position,"ok":ok}
	row.pickup_route_proof=cache
	if prior.is_empty() or bool(prior.ok)!=ok:_event("raw_approach_proof",{"id":row.id,"worker":uid,"clear":ok,"revision":int(nav.revision)})
	return ok

func _raw_proven_ids(row:Dictionary,ids:Array)->Array:
	if not raw_approach_review_enabled(row):return ids
	return _units(int(row.owner),ids).filter(func(worker):return _raw_approach_proven(row,worker)).map(func(worker):return int(worker.unit_id))

func _raw_pair_wait(row:Dictionary,waiting:bool)->void:
	if bool(row.get("raw_route_wait",false))==waiting:return
	row.raw_route_wait=waiting
	_event("raw_haul_route_wait" if waiting else "raw_haul_route_ready",{"id":row.id,"owner":row.owner,"required":row.required})
	if waiting and int(row.owner)==0:state.push_log("Heavy hunt cargo waiting for two reachable carriers.","warning")

func _local_raw_replacement(row:Dictionary,worker:Node3D)->bool:
	if not broken_haul_enabled(row):return true
	var nav:Variant=state.get_overhaul_navigation()
	# Locality is eligibility, not movement proof. The native worker already has
	# actual pathfinding. An unreachable worker cannot satisfy paired pickup,
	# and a pending load has zero spendable value.
	return nav!=null and nav.is_ready() and worker.global_position.distance_to(state.factions[int(row.owner)].camp_position)<=100.0 and worker.global_position.distance_to(row.position)<=55.0 and _raw_approach_proven(row,worker)

func _interrupted(row:Dictionary)->bool:
	if row.carriers.is_empty():return false
	var ready:Array=_eligible_ids(row.owner,row.carriers)
	if ready.size()==row.carriers.size():return false
	var raw:bool=broken_haul_enabled(row)
	var previous:Array=row.carriers.duplicate()
	if raw and not ledger.release(row.id,row.site,row.owner):return false
	if not raw:ledger.release(row.id,row.site,row.owner)
	_clear_pose(row.carriers,row.owner)
	row.carriers=[];row.phase="pickup"
	if raw:
		var grounded:Vector3=state.ground_for_overhaul(row.position)
		if grounded.is_finite():row.position=grounded
		row["raw_interruption"]=true
		_event("raw_haul_grounded",{"id":row.id,"owner":row.owner,"previous":previous,"survivors":ready,"position":str(row.position)})
	if is_instance_valid(row.prop):
		row.prop.global_position=row.position
		var litter:Node3D=row.prop.get_node_or_null("CarryLitter")
		if litter!=null:litter.hide()
	_event("interrupted",{"id":row.id,"owner":row.owner})
	return true

## Review-only autonomous choice. The owner and exact target are selected by
## native work ticks, not by the validation harness. Keep one group per site.
func _maybe_auto_select(fid:int)->void:
	if not auto_mode or fid not in state.get_meta("earthroot_review_owners",[]) or selected.has(fid):return
	for row in rows.values():
		if row.owner==fid and row.phase!="delivered":return
	var now:int=Engine.get_physics_frames()
	if now<int(auto_next.get(fid,0)):return
	auto_next[fid]=now+300
	if not state.factions.has(fid) or not is_instance_valid(_station(fid)) or not is_instance_valid(state.wildlife_container):return
	var camp:Vector3=state.factions[fid].camp_position
	var all:Array=state.get_faction_units(fid,true).map(func(u):return int(u.unit_id))
	var available:Array=_units(fid,all).filter(func(u):return u.global_position.distance_to(camp)<=100.0)
	if available.is_empty():return
	var prey:Array=state.wildlife_container.get_children().filter(func(a):
		return not a.is_dead and not a.is_boss and not a.is_raiding and not a.is_arena_opponent and a.owner_faction<0 and a.cave_actor_id.is_empty() and str(a.regional_species).is_empty() and str(a.animal_type) in ["DEER","BOAR"] and not a.has_meta("review_hunt_source_token") and not a.has_meta("review_capture_target") and a.global_position.distance_to(camp)<=55.0)
	if recoverable_enabled():
		# Most promising nearby candidates first; bounded work every native auto interval.
		prey.sort_custom(func(a,b):return a.global_position.distance_squared_to(camp)<b.global_position.distance_squared_to(camp))
		var scored:Array=[]
		for animal in prey.slice(0,mini(12,prey.size())):
			var required:int=2 if animal.animal_type=="BOAR" else 1
			if available.size()<required:
				_event("recoverable_rejected",{"owner":fid,"type":str(animal.animal_type),"plan":{"why":"insufficient_hands"}})
				continue
			available.sort_custom(func(a,b):return a.global_position.distance_squared_to(animal.global_position)<b.global_position.distance_squared_to(animal.global_position))
			var ids:Array=available.slice(0,required).map(func(u):return int(u.unit_id))
			var plan:Dictionary=_direct_hunt_plan(fid,animal,ids,required)
			if str(plan.why).is_empty():scored.append({"animal":animal,"ids":ids,"required":required,"seconds":float(plan.seconds)})
			else:_event("recoverable_rejected",{"owner":fid,"type":str(animal.animal_type),"plan":plan})
		scored.sort_custom(func(a,b):return float(a.seconds)<float(b.seconds))
		for item in scored:
			if select_prey(fid,item.animal,item.ids,item.required):
				_event("auto_selection",{"owner":fid,"source":selected[fid].token,"party":item.ids})
				return
		return
	prey.sort_custom(func(a,b):return a.global_position.distance_squared_to(camp)<b.global_position.distance_squared_to(camp))
	for animal in prey:
		var required:int=2 if animal.animal_type=="BOAR" else 1
		if available.size()<required:continue
		available.sort_custom(func(a,b):return a.global_position.distance_squared_to(animal.global_position)<b.global_position.distance_squared_to(animal.global_position))
		var ids:Array=available.slice(0,mini(2,available.size())).map(func(u):return int(u.unit_id))
		if select_prey(fid,animal,ids,required):
			_event("auto_selection",{"owner":fid,"source":selected[fid].token,"party":ids})
			return

## Conscious injured hunters retreat before the normal civilian threat routine.
## Downed/wounded characters remain governed by the native rescue/healer system.
func try_retreat(u:Node)->bool:
	if not enabled() or not u.has_meta("hunt_review_member") or int(u.role)!=GameData.Role.HUNTER or u.is_wounded or u.is_dead:return false
	var urgent:bool=float(u.hp)<float(u.max_hp)*.22 or (u.has_meta("hunt_review_retreat") and float(u.hp)<float(u.max_hp)*.45)
	if not urgent:
		if u.has_meta("hunt_review_retreat"):
			u.remove_meta("hunt_review_retreat");_event("recovered",{"unit":int(u.unit_id),"hp":float(u.hp)})
		return false
	if not u.has_meta("hunt_review_retreat"):
		u.set_meta("hunt_review_retreat",true);_event("retreat",{"unit":int(u.unit_id),"hp":float(u.hp)})
	var row:=_row_for_unit(u)
	if not row.is_empty():_interrupted(row)
	var home:Vector3=u._get_home_camp_pos()
	u.is_crouching=false
	if u.global_position.distance_to(home)>5.0:
		u._steer_toward(home,u.move_speed,true);return true
	if int(state.current_phase)!=GameData.SchedulePhase.DAY_WORK:return false
	u.velocity.x=0.0;u.velocity.z=0.0
	return true

## Called via existing day-work path before selecting a new hunt. Native threat handling wins.
## Returning true means coordinator owns this unit's work steering this tick only.
func try_work(u:Node,_delta:float)->bool:
	if not enabled() or int(u.role)!=GameData.Role.HUNTER:return false
	var fid:int=u.faction_id
	if auto_mode:_maybe_auto_select(fid)
	if not u.has_meta("hunt_review_member"):return false
	if try_retreat(u):return true
	var row:=_row_for_unit(u)
	if row.is_empty():
		if selected.has(fid):
			if is_instance_valid(selected[fid].animal) and not selected[fid].animal.is_dead:return false
			_event("selection_lost",{"owner":fid,"source":selected[fid].token});selected.erase(fid)
		u.remove_meta("hunt_review_member")
		return false
	_interrupted(row)
	if processing_enabled() and row.phase in ["station","ready"]:return _processing_work(u,row,_delta)
	var id:int=row.id
	var position:Vector3=row.position
	var ids:Array=party.get(fid,[])
	if row.phase=="pickup" and row.carriers.is_empty():
		if hearth_recovery_enabled():
			if not is_instance_valid(_local_recovery_hearth(row)):return _hold_raw(u,row,_hearth_route_reason(row))
			_clear_raw_hold(row)
		var eligible:Array=_raw_proven_ids(row,_eligible_ids(fid,ids))
		if raw_approach_review_enabled(row):_raw_pair_wait(row,eligible.size()<int(row.required))
		if eligible.size()>=int(row.required):
			var group:Array=eligible.slice(0,int(row.required))
			if ledger.reserve(id,row.site,fid,group,eligible):row.carriers=group;_event("reserved",{"id":id,"group":group})
	if int(u.unit_id) not in row.carriers:
		u.velocity.x=0.0;u.velocity.z=0.0
		return true
	var group_units:Array=_units(fid,row.carriers)
	if group_units.size()!=row.carriers.size():return true
	if row.phase=="pickup":
		if not is_instance_valid(row.get("native_visual")) and is_instance_valid(row.prop):row.prop.show()
		var target:Vector3=position+Vector3((row.carriers.find(int(u.unit_id))-.5*(row.carriers.size()-1))*1.1,0,0)
		u.is_crouching=false
		if u.global_position.distance_to(target)>1.2:u._steer_toward(target,u.move_speed*.72,true)
		else:u.velocity.x=0.0;u.velocity.z=0.0;u._face_point(position)
		if group_units.all(func(member):return member.global_position.distance_to(position)<2.3):
			if ledger.begin_carry(id,row.site,fid,_eligible_ids(fid,row.carriers)):
				row.phase="carried"
				row.erase("pickup_route_proof")
				if is_instance_valid(row.get("native_visual")):row.native_visual.hide()
				if is_instance_valid(row.prop):
					row.prop.show()
					var litter:Node3D=row.prop.get_node_or_null("CarryLitter")
					if litter!=null:litter.show()
				for member in group_units:member.set_meta("hunt_review_carry",true)
				_event("picked_up",{"id":id,"group":row.carriers})
		return true
	if row.phase=="carried":
		var recovery:bool=hearth_recovery_enabled()
		var store:Node3D=(_local_recovery_hearth(row) if recovery else _hearth(fid)) if processing_enabled() else _station(fid)
		if not is_instance_valid(store):
			if recovery:
				if not ledger.release(id,row.site,fid):return _hold_raw(u,row,"Raw claim cannot be released")
				_clear_pose(row.carriers,fid);row.phase="pickup";row.carriers=[]
				_reset_raw_station(row)
				var grounded:Vector3=state.ground_for_overhaul(row.position)
				if grounded.is_finite():row.position=grounded
				if is_instance_valid(row.prop):
					row.prop.global_position=row.position
					var litter:Node3D=row.prop.get_node_or_null("CarryLitter")
					if litter!=null:litter.hide()
				return _hold_raw(u,row,_hearth_route_reason(row))
			ledger.release(id,row.site,fid);_clear_pose(row.carriers,fid);row.phase="pickup";row.carriers=[];return true
		var destination:Vector3=store.global_position
		if processing_enabled():
			if recovery:_review_site_cache(row,store,false)
			elif not row.has("prep_point"):row.prep_point=_prep_site(store)
			if not (row.prep_point as Vector3).is_finite():
				if recovery:return _hold_raw(u,row,"Clear a safe preparation spot")
				return true
			if recovery:_clear_raw_hold(row)
			destination=row.prep_point
		var toward:Vector3=destination-position;toward.y=0.0
		var side:=toward.normalized().cross(Vector3.UP) if toward.length()>0.2 else Vector3.RIGHT
		var target:Vector3=destination+side*(row.carriers.find(int(u.unit_id))-.5*(row.carriers.size()-1))*1.3
		u.is_crouching=false
		var wait_for_partner:=false
		for member in group_units:
			if member!=u and u.global_position.distance_to(member.global_position)>1.9 and u.global_position.distance_to(destination)<member.global_position.distance_to(destination):
				wait_for_partner=true
		if wait_for_partner:u.velocity.x=0.0;u.velocity.z=0.0
		elif u.global_position.distance_to(target)>(1.45 if processing_enabled() else 3.6):u._steer_toward(target,u.move_speed*.55,true)
		else:u.velocity.x=0.0;u.velocity.z=0.0;u._face_point(destination)
		var midpoint:=Vector3.ZERO
		for member in group_units:midpoint+=member.global_position
		midpoint/=float(group_units.size());row.position=midpoint
		if is_instance_valid(row.prop):
			var hands:=Vector3.ZERO
			for member in group_units:hands+=(member as Node3D).to_global(Vector3(0,.98,-.34))
			hands/=float(group_units.size())
			row.prop.global_position=hands
			var facing:Vector3=(group_units[1] as Node3D).global_position-(group_units[0] as Node3D).global_position if group_units.size()>1 else (group_units[0] as Node3D).global_transform.basis.x
			facing.y=0.0
			if facing.length_squared()>.1:row.prop.look_at(hands+facing,Vector3.UP)
		if group_units.all(func(member):return member.global_position.distance_to(destination)<(2.15 if processing_enabled() else 4.8)):
			if ledger.arrive(id,row.site,fid,_eligible_ids(fid,row.carriers)):
				_clear_pose(row.carriers,fid);row.carriers=[];row.phase="station"
				_event("arrived",{"id":id,"owner":fid,"store":str(store.global_position)})
				if processing_enabled():
					row.position=destination
					if not row.position.is_finite():row.position=midpoint
					row.cook=0;row.cook_time=0.0
					if is_instance_valid(row.prop):
						row.prop.global_position=row.position
						var litter:Node3D=row.prop.get_node_or_null("CarryLitter")
						if litter!=null:litter.hide()
					_event("raw_hearth",{"id":id,"owner":fid,"position":str(row.position),"hearth":str(store.global_position)})
				elif ledger.process_claim(id,row.site,fid):
					_deposit(row)
		return true
	return false


## Called by the extra husbandry-review world tick. Recover stranded reservations
## without depending on an eligible member reaching its normal work routine.
func reconcile()->void:
	if not enabled():return
	for fid in selected.keys():
		var h:Dictionary=selected[fid]
		if not is_instance_valid(h.animal) or h.animal.is_dead or _eligible_ids(int(fid),party.get(fid,[])).is_empty():
			if is_instance_valid(h.animal) and h.animal.has_meta("review_hunt_source_token"):h.animal.remove_meta("review_hunt_source_token")
			selected.erase(fid)
			_event("selection_reconciled",{"owner":fid})
	for row in rows.values():
		_lean_strips(row)
		if row.phase=="delivered":continue
		_interrupted(row)
		var approach:bool=raw_approach_review_enabled(row)
		if approach and not row.carriers.is_empty() and _raw_proven_ids(row,row.carriers).size()!=row.carriers.size():
			if ledger.release(row.id,row.site,row.owner):
				_clear_pose(row.carriers,row.owner);row.carriers=[]
				_event("raw_haul_reservation_reproved",{"id":row.id,"owner":row.owner})
		var available:Array=_raw_proven_ids(row,_eligible_ids(row.owner,row.party))
		if available.size()<int(row.required):
			var all:Array=state.get_faction_units(row.owner,true).map(func(u):return int(u.unit_id))
			var candidates:Array=_units(row.owner,all)
			if approach:candidates.sort_custom(func(a,b):return a.global_position.distance_squared_to(row.position)<b.global_position.distance_squared_to(row.position))
			for worker in candidates:
				if int(worker.unit_id) in row.party:continue
				if broken_haul_enabled(row) and not _local_raw_replacement(row,worker):continue
				row.party.append(int(worker.unit_id));worker.set_meta("hunt_review_member",true)
				available.append(int(worker.unit_id))
				if broken_haul_enabled(row):_event("raw_haul_replacement",{"id":row.id,"owner":row.owner,"worker":int(worker.unit_id),"position":str(worker.global_position)})
				if available.size()>=int(row.required):break
			party[row.owner]=row.party.duplicate()
		if approach:_raw_pair_wait(row,available.size()<int(row.required))
		if row.phase=="ready" and row.get("ready_held",false) and int(row.get("ready_carrier",0)) not in available:
			_clear_pose(row.party,row.owner);row.ready_carrier=0;row.ready_held=false
			if is_instance_valid(row.prop):row.prop.global_position=row.position+Vector3.UP*.12

## Save snapshots preserve cargo and terminal history, not an unnumbered live
## prey's pursuit; after a reload active cargo returns to its ground position.
func snapshot()->Dictionary:
	var packed:Array=[]
	for row in rows.values():
		var claim:Dictionary=ledger.inspect_claim(row.id,row.site,row.owner)
		var n:int=str(claim.source).trim_prefix("review_hunt_").to_int()
		var at:Vector3=row.position
		packed.append({"id":n,"owner":int(row.owner),"site":str(row.site),"type":str(row.type),"position":[at.x,at.y,at.z],"party":row.party.duplicate()})
	return Envelope.validate({"version":1,"next_source":serial,"ledger":ledger.to_json(),"rows":packed},processing_enabled())

func clear_world()->void:
	for row in rows.values():
		if is_instance_valid(row.prop):row.prop.queue_free()
		var strips:Variant=row.get("lean_strips")
		if is_instance_valid(strips):strips.queue_free()
	for fid in party.keys():
		for u in state.get_faction_units(int(fid),true):
			for tag in ["hunt_review_member","hunt_review_carry","hunt_review_retreat"]:
				if u.has_meta(tag):u.remove_meta(tag)
	for h in selected.values():
		if is_instance_valid(h.animal) and h.animal.has_meta("review_hunt_source_token"):h.animal.remove_meta("review_hunt_source_token")
	party.clear();selected.clear();rows.clear()

## Campaign unpack already checked the structure and ownership. Revalidate,
## release old reservations and recompute ground props; never credit on load.
func restore_snapshot(raw:Dictionary)->bool:
	var packet:Dictionary=Envelope.validate(raw,processing_enabled())
	if packet.is_empty() or not ledger.restore_json(packet.ledger):return false
	serial=int(packet.next_source)
	var claims:Array=JSON.parse_string(ledger.to_json()).claims
	var by_source:Dictionary={}
	for claim in claims:by_source[str(claim.source)]=claim
	for item in packet.rows:
		var owner:int=item.owner
		var site:String=item.site
		var claim:Dictionary=by_source["review_hunt_%d"%int(item.id)]
		var id:int=claim.id
		var at:=Vector3(float(item.position[0]),float(item.position[1]),float(item.position[2]))
		var terminal:bool=claim.state==Ledger.CLAIMED
		if not terminal and not claim.carriers.is_empty():
			if not ledger.release(id,site,owner):return false
		var prop:Node3D=null
		if not terminal:
			var grounded:Vector3=state.ground_for_overhaul(at)
			if grounded.is_finite():at=grounded
			prop=_bundle(at) if claim.state==Ledger.READY else _make_carcass(str(item.type),at)
			party[owner]=item.party.duplicate()
			for u in state.get_faction_units(owner,true):
				if int(u.unit_id) in item.party:u.set_meta("hunt_review_member",true)
		rows[id]={"id":id,"owner":owner,"site":site,"type":str(item.type),"position":at,"prop":prop,"phase":"delivered" if terminal else ("station" if claim.state==Ledger.STATION else ("ready" if claim.state==Ledger.READY else "pickup")),"carriers":[],"required":int(claim.required),"party":item.party.duplicate(),"native_visual":null}
	_event("cargo_restored",{"rows":rows.size(),"source_next":serial})
	return true

## Called only from the native civilian threat branch. Never changes the threat,
## combat damage, self-defense decision, ownership, or ledger state.
func shelter_prepared(u:Node,threat:Node,fleeing:bool)->bool:
	if "--earthroot-civilian-shelter-review" not in OS.get_cmdline_user_args():return false
	var row:=_row_for_unit(u)
	if row.is_empty() or row.phase!="ready" or int(row.get("ready_carrier",0))!=int(u.unit_id):return false
	if not is_instance_valid(threat):return false
	if not row.get("ready_held",false) and not row.has("shelter") and not row.get("shelter_threat_drop",false):return false
	if bool(row.get("ready_held",false)):
		row.shelter_threat_drop=true
		row.position=u.global_position
		row.ready_held=false
		_clear_pose([int(u.unit_id)],int(u.faction_id))
		if is_instance_valid(row.prop):row.prop.global_position=row.position+Vector3.UP*.12
		_event("prepared_threat_drop",{"id":row.id,"unit":int(u.unit_id),"pos":str(row.position),"payload":ledger.inspect_claim(row.id,row.site,row.owner).input})
	if not fleeing:return false # native immediate self-defense wins unchanged
	if row.get("shelter_failed",false):return false
	if not row.has("shelter"):
		var at:=_shelter_point(u,threat)
		if not at.is_finite():return false # leave native camp flee intact
		row.shelter={"unit":int(u.unit_id),"point":at,"arrived":false,"hold":1.2,"deadline":Engine.get_physics_frames()+1200}
		_event("prepared_shelter_start",{"id":row.id,"unit":int(u.unit_id),"point":str(at)})
	return _move_shelter(u,row,0.0)

func _shelter_point(u:Node,threat:Node)->Vector3:
	var housing:Script=load("res://scripts/core/housing_system.gd")
	var nav=state.valley_nav
	var selected:=Vector3.INF
	var score:=INF
	var threat_position:Vector3=threat.global_position
	var own:Vector3=u.global_position
	for hut in state.get_faction_buildings(u.faction_id,"SLEEPING_HUT",true):
		if not is_instance_valid(hut):continue
		for at:Vector3 in housing.rest_slots(state,hut,int(u.faction_id)):
			if not at.is_finite() or at.distance_to(threat_position)<own.distance_to(threat_position)+.6:continue
			if nav.is_cell_blocked(nav.world_to_cell(at)):continue
			var a:Vector3=(at-hut.global_position).slide(Vector3.UP).normalized()
			var b:Vector3=(threat_position-hut.global_position).slide(Vector3.UP).normalized()
			if a.dot(b)>-.3:continue
			var dist:=own.distance_to(at)
			if dist<score:score=dist;selected=at
	return selected

func _move_shelter(u:Node,row:Dictionary,_delta:float)->bool:
	var shelter:Dictionary=row.shelter
	var target:Vector3=shelter.point
	if not target.is_finite():return false
	if Engine.get_physics_frames()>int(shelter.deadline) and not shelter.arrived:
		_event("prepared_shelter_route_failed",{"id":row.id,"unit":int(u.unit_id)})
		row.erase("shelter")
		row.shelter_failed=true
		return false
	if u.global_position.distance_to(target)>.75:
		u._steer_toward(target,u.move_speed*1.05,true)
		return true
	u.velocity.x=0.0;u.velocity.z=0.0
	if not shelter.arrived:
		shelter.arrived=true
		_event("prepared_shelter_arrived",{"id":row.id,"unit":int(u.unit_id),"point":str(target)})
	return true

func _finish_shelter(u:Node,row:Dictionary,delta:float)->bool:
	if not row.has("shelter"):
		row.erase("shelter_failed")
		row.erase("shelter_threat_drop")
		return false
	var shelter:Dictionary=row.shelter
	if int(shelter.unit)!=int(u.unit_id):row.erase("shelter");return false
	# Only reached after existing native threat response declined. Walk to the
	# safe position and wait briefly, then resume original ground pickup.
	if not shelter.arrived:return _move_shelter(u,row,delta)
	shelter.hold=maxf(0.0,float(shelter.hold)-delta)
	if shelter.hold>0.0:
		u.velocity.x=0.0;u.velocity.z=0.0;return true
	_event("prepared_shelter_resume",{"id":row.id,"unit":int(u.unit_id)})
	row.erase("shelter")
	row.erase("shelter_threat_drop")
	return false

func recoverable_enabled()->bool:
	return enabled() and "--earthroot-recoverable-hunt-review" in OS.get_cmdline_user_args()

## Conservative direct-leg qualification: no fake fallback path. A blocked detour is held
## instead of assuming the laden pair can negotiate it. No native movement overrides.
func _direct_hunt_plan(fid:int,animal:Node,ids:Array,required:int)->Dictionary:
	return _hunt_plan_at(fid,str(animal.animal_type),animal.global_position,ids,required)

func _hunt_plan_at(fid:int,kind:String,at:Vector3,ids:Array,required:int)->Dictionary:
	if kind=="BOAR" and required!=2:return {"why":"insufficient_hands"}
	var workers:Array=_units(fid,ids)
	if workers.size()<required:return {"why":"insufficient_hands"}
	var nav:Variant=state.get_overhaul_navigation()
	if nav==null or not nav.is_ready():return {"why":"navigation_pending"}
	var station:Node3D=_hearth(fid) if processing_enabled() else _station(fid)
	if not is_instance_valid(station):return {"why":"no_station"}
	var destination:Vector3=_prep_site(station) if processing_enabled() else station.global_position
	if not destination.is_finite():return {"why":"no_prep"}
	# With no fire/packing clearance, conservatively hold this case.
	if not processing_enabled():return {"why":"raw_station_not_qualified"}
	var toward:Vector3=destination-at;toward.y=0.0
	var side:Vector3=toward.normalized().cross(Vector3.UP) if toward.length()>.2 else Vector3.RIGHT
	var speed:float=INF
	var outbound:float=0.0
	var inbound:float=0.0
	for i in required:
		var u:Node3D=workers[i]
		speed=minf(speed,float(u.move_speed))
		var offset:float=(float(i)-.5*float(required-1))*1.3
		var pick:Vector3=state.ground_for_overhaul(at+side*offset)
		var drop:Vector3=state.ground_for_overhaul(destination+side*offset)
		if not pick.is_finite() or not drop.is_finite():return {"why":"no_ground"}
		if not nav.can_start_leg(u.global_position,pick):return {"why":"outward_route"}
		if not nav.can_traverse(pick,drop):return {"why":"laden_return_route"}
		outbound=maxf(outbound,u.global_position.distance_to(pick))
		inbound=maxf(inbound,pick.distance_to(drop))
	if speed<=.1:return {"why":"no_movement"}
	var seconds:float=1.3*(outbound/(speed*.88)+inbound/(speed*.55))+20.0
	var daylight:float=maxf(0.0,18.0-state.time_of_day)*maxf(30.0,state.day_length_seconds)/24.0 if state.time_of_day>=6.0 else 0.0
	if seconds>daylight:return {"why":"daylight","seconds":seconds,"daylight":daylight}
	return {"why":"","seconds":seconds,"daylight":daylight,"outbound":outbound,"laden":inbound}
