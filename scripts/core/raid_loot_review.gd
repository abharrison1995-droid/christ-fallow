extends RefCounted
## R3 scope: a physical, non-spendable review receipt. Native faction Food is the only balance.
const Raid=preload("res://scripts/core/raid_review_rules.gd")
const Carry=preload("res://scripts/entities/carry_load.gd")
const FLAG="--earthroot-raid-loot-review"
const RECOVERY_FLAG="--earthroot-raid-loot-recovery"
const META="earthroot_raid_loot"
const PROPS="earthroot_raid_loot_props"
const AMOUNT=5.0
const REACH=3.2

static func enabled()->bool:
	return FLAG in OS.get_cmdline_user_args() and Raid.FLAG in OS.get_cmdline_user_args()

static func recovery_enabled()->bool:
	return enabled() and RECOVERY_FLAG in OS.get_cmdline_user_args()

static func packet(state:Node)->Dictionary:
	return state.get_meta(META,{}) if is_instance_valid(state) else {}

static func pack(p:Vector3)->Array:
	return [p.x,p.y,p.z]

static func vec(a:Variant)->Vector3:
	if a is Vector3:return a
	return Vector3(float(a[0]),float(a[1]),float(a[2]))

static func pit(state:Node,fid:int)->Node3D:
	var pits:Array=state.get_faction_buildings(fid,"STORAGE_PIT",true)
	if pits.size()!=1:return null
	var b:Node3D=pits[0]
	return b if is_instance_valid(b) and not b.is_destroyed and not b.is_persistent_ruin and b.hp>0 and b.faction_id==fid else null

static func access_point(state:Node,b:Node3D)->Vector3:
	var nav:RefCounted=state.get_overhaul_navigation()
	if not is_instance_valid(b) or nav==null or not nav.is_ready():return Vector3.INF
	var best:=Vector3.INF;var best_score:float=-INF
	for ring in [2.7,2.95]:
		for i in 24:
			var v:=Vector3(cos(TAU*i/24.0),0,sin(TAU*i/24.0))
			var near:Vector3=nav.ground(b.global_position+v*ring)
			var outer:Vector3=nav.ground(b.global_position+v*6.5)
			if not near.is_finite() or not outer.is_finite() or near.distance_to(b.global_position)>REACH:continue
			if nav.is_cell_blocked(nav.world_to_cell(outer)) or not nav.can_traverse(outer,near):continue
			if not state.world_node.footprint_obstruction(near,.4).is_empty():continue
			var score:float=2.0-absf(outer.y-near.y)-absf(near.y-b.global_position.y)
			if score>best_score:best=near;best_score=score
	return best

static func preflight(state:Node,home:int,target:int)->Dictionary:
	if not enabled() or not Raid.review_pair(state,home,target):return {}
	var a:Node3D=pit(state,home);var b:Node3D=pit(state,target)
	if not is_instance_valid(a) or not is_instance_valid(b):return {}
	var aa:Vector3=access_point(state,a);var bb:Vector3=access_point(state,b)
	if not aa.is_finite() or not bb.is_finite():
		Raid.log_event(state,"loot_access_unproven",{},{"home":home,"target":target,"home_access":str(aa),"target_access":str(bb)})
		return {}
	var existing:Dictionary=packet(state)
	for row in existing.get("records",{}).values():
		if row.phase in ["planned","approach","carried","held"] and (int(row.home)==home or int(row.victim)==target):return {}
	return {"home_pit":a,"victim_pit":b,"home_access":aa,"victim_access":bb}

