extends RefCounted
## Physical route agents (raids, porters, tribute, scouts) with 400m/460m detail hysteresis
## and a strict per-unit-ID conservation ledger across abstract/live transitions and saves.

const Data = preload("res://scripts/core/game_data.gd")
const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const OutpostRules = preload("res://scripts/core/outpost_rules.gd")
const RaidReview = preload("res://scripts/core/raid_review_rules.gd")
const LootReview=preload("res://scripts/core/raid_loot_review.gd")
const WoundRules = preload("res://scripts/core/wound_rules.gd")
const AirRoutes = preload("res://scripts/core/air_routes.gd")
const Records = preload("res://scripts/core/mounted_records.gd")
const RivalMounts = preload("res://scripts/core/rival_mounts.gd")

const DETAIL_ENTER_M := 400.0
const DETAIL_EXIT_M := 460.0
const TICK_INTERVAL := 0.25
const REVIEW_ROUTE_RETRY_SECONDS := 5.0
const ARRIVAL_TOLERANCE_M := 7.5
const RAID_ENGAGE_RADIUS_M := 32.0
const RAID_MAX_DURATION_S := 45.0
const VALID_KINDS := ["raid", "porter", "tribute", "scout", "trade"]
const VALID_LEGS := ["out", "back"]
const VALID_STATES := ["abstract", "live"]

var next_group_id: int = 1
var groups: Dictionary = {}
var _tick_accum: float = 0.0
var _colony_sim: RefCounted = null
var delivery_log: Array = []


func reset() -> void:
	next_group_id = 1
	groups.clear()
	delivery_log.clear()
	_tick_accum = 0.0


func set_colony_simulation(sim: RefCounted) -> void:
	_colony_sim = sim


func launch_group(
	state: Node,
	kind: String,
	home_fid: int,
	members_units: Array,
	origin: Vector3,
	destination: Vector3,
	target_fid: int = -1,
	cargo: Dictionary = {},
	home_site_id: String = "",
	spend_cargo_from_home: bool = false,
	return_cargo: Dictionary = {},
	air_route: bool = false
) -> int:
	if state == null or not VALID_KINDS.has(kind):
		return -1
	if members_units.is_empty():
		return -1

	var clean_cargo := {}
	for k: String in cargo:
		var amt := maxf(0.0, float(cargo[k]))
		if amt <= 0.0:
			continue
		if spend_cargo_from_home:
			if not state.spend_resources(home_fid, {k: amt}):
				continue
		clean_cargo[k] = amt

	var clean_return_cargo := {}
	for rk: String in return_cargo:
		var r_amt := maxf(0.0, float(return_cargo[rk]))
		if r_amt > 0.0:
			clean_return_cargo[rk] = r_amt

	var id := next_group_id
	next_group_id += 1

	var sources := _detail_sources(state)
	var start_live := (home_fid == 0) or _near(origin, sources, DETAIL_ENTER_M)
	var review:bool=kind=="raid" and RaidReview.review_pair(state,home_fid,target_fid)
	if review and (not start_live or not clean_cargo.is_empty() or not clean_return_cargo.is_empty() or air_route):return -1
	var loot_info:Dictionary={}
	if review and LootReview.enabled():
		loot_info=LootReview.preflight(state,home_fid,target_fid)
		if loot_info.is_empty():return -1
	var live_ids: Array[int] = []
	var snaps: Array = []

	for m in members_units:
		if m is Dictionary:
			snaps.append((m as Dictionary).duplicate(true))
		elif is_instance_valid(m) and not m.get("is_dead") and not m.get("is_wounded") and not m.get("is_leader") and not m.get("is_child"):
			if start_live:
				m.travel_group_id = id
				m.travel_target = destination
				m.is_raiding = false
				m.assigned_outpost_id = ""
				live_ids.append(int(m.unit_id))
			else:
				var s: Dictionary = m.serialize()
				s["travel_group_id"] = id
				s["travel_move_speed"] = float(m.move_speed)
				s["is_raiding"] = false
				s["assigned_outpost_id"] = ""
				Records.stow(state, m, s)
				snaps.append(s)
				state.spatial_index.unregister_unit(m)
				state.units_container.remove_child(m)
				m.queue_free()

	if live_ids.is_empty() and snaps.is_empty():
		return -1

	var group_state := "live" if (not live_ids.is_empty() and snaps.is_empty()) else "abstract"
	if group_state == "abstract" and not live_ids.is_empty():
		for uid in live_ids:
			var u := _unit(state, uid)
			if u != null:
				var s: Dictionary = u.serialize()
				s["travel_group_id"] = id
				s["travel_move_speed"] = float(u.move_speed)
				Records.stow(state, u, s)
				snaps.append(s)
				state.spatial_index.unregister_unit(u)
				state.units_container.remove_child(u)
				u.queue_free()
		live_ids.clear()

	var route_start := origin
	if (kind == "trade" or review) and group_state == "live":
		route_start = (_unit(state, live_ids[0]) as Node3D).global_position
	var route_info := AirRoutes.route(route_start, destination) if air_route else _build_route(state, route_start, destination)
	var nav = state.get_overhaul_navigation()
	var g := {
		"id": id,
		"kind": kind,
		"home_fid": home_fid,
		"target_fid": target_fid,
		"home_site_id": home_site_id,
		"origin_pos": origin,
		"target_pos": destination,
		"leg": "out",
		"state": group_state,
		"route": route_info["route"],
		"route_len": route_info["route_len"],
		"route_req_id": route_info["req_id"],
		"route_revision": int(nav.revision) if nav != null else -1,
		"progress_m": 0.0,
		"speed": 6.0,
		"cargo": clean_cargo,
		"delivered": false,
		"return_cargo": clean_return_cargo,
		"return_delivered": false,
		"trade_exchanged": false,
		"members": snaps,
		"live_ids": live_ids,
		"raiding_engaged": false,
		"raid_elapsed": 0.0,
		"finished": false,
	}
	g["speed"] = _compute_speed(state, g)
	if review:
		var pair:Dictionary=RaidReview.configured(state)
		g["review_empty_raid"]=true
		g["review_origin_site"]=str(pair.origin_site)
		g["review_target_site"]=str(pair.target_site)
		RaidReview.log_event(state,"raid_live_launch",g,{"members":live_ids.duplicate(),"route_pending":int(g.route_req_id)>=0})
		if not loot_info.is_empty():LootReview.bind_group(state,g,loot_info)
		if int(g.route_req_id)<0:RaidReview.log_event(state,"raid_route_proven",g,{"points":g.route.size(),"direct_native":true})
	groups[id] = g
	if air_route:
		AirRoutes.begin(state, self, g)
		return id
	if group_state == "live":
		_assign_live_targets(state, g)
	return id


