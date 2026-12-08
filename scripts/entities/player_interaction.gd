extends RefCounted
## Chieftain Interact routing and field-unit inspection for PlayerController: hand gathers, deposits, rescue and
## captives, feral offers, livestock, the cave prompts and the weapon bench prompt. Stateless; every function takes the
## controller as `p`, and the controller keeps the state and the methods verifiers call.

const ArenaRules = preload("res://scripts/core/arena_rules.gd")
const ChieftainProfile = preload("res://scripts/core/chieftain_profile.gd")
const CombatVFX = preload("res://scripts/core/combat_vfx.gd")
const FeralRecruitment = preload("res://scripts/core/feral_recruitment.gd")
const FirstPersonViewmodel = preload("res://scripts/entities/first_person_viewmodel.gd")
const Gathering = preload("res://scripts/core/gathering_rules.gd")
const Husbandry = preload("res://scripts/entities/wildlife_husbandry.gd")
const Layout = preload("res://scripts/core/world_layout.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")
const Seasonal = preload("res://scripts/systems/seasonal_surface.gd")

const PlayerGathering = preload("res://scripts/core/player_gathering.gd")

## Seeded nodes Interact collects by hand. Trees, rocks and flint are NPC-only: the Chieftain swings at player nodes.
const HARVEST_YIELD_TABLE := {
	"BERRY_BUSH": {"res": "food", "amount": 5.0, "label": "+5 Food", "verb": "Foraged", "col": Color(0.95, 0.55, 0.65)},
}


static func update_weapon_bench_prompt(p, leader: Node3D) -> void:
	var bench := GameState.nearby_weapon_bench(leader)
	if bench == null:
		if is_instance_valid(p._weapon_bench_prompt):
			p._weapon_bench_prompt.hide()
		return
	if not is_instance_valid(p._weapon_bench_prompt):
		p._weapon_bench_prompt = Label3D.new()
		p._weapon_bench_prompt.name = "WeaponBenchPrompt"
		p._weapon_bench_prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		p._weapon_bench_prompt.font_size = 40
		p._weapon_bench_prompt.pixel_size = 0.005
		p._weapon_bench_prompt.outline_size = 9
		p.add_child(p._weapon_bench_prompt)
	p._weapon_bench_prompt.global_position = bench.global_position + Vector3.UP * 1.9
	p._weapon_bench_prompt.text = "[%s] Weapon Crafting Station" % Preferences.keybind_text("interact")
	p._weapon_bench_prompt.show()


static func try_inspect_aimed_unit(p, include_rivals: bool = false) -> bool:
	var camera: Camera3D = p.camera if is_instance_valid(p.camera) else null
	var leader_unit: CharacterBody3D = p.leader_unit if is_instance_valid(p.leader_unit) else null
	if not is_instance_valid(GameState.hud_controller) or GameState.units_container == null:
		return false
	var origin := camera.global_position
	var end := origin - camera.global_basis.z * 6.0
	var query := PhysicsRayQueryParameters3D.create(origin, end, 1, [leader_unit.get_rid()])
	var obstacle := camera.get_world_3d().direct_space_state.intersect_ray(query)
	if not obstacle.is_empty():
		var hit_unit := obstacle.get("collider") as Node3D
		if hit_unit != null and GameState.units_container.is_ancestor_of(hit_unit):
			if not can_inspect_field_unit(p, hit_unit, include_rivals):
				return false
			inspect_field_unit(p, hit_unit)
			return true
		end = obstacle["position"]
	var nearest: Node3D
	var best := origin.distance_squared_to(end)
	for unit: Node3D in GameState.spatial_index.query_units_in_radius(origin, 6.0):
		if not can_inspect_field_unit(p, unit, include_rivals):
			continue
		var contact: Dictionary = p._blade_contact(unit, origin, end)
		if not contact.is_empty():
			var distance := origin.distance_squared_to(contact["point"])
			if distance < best:
				best = distance
				nearest = unit
	if nearest == null:
		return false
	inspect_field_unit(p, nearest)
	return true


