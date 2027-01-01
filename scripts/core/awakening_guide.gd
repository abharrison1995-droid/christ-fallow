extends RefCounted

const Data = preload("res://scripts/core/game_data.gd")
const Layout = preload("res://scripts/core/world_layout.gd")
const GroundMotion = preload("res://scripts/core/overhaul_ground_motion.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")
const Gathering = preload("res://scripts/core/gathering_rules.gd")

const HARVEST_GOAL := 3
const FERAL_UNLOCK_LEVEL := 2

const STEP_LOGS := {
	1: "Guide 1/5 complete! Press [B] Build to light your Tribal Campfire.",
	2: "Guide 2/5 complete! Build a Weapon Bench to craft your first weapon, then set up camp.",
	3: "Guide 3/5 complete! Camp established & Level 2 reached — discover a roaming feral nearby!",
	4: "Guide 4/5 complete! Assign your new follower's role ([Tab] Tribe) and practice combat & warband orders.",
}
## The Waking Hollow route (docs/design/OPENING_CAVERN_DESIGN.md §7): the cave already taught gathering, armed
## the chieftain, reached Level 2 and gave the first follower, so steps 1-3 point onward instead of at the clearing.
const OPENING_STEP_LOGS := {
	1: "Guide 1/5 complete! Your hands know the work. Next, light a Campfire in the valley to found your own place.",
	2: "Guide 2/5 complete! You have founded your own place. Raise a Sleeping Hut and a Healing Shack ([B]).",
	3: "Guide 3/5 complete! Camp established. A Weapon Bench is the next build, to arm future followers. Now win a follower from the roaming ferals.",
}


static func advance(state) -> void:
	while not state.tutorial_completed and not state.tutorial_skipped and state.factions.has(0):
		var step: int = state.tutorial_step
		if not _reached(state, step):
			return
		if step == 5:
			state.tutorial_completed = true
			state.add_resource(0, "food", 10.0)
			state.add_resource(0, "wood", 10.0)
			state.add_resource(0, "flint", 5.0)
			state.push_log("Awakening Guide complete! Readiness Bonus: +10 Food, +10 Wood, +5 Flint.", "success")
			return
		state.tutorial_step += 1
		state.push_log(str(OPENING_STEP_LOGS.get(step, STEP_LOGS[step]) if opening_route(state) else STEP_LOGS[step]), "success")


static func _reached(state, step: int) -> bool:
	match step:
		1:
			return int(state.tutorial_harvest_count) >= HARVEST_GOAL
		2:
			return bool(state.factions[0].get("is_founded", false))
		3:
			var has_hut: bool = not state.get_faction_buildings(0, "SLEEPING_HUT", true).is_empty()
			var has_shack: bool = not state.get_faction_buildings(0, "SHAMAN_SHACK", true).is_empty()
			var reached_lvl: bool = PerkSystem.get_level(state.factions[0]) >= FERAL_UNLOCK_LEVEL
			return has_opening_weapon(state) and has_hut and has_shack and reached_lvl
		4:
			return recruit_count(state) >= recruit_goal(state)
		5:
			return bool(state.tutorial_assigned_role) and bool(state.tutorial_cleaved) and bool(state.tutorial_thrown) and bool(state.tutorial_ordered)
	return false


static func has_opening_weapon(state) -> bool:
	var leader: Node = state.get_faction_leader(0)
	if is_instance_valid(leader) and leader.get_equipped_weapon_id() not in ["", "UNARMED"]:
		return true
	var stock: Dictionary = state.factions[0]["stockpile"]
	for key: String in stock:
		var recipe: Dictionary = Data.CRAFT_RECIPES.get(key, {})
		if int(stock[key]) > 0 and recipe.get("weapon_bench") == true and recipe.has("weapon_id"):
			return true
	return false


## True when the campaign began at the Waking Hollow (pending, completed or skipped).
static func opening_route(state) -> bool:
	var opening: Node = state.opening_cavern() if state != null and state.has_method("opening_cavern") else null
	return opening != null and not str(opening.get("state")).is_empty()


## Step 4's goal: a second follower after the cave's captive, else the first.
static func recruit_goal(state) -> int:
	if not opening_route(state):
		return 1
	var opening: Node = state.opening_cavern()
	if _personal_party(opening):
		return 1
	return 2 if opening.get("tribesman_taken") == true else 1