func launch_abstract_group(
	state: Node,
	kind: String,
	home_fid: int,
	snaps: Array,
	origin: Vector3,
	destination: Vector3,
	target_fid: int = -1,
	cargo: Dictionary = {},
	home_site_id: String = "",
	air_route: bool = false
) -> int:
	return launch_group(state, kind, home_fid, snaps, origin, destination, target_fid, cargo, home_site_id, false, {}, air_route)


func tick(state: Node, delta: float) -> void:
	if state == null or not state.game_active or state.is_paused or state.campaign_finished:
		return
	_tick_accum += delta
	if _tick_accum < TICK_INTERVAL:
		return
	var dt := _tick_accum
	_tick_accum = 0.0
	step(state, dt)


static func review_route_retry_enabled() -> bool:
	return "--whole-day-raid-route-review" in OS.get_cmdline_user_args()


func _retry_review_route(state: Node, g: Dictionary, nav, dt: float) -> bool:
	# A held group keeps the existing members, destination and native loot receipt.
	# No projected arrival and no second request while a path is pending.
	if not review_route_retry_enabled() or nav == null or not nav.is_ready():
		return false
	if int(g.get("route_req_id", -1)) >= 0:
		g.review_route_hold = false
		return true
	g["review_route_retry_left"] = maxf(0.0, float(g.get("review_route_retry_left", 0.0)) - maxf(dt, 0.0))
	if int(g.get("route_revision", -1)) == int(nav.revision) and float(g.review_route_retry_left) > 0.0:
		return false
	g.review_route_hold = false
	g.review_route_restore_pending = false
	g.erase("review_route_retry_left")
	RaidReview.log_event(state, "raid_route_retry", g, {"revision": int(nav.revision)})
	_route_trade_from_carrier(state, g)
	if int(g.route_req_id) < 0:
		RaidReview.log_event(state, "raid_route_proven", g, {"points": g.route.size(), "direct_native": true, "retry": true})
	return true


func step(state: Node, dt: float) -> void:
	var sources := _detail_sources(state)
	var nav = state.get_overhaul_navigation()
	for id: int in groups.keys():
		var g: Dictionary = groups[id]
		if g.get("finished") == true:
			continue
		var review:bool=RaidReview.marked(g)
		if review:
			if LootReview.step(state,g,dt):continue
			_drop_lost_members(state,g)
			if g.live_ids.is_empty():
				if nav!=null and int(g.get("route_req_id",-1))>=0:nav.cancel_path(int(g.route_req_id))
				_on_group_lost(state,g);_finish(state,g);continue
			if g.get("review_route_hold",false):
				if review_route_retry_enabled() and g.leg == "out" and not g.get("raiding_engaged", false) and (not state.is_hostile(int(g.home_fid), int(g.target_fid)) or state.has_truce(int(g.home_fid), int(g.target_fid))):
					RaidReview.log_event(state, "raid_empty_turnback", g, {"why": "peace_or_truce_while_held"})
					_flip_to_return_leg(state, g)
					continue
				if not _retry_review_route(state, g, nav, dt):
					continue
		if review and g.get("review_route_restore_pending",false):
			if nav==null or not nav.is_ready():continue
			var crew:Array=live_members(state,g)
			if crew.is_empty():_finish(state,g);continue
			g.review_route_restore_pending=false
			_route_trade_from_carrier(state,g)
			if int(g.route_req_id)<0:RaidReview.log_event(state,"raid_route_proven",g,{"points":g.route.size(),"direct_native":true,"restored":true})
		if review and g.leg=="out" and not g.get("raiding_engaged",false) and (not state.is_hostile(int(g.home_fid),int(g.target_fid)) or state.has_truce(int(g.home_fid),int(g.target_fid))):
			RaidReview.log_event(state,"raid_empty_turnback",g,{"why":"peace_or_truce"})
			_flip_to_return_leg(state,g)
			continue

		if dt > 0.0 and g["state"] == "abstract":
			_advance_abstract_wounds(state, g, dt)
		if g.get("air_route") == true:
			AirRoutes.step(state, self, g, dt, sources)
			continue
		if g["kind"] == "trade" and nav != null and int(g["route_req_id"]) < 0 and int(g["route_revision"]) != nav.revision:
			_route_trade_from_carrier(state, g)
		if int(g.get("route_req_id", -1)) >= 0 and nav != null:
			if g["kind"] == "trade" and g["state"] == "live":
				_drop_lost_members(state, g)
				if (g["live_ids"] as Array).is_empty():
					nav.cancel_path(int(g["route_req_id"]))
					_on_group_lost(state, g)
					_finish(state, g)
					continue
			var reply: Variant = nav.take_path(int(g["route_req_id"]))
			if reply == null and (g["kind"] == "trade" or review):
				continue
			if reply != null:
				g["route_req_id"] = -1
				g["route_revision"] = int(nav.revision)
				var pts: PackedVector3Array = (reply as Dictionary).get("path", PackedVector3Array())
				if g["kind"] == "trade":
					var trade_dest: Vector3 = g["target_pos"] if g["leg"] == "out" else g["origin_pos"]
					if pts.is_empty() or Vector2(pts[-1].x - trade_dest.x, pts[-1].z - trade_dest.z).length() > ARRIVAL_TOLERANCE_M:
						_on_trade_route_unreachable(state, g)
						continue
				if review:
					var raid_dest:Vector3=g.target_pos if g.leg=="out" else g.origin_pos
					if pts.is_empty() or Vector2(pts[-1].x-raid_dest.x,pts[-1].z-raid_dest.z).length()>ARRIVAL_TOLERANCE_M:
						RaidReview.log_event(state,"raid_route_blocked",g,{"actual_live":g.live_ids.duplicate()})
						if g.leg=="out" and _all_live_near_xz(state,g,g.origin_pos,ARRIVAL_TOLERANCE_M):_disband(state,g)
						else:
							g.review_route_hold=true
							if review_route_retry_enabled():g["review_route_retry_left"]=REVIEW_ROUTE_RETRY_SECONDS
							_assign_live_targets(state,g)
						continue
					RaidReview.log_event(state,"raid_route_proven",g,{"points":pts.size()})
				if not pts.is_empty():
					var first: Array = g["route"][0]
					var from_p := Vector3(float(first[0]), 0.0, float(first[1]))
					var to_p: Vector3 = g["target_pos"] if g["leg"] == "out" else g["origin_pos"]
					var new_route := _pack_route(from_p, pts, to_p)
					g["route"] = new_route
					g["route_len"] = _route_length(new_route)
					g["progress_m"] = _project_live_progress(state, g) if g["state"] == "live" else clampf(float(g["progress_m"]), 0.0, float(g["route_len"]))
					if g["state"] == "live":
						_assign_live_targets(state, g)

		if g.get("raiding_engaged") == true:
			_tick_live_raid_engagement(state, g, dt)
			continue

		var arrived := false
		if g["state"] == "abstract":
			if int(g.get("route_req_id", -1)) < 0:
				g["progress_m"] = minf(float(g["route_len"]), float(g["progress_m"]) + float(g["speed"]) * dt)
			if _near(position_of(g), sources, DETAIL_ENTER_M):
				materialize(state, g)
		else:
			_drop_lost_members(state, g)
			if (g["live_ids"] as Array).is_empty():
				_on_group_lost(state, g)
				_finish(state, g)
				continue
			g["progress_m"] = _project_live_progress(state, g)
			_assign_live_targets(state, g)
			var leg_dest: Vector3 = g["target_pos"] if g["leg"] == "out" else g["origin_pos"]
			if g["kind"] == "raid" and g["leg"] == "out":
				arrived = _any_live_near_xz(state, g, leg_dest, RAID_ENGAGE_RADIUS_M)
			else:
				arrived = _all_live_near_xz(state, g, leg_dest, ARRIVAL_TOLERANCE_M)
			if not review and not arrived and int(g["home_fid"]) != 0 and not _near(position_of(g), sources, DETAIL_EXIT_M):
				dematerialize(state, g)

		var projected_arrival := float(g["progress_m"]) >= maxf(0.0, float(g["route_len"]) - ARRIVAL_TOLERANCE_M)
		# A live parley starts at the actual camp perimeter, even if a detour projects to the end of the route.
		if review or (g["state"] == "live" and needs_parley(state, g)):
			projected_arrival = false
		if review and LootReview.requires_delivery(state,g):arrived=false;projected_arrival=false
		if g.get("parley_pending") == true or arrived or projected_arrival:
			_arrive(state, g)
			if is_instance_valid(state.raid_parley_cutscene):
				return