static func try_inspect_clicked_unit(p, screen_pos: Vector2, avoid_combat_targets: bool = true) -> bool:
	if GameState.units_container == null or GameState.hud_controller == null:
		return false
	var click_pos: Vector3 = p._get_ground_mouse_pos(screen_pos)
	# Do not hijack click if enemy hostile or nearby wildlife is right next to cursor
	for u in GameState.spatial_index.query_units_in_radius(click_pos, Layout.SCAN_RANGE_INSPECT_ENEMY + 0.5) if avoid_combat_targets else []:
		if p._can_target_human(u) and click_pos.distance_to((u as Node3D).global_position) <= Layout.SCAN_RANGE_INSPECT_ENEMY:
			return false
	for w in GameState.spatial_index.query_wildlife_in_radius(click_pos, Layout.SCAN_RANGE_INSPECT_BOSS + 0.5) if avoid_combat_targets else []:
		if w.get("is_dead") != true:
			var check_r := Layout.SCAN_RANGE_INSPECT_BOSS if w.get("is_boss") == true else Layout.SCAN_RANGE_INSPECT_WILDLIFE
			if click_pos.distance_to((w as Node3D).global_position) <= check_r:
				return false
	var best_u: Node = null
	var best_d := Layout.SCAN_RANGE_INSPECT
	for u in GameState.spatial_index.query_units_in_radius(click_pos, Layout.SCAN_RANGE_INSPECT + 0.5):
		if u.get("is_dead") != true:
			var u_fid: int = int(u.get("faction_id"))
			if not avoid_combat_targets or u_fid == 0 or (u.get("is_wounded") and int(u.get("original_faction_id")) == 0):
				var d := click_pos.distance_to((u as Node3D).global_position)
				if d < best_d:
					best_d = d
					best_u = u
	if best_u != null and GameState.hud_controller.has_method("inspect_unit"):
		inspect_field_unit(p, best_u)
		return true
	return false


static func inspect_field_unit(_p, unit: Node) -> void:
	GameState.hud_controller.inspect_unit(unit)
	if unit.faction_id == 0:
		unit.play_voice("voice_interact")


static func can_inspect_field_unit(p, unit: Node, include_rivals: bool) -> bool:
	var leader_unit: CharacterBody3D = p.leader_unit if is_instance_valid(p.leader_unit) else null
	return unit != leader_unit and not unit.is_dead and (include_rivals or unit.faction_id == 0
		or (unit.is_wounded and unit.original_faction_id == 0))


## Interact collects by hand only: berries, loose pickups and deposits. Trees and rocks take a swing.
static func can_harvest_node(_p, node: Node3D) -> bool:
	return Gathering.can_hand_collect(node, GameState)


