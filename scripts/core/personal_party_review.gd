extends RefCounted
## P1 isolated ordinary resident duty. One actor and one native unit snapshot.
const FLAG := "--personal-party-roster-review"
const CAPACITY := 4
const Data = preload("res://scripts/core/game_data.gd")
const Smith = preload("res://scripts/core/smith_order_review.gd")
const Tools = preload("res://scripts/core/worker_tool_review.gd")

static func enabled() -> bool:
	return FLAG in OS.get_cmdline_user_args()

static func roster_link_enabled()->bool:
	return enabled() and "--whole-day-party-roster-review" in OS.get_cmdline_user_args()

static func return_recovery_enabled() -> bool:
	return enabled() and "--whole-day-party-recovery-review" in OS.get_cmdline_user_args()

static func blocked_return(state,u) -> bool:
	return return_recovery_enabled() and assigned(u) and u.personal_party_returning and not is_instance_valid(home(state,u))

static func recall_refusal(state,u) -> String:
	if not blocked_return(state,u):
		return "Only a blocked home return can be recalled."
	if not state.game_active or state.is_paused or state.is_world_held() or state.is_custom_battle() or state.is_arena_bout_active():
		return "Recall unavailable in the current session."
	if u.has_meta("story_party_locked") or u.is_dead or u.is_wounded or u.is_out_of_commission() or u.is_revolting or u.is_leader or u.is_player_controlled or u.faction_id!=0:
		return "Member unavailable or protected."
	if u.is_staggered() or u.npc_mobility_active() or u._npc_melee_swing!=null or u._ranged_aim_remaining>0.0 or u._npc_guard_remaining>0.0 or u._mounted:
		return "Wait for recovery before recall."
	var chief:Node=state.get_faction_leader(0)
	if not is_instance_valid(chief) or (state.active_interior()!=null and state.active_interior().is_active()):
		return "Recall outside the cave."
	return ""

static func recall(state,u) -> bool:
	var reason:=recall_refusal(state,u)
	if not reason.is_empty():
		return false
	# Keep resident identity, order, equipment and duty. Native Follow resumes.
	u.personal_party_returning=false
	u.party_tactical_order="FOLLOW"
	u.party_order_target=null
	u.party_order_point=Vector3.INF
	u.clear_combat_target()
	state.push_log(str(u.unit_name)+" recalled from blocked home return.","info")
	return true

static func assigned(u) -> bool:
	return enabled() and is_instance_valid(u) and u.has_meta("personal_party_duty")

static func members(state) -> Array:
	var out: Array = []
	if not enabled() or not is_instance_valid(state.units_container):
		return out
	for u in state.units_container.get_children():
		if assigned(u) and not u.is_dead and not u.is_queued_for_deletion() and (u.faction_id == 0 or (u.is_wounded and u.original_faction_id == 0)):
			out.append(u)
	var room: Node = state.opening_cavern()
	if is_instance_valid(room) and is_instance_valid(room.story):
		for member in [room.story.companion,room.story.rescue.member]:
			if assigned(member) and member.has_meta("story_party_locked") and not member in out:
				out.append(member)
	out.sort_custom(func(a, b): return a.personal_party_order < b.personal_party_order)
	return out

static func refusal(state, u) -> String:
	if not enabled() or not state.game_active or state.is_world_held() or state.is_custom_battle() or not state.factions.get(0, {}).get("is_founded", false):
		return "Found your settlement first."
	if not is_instance_valid(u) or u.is_queued_for_deletion() or u.get_parent() != state.units_container or u.faction_id != 0 or u.is_leader or u.is_child or u.is_dead or u.is_wounded or u.is_out_of_commission() or u.is_revolting or u.is_player_controlled or u.is_arena_combatant or u.is_arena_opponent:
		return "Only an available adult resident can join."
	if u.has_meta("party_id") or u.has_meta("liberated_resident"):
		return "Already assigned to a party or other settlement."
	if u.unit_id == state.second_player_id() or u.commander_slot != 1 or u._mounted or u.bonded_mount_id > 0 or u.airborne:
		return "Finish the other assignment first."
	if u.travel_group_id >= 0 or not u.scout_task.is_empty() or not u.assigned_outpost_id.is_empty() or u.has_meta("capital_guard_duty") or u.has_meta("capital_ground_duty") or u.has_meta("hunt_review_member") or u.has_meta("hunt_review_retreat"):
		return "Finish the current duty first."
	if u._carry_amount > 0.0 or not u._porter_cargo.is_empty() or u._porter_returning or is_instance_valid(u.carried_child) or (u._is_working_this_frame and u.named_companion_key != "barrius_of_ugh") or (u.role == Data.Role.SHAMAN and u.named_companion_key != "barrius_of_ugh"):
		return "Finish work, care or delivery first."
	if u.role == Data.Role.SHAMAN:
		for patient in state.get_faction_units(-3,true):
			if patient.get("_rescue_shaman") == u:
				return "Finish the current rescue first."
	var row := Smith.order(state)
	if Smith.pending(state) and (int(row.get("worker", 0)) == u.unit_id or int(row.get("target", 0)) == u.unit_id):
		return "Finish the paid smith order first."
	var tool := Tools.row(state)
	if Tools.enabled() and int(tool.get("worker",0)) == u.unit_id and int(tool.get("service_id",0)) > 0:
		return "Collect your pending tool service first."
	if u.is_staggered() or u.npc_mobility_active() or u._npc_melee_swing != null or u._npc_guard_remaining > 0.0:
		return "Wait for recovery before changing duty."
	var chief: Node = state.get_faction_leader(0)
	if not is_instance_valid(chief) or state.active_interior() != null and state.active_interior().is_active() or chief.global_position.distance_to(u.global_position) > 12.0:
		return "Speak to the resident nearby, outside the cave."
	if members(state).size() >= CAPACITY:
		return "Party full (4 companions)."
	return ""