static func bind_group(state:Node,g:Dictionary,info:Dictionary)->void:
	if info.is_empty():return
	var p:Dictionary=packet(state)
	if p.is_empty():p={"version":1,"next_op":1,"records":{}};state.set_meta(META,p)
	var id:int=int(p.next_op);p.next_op=id+1
	var home:int=int(g.home_fid);var victim:int=int(g.target_fid)
	var a:Node3D=info.home_pit;var b:Node3D=info.victim_pit
	var asite:String=str(g.review_origin_site);var bsite:String=str(g.review_target_site)
	var sa:Dictionary=state.settlement_registry.sites[asite];var sb:Dictionary=state.settlement_registry.sites[bsite]
	if not sa.has("review_raid_revision"):sa.review_raid_revision=1
	if not sb.has("review_raid_revision"):sb.review_raid_revision=1
	if not a.has_meta("review_raid_pit"):a.set_meta("review_raid_pit","raid_pit_%s_%d"%[asite,id])
	if not b.has_meta("review_raid_pit"):b.set_meta("review_raid_pit","raid_pit_%s_%d"%[bsite,id])
	var row:Dictionary={"id":id,"group":int(g.id),"home":home,"victim":victim,"origin_site":asite,"target_site":bsite,"origin_revision":int(sa.review_raid_revision),"target_revision":int(sb.review_raid_revision),"home_token":str(a.get_meta("review_raid_pit")),"victim_token":str(b.get_meta("review_raid_pit")),"home_pit":pack(a.global_position),"victim_pit":pack(b.global_position),"home_access":pack(info.home_access),"victim_access":pack(info.victim_access),"origin_camp":pack(g.origin_pos),"members":g.live_ids.duplicate(),"carrier":0,"escort":0,"phase":"planned","amount":0.0,"position":pack(g.origin_pos),"seized_day":0,"delivered_day":0,"purpose":"food","observed_day":int(state.day_count)}
	p.records[str(id)]=row;g.review_loot_op=id
	Raid.log_event(state,"loot_operation_planned",g,{"op":id,"home_access":str(info.home_access),"victim_access":str(info.victim_access),"members":row.members.duplicate()})

static func record(state:Node,g:Dictionary)->Dictionary:
	if not enabled() or not g.has("review_loot_op"):return {}
	return packet(state).get("records",{}).get(str(int(g.review_loot_op)),{})

static func authority(state:Node,r:Dictionary,home_side:bool)->Node3D:
	var fid:int=int(r.home if home_side else r.victim)
	var sid:String=str(r.origin_site if home_side else r.target_site)
	var rev:int=int(r.origin_revision if home_side else r.target_revision)
	var token:String=str(r.home_token if home_side else r.victim_token)
	var pos:Vector3=vec(r.home_pit if home_side else r.victim_pit)
	if not state.factions.has(fid) or state.factions[fid].get("is_defeated",false) or Raid.unique_site(state,fid)!=sid:return null
	var site:Dictionary=state.settlement_registry.sites.get(sid,{})
	if site.is_empty() or int(site.get("review_raid_revision",-1))!=rev:return null
	var b:Node3D=pit(state,fid)
	if not is_instance_valid(b) or str(b.get_meta("review_raid_pit",""))!=token or b.global_position.distance_to(pos)>.05:return null
	return b

static func member(state:Node,g:Dictionary,uid:int)->Node3D:
	if uid<=0 or uid not in g.live_ids:return null
	var u:Node3D=state.travelling_groups._unit(state,uid)
	if not is_instance_valid(u) or u.is_dead or u.is_wounded or u.is_child or u.is_leader or int(u.role)!=Raid.Data.Role.WARRIOR or int(u.faction_id)!=int(g.home_fid) or int(u.travel_group_id)!=int(g.id):return null
	return u

static func free_actor(u:Node3D)->bool:
	return is_instance_valid(u) and not u._mounted and not u._routing and not u._retreating_to_heal and not u.is_staggered() and u._npc_melee_swing==null and u._swing_timer<=0.0 and u._npc_guard_remaining<=0.0 and float(u.hp)>=float(u.max_hp)*.45

static func select_party(state:Node,g:Dictionary,r:Dictionary)->bool:
	var candidates:Array=state.travelling_groups.live_members(state,g).filter(func(u):return int(u.unit_id) in r.members and free_actor(u))
	if candidates.size()<2:return false
	var point:Vector3=vec(r.victim_access)
	candidates.sort_custom(func(a,b):return a.global_position.distance_squared_to(point)<b.global_position.distance_squared_to(point))
	r.carrier=int(candidates[0].unit_id);r.escort=int(candidates[1].unit_id);r.phase="approach";g.review_loot_escort_since=float(g.raid_elapsed)
	Raid.log_event(state,"loot_approach",g,{"op":r.id,"carrier":r.carrier,"escort":r.escort})
	return true

