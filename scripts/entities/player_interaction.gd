extends RefCounted
## Chieftain Interact routing and field-unit inspection for PlayerController: hand gathers, deposits, rescue and
## captives, feral offers, livestock, the cave prompts and the weapon bench prompt. Stateless; every function takes the
## controller as `p`, and the controller keeps the state and the methods verifiers call.

const Master = preload("res://scripts/ui/arena_master.gd")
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
		p._weapon_bench_prompt.layers = 0
		p.add_child(p._weapon_bench_prompt)
	p._weapon_bench_prompt.global_position = bench.global_position + Vector3.UP * 1.9
	p._weapon_bench_prompt.text = "[%s] Weapon Bench" % Preferences.keybind_text("interact")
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


## Read-only explanation of the native interaction priority during early gathering.
static func early_gather_conflict(p, target: Dictionary) -> String:
	if "--opening-wayfinding-review" not in OS.get_cmdline_user_args() or target.get("kind") != "feral" or not is_instance_valid(p.leader_unit) or GameState.resources_container == null:
		return ""
	var at: Vector3 = p.leader_unit.global_position
	for node in GameState.resources_container.get_children():
		if not is_instance_valid(node) or not node is Node3D:
			continue
		var distance: float = at.distance_to(node.global_position)
		if distance >= Layout.SCAN_RANGE_HARVEST:
			continue
		if PlayerGathering.is_player_node(node) and distance > PlayerGathering.MAX_HARVEST_DISTANCE:
			continue
		if can_harvest_node(p, node):
			return "Offer Food to %s takes priority here. Move away from them to gather nearby supplies." % str(target.get("label", "the tribesperson"))
	return ""


## Q6: expose the real competing hand pickup; do not alter Interact priority or cost.
static func gather_conflict_pickup(p, at:Vector3) -> Node3D:
	if "--whole-day-gather-conflict-review" not in OS.get_cmdline_user_args() or not is_instance_valid(GameState.world_node) or not GameState.world_node.has_method("player_nodes"):
		return null
	var best:Node3D=null
	var d:float=PlayerGathering.MAX_HARVEST_DISTANCE
	for n:Node3D in GameState.world_node.player_nodes():
		var distance:float=at.distance_to(n.global_position)
		if distance<=d and can_harvest_node(p,n):
			best=n
			d=distance
	return best


## Single target authority for the floating Interact keycap: returns the exact target, anchor position,
## and 1-2 word verb that try_interact_or_harvest(p) will execute right now, or {} if nothing is in reach.
static func _fallen_spear(p) -> Node3D:
	if p != GameState.player_controller or p.is_build_mode or p.is_spectating_arena:
		return null
	return GameState.ammo.nearest(GameState, p.leader_unit)


## Low-priority explicit gaze target, never a proximity-wide popup.
static func _home_target(p) -> Dictionary:
	var housing = preload("res://scripts/core/housing_system.gd")
	if not housing.review_enabled(GameState) or p!=GameState.player_controller or not p._has_live_leader() or p.is_build_mode or p.is_spectating_arena or p.is_mounted() or p.is_airborne() or GameState.is_paused or GameState.is_custom_battle():
		return {}
	if not is_instance_valid(GameState.hud_controller) or GameState.hud_controller.blocks_world_input() or p.target_lock.engaged():
		return {}
	if p._chieftain_combat.windup or p._chieftain_combat.active() or p._chieftain_combat.guarding or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		return {}
	var leader: Node3D=p.leader_unit
	for other in GameState.spatial_index.query_units_in_radius(leader.global_position,8.0):
		if not other.is_dead and GameState.is_hostile(0,int(other.faction_id)):
			return {}
	var camera: Camera3D=p.get_viewport().get_camera_3d()
	if not is_instance_valid(camera):
		return {}
	var view: Viewport=p.get_viewport()
	var aim: Vector2=view.get_visible_rect().get_center() if p.is_mouse_look_active() or p.is_first_person else view.get_mouse_position()
	var origin:=camera.project_ray_origin(aim)
	var direction:=camera.project_ray_normal(aim)
	var ray:=PhysicsRayQueryParameters3D.create(origin,origin+direction*24.0,0xffffffff,[leader.get_rid()])
	var hit:=camera.get_world_3d().direct_space_state.intersect_ray(ray)
	var hut: Node3D=hit.get("collider") as Node3D
	if not is_instance_valid(hut) or hut.get("building_type")!="SLEEPING_HUT" or hut.get("faction_id")!=0 or hut.get("is_constructed")!=true or hut.get("is_destroyed")==true or leader.global_position.distance_to(hut.global_position)>5.5:
		return {}
	return {"id":"home:%d"%hut.get_instance_id(),"target":hut,"kind":"home","position":hut.global_position+Vector3.UP*2.1,"verb":"View household","label":"Home"}