func _advance_abstract_wounds(state: Node, g: Dictionary, seconds: float) -> void:
	var speed_changed := false
	for member: Dictionary in g["members"]:
		var wounds: Dictionary = member.get("combat_wounds", {})
		if wounds.is_empty():
			continue
		var leg_injured := wounds.has("leg_days")
		member["hp"] = WoundRules.advance(wounds, float(member["hp"]), seconds, state.day_length_seconds)
		if leg_injured and not wounds.has("leg_days") and member.has("travel_move_speed"):
			member["travel_move_speed"] = float(member["travel_move_speed"]) / WoundRules.LEG_SPEED_MULT
			speed_changed = true
	if speed_changed:
		g["speed"] = _compute_speed(state, g)


func materialize(state: Node, g: Dictionary) -> void:
	if g["state"] == "live":
		return
	var centre: Vector3 = position_of(g)
	var ahead: Vector3 = point_at(g, float(g["progress_m"]) + 6.0)
	var fwd := Vector3(ahead.x - centre.x, 0.0, ahead.z - centre.z)
	fwd = fwd.normalized() if fwd.length_squared() > 0.01 else Vector3.FORWARD
	var side := Vector3(-fwd.z, 0.0, fwd.x)
	var u_script := load("res://scripts/entities/human_unit.gd")
	var nav = state.valley_nav
	var i := 0
	for s in g["members"]:
		var u := CharacterBody3D.new()
		u.set_script(u_script)
		state.units_container.add_child(u)
		var pos := centre - fwd * (1.6 * float(i / 2)) + side * (1.4 if i % 2 == 0 else -1.4)
		if nav != null and nav.is_ready() and nav.is_cell_blocked(nav.world_to_cell(pos)):
			var found_pos := pos
			var placed := false
			for ring in [2.5, 5.0, 8.0]:
				for seg in range(8):
					var ang := float(seg) * TAU / 8.0
					var cand := centre + Vector3(cos(ang) * ring, 0.0, sin(ang) * ring)
					if not nav.is_cell_blocked(nav.world_to_cell(cand)):
						found_pos = cand
						placed = true
						break
				if placed:
					break
			pos = found_pos
		pos = state.ground_for_overhaul(pos)
		var snap: Dictionary = (s as Dictionary).duplicate(true)
		var mount := Records.take(snap)
		snap.erase("travel_move_speed")
		snap["pos"] = [pos.x, pos.y, pos.z]
		snap["is_raiding"] = false
		var ok: bool = CampaignSave._unpack_unit(snap)
		if not ok:
			state.units_container.remove_child(u)
			u.queue_free()
			continue
		u.restore_snapshot(snap)
		u.travel_group_id = int(g["id"])
		u.travel_target = Vector3(ahead.x, u.global_position.y, ahead.z)
		var animal := Records.unstow(state, u, mount, false)
		if g.get("air_route") == true:
			AirRoutes.place(state, self, g, u, animal)
		elif animal != null and RivalMounts.is_live_cavalry(u):
			load(RivalMounts.RIDING).mount(u, animal)
		(g["live_ids"] as Array).append(int(snap["unit_id"]))
		i += 1
	g["members"] = []
	g["state"] = "live"
	if g.get("air_route") != true:
		_assign_live_targets(state, g)
	state.spatial_index.rebuild_from_world(state.world_node)