static func seizure_reason(state:Node,g:Dictionary,r:Dictionary,u:Node3D)->String:
	if r.phase!="approach" or float(r.amount)!=0.0:return "phase"
	if not g.raiding_engaged or g.leg!="out" or not state.is_hostile(int(r.home),int(r.victim)) or state.has_truce(int(r.home),int(r.victim)):return "hostility"
	var a:Node3D=authority(state,r,true);var b:Node3D=authority(state,r,false)
	if not is_instance_valid(a) or not is_instance_valid(b):return "authority"
	if not is_instance_valid(u) or int(u.unit_id)!=int(r.carrier) or member(state,g,int(r.carrier))!=u or not free_actor(u):return "carrier"
	var escort:Node3D=member(state,g,int(r.escort))
	if not is_instance_valid(escort) or float(escort.hp)<float(escort.max_hp)*.22 or escort.global_position.distance_to(u.global_position)>12.0:return "escort"
	if u.global_position.distance_to(b.global_position)>REACH:return "contact"
	if is_instance_valid(u._find_nearest_enemy_unit(3.2)):return "busy"
	if float(state.factions[int(r.victim)].resources.food)<AMOUNT:return "stock"
	return ""

static func seize(state:Node,g:Dictionary,r:Dictionary,u:Node3D)->bool:
	if not seizure_reason(state,g,r,u).is_empty():return false
	var victim:int=int(r.victim);var home:int=int(r.home)
	var before:float=state.factions[victim].resources.food;var home_before:float=state.factions[home].resources.food
	if not state.spend_resources(victim,{"food":AMOUNT}):return false
	r.amount=AMOUNT;r.phase="carried";r.position=pack(u.global_position);r.seized_day=int(state.day_count)
	Raid.log_event(state,"loot_seized",g,{"op":r.id,"carrier":r.carrier,"escort":r.escort,"distance":u.global_position.distance_to(authority(state,r,false).global_position),"before":before,"after":state.factions[victim].resources.food,"home_before":home_before,"home_after":state.factions[home].resources.food,"amount":AMOUNT})
	_sync_prop(state,r,u)
	g.raiding_engaged=false
	for m in state.travelling_groups.live_members(state,g):m.is_raiding=false
	# Native return path is built from the actual carrier, to the proven home pit access point.
	var ids:Array=g.live_ids;ids.erase(int(r.carrier));ids.push_front(int(r.carrier))
	g.origin_pos=vec(r.home_access)
	state.travelling_groups._flip_to_return_leg(state,g)
	return true

static func delivery_reason(state:Node,g:Dictionary,r:Dictionary,u:Node3D)->String:
	if r.phase!="carried" or float(r.amount)!=AMOUNT or g.leg!="back":return "phase"
	if not state.is_hostile(int(r.home),int(r.victim)) or state.has_truce(int(r.home),int(r.victim)):return "treaty"
	var a:Node3D=authority(state,r,true)
	if not is_instance_valid(a) or not is_instance_valid(authority(state,r,false)):return "authority"
	if not is_instance_valid(u) or int(u.unit_id)!=int(r.carrier) or member(state,g,int(r.carrier))!=u or not free_actor(u):return "carrier"
	var e:Node3D=member(state,g,int(r.escort))
	if not is_instance_valid(e) or e.global_position.distance_to(a.global_position)>7.5:return "escort"
	if u.global_position.distance_to(a.global_position)>REACH:return "contact"
	if is_instance_valid(u._find_nearest_enemy_unit(3.2)):return "busy"
	return ""