static func _personal_party(opening: Node) -> bool:
	return is_instance_valid(opening.get("story")) and opening.story.rescue.stage == "party"


## Step 4's name on the Waking Hollow route, or "" on the valley route.
static func follower_goal_text(state) -> String:
	if not opening_route(state):
		return ""
	if _personal_party(state.opening_cavern()):
		return "Recruit your first settler"
	return "Win a second follower" if recruit_goal(state) >= 2 else "Win your first follower"


static func recruit_count(state) -> int:
	return maxi(state.get_faction_units(0).filter(func(u): return str(u.get("named_companion_key")) not in ["kou_ugh","barrius_of_ugh"]).size() - 1, 0)


static func guard_count(state) -> int:
	var count := 0
	for unit in state.get_faction_units(0):
		if not unit.is_leader and unit.role in [GameData.Role.WARRIOR, GameData.Role.TRAINEE]:
			count += 1
	return count


static func find_pending_building(state, building_type: String, from_pos: Vector3) -> Node3D:
	var best: Node3D = null
	var best_d2 := INF
	for b in state.get_faction_buildings(0, building_type, false):
		if not is_instance_valid(b) or b.get("is_constructed") == true:
			continue
		var b3d := b as Node3D
		if b3d == null:
			continue
		var d2 := from_pos.distance_squared_to(b3d.global_position)
		if d2 < best_d2:
			best_d2 = d2
			best = b3d
	return best


