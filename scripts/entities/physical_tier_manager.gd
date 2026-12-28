extends RefCounted
## K1c Detail Tier Manager: promotes up to 6 active combat NPCs within 25 m to Tier A (full 12-body
## Jolt PhysicalBody), marks other humans within 25 m as Tier B (procedural hit springs), and leaves
## everyone beyond 25 m in Tier C. Builds at most one body per physics frame and enforces the 6-body
## cap across campaigns and 1,500-point Custom Battles.

const PhysicalBody = preload("res://scripts/entities/physical_body.gd")
const HumanRagdoll = preload("res://scripts/entities/human_ragdoll.gd")

const MAX_TIER_A_NPCS := 6
const DETAIL_RADIUS_M := 25.0
const DETAIL_RADIUS_SQ := DETAIL_RADIUS_M * DETAIL_RADIUS_M
const EXIT_RADIUS_SQ := 32.0 * 32.0
const DEMOTE_HYSTERESIS_SEC := 2.0
const REFRESH_INTERVAL_FRAMES := 32
const BUILD_COOLDOWN_FRAMES := 10
const ACTIVE_AUDIT_STRIDE := 12
const EXCEPTION_RADIUS_M := 6.5

var enabled := true
var active_units: Array[Node3D] = []
var peak_tier_a_count := 0
var total_builds := 0
var total_demotions := 0
var _last_refresh_frame := -100
var _last_build_frame := -1
var _last_audit_frame := -100
var _audit_dt := 0.0
var _last_step_time := 0.0
var _next_phase := 0
var _desired_ids: Dictionary = {}
var _desired_ordered: Array[Node3D] = []


func clear() -> void:
	for u in active_units:
		if is_instance_valid(u):
			_demote_unit(u, false)
	active_units.clear()
	_desired_ids.clear()
	_desired_ordered.clear()
	_last_refresh_frame = -100
	_last_build_frame = -1
	_last_audit_frame = -100
	_audit_dt = 0.0
	peak_tier_a_count = 0
	total_builds = 0
	total_demotions = 0


func reset_telemetry() -> void:
	peak_tier_a_count = active_units.size()
	total_builds = 0
	total_demotions = 0


func active_tier_a_count() -> int:
	var count := 0
	for u in active_units:
		if is_instance_valid(u) and is_instance_valid(u.get("_physical_body")):
			count += 1
	return count


func tier_of(unit: Node) -> String:
	if not is_instance_valid(unit):
		return "C"
	if is_instance_valid(unit.get("_physical_body")):
		return "A"
	return str(unit.get("_physical_tier"))


func demote_unit(unit: Node3D, deferred_remove: bool = false) -> void:
	if not is_instance_valid(unit):
		return
	var idx := active_units.find(unit)
	if idx >= 0:
		active_units.remove_at(idx)
	_demote_unit(unit, true, deferred_remove)


func _demote_unit(unit: Node3D, count_stat: bool, deferred_remove: bool = false) -> void:
	var pb: Variant = unit.get("_physical_body")
	unit.set("_physical_body", null)
	unit.knocked_down = false
	unit.set("_tier_a_idle_sec", 0.0)
	var rig: Variant = unit.get("_skinned_trial")
	if rig != null and is_instance_valid(rig):
		rig.set("reset_before_advance", false)
	if pb != null and is_instance_valid(pb):
		pb.teardown(deferred_remove)
		if count_stat:
			total_demotions += 1