static func deliver(state:Node,g:Dictionary,r:Dictionary,u:Node3D)->bool:
	if not delivery_reason(state,g,r,u).is_empty():return false
	var fid:int=int(r.home);var before:float=state.factions[fid].resources.food
	var native_production:float=state.daily_report.get_daily_production(fid).food
	var before_nonprod:float=state.daily_report._ensure_faction(fid).non_prod_in.food
	r.phase="delivered";r.delivered_day=int(state.day_count);r.position=pack(u.global_position)
	if r.has("recovery"):r.recovery.status="terminal"
	state.add_resource(fid,"food",AMOUNT,"LOOT")
	Raid.log_event(state,"loot_delivered",g,{"op":r.id,"carrier":r.carrier,"distance":u.global_position.distance_to(authority(state,r,true).global_position),"before":before,"after":state.factions[fid].resources.food,"production_before":native_production,"production_after":state.daily_report.get_daily_production(fid).food,"nonprod_before":before_nonprod,"nonprod_after":state.daily_report._ensure_faction(fid).non_prod_in.food})
	_clear_prop(state,r)
	return true

static func step(state:Node,g:Dictionary,dt:float=.25)->bool:
	var r:Dictionary=record(state,g)
	if r.is_empty():return false
	if recovery_enabled() and r.phase=="held":
		return recovery_step(state,g,r,dt)
	if r.phase=="carried":
		var u:Node3D=member(state,g,int(r.carrier));var escort:Node3D=member(state,g,int(r.escort))
		var invalid:bool=not is_instance_valid(u) or not is_instance_valid(escort) or not is_instance_valid(authority(state,r,true)) or not is_instance_valid(authority(state,r,false)) or not state.is_hostile(int(r.home),int(r.victim)) or state.has_truce(int(r.home),int(r.victim))
		var low_carrier:bool=recovery_enabled() and is_instance_valid(u) and float(u.hp)<float(u.max_hp)*.22
		if invalid or low_carrier:
			if recovery_enabled():
				var raw_carrier:Node3D=state.travelling_groups._unit(state,int(r.carrier))
				var raw_escort:Node3D=state.travelling_groups._unit(state,int(r.escort))
				var cause:String="carrier_low_health" if low_carrier else "carrier_unavailable" if not is_instance_valid(u) else "escort_unavailable" if not is_instance_valid(escort) else "authority_or_treaty"
				var injured:Node3D=raw_carrier if cause.begins_with("carrier") else raw_escort if cause.begins_with("escort") else null
				if is_instance_valid(raw_carrier):r.position=pack(raw_carrier.global_position)
				r.phase="held";note_drop(state,g,r,cause,injured)
			else:r.phase="held";Raid.log_event(state,"loot_held",g,{"op":r.id,"position":r.position,"amount":r.amount});_sync_prop(state,r,null)
		else:
			r.position=pack(u.global_position);_sync_prop(state,r,u);deliver(state,g,r,u)
	elif r.phase in ["planned","approach"]:
		if g.leg=="back" or g.finished:r.phase="empty"
		elif g.raiding_engaged:
			if r.phase=="planned" and not select_party(state,g,r):return false
			var u:Node3D=member(state,g,int(r.carrier))
			if not is_instance_valid(u) or member(state,g,int(r.escort))==null:r.phase="planned";r.carrier=0;r.escort=0
			else:
				regroup_escort(state,g,r,u)
				if seize(state,g,r,u):return true
	return false

static func requires_delivery(state:Node,g:Dictionary)->bool:
	return record(state,g).get("phase","")=="carried"

static func regroup_escort(state:Node,g:Dictionary,r:Dictionary,carrier:Node3D)->void:
	var current:Node3D=member(state,g,int(r.escort))
	if not is_instance_valid(current) or carrier.global_position.distance_to(current.global_position)<=12.0 or float(g.raid_elapsed)-float(g.get("review_loot_escort_since",0.0))<2.0:return
	var alternatives:Array=state.travelling_groups.live_members(state,g).filter(func(u):return int(u.unit_id) in r.members and u!=carrier and u!=current and free_actor(u) and u.global_position.distance_to(carrier.global_position)+3.0<current.global_position.distance_to(carrier.global_position))
	if alternatives.is_empty():return
	alternatives.sort_custom(func(a,b):return a.global_position.distance_squared_to(carrier.global_position)<b.global_position.distance_squared_to(carrier.global_position))
	var former:int=int(r.escort);r.escort=int(alternatives[0].unit_id);g.review_loot_escort_since=float(g.raid_elapsed)
	Raid.log_event(state,"loot_escort_reassigned",g,{"op":r.id,"former":former,"escort":r.escort})