static func get_active_interact_target(p) -> Dictionary:
	if p == null or not p._has_live_leader():
		return {}
	if p.is_airborne() or p.is_mounted():
		return {}
	var is_build_mode: bool = p.is_build_mode
	var is_spectating_arena: bool = p.is_spectating_arena
	var leader_unit: CharacterBody3D = p.leader_unit if is_instance_valid(p.leader_unit) else null
	if leader_unit == null:
		return {}
	var spear := _fallen_spear(p)
	if spear != null:
		return {"id": "spear:%d" % spear.get_instance_id(), "target": spear,
			"position": spear.global_position + Vector3.UP * 1.2,
			"verb": "Recover spear", "label": "Spear", "kind": "spear"}

	var cave: Node = p._cave_expedition()
	if cave != null:
		if cave.is_active():
			if cave.has_method("get_active_interact_target"):
				return cave.get_active_interact_target(leader_unit, p)
			return {}
		var opening: Node = GameState.opening_cavern()
		if opening != null and opening.has_method("get_outside_interact_target"):
			var open_out: Dictionary = opening.get_outside_interact_target(leader_unit, p)
			if not open_out.is_empty():
				return open_out
		if cave.has_method("get_outside_interact_target"):
			var cave_out: Dictionary = cave.get_outside_interact_target(leader_unit, p)
			if not cave_out.is_empty():
				return cave_out

	if not is_build_mode and not is_spectating_arena and is_instance_valid(GameState.hud_controller):
		var bench := GameState.nearby_weapon_bench(leader_unit)
		if bench != null:
			return {
				"id": "weapon_bench:%d" % bench.get_instance_id(),
				"target": bench,
				"position": bench.global_position + Vector3.UP * 2.35,
				"verb": "Craft",
				"label": "Weapon Bench",
				"kind": "weapon_bench",
			}

	var arena := ArenaRules.get_arena_building(GameState)
	if is_instance_valid(arena) and arena.building_type == "GRAND_ARENA":
		if not is_build_mode and not GameState.is_arena_bout_active() and ArenaRules.Grand.at_master(arena, leader_unit):
			return {"id": "master:%d" % arena.get_instance_id(), "target": arena.arena_master,
				"position": arena.arena_master.global_position + Vector3.UP * 2.2, "verb": "Talk",
				"label": "Arena Master", "kind": "arena"}


	if is_instance_valid(GameState.hud_controller):
		for b in GameState.spatial_index.query_buildings_in_radius(leader_unit.global_position, 6.5):
			if int(b.get("faction_id")) == 0 and b.get("building_type") == "OUTPOST" and b.get("is_constructed") == true and b.get("is_destroyed") != true:
				var b3 := b as Node3D
				return {
					"id": "outpost:%d" % b3.get_instance_id(),
					"target": b3,
					"position": b3.global_position + Vector3.UP * 2.4,
					"verb": "Outpost",
					"label": "Outpost",
					"kind": "outpost",
				}

	if leader_unit.is_arena_combatant or leader_unit.is_out_of_commission():
		return {}

	if not is_build_mode and not is_spectating_arena and GameState.can_claim_obsidian_cache(leader_unit):
		var cache_pos: Vector3 = GameState.valley_layout.obsidian_cache_position
		return {
			"id": "obsidian_cache",
			"target": GameState.world_node.get("_obsidian_cache") as Node3D if is_instance_valid(GameState.world_node) else null,
			"position": cache_pos + Vector3.UP * 1.55,
			"verb": "Loot",
			"label": "Obsidian Cache",
			"kind": "obsidian_cache",
		}

	if not is_build_mode and not is_spectating_arena and is_instance_valid(GameState.hud_controller):
		if GameState.can_interact_with_festival(leader_unit):
			var camp_pos: Vector3 = GameState.valley_layout.camp_position(0)
			return {
				"id": "festival:ceremony",
				"target": null,
				"position": camp_pos + Vector3.UP * 2.2,
				"verb": "Celebrate",
				"label": GameState.festival_name(),
				"kind": "festival",
			}
		var armed_shrine: String = GameState.shrines.nearby_armed(GameState, leader_unit) if GameState.shrines != null else ""
		if not armed_shrine.is_empty():
			var s_pos: Vector3 = leader_unit.global_position + Vector3.UP * 2.5
			if is_instance_valid(GameState.world_node):
				var sites: Node = GameState.world_node.get("_world_sites") as Node
				if sites != null and sites.has_method("interact_position"):
					var sp: Vector3 = sites.interact_position(armed_shrine)
					if sp.is_finite():
						s_pos = sp + Vector3.UP * 2.5
			return {
				"id": "shrine:" + armed_shrine,
				"target": null,
				"position": s_pos,
				"verb": "Locked" if GameState.shrines.regions.locked(armed_shrine) else "Approach",
				"label": "Demon shrine" if GameState.shrines.infestation.threatened(armed_shrine) else "Shrine",
				"kind": "shrine",
			}

	var representative := GameState.nearby_rival_leader(leader_unit.global_position)
	if representative != null and is_instance_valid(GameState.hud_controller):
		var rep3 := representative as Node3D
		return {
			"id": "rival:%d" % int(representative.get("unit_id")),
			"target": rep3,
			"position": rep3.global_position + Vector3.UP * 3.1,
			"verb": "Negotiate",
			"label": str(representative.get("unit_name")),
			"kind": "rival_leader",
		}

	# 0. Rescue a nearby wounded member, deliver a subdued feral, or feed a captive
	for u in GameState.spatial_index.query_units_in_radius(leader_unit.global_position, Layout.SCAN_RANGE_FIELD_AID + 0.5):
		var u3 := u as Node3D
		if leader_unit.global_position.distance_to(u3.global_position) > Layout.SCAN_RANGE_FIELD_AID:
			continue
		if FeralRecruitment.is_subdued_feral(u):
			return {
				"id": "subdued:%d" % int(u.get("unit_id")),
				"target": u3,
				"position": u3.global_position + Vector3.UP * 1.85,
				"verb": "Carry",
				"label": str(u.get("unit_name")),
				"kind": "subdued_feral",
			}
		if FeralRecruitment.is_captive(u):
			return {
				"id": "captive:%d" % int(u.get("unit_id")),
				"target": u3,
				"position": u3.global_position + Vector3.UP * 2.35,
				"verb": "Feed",
				"label": str(u.get("unit_name")),
				"kind": "captive",
			}
		if u.is_wounded and not u.is_healing_in_shack and u.original_faction_id == 0:
			return {
				"id": "wounded:%d" % int(u.get("unit_id")),
				"target": u3,
				"position": u3.global_position + Vector3.UP * 1.85,
				"verb": "Aid",
				"label": str(u.get("unit_name")),
				"kind": "wounded",
			}

	# Livestock: Mount or Tame
	var nearest_animal: Node = null
	var best_animal_d := Layout.SCAN_RANGE_LIVESTOCK
	for animal in GameState.spatial_index.query_wildlife_in_radius(leader_unit.global_position, best_animal_d):
		if animal.can_interact(0):
			var d_a: float = leader_unit.global_position.distance_to((animal as Node3D).global_position)
			if d_a < best_animal_d:
				nearest_animal = animal
				best_animal_d = d_a
	if nearest_animal != null:
		var a3 := nearest_animal as Node3D
		var a_verb := "Mount" if nearest_animal.can_mount(0) else ("Mount" if nearest_animal.is_trained_mount(0) else "Tame")
		var a_y := 3.4 if nearest_animal.get("is_boss") == true else 2.25
		return {
			"id": "wildlife:%d" % a3.get_instance_id(),
			"target": a3,
			"position": a3.global_position + Vector3.UP * a_y,
			"verb": a_verb,
			"label": str(nearest_animal.get("animal_name")),
			"kind": "livestock",
		}

	# 0.5 Physical Sleep when Exhausted
	var daily_cycle_script := load("res://scripts/core/daily_cycle.gd")
	if GameState.is_exhausted and daily_cycle_script != null:
		var sleep_spot: Dictionary = daily_cycle_script.find_sleep_spot(GameState, leader_unit.global_position)
		if not sleep_spot.is_empty():
			var s_node: Node3D = sleep_spot.get("node") as Node3D
			var sp_pos: Vector3 = s_node.global_position + Vector3.UP * 2.0 if is_instance_valid(s_node) else leader_unit.global_position + Vector3.UP * 2.0
			return {
				"id": "sleep:exhausted",
				"target": s_node,
				"position": sp_pos,
				"verb": "Sleep",
				"label": "Rest",
				"kind": "sleep",
			}

	# 1. Direct assist on unfinished blueprint nearby
	for b in GameState.spatial_index.query_buildings_in_radius(leader_unit.global_position, Layout.SCAN_RANGE_CONSTRUCTION_ASSIST + 0.5):
		if int(b.get("faction_id")) == 0 and b.get("is_constructed") != true:
			var b3 := b as Node3D
			if leader_unit.global_position.distance_to(b3.global_position) <= Layout.SCAN_RANGE_CONSTRUCTION_ASSIST:
				return {
					"id": "blueprint:%d" % b3.get_instance_id(),
					"target": b3,
					"position": b3.global_position + Vector3.UP * 2.1,
					"verb": "Build",
					"label": str(b.get("building_type")),
					"kind": "blueprint",
				}

	# 1.5 Offer Food to nearest wary/roaming feral tribesman
	var feral_reach: float = 4.2
	var nearest_feral: Node = null
	var nearest_distance := INF
	for u in GameState.spatial_index.query_units_in_radius(leader_unit.global_position, feral_reach + 0.5):
		if u.get("is_dead") != true and int(u.get("faction_id")) == -1 and str(u.get("feral_state")) in ["", "roaming", "wary"]:
			var distance := leader_unit.global_position.distance_squared_to((u as Node3D).global_position)
			if distance <= feral_reach * feral_reach and distance < nearest_distance:
				nearest_distance = distance
				nearest_feral = u
	if nearest_feral != null:
		var f3 := nearest_feral as Node3D
		var pickup:Node3D=gather_conflict_pickup(p,leader_unit.global_position)
		return {
			"id": "feral:%d" % int(nearest_feral.get("unit_id")),
			"target": f3,
			"position": f3.global_position + Vector3.UP * 2.65,
			"verb": "Offer Food",
			"label": str(nearest_feral.get("unit_name")),
			"kind": "feral",
			"gather_conflict": is_instance_valid(pickup),
		}

	if p == GameState.player_controller:
		var bundle := GameState.chieftain_inventory.nearest(leader_unit)
		if not bundle.is_empty():
			return {"id": "pack:%d" % bundle.node.get_instance_id(), "target": bundle.node, "kind": "gather",
				"position": bundle.node.global_position + Vector3.UP * 0.8,
				"verb": "Recover " + GameState.Pack.label(bundle.key), "label": str(bundle.amount)}
	var piece := GameState.harvest_pieces.nearest(leader_unit)
	if not piece.is_empty():
		return {
			"id": "piece:%d" % piece.node.get_instance_id(), "target": piece.node,
			"position": piece.point + Vector3.UP * 0.48, "kind": "gather",
			"verb": "Pick up %s · Hold for all" % str(piece.resource).capitalize(), "label": str(piece.resource),
		}

	# 2. Hand-collect the nearest berry bush, loose pickup or deposit
	if GameState.resources_container != null:
		var best_node: Node3D = null
		var best_d := Layout.SCAN_RANGE_HARVEST
		for n in GameState.resources_container.get_children():
			if not can_harvest_node(p, n):
				continue
			var n3 := n as Node3D
			var d := leader_unit.global_position.distance_to(n3.global_position)
			if PlayerGathering.is_player_node(n) and d > PlayerGathering.MAX_HARVEST_DISTANCE:
				continue
			if d < best_d:
				best_d = d
				best_node = n3
		if best_node != null:
			return {
				"id": "gather:%d" % best_node.get_instance_id(),
				"target": best_node,
				"position": best_node.global_position + Vector3.UP * 1.25,
				"verb": "Gather Fiber" if best_node.get_meta("node_type", "") == "FIBER" else "Gather",
				"label": str(best_node.get_meta("node_type", "Resource")),
				"kind": "gather",
			}

	# 3. Evening / Night Sleep
	if daily_cycle_script != null:
		var evening_spot: Dictionary = daily_cycle_script.find_sleep_spot(GameState, leader_unit.global_position)
		if not evening_spot.is_empty():
			var sleep_err: String = daily_cycle_script.can_sleep_now(GameState)
			if sleep_err.is_empty():
				var es_node: Node3D = evening_spot.get("node") as Node3D
				var esp_pos: Vector3 = es_node.global_position + Vector3.UP * 2.0 if is_instance_valid(es_node) else leader_unit.global_position + Vector3.UP * 2.0
				return {
					"id": "sleep:evening",
					"target": es_node,
					"position": esp_pos,
					"verb": "Sleep",
					"label": "Rest",
					"kind": "sleep",
				}

	return _home_target(p)


