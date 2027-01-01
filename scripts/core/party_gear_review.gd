extends RefCounted
## Local party issue guard. The existing native stock exchange remains the sole item authority.
const FLAG := "--personal-party-equipment-review"
const Data=preload("res://scripts/core/game_data.gd")
const Upkeep=preload("res://scripts/core/army_upkeep_review.gd")
const DEPOTS=["STORAGE_PIT","WEAPON_RACK","WEAPON_BENCH","CRAFTING_PIT"]

static func enabled() -> bool:
	return FLAG in OS.get_cmdline_user_args() and "--personal-party-roster-review" in OS.get_cmdline_user_args()

static func applies(u) -> bool:
	return enabled() and is_instance_valid(u) and u.has_meta("personal_party_duty")

static func depot(state,u,chief) -> Node3D:
	var best:Node3D=null
	var dist:=INF
	for kind in DEPOTS:
		for b in state.get_faction_buildings(0,kind,true):
			if not is_instance_valid(b) or not b.is_constructed or b.is_destroyed or b.hp<=0 or b._combat_timer>0.0:
				continue
			var reach:float=float(Data.BUILDINGS[kind].radius)+2.0
			var d:float=chief.global_position.distance_to(b.global_position)
			if d<=reach and u.global_position.distance_to(b.global_position)<=reach and d<dist:
				best=b
				dist=d
	return best

static func _busy(u) -> bool:
	return u.is_staggered() or u.npc_mobility_active() or u._npc_melee_swing!=null or u._ranged_aim_remaining>0.0 or u._npc_guard_remaining>0.0 or u._hit_flash_timer>0.0 or u.battle_marker_until>Time.get_ticks_msec()

static func refusal(state,u) -> String:
	if not applies(u):
		return ""
	if not state.game_active or state.is_world_held() or state.is_custom_battle() or state.is_arena_bout_active() or (state.active_interior()!=null and state.active_interior().is_active()):
		return "Issue gear outside the cave or encounter."
	if u.has_meta("story_party_locked") or u.personal_party_returning or u.faction_id!=0 or u.is_dead or u.is_wounded or u.is_child or u.is_out_of_commission() or u.is_revolting or u._mounted or u.bonded_mount_id>0:
		return "Member unavailable for equipment exchange."
	if u.gear_upgrade_tier>0:
		return "Existing tier kit retained; individual swaps not available."
	var chief:Node3D=state.commander(1)
	if not is_instance_valid(chief) or not state.action_allowed(chief):
		return "Chieftain unavailable."
	if _busy(u) or _busy(chief) or u.party_tactical_order=="ATTACK" or u.party_tactical_order=="MOVE":
		return "Finish combat or the movement order first."
	var store:=depot(state,u,chief)
	if not is_instance_valid(store):
		return "Bring the member and Chieftain to the same owned equipment depot."
	# Do not issue while an actual hostile is nearby, even if a swing hasn't started.
	var orders=load("res://scripts/core/personal_party_orders.gd")
	for near in state.spatial_index.query_hostile_candidates_in_radius(chief.global_position,10.0,0):
		if orders.valid_hostile(state,u,near):
			return "Hostile nearby. Wait until the depot is safe."
	for near in state.spatial_index.query_wildlife_in_radius(chief.global_position,10.0):
		if orders.valid_hostile(state,u,near):
			return "Predator nearby. Wait until the depot is safe."
	return ""

static func armor_refusal(state,u) -> String:
	if not applies(u) or not Upkeep.enabled():
		return ""
	var r:=Upkeep.row(state)
	if not r.is_empty() and int(r.get("worker",0))==u.unit_id and r.get("armor","")==u.get_equipped_armor_id() and int(r.get("condition",100))<100:
		return "Service tracked armour before returning it to stock."
	return ""

static func permit(state,u,field:String,item:String) -> bool:
	if not applies(u):
		return true
	var reason:=refusal(state,u)
	if reason.is_empty() and field=="equipped_armor_id" and item!=u.get_equipped_armor_id():
		reason=armor_refusal(state,u)
	if reason.is_empty() and field=="equipped_offhand_id" and item=="TORCH":
		reason="The cave torch is not party equipment."
	if not reason.is_empty():
		state.push_log(reason,"warning")
		return false
	return true

static func status(state,u) -> String:
	var why:=refusal(state,u)
	if not why.is_empty():
		return why
	var store:=depot(state,u,state.commander(1))
	return "Local issue: "+str(Data.BUILDINGS.get(store.building_type,{}).get("name",store.building_type))+" | Shared stock" if is_instance_valid(store) else "Equipment depot unavailable."