static func approach_steer(state:Node,u:Node3D,g:Dictionary)->bool:
	var r:Dictionary=record(state,g)
	if recovery_enabled() and r.get("phase","")=="held" and r.has("recovery"):
		var rec:Dictionary=r.recovery
		if rec.status!="seeking" or int(u.unit_id) not in [int(rec.candidate),int(rec.candidate_escort)] or not free_actor(u):return false
		if is_instance_valid(u._find_nearest_enemy_unit(3.2)):return false
		var goal:Vector3=vec(r.position)
		if int(u.unit_id)==int(rec.candidate_escort):
			var direction:Vector3=u.global_position-goal;direction.y=0
			goal+=direction.normalized()*2.2 if direction.length_squared()>.01 else Vector3.RIGHT*2.2
		if u.global_position.distance_to(goal)>.6:u._steer_toward(goal,u.move_speed,true)
		else:u.velocity.x=0;u.velocity.z=0
		return true
	if r.get("phase","")!="approach" or not g.get("raiding_engaged",false) or not free_actor(u):return false
	if not is_instance_valid(authority(state,r,false)) or not state.is_hostile(int(r.home),int(r.victim)):return false
	if int(u.unit_id)==int(r.carrier):
		if is_instance_valid(u._find_nearest_enemy_unit(3.2)):return false
		u._steer_toward(vec(r.victim_access),u.move_speed,true)
		return true
	if int(u.unit_id)==int(r.escort):
		var carrier:Node3D=member(state,g,int(r.carrier))
		if not is_instance_valid(carrier) or is_instance_valid(u._find_nearest_enemy_unit(9.0)):return false
		var delta:Vector3=carrier.global_position-u.global_position
		if delta.length()>5.0:
			# Native movement follows a point short of the carrier; immediate enemies still use native combat.
			u._steer_toward(carrier.global_position-delta.normalized()*3.0,u.move_speed,true)
		else:u.velocity.x=0.0;u.velocity.z=0.0
		return true
	return false

static func escort_fights(state:Node,u:Node3D,g:Dictionary)->bool:
	var r:Dictionary=record(state,g)
	var eligible:bool=float(u.hp)>=float(u.max_hp)*.22 and not u._retreating_to_heal and not u._routing and not u.is_wounded
	if recovery_enabled() and r.get("phase","")=="held" and r.has("recovery") and r.recovery.status=="seeking":return int(r.recovery.candidate_escort)==int(u.unit_id) and eligible
	return r.get("phase","")=="carried" and int(r.get("escort",0))==int(u.unit_id) and eligible

static func terminal(state:Node,g:Dictionary)->void:
	var r:Dictionary=record(state,g)
	if r.is_empty():return
	if r.phase in ["planned","approach"]:r.phase="empty"
	elif r.phase=="carried":
		r.phase="held"
		if recovery_enabled():
			note_drop(state,g,r,"group_ended",null)
			r.recovery.status="stranded"
		else:Raid.log_event(state,"loot_held",g,{"op":r.id,"position":r.position,"amount":r.amount});_sync_prop(state,r,null)
	elif recovery_enabled() and r.phase=="held" and r.has("recovery"):
		r.recovery.status="stranded"

static func note_drop(state:Node,g:Dictionary,r:Dictionary,cause:String,injured:Node3D)->void:
	var old:Dictionary=r.get("recovery",{})
	var hp:float=float(injured.hp) if is_instance_valid(injured) else -1.0
	var wounded:bool=bool(injured.is_wounded) if is_instance_valid(injured) else false
	r.recovery={"version":1,"drops":int(old.get("drops",0))+1,"recoveries":int(old.get("recoveries",0)),"last_carrier":int(r.carrier),"last_escort":int(r.escort),"candidate":0,"candidate_escort":0,"status":"seeking","elapsed":0.0,"cause":cause,"position":r.position.duplicate(),"actor":int(injured.unit_id) if is_instance_valid(injured) else 0,"hp":hp,"wounded":wounded}
	Raid.log_event(state,"loot_recovery_drop",g,{"op":r.id,"cause":cause,"actor":r.recovery.actor,"hp":hp,"wounded":wounded,"position":r.position,"amount":r.amount})
	_sync_prop(state,r,null)

