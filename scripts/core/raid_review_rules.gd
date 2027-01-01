extends RefCounted
## R2 isolated native review constraints. This is not a resource ledger.
const Data=preload("res://scripts/core/game_data.gd")
const FLAG="--earthroot-empty-raid-review"

static func configured(state:Node)->Dictionary:
	if not is_instance_valid(state) or FLAG not in OS.get_cmdline_user_args():return {}
	var pair:Variant=state.get_meta("earthroot_raid_pair",{})
	return pair if pair is Dictionary else {}

static func scoped(state:Node,fid:int)->bool:
	var pair:Dictionary=configured(state)
	return not pair.is_empty() and fid in [int(pair.get("attacker",-1)),int(pair.get("defender",-1))]

static func review_pair(state:Node,home:int,target:int)->bool:
	var pair:Dictionary=configured(state)
	return not pair.is_empty() and home>=7 and target>=7 and home!=target and home==int(pair.get("attacker",-1)) and target==int(pair.get("defender",-1))

static func marked(g:Dictionary)->bool:
	return g.get("review_empty_raid",false)==true

static func log_event(state:Node,kind:String,g:Dictionary={},extra:Dictionary={})->void:
	var event:Dictionary=extra.duplicate(true)
	event["kind"]=kind;event["tick"]=Engine.get_physics_frames()
	if not g.is_empty():
		event["group"]=int(g.get("id",0));event["home"]=int(g.get("home_fid",-1));event["target"]=int(g.get("target_fid",-1));event["leg"]=str(g.get("leg",""))
	var events:Array=state.get_meta("earthroot_raid_review_events",[])
	events.append(event);state.set_meta("earthroot_raid_review_events",events)
	print("EMPTY RAID REVIEW ",event)

static func unique_site(state:Node,fid:int)->String:
	var matches:Array=state.settlement_registry.sites.values().filter(func(site):return int(site.owner_faction_id)==fid and site.status=="ACTIVE")
	return str(matches[0].id) if matches.size()==1 else ""

static func available_fighters(state:Node,fid:int)->Array:
	return state.get_faction_units(fid,true).filter(func(u):return int(u.role)==Data.Role.WARRIOR and not u.is_leader and not u.is_child and not u.is_dead and not u.is_wounded and int(u.travel_group_id)<0 and not (is_instance_valid(u._bonded_mount) and u._bonded_mount.flight!=null) and float(u.hp)>=float(u.max_hp)*.45)

static func eligible(state:Node,home:int,target:int)->Dictionary:
	if not review_pair(state,home,target):return {"why":"scope"}
	if not state.factions.has(home) or not state.factions.has(target):return {"why":"missing_owner"}
	var pair:Dictionary=configured(state)
	if unique_site(state,home)!=str(pair.get("origin_site","")) or unique_site(state,target)!=str(pair.get("target_site","")) or unique_site(state,home).is_empty() or unique_site(state,target).is_empty():return {"why":"site_authority"}
	if state.factions[home].get("is_defeated") or state.factions[target].get("is_defeated"):return {"why":"defeated"}
	if state.get_diplomatic_state(home,target)!=Data.DiplomaticState.AT_WAR or not state.is_hostile(home,target) or state.has_truce(home,target) or state.is_treaty_ally(home,target):return {"why":"peace_or_truce"}
	if state.is_raid_grace_active():return {"why":"grace"}
	if state.colony_simulation.is_simplified(home) or state.colony_simulation.is_simplified(target):return {"why":"detail"}
	var controller:Node=state.faction_controllers.get(home)
	if not is_instance_valid(controller) or float(controller._raid_cooldown)>0.0:return {"why":"cooldown"}
	var camp:Vector3=state.factions[home].camp_position
	if state.units_container!=null:
		for u in state.units_container.get_children():
			if is_instance_valid(u) and not u.is_dead and int(u.faction_id)>=0 and state.is_hostile(home,int(u.faction_id)) and u.global_position.distance_to(camp)<=28.0:return {"why":"home_threat"}
	var due:float=state.get_daily_food_cost(home)
	var food:float=state.factions[home].resources.food
	if due<=0.0 or food>=due:return {"why":"no_shortfall","food":food,"due":due}
	var fighters:Array=available_fighters(state,home)
	var workers:Array=state.get_faction_units(home,true).filter(func(u):return not u.is_leader and not u.is_child and not u.is_wounded and int(u.role)!=Data.Role.WARRIOR)
	if fighters.size()<2 or workers.size()<2:return {"why":"resident_staff"}
	if state.travelling_groups!=null:
		for g in state.travelling_groups.groups.values():
			if not g.get("finished",false) and int(g.home_fid)==home and g.kind=="raid":return {"why":"active_raid"}
	return {"why":"","food":food,"due":due,"fighters":fighters.map(func(u):return int(u.unit_id))}