func step(state: Node, delta: float) -> void:
	if not enabled or state == null or not is_instance_valid(state.world_node):
		return
	_last_step_time += delta
	_audit_dt += delta
	var frame := Engine.get_physics_frames()
	var need_audit := (frame - _last_audit_frame >= ACTIVE_AUDIT_STRIDE)
	var need_refresh := (frame - _last_refresh_frame >= REFRESH_INTERVAL_FRAMES)
	var need_promote := (frame - _last_build_frame >= BUILD_COOLDOWN_FRAMES and not _desired_ordered.is_empty() and active_units.size() < MAX_TIER_A_NPCS)

	if need_audit or need_refresh or need_promote:
		var leader: Node3D = state.get_faction_leader(0) as Node3D
		var cam: Camera3D = null
		var vp: Viewport = state.world_node.get_viewport()
		if vp != null:
			cam = vp.get_camera_3d()

		# 1. 10 Hz audit of active Tier A bodies (deaths/wounds/rebuilds already demote immediately via hooks).
		if need_audit:
			_last_audit_frame = frame
			var adt := _audit_dt
			_audit_dt = 0.0
			for i in range(active_units.size() - 1, -1, -1):
				var u := active_units[i]
				# Keep falling bodies inside the cap through recovery or corpse bake.
				if is_instance_valid(u) and (u.knocked_down or u.physical_corpse) and is_instance_valid(u._physical_body):
					continue
				if not is_instance_valid(u) or not _is_eligible_body(u):
					if is_instance_valid(u):
						_demote_unit(u, true)
					active_units.remove_at(i)
					continue
				var pb: Node3D = u.get("_physical_body")
				if not is_instance_valid(pb):
					active_units.remove_at(i)
					continue
				var cur_wid: String = str(u.get_equipped_weapon_id()) if u.has_method("get_equipped_weapon_id") else "UNARMED"
				var cur_oid: String = str(u.get_equipped_offhand_id()) if u.has_method("get_equipped_offhand_id") else "NONE"
				if pb.weapon_id != cur_wid or pb.offhand_id != cur_oid or _focus_dist_sq(u, leader, cam) > EXIT_RADIUS_SQ:
					_demote_unit(u, true)
					active_units.remove_at(i)
					continue
				# Hysteresis: leave Tier A after 2.0 s out of desired top 6 or out of combat.
				var uid := u.get_instance_id()
				if _desired_ids.has(uid) and _is_in_combat(u, leader, state):
					u.set("_tier_a_idle_sec", 0.0)
				else:
					var idle_sec: float = float(u.get("_tier_a_idle_sec")) + adt
					u.set("_tier_a_idle_sec", idle_sec)
					if idle_sec >= DEMOTE_HYSTERESIS_SEC:
						_demote_unit(u, true)
						active_units.remove_at(i)

		# 2. Periodic 2.5 Hz scan: classify Tier B/C within 25 m and rank top 6 Tier A combat candidates.
		if need_refresh:
			_last_refresh_frame = frame
			_refresh_tiers(state, leader, cam)

		# 3. Promote at most ONE desired Tier A fighter per build window, strictly respecting MAX_TIER_A_NPCS.
		if frame - _last_build_frame >= BUILD_COOLDOWN_FRAMES and not _desired_ordered.is_empty():
			if active_units.size() < MAX_TIER_A_NPCS or need_refresh:
				_try_promote_one(state, leader, frame)

	peak_tier_a_count = maxi(peak_tier_a_count, active_units.size())


func _refresh_tiers(state: Node, leader: Node3D, cam: Camera3D) -> void:
	_desired_ids.clear()
	_desired_ordered.clear()
	if state.spatial_index == null:
		return

	# Collect unique units within 25 m of primary focus (Chieftain, or active camera when spectating).
	var seen: Dictionary = {}
	var nearby: Array[Node3D] = []
	var anchor := Vector3.ZERO
	var have_anchor := false
	if is_instance_valid(leader) and leader.get("is_player_controlled") == true:
		anchor = leader.global_position
		have_anchor = true
	elif is_instance_valid(cam):
		anchor = cam.global_position
		have_anchor = true
	elif is_instance_valid(leader):
		anchor = leader.global_position
		have_anchor = true
	if have_anchor:
		for raw in state.spatial_index.query_units_in_radius(anchor, DETAIL_RADIUS_M + 3.0):
			if not is_instance_valid(raw) or not (raw is Node3D):
				continue
			var u := raw as Node3D
			var uid := u.get_instance_id()
			if seen.has(uid):
				continue
			seen[uid] = true
			nearby.append(u)

	# Score melee candidates and mark Tier B vs Tier C cleanly.
	var scored: Array[Array] = []
	for u in nearby:
		if u.get("is_player_controlled") == true:
			continue
		var d2 := _focus_dist_sq(u, leader, cam)
		var is_a := is_instance_valid(u.get("_physical_body"))
		if d2 > DETAIL_RADIUS_SQ:
			if not is_a:
				u.set("_physical_tier", "C")
			continue
		u.set("_physical_tier", "A" if is_a else "B")
		if not _is_eligible_body(u):
			continue
		var score := _candidate_priority(u, leader, d2, state)
		if score > -900.0:
			scored.append([score, u])

	# Sort descending by priority and select at most MAX_TIER_A_NPCS (6).
	scored.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	var take := mini(scored.size(), MAX_TIER_A_NPCS)
	for i in take:
		var cand: Node3D = scored[i][1]
		_desired_ids[cand.get_instance_id()] = true
		_desired_ordered.append(cand)


