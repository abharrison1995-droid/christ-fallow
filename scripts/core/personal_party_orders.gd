extends RefCounted
## Opt-in personal party orders. No damage, move timings, collision or contact authority here.
const FLAG := "--personal-party-orders-review"
const LEASH := 24.0
const ORDER_RANGE := 30.0
const DEFEND_RANGE := 12.0

static func enabled() -> bool:
	return "--personal-party-roster-review" in OS.get_cmdline_user_args() and FLAG in OS.get_cmdline_user_args()

static func available(state,u) -> bool:
	return enabled() and is_instance_valid(u) and u.has_meta("personal_party_duty") and not u.has_meta("story_party_locked") and not u.personal_party_returning and not u.is_dead and not u.is_wounded and not u.is_out_of_commission() and u.faction_id==0 and not state.is_world_held() and not state.is_custom_battle() and not state.is_arena_bout_active() and not (state.active_interior()!=null and state.active_interior().is_active())

static func ready(state,u) -> bool:
	return available(state,u) and not u.is_staggered() and not u.npc_mobility_active() and u._npc_melee_swing==null and u._npc_guard_remaining<=0.0 and u._ranged_aim_remaining<=0.0

static func clear_order(u) -> void:
	u.party_tactical_order = "FOLLOW"
	u.party_order_target = null
	u.party_order_point = Vector3.INF

static func reset(u) -> void:
	clear_order(u)
	u.party_combat_mode = "PACIFIST"

static func set_mode(state, units: Array, mode: String) -> bool:
	if units.is_empty() or mode not in ["PACIFIST","DEFEND"] or not units.all(func(u):return ready(state,u)):
		return false
	for u in units:
		u.party_combat_mode=mode
		clear_order(u)
		u.clear_combat_target()
	return true

static func valid_hostile(state,u,target) -> bool:
	if not is_instance_valid(target) or target==u or target.is_queued_for_deletion() or not target.is_inside_tree() or target.get("is_dead")==true or target.get("is_wounded")==true or not target is Node3D or not load("res://scripts/core/arena_rules.gd").allows_attack(u,target):
		return false
	var fid: Variant=target.get("faction_id")
	if fid!=null:
		return (state.is_hostile(0,int(fid)) or (int(fid)==-1 and target.get("feral_state")=="hostile")) and load("res://scripts/entities/flight_controller.gd").may_target(u,target)
	return target.get("animal_name")!=null and load("res://scripts/entities/unit_ai_routines.gd").is_wildlife_hostile_to_faction(target,0,u)

static func target_candidates(state,u) -> Array:
	var chief=state.get_faction_leader(0)
	if not available(state,u) or not is_instance_valid(chief):
		return []
	var at: Vector3=chief.global_position
	var candidates: Array=state.spatial_index.query_hostile_candidates_in_radius(at,ORDER_RANGE,0)+state.spatial_index.query_wildlife_in_radius(at,ORDER_RANGE)
	var out: Array=[]
	for target in candidates:
		if not target in out and valid_hostile(state,u,target) and target.global_position.distance_to(at)<=ORDER_RANGE:
			out.append(target)
	out.sort_custom(func(a,b):return a.global_position.distance_squared_to(at)<b.global_position.distance_squared_to(at))
	return out.slice(0,8)

static func target_name(target) -> String:
	if not is_instance_valid(target):
		return "Target lost"
	var n: Variant=target.get("unit_name")
	if n==null:
		n=target.get("animal_name")
	return str(n) if n!=null else "Hostile"

# One read-only validation for presentation and the native command entry.
static func move_refusal(state, units: Array, point: Variant) -> String:
	if units.is_empty() or not units.all(func(u):return ready(state,u)):
		return "Members unavailable or recovering."
	var chief=state.get_faction_leader(0)
	if not is_instance_valid(chief):
		return "Chieftain unavailable."
	if not point is Vector3 or not point.is_finite():
		return "Set a nearby waypoint on the map."
	if point.distance_to(chief.global_position)>ORDER_RANGE:
		return "Move closer - orders reach 30 m."
	if state.valley_nav==null or not state.valley_nav.is_ready():
		return "Navigation is not ready."
	if state.valley_nav.is_cell_blocked(state.valley_nav.world_to_cell(point)):
		return "Waypoint is blocked."
	return ""

static func attack_refusal(state, units: Array, target) -> String:
	if units.is_empty() or not units.all(func(u):return ready(state,u)):
		return "Members unavailable or recovering."
	if not units.all(func(u):return u.party_combat_mode=="DEFEND"):
		return "Switch selected members to Defend."
	var chief=state.get_faction_leader(0)
	if not is_instance_valid(chief):
		return "Chieftain unavailable."
	if not is_instance_valid(target) or not units.all(func(u):return valid_hostile(state,u,target)):
		return "Target lost or no longer hostile."
	if target.global_position.distance_to(chief.global_position)>ORDER_RANGE:
		return "Target left the 30 m order range."
	return ""

