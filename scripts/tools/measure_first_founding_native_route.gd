extends SceneTree
## Native route probe, derived from scratch-only helper draft. Qualification pending.
## Native auto-travel and W input, no position writes. Scripted route, not human freeplay.

var state
var pc
var leader
var data
var gather
var interaction
var harness
var home: Vector3 = Vector3.ZERO
var start_day: int = 0
var start_hour: float = 0.0
var seed_value: int = 424242
var limit_minutes: int = 10
var events: Array = []
var visited: Dictionary = {}
var errors: Array = []
var travel_teleports: int = 0
var last_pos: Vector3 = Vector3.ZERO
var excluded_jump_metres: float = 0.0
var observed_nonteleport_metres: float = 0.0
var out_dir: String = ""

func _initialize() -> void:
	_run.call_deferred()

func _arg(key: String, fallback: String) -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with(key + "="):
			return arg.trim_prefix(key + "=")
	return fallback

func _pos(p: Vector3) -> Array:
	return [p.x, p.y, p.z]

func _elapsed() -> float:
	return (float(state.day_count - start_day) * 24.0 + float(state.time_of_day) - start_hour) * float(state.day_length_seconds) / 24.0

func _in_budget() -> bool:
	return _elapsed() < float(limit_minutes * 60)

func _stock() -> Dictionary:
	return state.factions[0].resources.duplicate(true)

func _ledger() -> Dictionary:
	var report = state.daily_report
	var produced: Dictionary = report.get_daily_production(0)
	var spent: Dictionary = report._ledgers.get(0, {}).get("consumed", {}).duplicate()
	for day in report.history:
		for key in day.economy:
			produced[key] = float(produced.get(key, 0.0)) + float(day.economy[key].produced)
			spent[key] = float(spent.get(key, 0.0)) + float(day.economy[key].consumed)
	return {"produced": produced, "spent": spent}

func _difference(before: Dictionary, after: Dictionary) -> Dictionary:
	var delta: Dictionary = {}
	for key in before:
		var amount: float = float(after.get(key, 0.0)) - float(before[key])
		if not is_zero_approx(amount):
			delta[key] = amount
	return delta

func _event(kind: String, details: Dictionary) -> void:
	events.append({"event": kind, "native_seconds": _elapsed(), "position": _pos(leader.global_position),
		"stock": _stock(), "ledger": _ledger(), "details": details})
	print("OPENING EVENT ", JSON.stringify(events.back()))

func _fail(reason: String) -> void:
	errors.append(reason)
	print("OPENING UNREACHED ", reason)