static func try_interact_or_harvest(p) -> void:
	var local: bool = p == GameState.player_controller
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
	var spear := _fallen_spear(p)
	if spear != null:
		GameState.ammo.recover(leader_unit, spear)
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
	if not is_build_mode and not is_spectating_arena and local and is_instance_valid(GameState.hud_controller):
		var bench := GameState.nearby_weapon_bench(leader_unit)
		if bench != null:
			GameState.hud_controller.open_weapon_bench_drawer(bench)
			update_weapon_bench_prompt(p, null)
			return
	var arena := ArenaRules.get_arena_building(GameState)
	if is_instance_valid(arena) and arena.building_type == "GRAND_ARENA":
		if local and not is_build_mode and not GameState.is_arena_bout_active() and ArenaRules.Grand.at_master(arena, leader_unit):
			Master.open(arena)
			return
	if local and is_instance_valid(GameState.hud_controller):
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
	if not is_build_mode and not is_spectating_arena and local and is_instance_valid(GameState.hud_controller):
		if GameState.can_interact_with_festival(leader_unit) and GameState.hud_controller.begin_festival_ceremony():
			return
		if GameState.hud_controller.try_shrine_interaction(leader_unit):
			return
	var representative := GameState.nearby_rival_leader(leader_unit.global_position)
	if representative != null and local and is_instance_valid(GameState.hud_controller):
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
					GameState.push_log("Applied field aid to %s (+20s). Build a Healing Shack ([B]) so they can recover!" % str(u.get("unit_name")), "warning")
				else:
					GameState.push_log("%s needs a constructed Healing Shack ([B]) to recover!" % str(u.get("unit_name")), "warning")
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

	if local and GameState.chieftain_inventory.recover(GameState, leader_unit):
		return
	if collect_pieces(p, false):
		if local:
			p._piece_hold = 0.0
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
			p._cancel_javelin_throw()
			p._harvest_cd = 0.45
			var ndir := (best_node as Node3D).global_position - leader_unit.global_position
			ndir.y = 0.0
			if ndir.length() > 0.1:
				leader_unit.look_at(leader_unit.global_position + ndir.normalized(), Vector3.UP)
			var nt: String = best_node.get_meta("node_type", "BERRY_BUSH")
			var action := "WORK_FORAGE" if nt in ["FIBER", "BERRY_BUSH"] else "PICK_UP_BUNDLE"
			leader_unit.play_attack_animation(action, 0.65)
			if is_first_person and fp_viewmodel != null:
				fp_viewmodel.trigger_action(action, 0.65)
			if PlayerGathering.is_hand_node(best_node):
				# Loose pickups go through the same authority as swings, so two claims on one pile pay once.
				collect_loose_pickup(p, best_node as Node3D)
				return
			if HARVEST_YIELD_TABLE.has(nt):
				var candidate: Dictionary = HARVEST_YIELD_TABLE[nt]
				var amount: float = float(candidate.amount) * daily_cycle_script.tired_yield(GameState)
				if not GameState.chieftain_inventory.can_receive_field(GameState, leader_unit, str(candidate.res), amount):
					GameState.push_log(GameState.chieftain_inventory.field_refusal_message(GameState, leader_unit, str(candidate.res), amount, "Pack full. Deposit supplies before gathering."), "warning")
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
				if not GameState.chieftain_inventory.receive_field(GameState, leader_unit, str(hy["res"]), float(hy["amount"]) * daily_cycle_script.tired_yield(GameState)):
					return
				var harvest_cue: String = "stone_mine" if (nt == "STONE" or nt == "FLINT") else "wood_chop"
				p._play_sfx_3d(harvest_cue, (best_node as Node3D).global_position, 0.08, -2.0)
				CombatVFX.spawn_damage_popup(leader_unit, str(hy["label"]), hy["col"], 0.95)
				GameState.push_log("%s %s." % [hy["verb"], hy["label"]], "info")
			p._notify_tutorial_progress()
			return

	# 3. Evening / Night Sleep at Sleeping Hut or Campfire bedroll (O14A)
	if local and daily_cycle_script != null:
		var evening_spot: Dictionary = daily_cycle_script.find_sleep_spot(GameState, leader_unit.global_position)
		if not evening_spot.is_empty():
			var sleep_err: String = daily_cycle_script.can_sleep_now(GameState)
			if sleep_err.is_empty():
				var ev_res: Dictionary = GameState.sleep_until_dawn()
				if bool(ev_res.get("ok", false)):
					p._play_ui_sfx("ui_click", 0.04)
			elif float(GameState.time_of_day) >= 17.0:
				GameState.push_log(sleep_err, "info")
			if sleep_err.is_empty():
				return
	var home := _home_target(p)
	if local and not home.is_empty():
		GameState.hud_controller.open_household_home(home.target)