func dematerialize(state: Node, g: Dictionary) -> void:
	if g["state"] == "abstract":
		return
	var snaps := []
	for uid in g["live_ids"]:
		var u := _unit(state, int(uid))
		if u == null or u.get("is_dead") == true:
			continue
		var s: Dictionary = u.serialize()
		s["travel_move_speed"] = float(u.move_speed)
		s["travel_group_id"] = int(g["id"])
		if g.get("air_route") == true:
			AirRoutes.record(g, u)
		Records.stow(state, u, s)
		snaps.append(s)
		state.spatial_index.unregister_unit(u)
		state.units_container.remove_child(u)
		u.queue_free()
	g["members"] = snaps
	g["live_ids"] = []
	g["state"] = "abstract"
	g["speed"] = _compute_speed(state, g)


func turn_back_raids_between(state: Node, a: int, b: int) -> void:
	for id: int in groups.keys():
		var g: Dictionary = groups[id]
		if g.get("finished") == true or g["kind"] != "raid":
			continue
		var hf := int(g["home_fid"])
		var tf := int(g["target_fid"])
		if (hf == a and tf == b) or (hf == b and tf == a):
			g["raiding_engaged"] = false
			g.erase("parley_pending")
			for uid in g["live_ids"]:
				var u := _unit(state, int(uid))
				if u != null:
					u.is_raiding = false
			if g["leg"] == "out":
				_flip_to_return_leg(state, g)


func resolve_pending_routes(state: Node, max_steps: int = 200) -> void:
	var nav = state.get_overhaul_navigation()
	if nav == null:
		return
	for _i in range(max_steps):
		var any_pending := false
		for id: int in groups:
			if not groups[id].get("finished", false) and int(groups[id].get("route_req_id", -1)) >= 0:
				any_pending = true
				break
		if not any_pending and nav.idle():
			break
		nav.poll()
		step(state, 0.0)
		OS.delay_msec(2)


func _tick_live_raid_engagement(state: Node, g: Dictionary, dt: float) -> void:
	_drop_lost_members(state, g)
	if (g["live_ids"] as Array).is_empty():
		_finish(state, g)
		return
	g["raid_elapsed"] = float(g.get("raid_elapsed", 0.0)) + dt
	var hf := int(g["home_fid"])
	var tf := int(g["target_fid"])
	var target_pos: Vector3 = g["target_pos"]
	var keep_fighting: bool = (not bool(state.has_truce(hf, tf))) and float(g["raid_elapsed"]) < RAID_MAX_DURATION_S
	if RaidReview.marked(g) and not state.is_hostile(hf,tf):keep_fighting=false
	if keep_fighting:
		var any_active := false
		for uid in g["live_ids"]:
			var u := _unit(state, int(uid))
			if u != null and u.get("is_raiding") == true:
				any_active = true
				break
		keep_fighting = any_active
	if not keep_fighting:
		if RaidReview.marked(g):RaidReview.log_event(state,"raid_empty_retreat",g,{"survivors":g.live_ids.duplicate()})
		g["raiding_engaged"] = false
		for uid in g["live_ids"]:
			var u := _unit(state, int(uid))
			if u != null:
				u.is_raiding = false
		_flip_to_return_leg(state, g)


func needs_parley(state: Node, g: Dictionary) -> bool:
	return g.get("kind") == "raid" and g.get("leg") == "out" and int(g.get("target_fid", -1)) == 0 \
		and g.get("parley_done") != true and g.get("raiding_engaged") != true and state.is_settled_rival(int(g["home_fid"])) \
		and not state.has_truce(0, int(g["home_fid"]))


func live_members(state: Node, g: Dictionary) -> Array[Node3D]:
	var members: Array[Node3D] = []
	for uid in g["live_ids"]:
		var unit := _unit(state, int(uid)) as Node3D
		if is_instance_valid(unit) and not unit.is_dead and not unit.is_wounded:
			members.append(unit)
	return members


func engage_live_raid(state: Node, g: Dictionary) -> void:
	if RaidReview.marked(g):RaidReview.log_event(state,"raid_engagement",g,{"live":g.live_ids.duplicate(),"positions":live_members(state,g).map(func(u):return str(u.global_position))})
	g["raiding_engaged"] = true
	g["raid_elapsed"] = 0.0
	for unit: Node3D in live_members(state, g):
		unit.is_raiding = true
		unit.raid_target_pos = g["target_pos"]