static func try_interact_or_harvest(p) -> void:
	var fp_viewmodel: FirstPersonViewmodel = p._fp_viewmodel if is_instance_valid(p._fp_viewmodel) else null
	var is_build_mode: bool = p.is_build_mode
	var is_first_person: bool = p.is_first_person
	var is_spectating_arena: bool = p.is_spectating_arena
	var leader_unit: CharacterBody3D = p.leader_unit if is_instance_valid(p.leader_unit) else null
	if not p._has_live_leader():
		return
	if p.is_airborne():
		p._try_land()
		return
	if p.is_mounted():
		p._try_dismount()
		return
	var cave: Node = p._cave_expedition()
	if cave != null:
		if cave.is_active():
			cave.interact(leader_unit, p)
			return
		var opening := GameState.opening_cavern()
		if opening != null and opening.try_interact_outside(leader_unit, p):
			return
		if cave.try_interact_outside(leader_unit, p):
			return
	if not is_build_mode and not is_spectating_arena and is_instance_valid(GameState.hud_controller):
		var bench := GameState.nearby_weapon_bench(leader_unit)
		if bench != null:
			GameState.hud_controller.open_weapon_bench_drawer(bench)
			update_weapon_bench_prompt(p, null)
			return
	var arena := ArenaRules.get_arena_building(GameState)
	if is_instance_valid(arena) and is_instance_valid(GameState.hud_controller) and leader_unit.global_position.distance_to(arena.global_position) <= 7.2:
		GameState.hud_controller.open_arena_drawer()
		return
	if is_instance_valid(GameState.hud_controller):
		for b in GameState.spatial_index.query_buildings_in_radius(leader_unit.global_position, 6.5):
			if int(b.get("faction_id")) == 0 and b.get("building_type") == "OUTPOST" and b.get("is_constructed") == true and b.get("is_destroyed") != true:
				GameState.hud_controller.open_outposts_drawer()
				return
	if leader_unit.is_arena_combatant or leader_unit.is_out_of_commission():
		return
	if not is_build_mode and not is_spectating_arena and GameState.claim_obsidian_cache(leader_unit):
		p._play_sfx_3d("stone_mine", leader_unit.global_position, 0.08, -2.0)
		CombatVFX.spawn_damage_popup(leader_unit, "+%d Flint  ·  +%d Obsidian" % [
			GameData.OBSIDIAN_CACHE_FLINT, GameData.OBSIDIAN_CACHE_STONE,
		], Color(0.86, 0.78, 0.57), 0.95)
		return
	if not is_build_mode and not is_spectating_arena and is_instance_valid(GameState.hud_controller):
		if GameState.can_interact_with_festival(leader_unit) and GameState.hud_controller.begin_festival_ceremony():
			return
		if GameState.hud_controller.try_shrine_interaction(leader_unit):
			return
	var representative := GameState.nearby_rival_leader(leader_unit.global_position)
	if representative != null and is_instance_valid(GameState.hud_controller):
		var other: int = representative.faction_id
		GameState.award_milestone_xp(0, "contact:%d" % other, 36.0, "First contact")
		GameState.award_milestone_xp(other, "contact:0", 36.0, "First contact")
		GameState.hud_controller.open_leader_negotiation(representative.faction_id)
		ChieftainProfile.reply(representative, ChieftainProfile.chieftain_speaks(leader_unit))
		return
	# 0. Rescue a nearby wounded member of the player tribe, deliver a subdued feral, or feed a captive
	var shacks: Array = GameState.get_faction_buildings(0, "SHAMAN_SHACK", true)
	for u in GameState.spatial_index.query_units_in_radius(leader_unit.global_position, Layout.SCAN_RANGE_FIELD_AID + 0.5):
		if leader_unit.global_position.distance_to((u as Node3D).global_position) > Layout.SCAN_RANGE_FIELD_AID:
			continue
		if FeralRecruitment.is_subdued_feral(u):
			var cap_res: Dictionary = FeralRecruitment.deliver_to_shack(GameState, u)
			if bool(cap_res.get("ok", false)):
				p._play_ui_sfx("ui_click", 0.04)
			return
		if FeralRecruitment.is_captive(u):
			var feed_res: Dictionary = FeralRecruitment.feed_captive(GameState, u)
			if bool(feed_res.get("ok", false)):
				p._play_ui_sfx("ui_click", 0.04)
				p._notify_tutorial_progress()
			return
		if u.is_wounded and not u.is_healing_in_shack and u.original_faction_id == 0:
			if not shacks.is_empty():
				var best_shack: Node3D = shacks[0] as Node3D
				var best_sd: float = (u as Node3D).global_position.distance_squared_to(best_shack.global_position)
				for s in shacks:
					var s3d := s as Node3D
					if s3d != null:
						var sd: float = (u as Node3D).global_position.distance_squared_to(s3d.global_position)
						if sd < best_sd:
							best_sd = sd
							best_shack = s3d
				u.send_to_shaman_shack(best_shack.global_position, true)
				p._play_ui_sfx("ui_click", 0.04)
				GameState.push_log("Sent wounded %s to the Shaman Shack for healing!" % str(u.get("unit_name")), "success")
			else:
				if u.has_method("apply_field_aid") and u.apply_field_aid():
					u.play_voice("voice_interact")
					p._play_ui_sfx("ui_click", 0.04)
					GameState.push_log("Applied field aid to %s (+20s). Build a Shaman's Healing Shack ([B]) so they can recover!" % str(u.get("unit_name")), "warning")
				else:
					GameState.push_log("%s needs a constructed Shaman's Healing Shack ([B]) to recover!" % str(u.get("unit_name")), "warning")
			return

	if try_livestock_interaction(p):
		return

	# 0.5 Physical Sleep at Sleeping Hut or Campfire bedroll when Exhausted (O14A)
	var daily_cycle_script := load("res://scripts/core/daily_cycle.gd")
	if GameState.is_exhausted and daily_cycle_script != null:
		var sleep_spot: Dictionary = daily_cycle_script.find_sleep_spot(GameState, leader_unit.global_position)
		if not sleep_spot.is_empty():
			var sleep_res: Dictionary = GameState.sleep_until_dawn()
			if bool(sleep_res.get("ok", false)):
				p._play_ui_sfx("ui_click", 0.04)
			return

	# 1. Direct assist on unfinished blueprint nearby (takes priority over roaming ferals)
	for b in GameState.spatial_index.query_buildings_in_radius(leader_unit.global_position, Layout.SCAN_RANGE_CONSTRUCTION_ASSIST + 0.5):
		if int(b.get("faction_id")) == 0 and b.get("is_constructed") != true:
			if leader_unit.global_position.distance_to((b as Node3D).global_position) <= Layout.SCAN_RANGE_CONSTRUCTION_ASSIST:
				if daily_cycle_script != null and not daily_cycle_script.can_perform_progression_action(GameState, 0):
					GameState.push_log(daily_cycle_script.exhaustion_message("build"), "warning")
					return
				if p._harvest_cd > 0.0:
					return
				p._cancel_javelin_throw()
				p._harvest_cd = 0.45
				var bdir := (b as Node3D).global_position - leader_unit.global_position
				bdir.y = 0.0
				if bdir.length() > 0.1:
					leader_unit.look_at(leader_unit.global_position + bdir.normalized(), Vector3.UP)
				leader_unit.play_attack_animation("TOOL_SWING", 0.30)
				if is_first_person and fp_viewmodel != null:
					fp_viewmodel.trigger_action("WORK", 0.30)
				b.advance_construction(1.6 * PerkSystem.get_build_speed_mult(GameState.factions.get(0, {})))
				p._play_sfx_3d("build_hammer", (b as Node3D).global_position, 0.08, -2.0)
				CombatVFX.spawn_damage_popup(b as Node3D, "+Build", Color(0.55, 0.90, 1.0), 0.95, 2.2)
				p._notify_tutorial_progress()
				return

	# 1.5 Offer Food to nearest wary/roaming feral tribesman (O17 Path A)
	var feral_reach: float = 4.2
	var nearest_feral: Node = null
	var nearest_distance := INF
	for u in GameState.spatial_index.query_units_in_radius(leader_unit.global_position, feral_reach + 0.5):
		if u.get("is_dead") != true and int(u.get("faction_id")) == -1 and str(u.get("feral_state")) in ["", "roaming", "wary"]:
			var distance := leader_unit.global_position.distance_squared_to((u as Node3D).global_position)
			if distance <= feral_reach * feral_reach and distance < nearest_distance:
				nearest_distance = distance
				nearest_feral = u
	# A roaming feral in reach always takes Interact. No tree, rock or pickup beside them can steal it.
	if nearest_feral != null:
		var offer_res: Dictionary = FeralRecruitment.offer_food(GameState, nearest_feral)
		if bool(offer_res.get("ok", false)):
			p._play_ui_sfx("ui_click", 0.04)
			if bool(offer_res.get("joined", false)):
				p._notify_tutorial_progress()
		return

	# 2. Hand-collect the nearest berry bush, loose pickup or deposit. Trees and rocks are felled by swinging.
	if p._harvest_cd > 0.0:
		return
	if GameState.resources_container != null:
		var best_node: Node = null
		var best_d := Layout.SCAN_RANGE_HARVEST
		for n in GameState.resources_container.get_children():
			if not can_harvest_node(p, n):
				continue
			var d := leader_unit.global_position.distance_to(n.global_position)
			if PlayerGathering.is_player_node(n) and d > PlayerGathering.MAX_HARVEST_DISTANCE:
				continue
			if d < best_d:
				best_d = d
				best_node = n
		if best_node != null:
			if daily_cycle_script != null and not daily_cycle_script.can_perform_progression_action(GameState, 0):
				GameState.push_log(daily_cycle_script.exhaustion_message("harvest"), "warning")
				return
			p._cancel_javelin_throw()
			p._harvest_cd = 0.45
			var ndir := (best_node as Node3D).global_position - leader_unit.global_position
			ndir.y = 0.0
			if ndir.length() > 0.1:
				leader_unit.look_at(leader_unit.global_position + ndir.normalized(), Vector3.UP)
			leader_unit.play_attack_animation("TOOL_SWING", 0.30)
			if is_first_person and fp_viewmodel != null:
				fp_viewmodel.trigger_action("WORK", 0.30)
			var nt: String = best_node.get_meta("node_type", "BERRY_BUSH")
			if PlayerGathering.is_hand_node(best_node):
				# Loose pickups go through the same authority as swings, so two claims on one pile pay once.
				collect_loose_pickup(p, best_node as Node3D)
				return
			p._credit_solo_harvest()
			if nt == "SIGNATURE_DEPOSIT":
				if GameState.collect_signature_sample(leader_unit, best_node):
					var resource: String = str(best_node.get_meta("signature_resource", ""))
					p._play_sfx_3d("stone_mine", best_node.global_position, 0.08, -2.0)
					CombatVFX.spawn_damage_popup(leader_unit, "+%d %s" % [
						int(GameData.SIGNATURE_SAMPLE_AMOUNT), GameData.resource_label(resource),
					], Color(0.86, 0.78, 0.57), 0.95)
			elif nt == "SEASONAL_DEPOSIT":
				if GameState.collect_seasonal_deposit(leader_unit, best_node):
					p._play_sfx_3d("stone_mine" if Seasonal.DEPOSITS[best_node.get_meta("deposit_id")][1] != "food" else "wood_chop",
						best_node.global_position, 0.08, -2.0)
			elif HARVEST_YIELD_TABLE.has(nt):
				var hy: Dictionary = HARVEST_YIELD_TABLE[nt]
				GameState.add_resource(0, str(hy["res"]), float(hy["amount"]))
				var harvest_cue: String = "stone_mine" if (nt == "STONE" or nt == "FLINT") else "wood_chop"
				p._play_sfx_3d(harvest_cue, (best_node as Node3D).global_position, 0.08, -2.0)
				CombatVFX.spawn_damage_popup(leader_unit, str(hy["label"]), hy["col"], 0.95)
				GameState.push_log("%s %s." % [hy["verb"], hy["label"]], "info")
			p._notify_tutorial_progress()
			return

	# 3. Evening / Night Sleep at Sleeping Hut or Campfire bedroll (O14A)
	if daily_cycle_script != null:
		var evening_spot: Dictionary = daily_cycle_script.find_sleep_spot(GameState, leader_unit.global_position)
		if not evening_spot.is_empty():
			var sleep_err: String = daily_cycle_script.can_sleep_now(GameState)
			if sleep_err.is_empty():
				var ev_res: Dictionary = GameState.sleep_until_dawn()
				if bool(ev_res.get("ok", false)):
					p._play_ui_sfx("ui_click", 0.04)
			elif float(GameState.time_of_day) >= 17.0:
				GameState.push_log(sleep_err, "info")