static func recovery_eligible(u:Node3D)->bool:
	return is_instance_valid(u) and not u.is_dead and not u.is_wounded and not u.is_leader and not u.is_child and int(u.role)==Raid.Data.Role.WARRIOR and not u._mounted and not u._routing and not u._retreating_to_heal and float(u.hp)>=float(u.max_hp)*.45

static func recovery_reason(state:Node,g:Dictionary,r:Dictionary,u:Node3D,e:Node3D)->String:
	if r.phase!="held" or not r.has("recovery") or r.recovery.status!="seeking" or float(r.amount)!=AMOUNT:return "phase"
	if not state.is_hostile(int(r.home),int(r.victim)) or state.has_truce(int(r.home),int(r.victim)) or not is_instance_valid(authority(state,r,true)) or not is_instance_valid(authority(state,r,false)):return "authority"
	if not recovery_eligible(u) or not recovery_eligible(e) or not free_actor(u) or not is_instance_valid(e) or u==e:return "party"
	if int(u.unit_id)!=int(r.recovery.candidate) or int(e.unit_id)!=int(r.recovery.candidate_escort) or member(state,g,int(u.unit_id))!=u or member(state,g,int(e.unit_id))!=e:return "identity"
	var pos:Vector3=vec(r.position)
	if u.global_position.distance_to(pos)>1.8 or e.global_position.distance_to(pos)>4.0:return "contact"
	if is_instance_valid(u._find_nearest_enemy_unit(3.2)):return "threat"
	return ""

static func recover(state:Node,g:Dictionary,r:Dictionary,u:Node3D,e:Node3D)->bool:
	if not recovery_reason(state,g,r,u,e).is_empty():return false
	var a:int=int(r.home);var b:int=int(r.victim)
	var before_a:float=state.factions[a].resources.food;var before_b:float=state.factions[b].resources.food
	var pos:Vector3=vec(r.position);var rec:Dictionary=r.recovery
	r.carrier=int(u.unit_id);r.escort=int(e.unit_id);r.phase="carried";r.position=pack(u.global_position)
	rec.recoveries=int(rec.recoveries)+1;rec.status="recovered"
	Raid.log_event(state,"loot_recovered",g,{"op":r.id,"carrier":r.carrier,"escort":r.escort,"carrier_distance":u.global_position.distance_to(pos),"escort_distance":e.global_position.distance_to(pos),"amount":r.amount,"home_before":before_a,"home_after":state.factions[a].resources.food,"victim_before":before_b,"victim_after":state.factions[b].resources.food})
	_sync_prop(state,r,u)
	var ids:Array=g.live_ids;ids.erase(int(r.carrier));ids.push_front(int(r.carrier))
	g.origin_pos=vec(r.home_access);g.review_route_hold=false
	state.travelling_groups._flip_to_return_leg(state,g)
	return true