func _key_hold(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

## Native map travel for long legs, then normal W input for the final approach.
## The waypoint and heading are test automation, not player choice. Do not teleport.
func _walk_to(point: Vector3, label: String, tolerance: float = 1.0, optional_probe:bool=false) -> bool:
	var goal: Vector3 = state.ground_for_overhaul(point)
	if not goal.is_finite() or not _in_budget():
		_fail(label + ": invalid or out of budget")
		return false
	pc.exit_build_mode()
	var begin: float = _elapsed()
	var prior_m: float = observed_nonteleport_metres
	var initial: Vector3 = leader.global_position
	if _flat_distance(initial, goal) > 7.0:
		state.hud_controller._world_map.set_waypoint(goal)
		pc.set_auto_travel(true)
		for i in 360:
			if not pc.is_auto_travel_active() or _flat_distance(leader.global_position, goal) <= 6.0 or not _in_budget() or _elapsed() - begin > 60.0:
				break
			await _frames(10)
		pc.set_auto_travel(false)
		state.hud_controller.clear_world_waypoint()
	# Do not drive into danger, nor force progress through an obstruction.
	if pc._auto_travel_danger_reason().is_empty():
		_key_hold(KEY_W, true)
		for i in 300:
			var position: Vector3 = leader.global_position
			if _flat_distance(position, goal) <= tolerance or not _in_budget() or _elapsed() - begin > 75.0 or not pc._auto_travel_danger_reason().is_empty():
				break
			var heading: Vector3 = goal - position
			pc.cam_yaw = rad_to_deg(atan2(-heading.x, -heading.z))
			await _frames(6)
		_key_hold(KEY_W, false)
	await _frames(12)
	var reached: bool = _flat_distance(leader.global_position, goal) <= tolerance + 0.4
	_event("route_leg", {"label": label, "reached": reached, "from": _pos(initial), "goal": _pos(goal),
		"native_seconds_leg": _elapsed() - begin, "path_metres_sampled": observed_nonteleport_metres - prior_m,
		"remaining_metres": _flat_distance(leader.global_position, goal), "danger": pc._auto_travel_danger_reason()})
	if not reached and not optional_probe:
		_fail(label + ": movement goal unreached")
	return reached

func _frames(n: int) -> void:
	for i in n:
		await physics_frame
		if is_instance_valid(leader):
			observed_nonteleport_metres += last_pos.distance_to(leader.global_position)
			last_pos = leader.global_position

## Uses the same interaction input route as the native verifiers.
func _interact() -> void:
	var down := InputEventKey.new()
	down.keycode = KEY_E
	down.physical_keycode = KEY_E
	down.pressed = true
	Input.parse_input_event(down)
	Input.flush_buffered_events()
	await _frames(2)
	var up := InputEventKey.new()
	up.keycode = KEY_E
	up.physical_keycode = KEY_E
	up.pressed = false
	Input.parse_input_event(up)
	Input.flush_buffered_events()
	await _frames(30)

## Search the actual native blueprint validator, in a fixed order.
func _find_blueprint(kind: String, origin: Vector3, founding: bool) -> Vector3:
	pc.enter_build_mode(kind)
	if not pc.is_build_mode or not is_instance_valid(pc._blueprint_ghost):
		return Vector3.INF
	var radii: Array = [40.0, 60.0, 80.0, 100.0] if founding else [7.0, 10.0, 13.0, 16.0]
	for radius: float in radii:
		for i in 16:
			var angle := TAU * float(i) / 16.0
			var at: Vector3 = state.ground_for_overhaul(origin + Vector3(cos(angle), 0, sin(angle)) * radius)
			if not at.is_finite():
				continue
			pc._blueprint_ghost.global_position = at
			if pc.blueprint_placement_message().is_empty():
				return at
	return Vector3.INF

func _build(kind: String, origin: Vector3, founding: bool) -> Node3D:
	if not _in_budget():
		_fail(kind + ": time budget")
		return null
	if not state.is_building_unlocked(0, kind):
		_fail(kind + ": locked")
		return null
	var costs: Dictionary = data.BUILDINGS[kind].costs
	if not state.can_afford(0, costs, true):
		_fail(kind + ": unaffordable " + JSON.stringify(costs))
		return null
	var old: Array = state.get_faction_buildings(0, kind, false).duplicate()
	var at: Vector3 = _find_blueprint(kind, origin, founding)
	if not at.is_finite():
		pc.exit_build_mode()
		_fail(kind + ": no valid placement")
		return null
	# The ghost is set immediately before placement. Founding uses native instant fire.
	if founding:
		if not await _walk_to(at + Vector3.RIGHT * 3.0, "first camp approach"):
			return null
		pc.enter_build_mode(kind)
	pc._blueprint_ghost.global_position = at
	var before: Dictionary = _stock()
	pc._try_place_blueprint()
	pc.exit_build_mode()
	var after_place: Dictionary = _stock()
	var built: Node3D = null
	for b: Node3D in state.get_faction_buildings(0, kind, false):
		if b not in old:
			built = b
			break
	if not is_instance_valid(built):
		_fail(kind + ": placement did not create a building")
		return null
	_event("placed", {"kind": kind, "cost_definition": costs, "stock_before": before, "stock_after": after_place, "stock_delta": _difference(before, after_place),
		"constructed": built.is_constructed, "site": _pos(built.global_position)})
	if not built.is_constructed:
		if not await _walk_to(built.global_position + Vector3.RIGHT * (float(data.BUILDINGS[kind].radius) + 0.65), "build approach " + kind):
			return built
		for i in 24:
			if built.is_constructed or not _in_budget():
				break
			await _interact()
	if not built.is_constructed:
		_fail(kind + ": construction incomplete")
	else:
		_event("constructed", {"kind": kind})
	return built

## Find one real hand node, preferring proximity to the camp then stable ID.
func _find_hand(key: String) -> Node3D:
	var best: Node3D = null
	var best_dist: float = INF
	var best_id: String = ""
	for n: Node3D in state.world_node.player_nodes():
		if not is_instance_valid(n) or not gather.is_hand_node(n):
			continue
		var id: String = str(n.get_meta("player_node_id", ""))
		var cls: String = str(n.get_meta("player_node_class", ""))
		var info: Dictionary = gather.class_data(cls)
		if visited.has(id) or str(info.get("resource", "")) != key or gather.hits_left(state, id) <= 0:
			continue
		var d: float = home.distance_squared_to(n.global_position)
		if d > 3600.0:
			continue
		if d < best_dist or (is_equal_approx(d, best_dist) and id < best_id):
			best = n
			best_dist = d
			best_id = id
	return best

func _collect(key: String) -> void:
	var n: Node3D = null
	var id: String = ""
	var hits: int = 0
	# Confirm the real displayed Interact target before pressing E. Nearby ferals,
	# cache, wildlife or another pickup can legitimately own the action.
	for attempt in 4:
		n = _find_hand(key)
		if not is_instance_valid(n) or not _in_budget():
			_fail("No eligible fixture hand node or time for " + key)
			return
		id = str(n.get_meta("player_node_id", ""))
		visited[id] = true
		hits = gather.hits_left(state, id)
		if not await _walk_to(n.global_position, "gather " + key + " " + id, 1.5):
			return
		await _frames(3)
		var target: Dictionary = interaction.get_active_interact_target(pc)
		var matches: bool = target.get("target") == n
		_event("interact_preflight", {"node": id, "resource": key, "matches": matches,
			"actual_kind": str(target.get("kind", "")), "actual_label": str(target.get("label", "")),
			"wayfinding_conflict_hint": interaction.early_gather_conflict(pc, target)})
		if "--o4-guide-visual-check" in OS.get_cmdline_user_args():
			var hint: String = interaction.early_gather_conflict(pc, target)
			if not hint.is_empty():
				var hud: Control = state.hud_controller
				hud._update_tutorial_and_banners()
				hud._update_objective_banner(state.factions[0])
				var displayed: bool = hud._tutorial_panel.visible and hud._tutorial_body.text == hint
				_event("o4_live_guide_hint", {"displayed": displayed, "text": hud._tutorial_body.text, "expected": hint, "guide_step": state.tutorial_step, "objective": hud._objective_label.text})
				if not displayed or not hud._objective_label.text.begins_with("Awakening guide:"):
					_fail("O4 native guide or consistent top objective did not show")
				elif DisplayServer.get_name() != "headless" and not out_dir.is_empty():
					await RenderingServer.frame_post_draw
					var name: String = "o4-gather-conflict-" + str(target.get("label", "feral")) + ".png"
					root.get_texture().get_image().save_png(out_dir.path_join(name))
		if not matches and target.get("kind")=="feral" and "--whole-day-gather-conflict-review" in OS.get_cmdline_user_args():
			var original_food:float=float(_stock().food)
			var start:Vector3=leader.global_position
			var nav=state.get_overhaul_navigation()
			var alternatives:Array[Vector3]=[]
			for radius in [3.0,3.8]:
				for i in 12:
					var angle:float=TAU*float(i)/12.0
					var point:Vector3=state.ground_for_overhaul(n.global_position+Vector3(cos(angle),0,sin(angle))*radius)
					if point.distance_to(n.global_position)>4.1 or state.valley_nav.is_cell_blocked(state.valley_nav.world_to_cell(point)) or nav==null or not nav.can_traverse(start,point):continue
					var clear:bool=true
					for u:Node3D in state.spatial_index.query_units_in_radius(point,5.2):
						if not u.is_dead and u.faction_id==-1 and str(u.feral_state) in ["","roaming","wary"] and u.global_position.distance_to(point)<5.0:clear=false;break
					if clear:alternatives.append(point)
			alternatives.sort_custom(func(a:Vector3,b:Vector3):return start.distance_squared_to(a)<start.distance_squared_to(b))
			for index in mini(alternatives.size(),3):
				if not pc._auto_travel_danger_reason().is_empty() or not _in_budget():break
				var reached:bool=await _walk_to(alternatives[index],"step clear of recruit for "+key,0.45,true)
				await _frames(3)
				var after_target:Dictionary=interaction.get_active_interact_target(pc)
				matches=after_target.get("target")==n and after_target.get("kind")=="gather"
				_event("gather_clear_approach",{"node":id,"point_reached":reached,"matches":matches,"food_unchanged":is_equal_approx(original_food,float(_stock().food)),"actual_kind":after_target.get("kind",""),"shown_conflict":target.get("gather_conflict",false)})
				if not is_equal_approx(original_food,float(_stock().food)):
					_fail("Food changed without an offer")
					return
				if matches:break
		if matches:
			break
		n = null
	if not is_instance_valid(n):
		_fail("All nearby " + key + " nodes lost native Interact priority")
		return
	var before: Dictionary = _stock()
	var pack = state.chieftain_inventory
	var load_before: float = pack.material_load()
	await _interact()
	var after: Dictionary = _stock()
	var load_after: float = pack.material_load()
	var remaining: int = gather.hits_left(state, id)
	_event("hand_interact", {"node": id, "resource": key, "hits_before": hits, "hits_after": remaining,
		"stock_before": before, "pack_before": load_before, "pack_after": load_after})
	if remaining >= hits:
		_fail("E did not collect " + id)
		return
	if "--physical-inventory-review" in OS.get_cmdline_user_args():
		if load_after <= load_before or not is_equal_approx(float(after[key]), float(before[key])):
			_fail("Unexpected physical pickup accounting")
			return
		if not await _walk_to(home + Vector3.RIGHT * 2.0, "deposit return " + key, 0.75):
			return
		await _frames(3)
		var pre_deposit: Dictionary = _stock()
		var ok: bool = pack.deposit_all(state)
		_event("depot_transfer", {"accepted": ok, "stock_before": pre_deposit,
			"pack_after": pack.material_load(), "stock_after": _stock(),
			"credited": float(_stock()[key]) - float(pre_deposit[key])})
		if not ok:
			_fail("Physical deposit refused")
	else:
		var credited: float = float(after[key]) - float(before[key])
		_event("legacy_direct_credit", {"resource": key, "amount": credited})
		await _walk_to(home + Vector3.RIGHT * 2.0, "matched legacy return " + key, 0.75)
		if credited <= 0.0:
			_fail("Legacy pickup did not credit " + key)

func _run() -> void:
	harness = load("res://scripts/tools/verify_harness.gd")
	if not harness.isolated_user_data():
		push_error("Use isolated QA application data")
		quit(1)
		return
	seed_value = int(_arg("--seed", "424242"))
	limit_minutes = int(_arg("--minutes", "10"))
	out_dir = _arg("--out-dir", "")
	var qa_root: String = OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if not out_dir.is_empty() and not out_dir.replace("\\", "/").begins_with(qa_root + "/"):
		push_error("Output must be inside isolated QA application data")
		quit(1)
		return
	if limit_minutes < 5 or limit_minutes > 15:
		push_error("Minutes must be 5 through 15")
		quit(1)
		return
	seed(seed_value)
	data = load("res://scripts/core/game_data.gd")
	gather = load("res://scripts/core/player_gathering.gd")
	interaction = load("res://scripts/entities/player_interaction.gd")
	state = root.get_node("GameState")
	root.add_child(load("res://scenes/main.tscn").instantiate())
	await process_frame
	if not state.start_new_campaign("Opening QA", "Founding Fixture", data.Lineage.CRAG_BORN, "crown_ridges", true, seed_value, false):
		push_error("Campaign start failed")
		quit(1)
		return
	for i in 2400:
		await process_frame
		if state.valley_nav != null and state.valley_nav.is_ready() and not state.is_pipeline_warmup_pending():
			break
	if state.valley_nav == null or not state.valley_nav.is_ready() or state.is_pipeline_warmup_pending():
		push_error("Navigation or warmup not ready")
		quit(1)
		return
	if "--o4-guide-visual-check" not in OS.get_cmdline_user_args():
		state.skip_awakening_guide()
	pc = state.player_controller
	leader = state.get_faction_leader(0)
	pc.set_first_person(false)
	last_pos = leader.global_position
	start_day = int(state.day_count)
	start_hour = float(state.time_of_day)
	_event("start", {"seed": seed_value, "physical": "--physical-inventory-review" in OS.get_cmdline_user_args(),
		"initial_population": state.get_faction_units(0, true).size(), "founded": state.factions[0].is_founded})
	if state.factions[0].is_founded or state.has_building(0, "CAMPFIRE", true):
		_fail("Expected unfounded valley start")
	else:
		var fire: Node3D = await _build("CAMPFIRE", state.valley_layout.camp_position(0), true)
		if is_instance_valid(fire) and fire.is_constructed and state.factions[0].is_founded:
			home = fire.global_position
			for key: String in ["wood", "stone", "fiber"]:
				await _collect(key)
			await _build("SLEEPING_HUT", home, false)
			await _build("WEAPON_BENCH", home, false)
		else:
			_fail("Founding did not complete")
	_event("route_finished", {"unreached": errors.duplicate()})
	# Observe the remaining budget without issuing inputs. Do not attribute this
	# idle tail to active route or travel time.
	if errors.is_empty() and "--route-only" not in OS.get_cmdline_user_args():
		for observation_second in range(limit_minutes * 60 + 30):
			if not _in_budget():
				break
			await _frames(60)
		if _in_budget():
			_fail("Native clock did not reach observation budget")
		_event("observation_tail_complete", {})
	_event("end", {"teleports": travel_teleports, "excluded_jump_metres": excluded_jump_metres,
		"observed_nonteleport_metres": observed_nonteleport_metres,
		"errors": errors, "production_today": state.daily_report.get_daily_production(0),
		"daily_ledger": state.daily_report._ledgers.get(0, {}).duplicate(true),
		"population": state.get_faction_units(0, true).size(), "housing": state.get_housing_capacity(0)})
	var result := {"draft": true, "seed": seed_value, "events": events, "unreached": errors,
		"flags": OS.get_cmdline_user_args(), "travel_measured": true, "travel_mode": "native auto-travel + scripted W approach (not human play)"}
	if not out_dir.is_empty():
		var f := FileAccess.open(out_dir.path_join("opening-fixture.json"), FileAccess.WRITE)
		if f == null:
			push_error("Cannot write isolated output")
			quit(1)
			return
		f.store_string(JSON.stringify(result, "  "))
		f.close()
	state.end_campaign()
	print("OPENING FIXTURE COMPLETE; unreached=", errors.size())
	quit(0 if errors.is_empty() else 1)