static func get_objective_target(state) -> Dictionary:
	var empty_result := {
		"active": false,
		"step": 0,
		"position": Vector3.ZERO,
		"has_position": false,
		"highlight_hud": "",
		"highlight_building": "",
		"highlight_place_action": false,
		"highlight_colony_role": -1,
		"hint": "",
	}
	if state == null or not state.game_active or state.tutorial_completed or state.tutorial_skipped:
		return empty_result
	if not state.factions.has(0):
		return empty_result

	var step: int = int(state.tutorial_step)
	# The Waking Hollow's objective card leads until the chieftain has left the cave and founded a home.
	var opening: Node = state.opening_cavern() if state.has_method("opening_cavern") else null
	if opening != null and opening.is_pending():
		if opening.get("left_cave") != true:
			var opening_target := empty_result.duplicate()
			opening_target["active"] = true
			# Step 0: no Awakening Guide step is live yet, so the beacon never borrows the "[E] Harvest" prompt.
			opening_target["step"] = 0
			opening_target["opening"] = true
			opening_target["hint"] = opening.current_hint()
			var mouth: Vector3 = opening.mouth_target()
			if not opening.is_active() and mouth.is_finite():
				opening_target["position"] = mouth
				opening_target["has_position"] = true
			elif opening.is_active():
				var leader_now: Node = state.get_faction_leader(0)
				if is_instance_valid(leader_now):
					opening_target["pointer_position"] = opening.route_waypoint((leader_now as Node3D).global_position)
			return opening_target
		if state.factions[0].get("is_founded") != true:
			step = 2
	var leader: Node = state.get_faction_leader(0)
	var camp_pos: Vector3 = state.factions[0].get("camp_position", state.valley_layout.camp_position(0))
	var ref_pos: Vector3 = (leader as Node3D).global_position if is_instance_valid(leader) else camp_pos

	var pc: Node = state.player_controller
	var hud: Node = state.hud_controller
	var preferences: Node = state.get_node("/root/Preferences")
	var in_build_mode: bool = is_instance_valid(pc) and pc.get("is_build_mode") == true
	var bp_val: Variant = pc.get("blueprint_type") if in_build_mode else null
	var bp_type: String = str(bp_val) if bp_val != null else ""
	var active_tab := ""
	if is_instance_valid(hud):
		var drawer_panel: Variant = hud.get("_drawer_panel")
		if drawer_panel is Control and (drawer_panel as Control).visible:
			var tab_val: Variant = hud.get("_active_tab")
			if tab_val != null:
				active_tab = str(tab_val)

	var result := {
		"active": true,
		"step": step,
		"position": Vector3.ZERO,
		"has_position": false,
		"highlight_hud": "",
		"highlight_building": "",
		"highlight_place_action": false,
		"highlight_colony_role": -1,
		"hint": "",
	}

	match step:
		1:
			var gathered: int = mini(int(state.tutorial_harvest_count), HARVEST_GOAL)
			var gather: Dictionary = find_gather_target(state, ref_pos)
			var gather_node: Node3D = gather.get("node") as Node3D
			result["gather_mode"] = str(gather.get("mode", ""))
			if gather_node != null:
				result["position"] = gather_node.global_position
				result["has_position"] = true
			var interact_key: String = preferences.keybind_text("interact")
			if result["gather_mode"] == "swing":
				result["hint"] = "Swing [RMB] at marked trees or rocks. Tap [%s] for one piece or hold for all (%d/%d)." % [
					interact_key, gathered, HARVEST_GOAL]
			else:
				result["hint"] = "Gather sticks, stones, flax or berries with [%s] (%d/%d). Hold to collect broken pieces." % [
					interact_key, gathered, HARVEST_GOAL]
		2:
			result["position"] = _find_clear_build_spot(state, camp_pos, "CAMPFIRE")
			result["has_position"] = true
			result["highlight_building"] = "CAMPFIRE"
			if in_build_mode and bp_type == "CAMPFIRE":
				result["highlight_hud"] = ""
				result["highlight_place_action"] = false
				result["hint"] = "Left-click [LMB] on clear ground to light your Tribal Campfire ([T] Rotate)"
			elif active_tab == "BUILD":
				result["highlight_hud"] = "BUILD"
				result["highlight_place_action"] = true
				result["hint"] = "Select Tribal Campfire and click 'Place Campfire'"
			else:
				result["highlight_hud"] = "BUILD"
				result["highlight_place_action"] = true
				result["hint"] = "Open [B] Build -> Tribal Campfire -> [LMB] Place"
		3:
			var hut_name: String = GameData.BUILDINGS["SLEEPING_HUT"]["name"]
			var pending_hut: Node3D = find_pending_building(state, "SLEEPING_HUT", ref_pos)
			var pending_shack: Node3D = find_pending_building(state, "SHAMAN_SHACK", ref_pos)
			var has_hut: bool = not state.get_faction_buildings(0, "SLEEPING_HUT", true).is_empty()
			var has_shack: bool = not state.get_faction_buildings(0, "SHAMAN_SHACK", true).is_empty()
			if not has_opening_weapon(state):
				var benches: Array = state.get_faction_buildings(0, "WEAPON_BENCH", true)
				var pending_bench := find_pending_building(state, "WEAPON_BENCH", ref_pos)
				var interact: String = preferences.keybind_text("interact")
				result["has_position"] = true
				if not benches.is_empty():
					var bench: Node3D = benches[0]
					result["position"] = bench.global_position
					result["hint"] = "Use [%s] at the Weapon Bench. Craft a weapon, then equip it in the Armory." % interact
				elif pending_bench != null:
					result["position"] = pending_bench.global_position
					result["hint"] = "Approach the Weapon Bench blueprint and press [%s] to Help Build." % interact
				else:
					result["position"] = _find_clear_build_spot(state, camp_pos, "WEAPON_BENCH")
					result["highlight_building"] = "WEAPON_BENCH"
					if in_build_mode and bp_type == "WEAPON_BENCH":
						result["hint"] = "Left-click [LMB] clear ground to place the Weapon Bench."
					else:
						result["highlight_hud"] = "BUILD"
						result["highlight_place_action"] = true
						result["hint"] = "Open Build [%s], then choose %s → Weapon Bench." % [preferences.keybind_text("build_drawer"), Data.craft_group_label()]
			elif pending_hut != null:
				result["position"] = pending_hut.global_position
				result["has_position"] = true
				result["hint"] = "Press [%s] repeatedly near the %s blueprint to help build." % [preferences.keybind_text("interact"), hut_name]
			elif not has_hut:
				result["position"] = _find_clear_build_spot(state, camp_pos, "SLEEPING_HUT")
				result["has_position"] = true
				result["highlight_building"] = "SLEEPING_HUT"
				if in_build_mode and bp_type == "SLEEPING_HUT":
					result["hint"] = "Left-click [LMB] clear ground near camp to place the %s" % hut_name
				else:
					result["highlight_hud"] = "BUILD"
					result["highlight_place_action"] = true
					result["hint"] = "Open [%s] Build and place a %s near camp with [LMB]." % [preferences.keybind_text("build_drawer"), hut_name]
			elif pending_shack != null:
				result["position"] = pending_shack.global_position
				result["has_position"] = true
				result["hint"] = "Press [%s] repeatedly near the Healing Shack blueprint to help build." % preferences.keybind_text("interact")
			elif not has_shack:
				result["position"] = _find_clear_build_spot(state, camp_pos, "SHAMAN_SHACK")
				result["has_position"] = true
				result["highlight_building"] = "SHAMAN_SHACK"
				if in_build_mode and bp_type == "SHAMAN_SHACK":
					result["hint"] = "Left-click [LMB] clear ground near camp to place the Healing Shack"
				else:
					result["highlight_hud"] = "BUILD"
					result["highlight_place_action"] = true
					result["hint"] = "Open [%s] Build and place a Healing Shack near camp with [LMB]." % preferences.keybind_text("build_drawer")
			else:
				var gather_lvl: Dictionary = find_gather_target(state, ref_pos)
				var res_lvl: Node3D = gather_lvl.get("node") as Node3D
				result["gather_mode"] = str(gather_lvl.get("mode", ""))
				if res_lvl != null:
					result["position"] = res_lvl.global_position
					result["has_position"] = true
				result["hint"] = "Gather resources or explore nearby landmarks to reach Tribal Level 2"
		4:
			var captive: Node3D = _find_nearest_feral_by_state(state, ref_pos, -3, "captive")
			var subdued: Node3D = _find_nearest_feral_by_state(state, ref_pos, -3, "subdued")
			var feral: Node3D = _find_nearest_wanderer(state, ref_pos)
			if captive != null:
				result["position"] = captive.global_position
				result["has_position"] = true
				result["hint"] = "Feed your Healing Shack captive ([E] or daily rations) until Resistance hits 0%%"
			elif subdued != null:
				result["position"] = subdued.global_position
				result["has_position"] = true
				result["hint"] = "Press [E] near the subdued feral to carry them to your Healing Shack"
			elif feral != null:
				result["position"] = feral.global_position
				result["has_position"] = true
				result["hint"] = "Approach the roaming feral: press [E] to Offer Food or subdue & heal them as a captive"
			else:
				result["hint"] = "Explore outside camp to discover a roaming feral tribesman"
			var goal_text := follower_goal_text(state)
			if not goal_text.is_empty() and captive == null and subdued == null:
				result["hint"] = "%s: %s. Most take several Food offerings, or subdue one and heal them at your Healing Shack." % [
					goal_text, "approach the roaming feral and press [E] to Offer Food" if feral != null else "explore beyond camp to find a roaming feral"]
		5:
			if not bool(state.tutorial_assigned_role):
				result["highlight_hud"] = "COLONY"
				result["highlight_colony_role"] = GameData.Role.BUILDER_CRAFTER
				if active_tab == "COLONY":
					result["hint"] = "Assign a settler a role (Builder / Crafter recommended)"
				else:
					result["hint"] = "Open [%s] Tribe → Colony and assign a settler a role" % preferences.keybind_text("command_drawer")
			elif not bool(state.tutorial_cleaved):
				result["hint"] = "In mouse look, hold [RMB] and sweep to strike. Hold [LMB] to move the left arm."
			elif not bool(state.tutorial_thrown):
				var projectile := "a javelin" if is_instance_valid(pc) and pc.can_throw_javelin() else "a rock"
				var throw_key: String = preferences.keybind_text("javelin")
				if is_instance_valid(pc) and pc._layout_a:
					throw_key += " or tap RMB"
				result["hint"] = "Throw %s with [%s]." % [projectile, throw_key]
			elif not bool(state.tutorial_ordered):
				if is_instance_valid(pc) and pc._layout_a:
					result["hint"] = "Press [F1] to practice Follow"
				elif is_instance_valid(hud) and hud._order_strip_open:
					result["hint"] = "Press [1] for Follow"
				else:
					result["hint"] = "Press [G] for Orders, then [1] for Follow"
			else:
				result["hint"] = "Awakening readiness complete"
		_:
			result["active"] = false

	return result