static func recovery_step(state:Node,g:Dictionary,r:Dictionary,dt:float)->bool:
	if not r.has("recovery"):
		var e:Node3D=state.travelling_groups._unit(state,int(r.escort))
		var u:Node3D=state.travelling_groups._unit(state,int(r.carrier))
		var injured:Node3D=e if is_instance_valid(e) and e.is_wounded else u if is_instance_valid(u) and u.is_wounded else null
		note_drop(state,g,r,"prior_native_wounded_escort" if injured==e and is_instance_valid(e) else "prior_native_held",injured)
	var rec:Dictionary=r.recovery
	if rec.status!="seeking":return false
	if state.get_meta("earthroot_recovery_inspect",false):
		# Isolated viewing pause holds native travel targets at actual positions.
		for actor in state.travelling_groups.live_members(state,g):actor.travel_target=actor.global_position
		return true
	if not state.is_hostile(int(r.home),int(r.victim)) or state.has_truce(int(r.home),int(r.victim)) or not is_instance_valid(authority(state,r,true)) or not is_instance_valid(authority(state,r,false)):
		rec.status="stranded";Raid.log_event(state,"loot_recovery_stranded",g,{"op":r.id,"why":"authority_or_treaty"});return false
	state.travelling_groups._drop_lost_members(state,g)
	var pos:Vector3=vec(r.position)
	var candidates:Array=state.travelling_groups.live_members(state,g).filter(func(u):return int(u.unit_id) in r.members and recovery_eligible(u))
	if candidates.size()<2:
		rec.status="stranded";Raid.log_event(state,"loot_recovery_stranded",g,{"op":r.id,"why":"eligible_party"});return false
	var u:Node3D=member(state,g,int(rec.candidate));var e:Node3D=member(state,g,int(rec.candidate_escort))
	if not recovery_eligible(u) or not recovery_eligible(e) or u==e:
		candidates.sort_custom(func(a,b):return a.global_position.distance_squared_to(pos)<b.global_position.distance_squared_to(pos))
		u=candidates[0];e=candidates[1];rec.candidate=int(u.unit_id);rec.candidate_escort=int(e.unit_id)
		var nav:RefCounted=state.get_overhaul_navigation()
		if nav!=null and int(g.get("route_req_id",-1))>=0:nav.cancel_path(int(g.route_req_id));g.route_req_id=-1
		Raid.log_event(state,"loot_recovery_selected",g,{"op":r.id,"carrier":rec.candidate,"escort":rec.candidate_escort,"position":r.position})
	u.travel_target=pos;e.travel_target=pos
	if recover(state,g,r,u,e):return true
	rec.elapsed=float(rec.elapsed)+maxf(0.0,dt)
	if float(rec.elapsed)>35.0:
		rec.status="stranded";Raid.log_event(state,"loot_recovery_stranded",g,{"op":r.id,"why":"contact_timeout"});return false
	return true

static func _clear_prop(state:Node,r:Dictionary)->void:
	var props:Dictionary=state.get_meta(PROPS,{})
	var n:Variant=props.get(str(int(r.id)))
	if is_instance_valid(n):
		var par:Node=n.get_parent()
		if is_instance_valid(par) and par.has_meta("raid_review_carry"):par.remove_meta("raid_review_carry")
		n.queue_free()
	props.erase(str(int(r.id)));state.set_meta(PROPS,props)

static func _sync_prop(state:Node,r:Dictionary,u:Node3D)->void:
	var props:Dictionary=state.get_meta(PROPS,{})
	var n:Variant=props.get(str(int(r.id)))
	var parent:Node= u if is_instance_valid(u) else state.world_node
	if not is_instance_valid(parent):return
	if not is_instance_valid(n) or n.get_parent()!=parent:
		_clear_prop(state,r)
		n=Carry.build("food");n.name="RaidLootBundle_%d"%int(r.id);parent.add_child(n)
		props[str(int(r.id))]=n;state.set_meta(PROPS,props)
	if is_instance_valid(u):
		u.set_meta("raid_review_carry",true);n.position=Carry.HOLD
	else:n.global_position=vec(r.position)+Vector3.UP*.13

static func snapshot(state:Node)->Dictionary:
	return packet(state).duplicate(true)

static func restore(state:Node,p:Dictionary)->void:
	if p.is_empty():return
	state.set_meta(META,p.duplicate(true))
	for r in packet(state).records.values():
		if r.phase=="held":_sync_prop(state,r,null)
		elif r.phase=="carried":
			var g:Dictionary=state.travelling_groups.groups.get(int(r.group),{})
			var u:Node3D=member(state,g,int(r.carrier)) if not g.is_empty() else null
			if is_instance_valid(u):_sync_prop(state,r,u)

static func clear(state:Node)->void:
	for r in packet(state).get("records",{}).values():_clear_prop(state,r)
	state.remove_meta(META);state.remove_meta(PROPS)