func _arrive(state: Node, g: Dictionary) -> void:
	if g["leg"] == "out":
		var kind := str(g["kind"])
		var tf := int(g["target_fid"])
		var home := int(g["home_fid"])
		if (kind == "porter" or kind == "tribute") and not g["delivered"] and not (g["cargo"] as Dictionary).is_empty():
			if state.factions.has(tf):
				var delivered_copy: Dictionary = (g["cargo"] as Dictionary).duplicate(true)
				var delivered_parts := PackedStringArray()
				for k: String in delivered_copy:
					var amt := float(delivered_copy[k])
					if amt > 0.0:
						state.add_resource(tf, k, amt)
						delivered_parts.append("%.0f %s" % [amt, Data.resource_label(k)])
				delivery_log.append({
					"group_id": int(g["id"]), "kind": kind, "leg": "out",
					"home_fid": home, "target_fid": tf, "cargo": delivered_copy,
				})
				g["delivered"] = true
				g["cargo"] = {}
				if tf == 0 and not delivered_parts.is_empty():
					var label := "Tribute" if kind == "tribute" else "Porter"
					state.push_log("%s delivered %s!" % [label, ", ".join(delivered_parts)], "success")
		elif kind == "trade":
			if not state.factions.has(tf) or state.factions[tf].get("is_defeated") == true or state.is_hostile(home, tf):
				_refund_trade_escrow(state, g)
				g["return_cargo"] = (g["cargo"] as Dictionary).duplicate(true)
				g["cargo"] = {}
				g["delivered"] = true
				if home == 0 and state.factions.has(tf):
					state.push_log("Trade porter turned back from %s with unspent goods." % str(state.factions[tf]["name"]), "warning")
			elif not g["delivered"] and not (g["cargo"] as Dictionary).is_empty():
				var out_copy: Dictionary = (g["cargo"] as Dictionary).duplicate(true)
				for k: String in out_copy:
					var amt := float(out_copy[k])
					if amt > 0.0:
						state.add_resource(tf, k, amt)
				delivery_log.append({
					"group_id": int(g["id"]), "kind": "trade", "leg": "out",
					"home_fid": home, "target_fid": tf, "cargo": out_copy,
				})
				g["delivered"] = true
				g["cargo"] = {}
				g["trade_exchanged"] = true
				if home == 0:
					state.modify_opinion(0, tf, 5)
					state.push_log("Trade porter reached %s and sets out for home with agreed goods." % str(state.factions[tf]["name"]), "info")
		elif kind == "raid" and tf >= 0:
			if _colony_sim != null and _colony_sim.has_method("finish_release"):
				# The battle needs one form of the defenders, so finish a staged release first.
				_colony_sim.finish_release(state, tf)
			if _colony_sim != null and _colony_sim.has_method("is_simplified") and _colony_sim.is_simplified(tf):
				if RaidReview.marked(g):
					RaidReview.log_event(state,"raid_empty_turnback",g,{"why":"defender_not_live"})
					_flip_to_return_leg(state,g);return
				_colony_sim.resolve_abstract_battle(state, g, tf)
				if (g["members"] as Array).is_empty() and (g["live_ids"] as Array).is_empty():
					_finish(state, g)
					return
			else:
				if g["state"] == "abstract":
					materialize(state, g)
				if not (g["live_ids"] as Array).is_empty():
					if needs_parley(state, g):
						g["parley_pending"] = true
						if is_instance_valid(state.hud_controller):
							state.hud_controller.open_raid_parley(g)
						return
					engage_live_raid(state, g)
					return
		_flip_to_return_leg(state, g)
		return
	if str(g["kind"]) == "trade" and g.get("return_delivered") != true and not (g.get("return_cargo", {}) as Dictionary).is_empty():
		var home_fid := int(g["home_fid"])
		var tf_id := int(g["target_fid"])
		if state.factions.has(home_fid):
			var ret_copy: Dictionary = (g["return_cargo"] as Dictionary).duplicate(true)
			var ret_parts := PackedStringArray()
			for rk: String in ret_copy:
				var ramt := float(ret_copy[rk])
				if ramt > 0.0:
					state.add_resource(home_fid, rk, ramt)
					ret_parts.append("%.0f %s" % [ramt, Data.resource_label(rk)])
			delivery_log.append({
				"group_id": int(g["id"]), "kind": "trade", "leg": "back",
				"home_fid": home_fid, "target_fid": tf_id, "cargo": ret_copy,
			})
			g["return_delivered"] = true
			g["return_cargo"] = {}
			if home_fid == 0 and not ret_parts.is_empty():
				var partner := str(state.factions[tf_id]["name"]) if state.factions.has(tf_id) else "a rival tribe"
				if g["trade_exchanged"]:
					state.push_log("Trade porter returned from %s with %s!" % [partner, ", ".join(ret_parts)], "success")
					state.award_milestone_xp(0, "trade:%d" % tf_id, 20.0, "Tribal trade")
				else:
					state.push_log("Trade porter brought back the unspent payment (%s)." % ", ".join(ret_parts), "info")
	if RaidReview.marked(g):RaidReview.log_event(state,"raid_empty_actual_return",g,{"live":g.live_ids.duplicate(),"cargo":g.cargo.duplicate(true)})
	_disband(state, g)


func _on_group_lost(state: Node, g: Dictionary) -> void:
	if RaidReview.marked(g):RaidReview.log_event(state,"raid_group_lost_empty",g,{"cargo":g.cargo.duplicate(true)})
	if str(g["kind"]) != "trade":
		return
	var tf := int(g["target_fid"])
	var home := int(g["home_fid"])
	if str(g["leg"]) == "out" and g.get("delivered") != true:
		_refund_trade_escrow(state, g)
		g["cargo"] = {}
		g["return_cargo"] = {}
		if home == 0 and state.factions.has(tf):
			state.push_log("Trade porter to %s was ambushed en route — payment lost and deal cancelled." % str(state.factions[tf]["name"]), "warning")
	elif str(g["leg"]) == "back" and g.get("return_delivered") != true:
		g["return_cargo"] = {}
		if home == 0 and state.factions.has(tf):
			var load_name := "trade goods" if g["trade_exchanged"] else "unspent payment"
			state.push_log("Trade porter returning from %s was ambushed. The %s was lost." % [str(state.factions[tf]["name"]), load_name], "danger")


func _refund_trade_escrow(state: Node, g: Dictionary) -> void:
	var target := int(g["target_fid"])
	if state.factions.has(target) and state.factions[target].get("is_defeated") != true:
		var escrow: Dictionary = g["return_cargo"]
		for key: String in escrow:
			state.add_resource(target, key, float(escrow[key]))


func _on_trade_route_unreachable(state: Node, g: Dictionary) -> void:
	var home := int(g["home_fid"])
	if g["trade_exchanged"]:
		state.push_log("The trade porter could not reach home. The exchanged goods were lost.", "warning")
	else:
		var payment: Dictionary = g["cargo"] if g["leg"] == "out" else g["return_cargo"]
		if g["leg"] == "out":
			_refund_trade_escrow(state, g)
		for key: String in payment:
			state.add_resource(home, key, float(payment[key]))
		state.push_log("The trade route was unreachable. The payment was refunded.", "warning")
	g["cargo"] = {}
	g["return_cargo"] = {}
	_disband(state, g)


