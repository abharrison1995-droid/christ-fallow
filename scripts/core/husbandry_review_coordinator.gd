extends RefCounted
## EN4 opt-in native NPC taming and pen observation. Existing native chance,
## costs, pen capacity, routing, feeding, reproduction and death are authoritative.
const Farming = preload("res://scripts/core/farming_rules.gd")
const Layout = preload("res://scripts/core/world_layout.gd")
const Perks = preload("res://scripts/core/perk_system.gd")
const Upkeep = preload("res://scripts/core/colony_upkeep.gd")
var state:Node
var hunt:RefCounted
var pen:Node3D
var target:Node3D
var handler_id:=0
var capture_enabled:=false
var species: String = "BOAR"
var auto_harvest:=false
var harvest_requested:=false
var events:Array=[]
var next_capture:=0
var harvested_once:=false
var paused_capture_threat:Node3D
var paused_capture_handler:int=0
var preferred_breed_species:String:
	get:
		return str(pen.review_preferred_breed_species) if is_instance_valid(pen) else ""
	set(value):
		if is_instance_valid(pen) and value in ["","DEER","BOAR"]:pen.review_preferred_breed_species=value

func setup(game_state:Node,hunt_review:RefCounted,home:Node3D)->void:
	state=game_state;hunt=hunt_review;pen=home

func enabled()->bool:
	return is_instance_valid(state) and "--earthroot-husbandry-review" in OS.get_cmdline_user_args() and is_instance_valid(pen) and pen.is_constructed and not pen.is_destroyed and pen.building_type=="ANIMAL_PEN" and int(pen.faction_id)==0

func _event(kind:String,extra:Dictionary={}) -> void:
	var e:=extra.duplicate(true);e.kind=kind;e.tick=Engine.get_physics_frames();events.append(e)
	print("HUSBANDRY REVIEW ",e)

func _eligible(u:Node)->bool:
	return int(u.faction_id)==0 and int(u.role)==GameData.Role.HUNTER and not u.is_dead and not u.is_wounded and not u.is_child and not u.is_leader and not u._mounted and float(u.hp)>=float(u.max_hp)*.45 and float(u._carry_amount)<=0.0 and not u.has_meta("hunt_review_member")

func herd_snapshot()->Array:
	if not is_instance_valid(pen):return []
	return pen.get_herd().map(func(a):return {"id":int(a.livestock_id),"type":str(a.animal_type),"maturity":float(a.maturity_remaining),"feeds":int(a.training_feeds),"owner":int(a.owner_faction),"pos":str(a.global_position),"inside":load("res://scripts/core/modular_pen_review.gd").contains(pen,a.global_position),"bonded":int(a.bonded_rider_id),"rider":int(a.rider_unit_id)})

func note_pen_tick(before:float,herd_before:Array)->void:
	if not enabled():return
	var after:float=state.factions[0].resources.food
	var herd_after:Array=herd_snapshot()
	if herd_before.is_empty() and herd_after.is_empty():return
	_event("pen_tick",{"before":before,"after":after,"paid":before-after,"old":herd_before,"new":herd_after})
	if herd_after.size()>herd_before.size():
		var old_ids:Array=herd_before.map(func(a):return int(a.id))
		_event("native_birth",{"new":herd_after.filter(func(a):return int(a.id) not in old_ids),"paid":before-after})

func _can_select(a:Node)->bool:
	return is_instance_valid(a) and not a.is_dead and not a.is_boss and not a.is_raiding and not a.is_arena_opponent and a.owner_faction<0 and a.animal_type==species and float(a.hp)>=float(a.max_hp)*.75 and not is_instance_valid(a._target_unit) and str(a.regional_species).is_empty() and a.cave_actor_id.is_empty() and not a.has_meta("shrine_opponent") and not a.has_meta("opening_foe") and not a.has_meta("review_hunt_source_token") and not a.has_meta("review_capture_target") and a.global_position.distance_to(pen.global_position)<=30.0 and a.review_nearest_husbandry_pen(0)==pen

func _clear_target()->void:
	for u in state.get_faction_units(0,true):
		if int(u.unit_id)==handler_id:u.is_crouching=false
	if is_instance_valid(target) and target.has_meta("review_capture_target"):target.remove_meta("review_capture_target")
	target=null;handler_id=0;next_capture=Engine.get_physics_frames()+120

func clear_world()->void:
	_clear_target();capture_enabled=false;auto_harvest=false;harvest_requested=false
	paused_capture_threat=null;paused_capture_handler=0