static func _find_nearest_wanderer(state, from_pos: Vector3) -> Node3D:
	var best: Node3D = null
	var best_d2 := INF
	for u in state.get_faction_units(-1, true):
		if not is_instance_valid(u):
			continue
		var u3d := u as Node3D
		if u3d == null:
			continue
		var d2 := from_pos.distance_squared_to(u3d.global_position)
		if d2 < best_d2:
			best_d2 = d2
			best = u3d
	return best


static func _find_nearest_feral_by_state(state, from_pos: Vector3, fid: int, wanted_state: String) -> Node3D:
	var best: Node3D = null
	var best_d2 := INF
	for u in state.get_faction_units(fid, true):
		if not is_instance_valid(u) or str(u.get("feral_state")) != wanted_state:
			continue
		var u3d := u as Node3D
		if u3d == null:
			continue
		var d2 := from_pos.distance_squared_to(u3d.global_position)
		if d2 < best_d2:
			best_d2 = d2
			best = u3d
	return best


## Where step 1 sends the Chieftain: the nearest thing to pick up by hand, or, with nothing to pick up within
## HAND_PREFERENCE_M, the nearest standing player tree or rock to swing at when that is closer.
## Returns {node, mode} with mode "hand" or "swing", or {} when there is nothing to gather.
const HAND_PREFERENCE_M := 40.0