func _flip_to_return_leg(state: Node, g: Dictionary) -> void:
	g["leg"] = "back"
	var nav = state.get_overhaul_navigation()
	if int(g.get("route_req_id", -1)) >= 0 and nav != null:
		nav.cancel_path(int(g["route_req_id"]))
		g["route_req_id"] = -1
	if g["kind"] == "trade" or RaidReview.marked(g):
		if RaidReview.marked(g) and review_route_retry_enabled():
			g.review_route_hold = false
			g.review_route_restore_pending = false
			g.erase("review_route_retry_left")
		_route_trade_from_carrier(state, g)
		if RaidReview.marked(g) and int(g.route_req_id)<0:RaidReview.log_event(state,"raid_route_proven",g,{"points":g.route.size(),"direct_native":true})
		return
	var r: Array = (g["route"] as Array).duplicate(true)
	r.reverse()
	g["route"] = r
	g["route_len"] = _route_length(r)
	g["progress_m"] = 0.0
	if g["state"] == "live":
		_assign_live_targets(state, g, true)


func _route_trade_from_carrier(state: Node, g: Dictionary) -> void:
	var carrier := _unit(state, int(g["live_ids"][0])) as Node3D if not (g["live_ids"] as Array).is_empty() else null
	var start := carrier.global_position if carrier != null else position_of(g)
	var destination: Vector3 = g["target_pos"] if g["leg"] == "out" else g["origin_pos"]
	var route := _build_route(state, start, destination)
	var nav = state.get_overhaul_navigation()
	g["route"] = route["route"]
	g["route_len"] = route["route_len"]
	g["route_req_id"] = route["req_id"]
	g["route_revision"] = int(nav.revision) if nav != null else -1
	g["progress_m"] = 0.0
	if g["state"] == "live":
		_assign_live_targets(state, g, true)


func _disband(state: Node, g: Dictionary) -> void:
	var home := int(g["home_fid"])
	var site_id := str(g.get("home_site_id", ""))
	var outpost: Node = OutpostRules.get_site_outpost(state, site_id) if not site_id.is_empty() else null
	var valid_outpost := outpost != null and int(outpost.get("faction_id")) == home
	if _colony_sim != null and _colony_sim.has_method("is_simplified") and _colony_sim.is_simplified(home):
		if g["state"] == "live":
			dematerialize(state, g)
		var sim_outpost: bool = valid_outpost or (_colony_sim.has_method("has_site_outpost") and _colony_sim.has_site_outpost(home, site_id))
		_colony_sim.add_members(home, g["members"], site_id if sim_outpost else "")
	elif g["state"] == "live":
		for uid in g["live_ids"]:
			var u := _unit(state, int(uid))
			if u != null:
				u.travel_group_id = -1
				u.is_raiding = false
				if valid_outpost and u.role != Data.Role.WARRIOR and u.role != Data.Role.TRAINEE:
					OutpostRules.assign_worker_to_outpost(state, u, outpost)
	else:
		var home_pos: Vector3 = outpost.global_position if valid_outpost else state.factions[home]["camp_position"]
		var u_script := load("res://scripts/entities/human_unit.gd")
		var i := 0
		for s in g["members"]:
			var u := CharacterBody3D.new()
			u.set_script(u_script)
			state.units_container.add_child(u)
			var pos: Vector3 = state.ground_for_overhaul(home_pos + Vector3(2.0 + float(i % 4), 0.0, 2.5 + float(i / 4)))
			var snap: Dictionary = (s as Dictionary).duplicate(true)
			var mount := Records.take(snap)
			snap.erase("travel_move_speed")
			snap["pos"] = [pos.x, pos.y, pos.z]
			snap["travel_group_id"] = -1
			snap["is_raiding"] = false
			if CampaignSave._unpack_unit(snap):
				u.restore_snapshot(snap)
				Records.unstow(state, u, mount, true)
				if valid_outpost and u.role != Data.Role.WARRIOR and u.role != Data.Role.TRAINEE:
					OutpostRules.assign_worker_to_outpost(state, u, outpost)
			else:
				state.units_container.remove_child(u)
				u.queue_free()
			i += 1
	g["members"] = []
	g["live_ids"] = []
	_finish(state, g)


func _finish(state: Node, g: Dictionary) -> void:
	if RaidReview.marked(g):LootReview.terminal(state,g)
	# The exchanged mount belongs to the rival even if its escort is lost on the way home.
	if g.has("tribute_mount") and state.factions.has(int(g["home_fid"])):
		var camp: Vector3 = state.factions[int(g["home_fid"])]["camp_position"]
		Records.spawn(state, g["tribute_mount"], state.ground_for_overhaul(camp + Vector3(4.0, 0.0, 2.0)), true)
		g.erase("tribute_mount")
	g["finished"] = true
	g["raiding_engaged"] = false
	if g["kind"] == "raid":
		var controller: Node = state.faction_controllers.get(int(g["home_fid"]))
		if is_instance_valid(controller):
			controller.restart_raid_cooldown()


func _drop_lost_members(state: Node, g: Dictionary) -> void:
	var kept: Array[int] = []
	var home := int(g["home_fid"])
	for uid in g["live_ids"]:
		var u := _unit(state, int(uid))
		if u != null and u.get("is_dead") != true and u.get("is_wounded") != true and int(u.faction_id) == home:
			kept.append(int(uid))
		elif u != null:
			u.travel_group_id = -1
	g["live_ids"] = kept


func _assign_live_targets(state: Node, g: Dictionary, reset_route: bool = false) -> void:
	if (g["kind"] == "trade" and int(g.get("route_req_id", -1)) >= 0) or (RaidReview.marked(g) and (int(g.get("route_req_id",-1))>=0 or g.get("review_route_hold",false) or g.get("review_route_restore_pending",false))):
		for uid in g["live_ids"]:
			var carrier := _unit(state, int(uid)) as Node3D
			if carrier != null:
				carrier.set("travel_target", carrier.global_position)
		return
	var target_pt := point_at(g, float(g["progress_m"]) + 14.0)
	var nav = state.get_overhaul_navigation()
	if nav != null and nav.is_ready():
		target_pt = nav.ground(target_pt)
		if nav.is_cell_blocked(nav.world_to_cell(target_pt)):
			var found := false
			for ring in [3.5, 6.0, 9.0]:
				for seg in range(8):
					var ang := float(seg) * TAU / 8.0
					var cand := target_pt + Vector3(cos(ang) * ring, 0.0, sin(ang) * ring)
					if not nav.is_cell_blocked(nav.world_to_cell(cand)):
						target_pt = nav.ground(cand)
						found = true
						break
				if found:
					break
	for uid in g["live_ids"]:
		var u := _unit(state, int(uid))
		if u != null:
			if reset_route and u._overhaul_route != null:
				u._overhaul_route.cancel()
			u.travel_target = Vector3(target_pt.x, u.global_position.y, target_pt.z)


