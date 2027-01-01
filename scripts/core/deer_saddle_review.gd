extends RefCounted
## M1 opt-in NPC saddle custody. Native livestock, smith order, rider bond and movement remain authoritative.
const FLAG := "--deer-saddle-custody-review"
const KEY := "deer_saddles"
const RECIPE := {"name":"Deer Saddle (review)","costs":{"hide":3,"fiber":2,"wood":2},"min_tier":1,"weapon_bench":true,"craft_time":4.5}
const Data=preload("res://scripts/core/game_data.gd")
const Farming=preload("res://scripts/core/farming_rules.gd")
const DEPOTS=["STORAGE_PIT","WEAPON_BENCH","WEAPON_RACK","CRAFTING_PIT"]

static func enabled()->bool:
	return FLAG in OS.get_cmdline_user_args()

static func applies(animal)->bool:
	return enabled() and is_instance_valid(animal) and animal.animal_type=="DEER" and animal.owner_faction==0 and animal.regional_species.is_empty()

static func stock(state)->int:
	return int(state.factions.get(0,{}).get("stockpile",{}).get(KEY,0))

static func order_refusal(state,bench)->String:
	if not enabled() or not state.game_active or state.is_paused or state.is_world_held() or state.is_custom_battle():
		return "Deer saddle review unavailable."
	var chief:Node3D=state.commander(1)
	if not is_instance_valid(chief) or not state.action_allowed(chief) or not is_instance_valid(bench) or bench!=state.nearby_weapon_bench(chief) or bench.is_destroyed or bench._combat_timer>0.0:
		return "Visit a safe constructed Weapon Bench."
	var smith=load("res://scripts/core/smith_order_review.gd")
	if not smith.enabled() or not smith.can_commission(state,bench):
		return "A free resident smith and delivery depot are required."
	if smith.pending(state):
		return "Finish the current paid smith order first."
	if not state.can_afford(0,RECIPE.costs):
		return "Needs 3 Hide, 2 Fiber and 2 Wood."
	return ""

static func _near_depot(state,pen)->bool:
	for kind in DEPOTS:
		for b in state.get_faction_buildings(0,kind,true):
			if is_instance_valid(b) and b.is_constructed and not b.is_destroyed and b.hp>0 and b._combat_timer<=0.0 and b.global_position.distance_to(pen.global_position)<=20.0:
				return true
	return false

static func _safe_pen(state,animal,rider=null)->String:
	if not applies(animal) or animal.is_dead or not state.game_active or state.is_paused or state.is_world_held() or state.is_custom_battle() or state.is_arena_bout_active():
		return "Deer custody unavailable."
	var chief:Node3D=state.commander(1)
	if not is_instance_valid(chief) or not state.action_allowed(chief):
		return "Chieftain unavailable."
	var riding=load("res://scripts/entities/ground_riding.gd")
	var pen:Node3D=riding.pen_for(animal)
	if not is_instance_valid(pen) or pen.is_destroyed or pen.hp<=0 or pen._combat_timer>0.0 or animal.global_position.distance_to(pen.global_position)>Farming.PEN_RADIUS or chief.global_position.distance_to(pen.global_position)>Farming.PEN_RADIUS+2.0:
		return "Visit the animal at its actual owned pen."
	if is_instance_valid(rider) and rider.global_position.distance_to(pen.global_position)>Farming.PEN_RADIUS+2.0:
		return "Bring the eligible rider to this pen."
	if not _near_depot(state,pen):
		return "A safe owned equipment depot must be near the pen."
	var combat=load("res://scripts/core/personal_party_orders.gd")
	for other in state.spatial_index.query_hostile_candidates_in_radius(pen.global_position,Farming.PEN_RADIUS+5.0,0):
		if combat.valid_hostile(state,chief,other):
			return "Hostile nearby. Wait until the pen is safe."
	for other in state.spatial_index.query_wildlife_in_radius(pen.global_position,Farming.PEN_RADIUS+5.0):
		if combat.valid_hostile(state,chief,other):
			return "Predator nearby. Wait until the pen is safe."
	return ""