## Presentation only: physical field mode is the already-authoritative Pack destination.
static func _pack_receipt_active(p)->bool:
	return ("--whole-day-pack-receipt-review" in OS.get_cmdline_user_args()) and p==GameState.player_controller and GameState.chieftain_inventory.field_mode(GameState,p.leader_unit) and is_instance_valid(GameState.hud_controller)

## Picks up a loose stick, stone or flint pile through GameState.harvest_player_node(). Only a granted yield counts
## toward the guide and the early solo-gathering XP.
static func collect_pieces(p, sweep: bool) -> bool:
	var taken := GameState.harvest_pieces.take(GameState, p.leader_unit, sweep)
	if taken.is_empty():
		return false
	var totals := {}
	for item in taken:
		totals[item.resource] = totals.get(item.resource, 0.0) + item.amount
		p._credit_solo_harvest()
	var labels := PackedStringArray()
	for key: String in totals:
		labels.append("+%s %s" % [String.num(totals[key], 1).trim_suffix(".0"), key.capitalize()])
	var label := " · ".join(labels)
	p.leader_unit.play_attack_animation("PICK_UP_BUNDLE", 0.58)
	if p.is_first_person and is_instance_valid(p._fp_viewmodel):
		p._fp_viewmodel.trigger_action("PICK_UP_BUNDLE", 0.58)
	if not _pack_receipt_active(p):CombatVFX.spawn_damage_popup(p.leader_unit, label, Color("f3d294"), 0.95)
	GameState.push_log("Collected %s." % label, "info")
	if _pack_receipt_active(p):GameState.hud_controller.note_pack_receipt(totals)
	p._notify_tutorial_progress()
	return true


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
	if not _pack_receipt_active(p):CombatVFX.spawn_damage_popup(leader_unit, label, data["color"], 0.95)
	GameState.push_log("%s %s from %s." % [str(data["verb"]), label, str(data["name"])], "info")
	if _pack_receipt_active(p):GameState.hud_controller.note_pack_receipt({str(result["resource"]):float(result["amount"])})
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