static func _all_live_near_xz(state: Node, g: Dictionary, dest: Vector3, tol: float) -> bool:
	var live: Array = g["live_ids"]
	if live.is_empty():
		return false
	var tol_sq := tol * tol
	for uid in live:
		var u: Node = state.travelling_groups._unit(state, int(uid)) if state.travelling_groups != null else null
		if u == null:
			return false
		var p := (u as Node3D).global_position
		var dx := p.x - dest.x
		var dz := p.z - dest.z
		if dx * dx + dz * dz > tol_sq:
			return false
	return true


static func _any_live_near_xz(state: Node, g: Dictionary, dest: Vector3, tol: float) -> bool:
	var live: Array = g["live_ids"]
	if live.is_empty():
		return false
	var tol_sq := tol * tol
	for uid in live:
		var u: Node = state.travelling_groups._unit(state, int(uid)) if state.travelling_groups != null else null
		if u == null:
			continue
		var p := (u as Node3D).global_position
		var dx := p.x - dest.x
		var dz := p.z - dest.z
		if dx * dx + dz * dz <= tol_sq:
			return true
	return false


func _project_live_progress(state: Node, g: Dictionary) -> float:
	var best := INF
	var route: Array = g["route"]
	for uid in g["live_ids"]:
		var u := _unit(state, int(uid))
		if u == null:
			continue
		var p := Vector2(u.global_position.x, u.global_position.z)
		var best_dist_sq := INF
		var proj_m := 0.0
		var acc_m := 0.0
		for i in range(route.size() - 1):
			var a := Vector2(float(route[i][0]), float(route[i][1]))
			var b := Vector2(float(route[i + 1][0]), float(route[i + 1][1]))
			var seg := a.distance_to(b)
			var on_seg := Geometry2D.get_closest_point_to_segment(p, a, b)
			var d_sq := p.distance_squared_to(on_seg)
			if d_sq < best_dist_sq:
				best_dist_sq = d_sq
				proj_m = acc_m + a.distance_to(on_seg)
			acc_m += seg
		best = minf(best, proj_m)
	return float(g["progress_m"]) if best == INF else best


func _detail_sources(state: Node) -> Array[Vector3]:
	var sources: Array[Vector3] = []
	var leader := state.get_faction_leader(0) as Node3D
	if is_instance_valid(leader):
		sources.append(leader.global_position)
	for u in state.get_faction_units(0, true):
		# A scout in the air reveals the map without bringing colonies into detail.
		if is_instance_valid(u) and (not u.airborne or u.is_leader or u.unit_id == state.second_player_id()):
			sources.append((u as Node3D).global_position)
	for tower in state.get_faction_buildings(0, "WATCHTOWER", true):
		if is_instance_valid(tower):
			sources.append((tower as Node3D).global_position)
	for outpost in state.get_faction_buildings(0, "OUTPOST", true):
		if is_instance_valid(outpost):
			sources.append((outpost as Node3D).global_position)
	return sources


static func _near(p: Vector3, sources: Array[Vector3], radius: float) -> bool:
	var r_sq := radius * radius
	var px := p.x
	var pz := p.z
	for s in sources:
		var dx := s.x - px
		var dz := s.z - pz
		if dx * dx + dz * dz <= r_sq:
			return true
	return false


func _build_route(state: Node, origin: Vector3, destination: Vector3) -> Dictionary:
	var nav = state.get_overhaul_navigation()
	if nav != null:
		if nav.can_traverse(origin, destination):
			var direct := [[origin.x, origin.z], [destination.x, destination.z]]
			return {"route": direct, "route_len": _route_length(direct), "req_id": -1}
		var req_id: int = nav.request_path(origin, destination)
		var fallback := [[origin.x, origin.z], [destination.x, destination.z]]
		return {"route": fallback, "route_len": _route_length(fallback), "req_id": req_id}
	var path: PackedVector3Array = state.valley_nav.find_path(origin, destination)
	var packed := _pack_route(origin, path, destination)
	return {"route": packed, "route_len": _route_length(packed), "req_id": -1}


static func _pack_route(origin: Vector3, pts: PackedVector3Array, destination: Vector3) -> Array:
	var out := [[origin.x, origin.z]]
	for p in pts:
		var prev: Array = out[-1]
		if Vector2(float(prev[0]), float(prev[1])).distance_squared_to(Vector2(p.x, p.z)) > 0.25:
			out.append([p.x, p.z])
	var last: Array = out[-1]
	if Vector2(float(last[0]), float(last[1])).distance_squared_to(Vector2(destination.x, destination.z)) > 0.25 or out.size() == 1:
		out.append([destination.x, destination.z])
	return out


static func _route_length(route: Array) -> float:
	var total := 0.0
	for i in range(route.size() - 1):
		total += Vector2(float(route[i][0]), float(route[i][1])).distance_to(Vector2(float(route[i + 1][0]), float(route[i + 1][1])))
	return total


func point_at(g: Dictionary, dist: float) -> Vector3:
	var route: Array = g["route"]
	if route.is_empty():
		return Vector3.ZERO
	var left := clampf(dist, 0.0, float(g["route_len"]))
	for i in range(route.size() - 1):
		var a := Vector2(float(route[i][0]), float(route[i][1]))
		var b := Vector2(float(route[i + 1][0]), float(route[i + 1][1]))
		var seg := a.distance_to(b)
		if left <= seg or i == route.size() - 2:
			var p := a.lerp(b, clampf(left / maxf(seg, 0.001), 0.0, 1.0))
			return Vector3(p.x, 0.0, p.y)
		left -= seg
	return Vector3(float(route[-1][0]), 0.0, float(route[-1][1]))


func position_of(g: Dictionary) -> Vector3:
	return point_at(g, float(g["progress_m"]))