func _try_promote_one(state: Node, leader: Node3D, frame: int) -> void:
	for cand in _desired_ordered:
		if not is_instance_valid(cand) or not _is_eligible_body(cand):
			continue
		if is_instance_valid(cand.get("_physical_body")):
			continue
		# If already at the 6-fighter cap, honor the 2.0 s demotion hysteresis so Tier A never thrashes
		# mid-battle (only bypass hysteresis if the incoming fighter is directly engaging the Chieftain).
		if active_units.size() >= MAX_TIER_A_NPCS:
			var cand_chief: bool = is_instance_valid(leader) and (cand.get("_scan_enemy") == leader or cand.get("_self_defense_target") == leader)
			var evict_idx := -1
			var worst_idle := DEMOTE_HYSTERESIS_SEC - 0.01
			for i in active_units.size():
				var cur := active_units[i]
				if not is_instance_valid(cur):
					evict_idx = i
					break
				if not cur.knocked_down and not cur.physical_corpse and not _desired_ids.has(cur.get_instance_id()):
					var idle_v := float(cur.get("_tier_a_idle_sec"))
					var cur_chief: bool = is_instance_valid(leader) and (cur.get("_scan_enemy") == leader or cur.get("_self_defense_target") == leader)
					if idle_v > worst_idle or (cand_chief and not cur_chief and idle_v >= 0.4):
						worst_idle = idle_v
						evict_idx = i
			if evict_idx < 0:
				return
			var evicted := active_units[evict_idx]
			active_units.remove_at(evict_idx)
			if is_instance_valid(evicted):
				_demote_unit(evicted, true)
		if not HumanRagdoll.request_build_slot():
			return
		_build_for_unit(state, cand, leader, frame)
		return


func promote_now(state: Node, unit: Node3D) -> bool:
	if not enabled or state == null or not is_instance_valid(unit) or not _is_eligible_body(unit):
		return false
	if is_instance_valid(unit.get("_physical_body")):
		return true
	if active_units.size() >= MAX_TIER_A_NPCS:
		var slot := active_units.size() - 1
		while slot >= 0 and is_instance_valid(active_units[slot]) and (active_units[slot].knocked_down or active_units[slot].physical_corpse):
			slot -= 1
		if slot < 0:
			return false
		var evicted: Node3D = active_units.pop_at(slot) as Node3D
		if is_instance_valid(evicted):
			_demote_unit(evicted, true)
	var leader: Node3D = state.get_faction_leader(0) as Node3D
	return _build_for_unit(state, unit, leader, Engine.get_physics_frames())


# The local player has a reserved body independent of the six rotating NPC slots.
func ensure_chieftain(state: Node, unit: Node3D, drive: RefCounted) -> void:
	var current: Node = unit._physical_body
	if is_instance_valid(current) and current.recovery == null and (current.chief != drive
			or current.weapon_id != unit.get_equipped_weapon_id() or current.offhand_id != unit.get_equipped_offhand_id()):
		demote_unit(unit)
	if not is_instance_valid(unit._physical_body) and is_instance_valid(unit._skinned_trial):
		if _build_for_unit(state, unit, unit, Engine.get_physics_frames()):
			unit._physical_body.chief = drive


func _build_for_unit(state: Node, cand: Node3D, _leader: Node3D, frame: int) -> bool:
	var body := PhysicalBody.new()
	body.name = "PhysicalBody_%d" % int(cand.get("unit_id"))
	state.world_node.add_child(body)
	if not body.build(cand, [cand]):
		body.teardown()
		return false
	cand.set("_physical_body", body)
	cand.set("_physical_tier", "A")
	cand.set("_tier_a_idle_sec", 0.0)
	var rig: Variant = cand.get("_skinned_trial")
	if rig != null and is_instance_valid(rig):
		rig.set("reset_before_advance", true)
	if cand.is_player_controlled:
		return true
	body._tick_phase = _next_phase & 1
	_next_phase += 1
	active_units.append(cand)
	_last_build_frame = frame
	total_builds += 1
	peak_tier_a_count = maxi(peak_tier_a_count, active_units.size())
	return true