func provisions_enabled()->bool:
	return enabled() and "--earthroot-provisions-review" in OS.get_cmdline_user_args()

func _reserve_food()->float:
	var forecast:float=state.get_daily_food_cost(0) if provisions_enabled() else Upkeep.food_required(state.factions[0],state.get_faction_units(0,true),Upkeep.trained_mounts(state,0))
	# Existing contemplated pen-feed and breeding buffer, not a reserved duplicate balance.
	return forecast+float(pen.get_herd().size()+1)*Farming.FEED_COST+Farming.BREED_COST

func can_fund_tame()->bool:
	return float(state.factions[0].resources.food)>=Farming.TAME_COST+_reserve_food()

## Native mandatory feed has already run. Only optional breeding is deferred.
func allow_optional_breeding(species_name:String,cost:float)->bool:
	if is_instance_valid(hunt) and hunt.prioritize_pending_provision(0):
		_event("lean_optional_breed_deferred",{"species":species_name,"cost":cost})
		return false
	if not provisions_enabled():return true
	var daily:float=state.get_daily_food_cost(0)
	var before:float=state.factions[0].resources.food
	var yes:=before>=daily+cost
	_event("provision_breed_check",{"species":species_name,"before":before,"daily":daily,"cost":cost,"allowed":yes})
	return yes

func _try_select()->void:
	if is_instance_valid(hunt) and hunt.prioritize_pending_provision(0):return
	if _capture_hazard_active():return
	if not capture_enabled or is_instance_valid(target) or Engine.get_physics_frames()<next_capture:return
	if not _can_add_capture():return
	if not can_fund_tame():return
	var prey:Array=state.wildlife_container.get_children().filter(func(a):return _can_select(a))
	if prey.is_empty():return
	prey.sort_custom(func(a,b):return a.global_position.distance_squared_to(pen.global_position)<b.global_position.distance_squared_to(pen.global_position))
	var chosen:Node3D=prey[0]
	var workers:Array=state.get_faction_units(0,true).filter(func(u):return _eligible(u))
	if workers.is_empty():return
	workers.sort_custom(func(a,b):return a.global_position.distance_squared_to(chosen.global_position)<b.global_position.distance_squared_to(chosen.global_position))
	target=chosen;handler_id=int(workers[0].unit_id);target.set_meta("review_capture_target",true)
	_event("capture_selected",{"handler":handler_id,"type":str(target.animal_type),"position":str(target.global_position)})

## Runs from the review game-state tick, independent of an eligible worker.
func capture_safety_enabled()->bool:
	return is_instance_valid(state) and "--earthroot-safe-capture-review" in OS.get_cmdline_user_args() and "--earthroot-husbandry-review" in OS.get_cmdline_user_args()

func _capture_hazard_active()->bool:
	if not capture_safety_enabled() or not is_instance_valid(paused_capture_threat) or paused_capture_threat.get("is_dead")==true:return false
	for u in state.get_faction_units(0,true):
		if int(u.unit_id)==paused_capture_handler:return u.global_position.distance_to(paused_capture_threat.global_position)<8.5
	return false

func cancel_capture_on_threat(u:Node,threat:Node)->void:
	if not capture_safety_enabled() or not is_instance_valid(target) or target.owner_faction>=0 or int(u.unit_id)!=handler_id or not is_instance_valid(threat):return
	paused_capture_handler=handler_id
	paused_capture_threat=threat as Node3D
	_event("capture_cancelled_danger",{"handler":handler_id,"type":str(target.animal_type),"food":float(state.factions[0].resources.food),"target":str(target.global_position)})
	_clear_target() # no refund; only the next unspent offer cancelled

func reconcile()->void:
	if capture_safety_enabled() and not enabled():
		if is_instance_valid(target):
			_event("capture_cancelled_pen",{"handler":handler_id,"owner":int(target.owner_faction),"food":float(state.factions[0].resources.food)})
			_clear_target()
		capture_enabled=false
		return
	if not enabled():return
	if is_instance_valid(target):
		if target.is_dead or (target.owner_faction<0 and target.global_position.distance_to(pen.global_position)>55.0):
			_event("capture_lost",{"handler":handler_id,"dead":target.is_dead,"hp":float(target.hp),"distance":target.global_position.distance_to(pen.global_position),"position":str(target.global_position)})
			_clear_target()
		elif not state.get_faction_units(0,true).any(func(u):return int(u.unit_id)==handler_id and _eligible(u)):
			var former:Array=state.units_container.get_children().filter(func(a):return int(a.get("unit_id"))==handler_id) if is_instance_valid(state.units_container) else []
			_event("handler_lost",{"handler":handler_id,"hp":float(former[0].hp) if not former.is_empty() else -1.0,"wounded":bool(former[0].is_wounded) if not former.is_empty() else false,"target_hp":float(target.hp)});_clear_target()
	_try_select()