static func command(state,units:Array,order:String,point:Vector3=Vector3.INF,target:Node3D=null) -> bool:
	if order not in ["FOLLOW","HOLD","MOVE","ATTACK"] or units.is_empty():
		return false
	var exit_order := order in ["FOLLOW","HOLD"]
	if not units.all(func(u):return available(state,u) if exit_order else ready(state,u)):
		return false
	var chief=state.get_faction_leader(0)
	if not is_instance_valid(chief):
		return false
	if order=="ATTACK" and not attack_refusal(state,units,target).is_empty():
		return false
	if order=="MOVE":
		if not move_refusal(state,units,point).is_empty():
			return false
		point=state.ground_for_overhaul(point)
	for u in units:
		var busy := not ready(state,u)
		# Hold/Regroup can be requested during recovery. Never cut off a committed native action.
		if not busy:
			u.clear_combat_target()
		clear_order(u)
		u.party_tactical_order="REGROUP" if order=="FOLLOW" else order
		if order=="HOLD":
			u.party_order_point=Vector3.INF if busy else u.global_position
		elif order=="MOVE":
			u.party_order_point=point
		elif order=="ATTACK":
			u.party_order_target=target
	return true

static func _stop(u) -> void:
	u.velocity.x=0.0
	u.velocity.z=0.0

static func _hold_here(u) -> void:
	u.party_tactical_order="HOLD"
	u.party_order_target=null
	u.party_order_point=u.global_position
	_stop(u)

static func _is_close(state,u,target,chief) -> bool:
	return valid_hostile(state,u,target) and target.global_position.distance_to(chief.global_position)<=LEASH and target.global_position.distance_to(u.global_position)<=DEFEND_RANGE

static func _threat(state,u,chief):
	# Genuine native accepted damage names the attacker; native committed attack also counts.
	var protected_members: Array=[u,chief]
	for actor in state.spatial_index.query_units_in_radius(u.global_position,DEFEND_RANGE):
		if actor!=u and actor!=chief and actor.has_meta("personal_party_duty") and actor.faction_id==0:
			protected_members.append(actor)
	for protected in protected_members:
		var target=protected._self_defense_target
		if _is_close(state,u,target,chief):
			return target
	for target in state.spatial_index.query_hostile_candidates_in_radius(u.global_position,DEFEND_RANGE,0):
		if not _is_close(state,u,target,chief):
			continue
		var swing: Variant=target.get("_npc_melee_swing")
		var aim: Variant=target.get("_ranged_aim_target")
		if (swing!=null and swing.target in protected_members) or aim in protected_members:
			return target
	for target in state.spatial_index.query_wildlife_in_radius(u.global_position,DEFEND_RANGE):
		if _is_close(state,u,target,chief) and target.get("_target_unit") in protected_members:
			return target
	return null

static func think(state,u,delta:float) -> bool:
	if not available(state,u):
		return false
	var chief=state.get_faction_leader(0)
	if not is_instance_valid(chief):
		return false
	if u.party_tactical_order=="REGROUP":
		if u.global_position.distance_to(chief.global_position)<=6.5 and ready(state,u):
			u.party_tactical_order="FOLLOW"
		return false
	if u.party_tactical_order in ["MOVE","HOLD"]:
		if not u.party_order_point.is_finite():
			_hold_here(u)
		elif Vector2(u.party_order_point.x-u.global_position.x,u.party_order_point.z-u.global_position.z).length()>2.0:
			u._steer_toward(u.party_order_point,u.move_speed,true)
		else:
			_stop(u)
			u.party_tactical_order="HOLD"
		return true
	if u.party_tactical_order=="ATTACK":
		var target= u.party_order_target
		if u.party_combat_mode!="DEFEND" or not valid_hostile(state,u,target) or target.global_position.distance_to(chief.global_position)>ORDER_RANGE or u.global_position.distance_to(chief.global_position)>ORDER_RANGE+4.0:
			_hold_here(u)
		else:
			u._engage_target(target)
		return true
	if u.party_combat_mode!="DEFEND" or u.global_position.distance_to(chief.global_position)>LEASH:
		return false
	# Small-party scan only on a throttled cadence, not every physics frame.
	u.party_threat_cd=maxf(0.0,u.party_threat_cd-delta)
	if u.party_threat_cd<=0.0:
		u.party_threat_cd=0.25
		u.party_order_target=_threat(state,u,chief)
	var target=u.party_order_target
	if not _is_close(state,u,target,chief):
		u.party_order_target=null
		return false
	u._engage_target(target)
	return true