static func find_gather_target(state, from_pos: Vector3) -> Dictionary:
	var hand: Node3D = _find_nearest_resource(state, from_pos)
	var swing: Node3D = _find_nearest_swing_node(state, from_pos)
	var hand_d := from_pos.distance_to(hand.global_position) if hand != null else INF
	var swing_d := from_pos.distance_to(swing.global_position) if swing != null else INF
	if hand != null and (hand_d <= HAND_PREFERENCE_M or hand_d <= swing_d):
		return {"node": hand, "mode": "hand"}
	if swing != null:
		return {"node": swing, "mode": "swing"}
	return {}


static func _find_nearest_swing_node(state, from_pos: Vector3) -> Node3D:
	if state.resources_container == null:
		return null
	var best: Node3D = null
	var best_d2 := INF
	for n in state.resources_container.get_children():
		if not Gathering.can_swing_harvest(n, state):
			continue
		var d2 := from_pos.distance_squared_to((n as Node3D).global_position)
		if d2 < best_d2:
			best_d2 = d2
			best = n as Node3D
	return best


## The nearest node Interact collects by hand (berries and loose pickups; deposits too, except signature samples).
static func _find_nearest_resource(state, from_pos: Vector3) -> Node3D:
	if state.resources_container == null:
		return null
	var best: Node3D = null
	var best_d2 := INF
	for n in state.resources_container.get_children():
		if not Gathering.can_hand_collect(n, state, false):
			continue
		var n3d := n as Node3D
		if n3d == null:
			continue
		var d2 := from_pos.distance_squared_to(n3d.global_position)
		if d2 < best_d2:
			best_d2 = d2
			best = n3d
	return best


static func _find_clear_build_spot(state, center: Vector3, building_type: String) -> Vector3:
	var existing: Array = state.get_faction_buildings(0)
	var extent: float = state.valley_layout.blueprint_half_extent
	var nav: Variant = state.get_overhaul_navigation()
	var radius: float = GameData.BUILDINGS[building_type]["radius"]
	var candidate_offsets: Array[Vector3] = [
		Vector3(0.0, 0.0, -4.0),
		Vector3(5.0, 0.0, 3.5),
		Vector3(-5.0, 0.0, 3.5),
		Vector3(6.5, 0.0, -2.5),
		Vector3(-6.5, 0.0, -2.5),
		Vector3(0.0, 0.0, 6.5),
		Vector3(9.5, 0.0, 0.0),
		Vector3(-9.5, 0.0, 0.0),
		Vector3(0.0, 0.0, -9.5),
		Vector3(0.0, 0.0, 9.5),
		Vector3(12.0, 0.0, 0.0),
	]
	for offset in candidate_offsets:
		var cand: Vector3 = state.ground_for_overhaul(Vector3(
			clampf(center.x + offset.x, -extent, extent),
			0.0,
			clampf(center.z + offset.z, -extent, extent)
		))
		if nav != null and not GroundMotion.placement_message(nav, cand, radius, 0.0).is_empty():
			continue
		var clear := true
		for b in existing:
			if is_instance_valid(b) and cand.distance_to((b as Node3D).global_position) < 3.4:
				clear = false
				break
		if clear:
			return cand
	return center