## Reserve exactly the selected candidate. Before native selection, prevent a
## nearby ordinary hunger hunt racing the current capture demand.
func should_preserve(animal:Node)->bool:
	return enabled() and capture_enabled and not _capture_hazard_active() and (animal==target or (not is_instance_valid(target) and (_can_add_capture() if mixed_herd_enabled() else pen.get_herd().size()<2) and _can_select(animal) and can_fund_tame()))

func note_pen_cost(kind:String,species_name:String,amount:float,livestock:int=0)->void:
	if enabled():_event("native_pen_cost",{"cost_kind":kind,"species":species_name,"amount":amount,"livestock":livestock})

func mixed_herd_enabled()->bool:
	return enabled() and "--earthroot-mixed-herd-review" in OS.get_cmdline_user_args()

func _can_add_capture()->bool:
	var herd:Array=pen.get_herd()
	var capacity:int=load("res://scripts/core/modular_pen_review.gd").capacity(pen,0)
	if not mixed_herd_enabled():return herd.size()<mini(2,capacity)
	return herd.size()<capacity and herd.filter(func(a):return a.animal_type==species).size()<2

func breeding_order(candidates:Array)->Array:
	var ordered:Array=candidates.duplicate()
	if mixed_herd_enabled() and preferred_breed_species in ordered:
		ordered.erase(preferred_breed_species);ordered.push_front(preferred_breed_species)
	return ordered

func _healthy_adult(a:Node,kind:String)->bool:
	return is_instance_valid(a) and a.owner_faction==0 and not a.is_dead and a.animal_type==kind and str(a.regional_species).is_empty() and a.maturity_remaining<=0.0 and a.rider_unit_id==0 and a.bonded_rider_id==0 and not (a.deer_saddle_fitted or a.boar_saddle_fitted) and float(a.hp)>=float(a.max_hp)*.75 and int(a.missed_rations)<Farming.MISSED_RATION_LIMIT and load("res://scripts/core/modular_pen_review.gd").contains(pen,a.global_position)

## Pure preview against the exact native owner, pen and IDs. No changes/credit.
func surplus_preview()->Dictionary:
	var result:Dictionary={}
	if not mixed_herd_enabled():return result
	for kind in ["DEER","BOAR"]:
		var all:Array=pen.get_herd().filter(func(a):return a.animal_type==kind)
		var eligible:Array=all.filter(func(a):return _healthy_adult(a,kind))
		eligible.sort_custom(func(a,b):return int(a.livestock_id)<int(b.livestock_id))
		var ids:Array=eligible.map(func(a):return int(a.livestock_id))
		result[kind]={"total":all.size(),"eligible":ids,"retain":ids.slice(0,mini(2,ids.size())),"surplus":ids.slice(2),"selected":int(ids[2]) if ids.size()>2 else 0}
	return result

func surplus_candidate()->Node:
	if not mixed_herd_enabled():return null
	var preview:Dictionary=surplus_preview()
	var chosen:int=int(preview.get(species,{}).get("selected",0))
	for animal in pen.get_herd():
		if chosen>0 and int(animal.livestock_id)==chosen:return animal
	return null

func validates_mixed_harvest(animal:Node,actual_pen:Node)->bool:
	return mixed_herd_enabled() and harvest_requested and actual_pen==pen and is_instance_valid(animal) and surplus_candidate()==animal

func request_harvest()->bool:
	if not enabled() or harvested_once:return false
	harvest_requested=true
	var accepted:bool=pen.harvest_surplus_livestock()
	harvest_requested=false
	if accepted:
		harvested_once=true;_event("native_harvest",{"herd_remaining":herd_snapshot().size(),"herd":herd_snapshot()})
	return accepted