## Picks up a loose stick, stone or flint pile through GameState.harvest_player_node(). Only a granted yield counts
## toward the guide and the early solo-gathering XP.
static func collect_loose_pickup(p, node: Node3D) -> bool:
	var leader_unit: CharacterBody3D = p.leader_unit if is_instance_valid(p.leader_unit) else null
	if leader_unit == null or not is_instance_valid(node):
		return false
	var id := str(node.get_meta("player_node_id", ""))
	var data := PlayerGathering.class_data(PlayerGathering.node_class(id))
	var result := GameState.harvest_player_node(id, leader_unit, PlayerGathering.HAND_TOOL)
	if result.get("ok") != true or result.get("granted") != true:
		return false
	p._credit_solo_harvest()
	var label := "+%d %s" % [int(result["amount"]), str(data["label"])]
	p._play_sfx_3d(str(data["cue"]), node.global_position, 0.08, -4.0)
	CombatVFX.spawn_damage_popup(leader_unit, label, data["color"], 0.95)
	GameState.push_log("%s %s from %s." % [str(data["verb"]), label, str(data["name"])], "info")
	p._notify_tutorial_progress()
	return true


static func try_livestock_interaction(p) -> bool:
	var leader_unit: CharacterBody3D = p.leader_unit if is_instance_valid(p.leader_unit) else null
	var nearest: Node = null
	var best := Layout.SCAN_RANGE_LIVESTOCK
	for animal in GameState.spatial_index.query_wildlife_in_radius(leader_unit.global_position, best):
		if animal.can_interact(0):
			var d: float = leader_unit.global_position.distance_to(animal.global_position)
			if d < best:
				nearest = animal
				best = d
	if nearest == null:
		return false
	if nearest.can_mount(0):
		p._mount_livestock(nearest)
	elif nearest.is_trained_mount(0):
		GameState.push_log("%s · %s." % [nearest.animal_name, Husbandry.mount_refusal(nearest)], "info")
	elif nearest.attempt_tame(leader_unit):
		var tame_cue: String = "animal_roar" if nearest.animal_type in ["MAMMOTH", "BOAR", "SLATEBACK_BOAR"] else "blessing_cast"
		p._play_sfx_3d(tame_cue, nearest.global_position, 0.06, -1.0)
	return true