static func reserve(state,pen)->float:
	# Existing projected daily rations, pen feed and a single optional breeding buffer.
	return state.get_daily_food_cost(0)+float(pen.get_herd().size())*Farming.FEED_COST+Farming.BREED_COST

static func available_breeders(pen,animal)->int:
	var n:=0
	for other in pen.get_herd():
		if other!=animal and is_instance_valid(other) and not other.is_dead and other.owner_faction==0 and other.animal_type=="DEER" and other.regional_species.is_empty() and other.maturity_remaining<=0.0 and other.bonded_rider_id==0 and other.rider_unit_id==0 and not other.deer_saddle_fitted and other.hp>=other.max_hp*0.75 and other.missed_rations<Farming.MISSED_RATION_LIMIT and other.global_position.distance_to(pen.global_position)<=Farming.PEN_RADIUS:
			n+=1
	return n

static func bond_refusal(state,animal,rider=null)->String:
	var reason:=_safe_pen(state,animal,rider)
	if not reason.is_empty():
		return reason
	var riding=load("res://scripts/entities/ground_riding.gd")
	if not riding.can_offer_bond(animal) or animal.hp<animal.max_hp*0.75 or animal.missed_rations>=Farming.MISSED_RATION_LIMIT:
		return "Needs a healthy, adult, trained, fed, unbonded deer."
	if is_instance_valid(rider):
		if rider.has_meta("personal_party_duty") or rider.bonded_mount_id!=0 or rider.travel_group_id>=0 or not rider.scout_task.is_empty() or not rider.assigned_outpost_id.is_empty() or rider.has_meta("capital_guard_duty") or rider.has_meta("capital_ground_duty") or not riding.available(rider) or not riding.eligible(rider,animal) or rider.is_staggered() or rider.npc_mobility_active() or rider._npc_melee_swing!=null or rider._ranged_aim_remaining>0.0 or rider.battle_marker_until>Time.get_ticks_msec():
			return "Rider needs to be eligible, rested and free of other duties."
	var pen:Node3D=riding.pen_for(animal)
	if available_breeders(pen,animal)<2:
		return "Keep two healthy adult deer available for breeding."
	if float(state.factions[0].resources.food)<reserve(state,pen):
		return "Protect daily food, pen feed and breeding reserve first."
	if not animal.deer_saddle_fitted and stock(state)<1:
		return "No compatible deer saddle in shared stock."
	return ""

static func prepare_bond(state,animal,rider)->bool:
	if not applies(animal):
		return true
	var reason:=bond_refusal(state,animal,rider)
	if not reason.is_empty():
		state.push_log(reason,"warning")
		return false
	if not animal.deer_saddle_fitted:
		var stores:Dictionary=state.factions[0].stockpile
		stores[KEY]=stock(state)-1
		animal.deer_saddle_fitted=true
		state.resources_changed.emit(0)
		animal.refresh_saddle()
	return true

static func return_refusal(state,animal)->String:
	var reason:=_safe_pen(state,animal)
	if not reason.is_empty():
		return reason
	if not animal.deer_saddle_fitted:
		return "No fitted saddle to return."
	if animal.bonded_rider_id!=0 or animal.rider_unit_id!=0:
		return "Release the rider and return the deer to its pen first."
	return ""

static func return_saddle(state,animal)->bool:
	var reason:=return_refusal(state,animal)
	if not reason.is_empty():
		state.push_log(reason,"warning")
		return false
	# Fitted receipt consumed before credit, repeat cannot credit again.
	animal.deer_saddle_fitted=false
	state.factions[0].stockpile[KEY]=stock(state)+1
	state.resources_changed.emit(0)
	animal.refresh_saddle()
	state.push_log("Returned one deer saddle to shared stock.","success")
	return true