static func invite(state, u) -> bool:
	if not refusal(state, u).is_empty():
		return false
	var roster := members(state)
	var order := 1
	if roster.any(func(member): return member.has_meta("story_party_locked")):
		# Fixed story slots are also reserved in save validation.
		var occupied: Array[int] = []
		for member in roster:
			occupied.append(member.personal_party_order)
		while order in occupied:
			order += 1
	else:
		for member in roster:
			member.personal_party_order = order
			order += 1
	if order > CAPACITY:
		return false
	u.personal_party_order = order
	u.personal_party_returning = false
	u.set_meta("party_id", "personal:%d" % u.unit_id)
	u.set_meta("personal_party_duty", true)
	u._clear_crop_job()
	u._clear_fishing_job()
	u._clear_gather_job()
	u.relax_activity = ""
	u.clear_combat_target()
	var commands: Node = u.squad_commands()
	if is_instance_valid(commands):
		commands.finish_reform(u)
	return true

static func clear(u) -> void:
	u.personal_party_order = 0
	u.personal_party_returning = false
	u.party_combat_mode = "PACIFIST"
	u.party_tactical_order = "FOLLOW"
	u.party_order_target = null
	u.party_order_point = Vector3.INF
	if u.has_meta("personal_party_duty"):
		u.remove_meta("personal_party_duty")
	if str(u.get_meta("party_id", "")).begins_with("personal:"):
		u.remove_meta("party_id")

static func home(state, u) -> Node3D:
	# Only a real owned, constructed home or fire; never invent a position.
	var best: Node3D = null
	for hut in state.get_faction_buildings(0, "SLEEPING_HUT", true):
		if u.bed_slot_index >= 0 and hut.global_position.distance_to(u.home_hut_pos) < 1.0:
			return hut
	var distance := INF
	for fire in state.get_faction_buildings(0, "CAMPFIRE", true):
		var d: float = fire.global_position.distance_to(u.global_position)
		if d < distance:
			distance = d
			best = fire
	return best

static func send_home(state, u) -> bool:
	if not assigned(u) or u.has_meta("story_party_locked") or state.is_world_held() or u.is_dead or u.is_wounded or u.is_out_of_commission() or u.personal_party_returning or u.is_staggered() or u.npc_mobility_active() or u._npc_melee_swing != null or u._ranged_aim_remaining > 0.0 or not is_instance_valid(home(state,u)):
		return false
	u.personal_party_returning = true
	u.party_tactical_order = "FOLLOW"
	u.party_order_target = null
	u.party_order_point = Vector3.INF
	u.clear_combat_target()
	return true

static func think(state, u, _delta: float) -> bool:
	if not assigned(u):
		return false
	if u.faction_id != 0 or u.is_revolting or u.is_leader or u.is_player_controlled:
		clear(u)
		return false
	if preload("res://scripts/core/personal_party_orders.gd").think(state,u,_delta):
		return true
	var target: Vector3
	var radius := 2.8
	if u.personal_party_returning:
		var site := home(state,u)
		if not is_instance_valid(site):
			u.velocity.x = 0.0
			u.velocity.z = 0.0
			return true
		target = site.global_position
		radius = 4.0
		if Vector2(target.x-u.global_position.x,target.z-u.global_position.z).length() <= radius:
			clear(u)
			return false
	else:
		var chief: Node = state.get_faction_leader(0)
		if not is_instance_valid(chief) or state.active_interior() != null and state.active_interior().is_active():
			u.velocity.x = 0.0
			u.velocity.z = 0.0
			return true
		# Ordered slot is assigned on invitation and validated on load. No roster scan per physics tick.
		var index := clampi(u.personal_party_order - 1,0,CAPACITY - 1)
		var side := -1.0 if index % 2 == 0 else 1.0
		var row := 1 + int(index / 2)
		target = chief.global_position + chief.global_basis.x * side * 1.6 + chief.global_basis.z * float(row) * 2.7
	if Vector2(target.x-u.global_position.x,target.z-u.global_position.z).length() > radius:
		u._steer_toward(target,u.move_speed,true)
	else:
		u.velocity.x = 0.0
		u.velocity.z = 0.0
	return true