func try_work(u:Node,_delta:float)->bool:
	if not enabled() or not _eligible(u):return false
	reconcile()
	if auto_harvest and not harvested_once and not is_instance_valid(target):
		if mixed_herd_enabled():
			if is_instance_valid(surplus_candidate()):request_harvest()
		else:
			var adults:Array=pen.get_herd().filter(func(a):return a.animal_type==species and a.maturity_remaining<=0.0 and a.rider_unit_id==0 and a.bonded_rider_id==0 and not (a.deer_saddle_fitted or a.boar_saddle_fitted) and load("res://scripts/core/modular_pen_review.gd").contains(pen,a.global_position))
			if adults.size()>=3:request_harvest()
	_try_select()
	if not is_instance_valid(target) or int(u.unit_id)!=handler_id:return false
	if target.is_dead or (target.owner_faction<0 and target.global_position.distance_to(pen.global_position)>55.0):
		_event("capture_lost",{"handler":handler_id,"dead":target.is_dead,"hp":float(target.hp),"distance":target.global_position.distance_to(pen.global_position)});_clear_target();return false
	if target.owner_faction==0:
		if not target.pen_position.is_equal_approx(pen.global_position):_event("wrong_pen",{"handler":handler_id,"id":target.livestock_id});_clear_target();return false
		if load("res://scripts/core/modular_pen_review.gd").contains(pen,target.global_position):
			_event("pen_arrival",{"handler":handler_id,"id":int(target.livestock_id),"position":str(target.global_position)})
			_clear_target();return false
		u.is_crouching=false
		if u.global_position.distance_to(target.global_position)>4.0:u._steer_toward(target.global_position,u.move_speed*.7,true)
		else:u.velocity.x=0.0;u.velocity.z=0.0;u._face_point(target.global_position)
		return true
	if target.owner_faction>=0:_clear_target();return false
	var at:Vector3=target.global_position
	var dist:float=u.global_position.distance_to(at)
	# Reuse native deer stealth detection; don't change the animal's flee rules.
	var stalking:bool=species=="DEER" and dist<20.0 and float(target._flee_timer)<=0.0
	u.is_crouching=stalking
	if dist>Layout.SCAN_RANGE_LIVESTOCK*.97:
		u._steer_toward(at,u.move_speed*(.62 if stalking else .88),true);return true
	u.velocity.x=0.0;u.velocity.z=0.0;u._face_point(at)
	if target._tame_cooldown>0.0:return true
	if is_instance_valid(hunt) and hunt.prioritize_pending_provision(0):
		_event("lean_optional_offer_deferred",{"handler":handler_id,"species":species})
		_clear_target();return false
	if not can_fund_tame():
		if provisions_enabled():_event("provision_tame_refused",{"before":float(state.factions[0].resources.food),"daily":state.get_daily_food_cost(0),"reserve":_reserve_food(),"cost":Farming.TAME_COST,"handler":handler_id})
		_clear_target();return false
	if target.review_nearest_husbandry_pen(0)!=pen or target.has_meta("review_hunt_source_token"):_clear_target();return false
	var before:float=state.factions[0].resources.food
	u.village_emote="RELAX_GESTURE";u.village_emote_seconds=.9
	var success:bool=target.attempt_tame(u)
	var after:float=state.factions[0].resources.food
	_event("native_tame",{"success":success,"handler":handler_id,"paid":before-after,"id":int(target.livestock_id),"owner":int(target.owner_faction),"assigned_pen":str(target.pen_position),"before":before,"after":after})
	return true

func release_review_preview()->Array:
	var preview:Array=[]
	if not capture_safety_enabled() or not enabled():return preview
	for a in pen.get_herd():
		var exclusions:Array=[]
		if a.owner_faction!=0 or a.is_dead or a.animal_type not in ["DEER","BOAR"] or not str(a.regional_species).is_empty():exclusions.append("noncanonical_owner_or_species")
		if a.maturity_remaining>0.0:exclusions.append("juvenile")
		if float(a.hp)<float(a.max_hp)*.75 or int(a.missed_rations)>=Farming.MISSED_RATION_LIMIT:exclusions.append("unhealthy")
		if a.rider_unit_id!=0:exclusions.append("ridden")
		if a.bonded_rider_id!=0:exclusions.append("bonded")
		if a.has_meta("review_hunt_source_token") or a.has_meta("review_capture_target"):exclusions.append("active_custody")
		if not load("res://scripts/core/modular_pen_review.gd").contains(pen,a.global_position):exclusions.append("outside_pen")
		preview.append({"id":int(a.livestock_id),"species":str(a.animal_type),"exclusions":exclusions,"eligible_before_identity_gate":exclusions.is_empty(),"can_release":false,"hold":"native wild identity/save transition not yet qualified"})
	return preview