func _is_eligible_body(u: Node3D) -> bool:
	if not u.is_inside_tree() or u.is_player_controlled or u.is_child or u.is_dead or u.is_wounded or u._mounted:
		return false
	if not u.visible or not u.is_physics_processing():
		return false
	if u.has_meta("arena_down") or u.has_meta("opening_boss") or u.has_meta("opening_captive"):
		return false
	if not u.cave_kin_id.is_empty():
		return false
	var rig: Node3D = u._skinned_trial
	return is_instance_valid(rig) and rig.is_inside_tree() and rig._skeleton != null and is_instance_valid(rig._skeleton) and rig._skeleton.is_inside_tree()


func _is_in_combat(u: Node3D, leader: Node3D, state: Node) -> bool:
	if u._ranged_aim_remaining > 0.0 or (u.is_ranged_weapon and is_instance_valid(u._scan_enemy)):
		return true
	if u._npc_melee_swing != null or u._npc_guard_remaining > 0.0:
		return true
	if u._stagger_remaining > 0.0 or u._stun_remaining > 0.0:
		return true
	if u.is_arena_combatant or u.is_arena_opponent:
		return true
	var scan_e: Variant = u._scan_enemy
	if scan_e != null and is_instance_valid(scan_e) and scan_e is Node3D:
		if u.global_position.distance_squared_to((scan_e as Node3D).global_position) <= 64.0:
			return true
	var sd: Variant = u._self_defense_target
	if sd != null and is_instance_valid(sd) and sd is Node3D and u._self_defense_timer > 0.0:
		return true
	if is_instance_valid(leader) and u.global_position.distance_squared_to(leader.global_position) <= 64.0:
		var fid: int = u.faction_id
		if fid != 0 and (state.is_hostile(0, fid) or u.feral_state == "hostile"):
			return true
	if state.is_custom_battle() and not u.is_ranged_weapon:
		return true
	return false


func _candidate_priority(u: Node3D, leader: Node3D, d2: float, state: Node) -> float:
	if not _is_in_combat(u, leader, state):
		return -1000.0
	if u.is_ranged_weapon and u._npc_melee_swing == null:
		# Let nearby archers use spare slots without displacing engaged melee.
		return 190.0 - sqrt(d2) + (30.0 if is_instance_valid(u._physical_body) else 0.0)
	var dist := sqrt(maxf(d2, 0.0))
	var score := 300.0 - dist
	# Fighters actively fighting the Chieftain always take first priority for Tier A.
	if is_instance_valid(leader):
		var fighting_chief: bool = (u.get("_scan_enemy") == leader or u.get("_self_defense_target") == leader)
		var swing: Variant = u.get("_npc_melee_swing")
		if swing != null and swing.get("target") == leader:
			fighting_chief = true
		var chief_d2 := u.global_position.distance_squared_to(leader.global_position)
		if fighting_chief or (chief_d2 <= 36.0 and int(u.get("faction_id")) != 0):
			score += 1000.0 - sqrt(maxf(chief_d2, 0.0))
	if u.get("_npc_melee_swing") != null or float(u.get("_npc_guard_remaining")) > 0.0:
		score += 40.0
	# Strong incumbency bonus prevents mid-battle Tier A churn/rebuilds at similar distances.
	if is_instance_valid(u.get("_physical_body")):
		score += 45.0
	return score


static func _focus_dist_sq(unit: Node3D, leader: Node3D, cam: Camera3D) -> float:
	var pos := unit.global_position
	var best := INF
	if is_instance_valid(leader):
		var lp := leader.global_position
		var dx := pos.x - lp.x
		var dz := pos.z - lp.z
		best = dx * dx + dz * dz
	if is_instance_valid(cam):
		var cp := cam.global_position
		var cx := pos.x - cp.x
		var cz := pos.z - cp.z
		best = minf(best, cx * cx + cz * cz)
	return best