func _compute_speed(state: Node, g: Dictionary) -> float:
	if g.get("air_route") == true:
		return AirRoutes.Farming.FLIGHT_SPEED
	var s := INF
	for m in g["members"]:
		s = minf(s, RivalMounts.record_speed(m))
	for uid in g["live_ids"]:
		var u := _unit(state, int(uid))
		if u != null:
			s = minf(s, RivalMounts.unit_speed(u))
	return 5.8 if s == INF else maxf(2.5, s)


func _unit(state: Node, uid: int) -> Node:
	if state.units_container == null:
		return null
	for u in state.units_container.get_children():
		if is_instance_valid(u) and not u.is_queued_for_deletion() and int(u.get("unit_id")) == uid:
			return u
	return null


func serialize() -> Dictionary:
	var out_groups := {}
	for id: int in groups:
		var g: Dictionary = (groups[id] as Dictionary).duplicate(true)
		if g.get("finished") == true:
			continue
		if g.get("origin_pos") is Vector3:
			g["origin_pos"] = CampaignSave.pack_position(g["origin_pos"])
		if g.get("target_pos") is Vector3:
			g["target_pos"] = CampaignSave.pack_position(g["target_pos"])
		var packed_members := []
		for m in g.get("members", []):
			var md: Dictionary = (m as Dictionary).duplicate(true)
			for pk in ["pos", "hold_position", "raid_target_pos", "travel_target"]:
				if md.get(pk) is Vector3:
					md[pk] = CampaignSave.pack_position(md[pk])
			packed_members.append(md)
		g["members"] = packed_members
		if g["kind"] == "trade":
			g["route_pending"] = int(g["route_req_id"]) >= 0
		if RaidReview.marked(g):g["review_route_restore_pending"]=int(g.get("route_req_id",-1))>=0 or g.get("review_route_restore_pending",false)
		g.erase("route_revision")
		g.erase("review_route_retry_left") # Temporary backoff only; no new save field.
		g["route_req_id"] = -1
		out_groups[str(id)] = g
	return {"next_group_id": next_group_id, "groups": out_groups}


func restore(data: Dictionary, state: Node) -> void:
	groups.clear()
	delivery_log.clear()
	next_group_id = maxi(1, int(data.get("next_group_id", 1)))
	var saved: Dictionary = data.get("groups", {})
	var nav = state.get_overhaul_navigation()
	for key in saved:
		var g: Dictionary = (saved[key] as Dictionary).duplicate(true)
		var gid := int(g["id"])
		g["id"] = gid
		if not g.has("return_cargo"):
			g["return_cargo"] = {}
		if not g.has("return_delivered"):
			g["return_delivered"] = false
		if not g.has("trade_exchanged"):
			# The original v5 trade offers never used Food or Wood as return goods.
			var inbound: Dictionary = g["return_cargo"]
			g["trade_exchanged"] = g["kind"] == "trade" and g["leg"] == "back" and g["delivered"] and not inbound.has("food")
		var ids: Array[int] = []
		for uid in g.get("live_ids", []):
			var u := _unit(state, int(uid))
			if u != null and u.get("is_dead") != true:
				u.travel_group_id = gid
				ids.append(int(uid))
		g["live_ids"] = ids
		g["route_revision"] = int(nav.revision) if nav != null else -1
		if RaidReview.marked(g):
			if not g.get("raiding_engaged",false) and not g.get("review_route_hold",false):
				g.review_route_restore_pending=true
		elif g["kind"] == "trade" and g.get("route_pending") == true:
			_route_trade_from_carrier(state, g)
		elif g.get("air_route") != true and int(g.get("route_req_id", -1)) < 0 and (g["route"] as Array).size() <= 2:
			var from_p: Vector3 = g["origin_pos"] if g["leg"] == "out" else g["target_pos"]
			var to_p: Vector3 = g["target_pos"] if g["leg"] == "out" else g["origin_pos"]
			if nav != null and not nav.can_traverse(from_p, to_p):
				g["route_req_id"] = nav.request_path(from_p, to_p)
		groups[gid] = g
		if g["state"] == "live" and g.get("air_route") != true:
			_assign_live_targets(state, g, true)


func build_ledger(state: Node, fids: Array = [0, 1, 2, 3, 4, 6]) -> Dictionary:
	var where := {}
	var dupes := []
	var add := func(uid: int, place: String) -> void:
		if where.has(uid):
			dupes.append([uid, where[uid], place])
		else:
			where[uid] = place
	if state.units_container != null:
		for u in state.units_container.get_children():
			if is_instance_valid(u) and not u.is_queued_for_deletion() and not u.get("is_dead") and int(u.get("faction_id")) in fids:
				var gid := int(u.get("travel_group_id"))
				add.call(int(u.get("unit_id")), "live:%d%s" % [int(u.get("faction_id")), (":group%d" % gid) if gid >= 0 else ""])
	if _colony_sim != null and _colony_sim.has_method("collect_ledger_ids"):
		_colony_sim.collect_ledger_ids(add)
	for gid: int in groups:
		var g: Dictionary = groups[gid]
		if g.get("finished") == true:
			continue
		for s in g["members"]:
			add.call(int((s as Dictionary)["unit_id"]), "group:%d" % gid)
	var mounts := {}
	var add_mount := func(id: int, place: String) -> void:
		if mounts.has(id):
			dupes.append(["mount", id, mounts[id], place])
		else:
			mounts[id] = place
	if state.wildlife_container != null:
		for animal in state.wildlife_container.get_children():
			if not animal.is_queued_for_deletion() and not animal.is_dead and animal.livestock_id > 0:
				add_mount.call(int(animal.livestock_id), "live")
	for rider in Records.riders(state):
		add_mount.call(int(rider["mount"]["livestock_id"]), "rider:%d" % int(rider["unit_id"]))
	for gid: int in groups:
		var group: Dictionary = groups[gid]
		if group.get("finished") != true and group.has("tribute_mount"):
			var mount: Dictionary = group["tribute_mount"]
			add_mount.call(int(mount["livestock_id"]), "tribute:%d" % gid)
	return {"where": where, "dupes": dupes, "mounts": mounts}
