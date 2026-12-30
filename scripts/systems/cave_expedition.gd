extends Node3D
## One grounded bone-cave pilot and its additive v5 expedition state.

const CaveArt = preload("res://scripts/entities/cave_art.gd")
const Data = preload("res://scripts/core/game_data.gd")
const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const WildlifeEntity = preload("res://scripts/entities/wildlife_entity.gd")
const FeralRecruitment = preload("res://scripts/core/feral_recruitment.gd")
const HumanUnitScript = preload("res://scripts/entities/human_unit.gd")
const Layout = preload("res://scripts/systems/hollow_jaw_layout.gd")
const CaveCommon = preload("res://scripts/systems/cave_interior_common.gd")
const Dressing = preload("res://scripts/systems/hollow_jaw_dressing.gd")
const ShrineBear = preload("res://scripts/systems/hollow_jaw_bear.gd")
const BossMechanics = preload("res://scripts/core/boss_mechanics.gd")
const Fauna = preload("res://scripts/systems/hollow_jaw_fauna.gd")
const PILOT_SITE_ID := "hollow_jaw_bone_cave"
const INTERIOR_ORIGIN := Layout.ORIGIN
const SAFE_INTERIOR_SPAWN := Layout.SPAWN
const STARTER_FUEL := 180.0
const REST_REFILL := 90.0
const EXIT_REACH := 3.0
const INTERACT_REACH := 2.6
const PROMPT_REACH := 15.0
const FUEL_RATE := 1.2
const FLOOD_STATE_ORDER := ["DRY", "DAMP", "PUDDLED", "FLOODED"]
const FLOOD_STATE_SECONDS := 52.0
const SHRINE_BOSS_ID := "cave_bear_alpha"
const SHRINE_FLINT_REWARD := 20


const CAVE_ACTOR_CATALOG := {
	"salamander": {"path": "res://assets/models/cave/wildlife/hollow_jaw_cave_salamander.glb", "type": "DEER", "name": "Blind Cave Salamander", "at": Vector3(-15.0, 0.08, -20.0), "health": 48.0, "aggro": false},
	"giant_bat": {"path": "res://assets/models/cave/wildlife/hollow_jaw_giant_bat.glb", "type": "WOLF", "name": "Giant Cave Bat", "at": Layout.BAT_PERCH, "health": 88.0, "aggro": true},
	"cave_lion_alpha": {"path": "res://assets/models/cave/wildlife/hollow_jaw_cave_lion.glb", "type": "SABERTOOTH", "name": "Cave Lion Alpha", "at": Vector3(-20.0, 0.08, -48.0), "health": 265.0, "aggro": true, "notice": 13.0,
		"reach": 2.15, "speed": 4.4, "damage": 16.0},
	"cave_hyena_den": {"path": "res://assets/models/cave/wildlife/hollow_jaw_cave_hyena.glb", "type": "WOLF", "name": "Den Hyena", "at": Vector3(0.0, 0.08, 12.0), "health": 220.0, "aggro": true,
		"reach": 1.85, "speed": 3.8, "damage": 12.0},
	"cave_bear_alpha": {"path": "res://assets/models/cave/wildlife/hollow_jaw_brown_bear.glb", "type": "CAVE_BEAR", "name": "Cave Bear Alpha",
		"at": Vector3(36.0, 0.038, -53.0), "health": 480.0, "aggro": true},
	"entrance_hyena": {"path": "res://assets/models/cave/wildlife/hollow_jaw_cave_hyena.glb", "type": "WOLF", "name": "Passage Hyena", "at": Vector3(2.0, 0.53, 33.0), "health": 65.0, "aggro": true,
		"reach": 1.65, "speed": 3.3, "damage": 7.0},
	"hall_hyena": {"path": "res://assets/models/cave/wildlife/hollow_jaw_cave_hyena.glb", "type": "WOLF", "name": "Bone Hall Hyena", "at": Vector3(-7.8, 0.08, 11.5), "health": 72.0, "aggro": true,
		"reach": 1.65, "speed": 3.6, "damage": 8.0},
	"flood_hyena": {"path": "res://assets/models/cave/wildlife/hollow_jaw_cave_hyena.glb", "type": "WOLF", "name": "Bank Hyena", "at": Vector3(-11.0, 0.08, -4.0), "health": 72.0, "aggro": true,
		"reach": 1.65, "speed": 3.4, "damage": 8.0},
	"alpha_hyena": {"path": "res://assets/models/cave/wildlife/hollow_jaw_cave_hyena.glb", "type": "WOLF", "name": "Den Scavenger", "at": Vector3(-15.5, 0.08, -45.0), "health": 78.0, "aggro": true,
		"reach": 1.65, "speed": 3.6, "damage": 8.0},
}
const AMBIENCE_FADE_RATE := 0.08
const AMBIENCE := {
	"deep": ["res://assets/audio/cave/cave_deep_rumble_loop.ogg", 0.15],
	"drips": ["res://assets/audio/cave/cave_drips_loop.ogg", 0.17],
	"river": ["res://assets/audio/cave/cave_underground_river_loop.ogg", 0.13],
}


var active := false
var occupant_slot := 1
var _guest_controller: Node


func _occupant_controller() -> Node:
	if occupant_slot == 1:
		return GameState.player_controller
	return _guest_controller if is_instance_valid(_guest_controller) else null
var initialized := false
var site_id := PILOT_SITE_ID
var arrival_position := Vector3.INF
var torch_fuel := STARTER_FUEL
var torch_lit := false
var prior_offhand_id := ""
var flint_claimed := false
var discovery_claimed := false
var shrine_claimed := false
var rest_used := false
var room_state := "DRY"
var room_cycle_elapsed := 0.0
var traversal_state := ""
var traversal_elapsed := 0.0
var _traversal_from := Vector3.ZERO
var _traversal_to := Vector3.ZERO
var defeated_encounters: Dictionary = {}
var recruited_cave_kin_ids: Dictionary = {}
var _cave_anim_clock := 0.0
var _player_cave_action := ""
var _player_cave_action_remaining := 0.0
var _interior: Node3D
var _prompt: Label3D
var _prompt_site: Node3D
var _hud_panel: PanelContainer
var _hud_label: Label
var _hud_icon: TextureRect
var _step_index := 0
var _ambient_players: Dictionary = {}
var _ambient_gain: Dictionary = {}
var _cave_sfx_rng := RandomNumberGenerator.new()
var _held_light: OmniLight3D
var _held_flame: MeshInstance3D
var _held_mount_id := 0


func _ready() -> void:
	_cave_sfx_rng.randomize()
	_build_hud()
	_build_ambient_players()
	set_process(true)
	set_physics_process(false)


func _exit_tree() -> void:
	_shutdown()


func _process(delta: float) -> void:
	if active:
		var leader: Node3D = GameState.commander(occupant_slot)
		if is_instance_valid(leader):
			var local := leader.global_position - INTERIOR_ORIGIN
			if local.y < -2.0 or local.y > 24.0 or Vector2(local.x, local.z).length() >= 90.0:
				exit(leader, _occupant_controller(), true)
		if active and not GameState.is_paused and GameState.game_active and not GameState.campaign_finished:
			_cave_anim_clock += delta
			_player_cave_action_remaining = maxf(0.0, _player_cave_action_remaining - delta)
			room_cycle_elapsed += delta
			if room_cycle_elapsed >= FLOOD_STATE_SECONDS:
				_advance_room_state(false)
			_process_traversal(delta)
	_update_prompt()
	_update_fuel(delta)
	_update_ambient(delta)
	_sync_torch_light()
	_dock_hud_badge()
	_update_hud()
	if active:
		_update_interior_prompts()
		if not GameState.is_paused and not GameState.campaign_finished:
			_sync_cave_kin_retreat()


func _shutdown() -> void:
	active = false
	_set_surface_mix_cave(false)
	for player: AudioStreamPlayer in _ambient_players.values():
		if is_instance_valid(player):
			player.stop()
			player.stream = null
	if is_instance_valid(_interior):
		remove_child(_interior)
		_interior.queue_free()
	_interior = null
	_clear_held_effects()
	_release_hud_badge()


func is_active() -> bool:
	return active


func is_hand_l_loaned(unit: Node = null) -> bool:
	if not active:
		return false
	var occupant := GameState.commander(occupant_slot)
	return is_instance_valid(occupant) and (unit == null or unit == occupant)


func map_focus() -> Vector3:
	return safe_exterior_arrival(site_id)


func is_cave_position(point: Vector3) -> bool:
	return _is_cave_space(point)


static func visual_path_for_actor(actor_id: String) -> String:
	if not CAVE_ACTOR_CATALOG.has(actor_id):
		return ""
	return CaveArt.fauna(str(CAVE_ACTOR_CATALOG[actor_id]["path"]))


func is_valid_saved_actor_position(point: Vector3) -> bool:
	return _is_valid_interior_position(point)


func actor_profile_for_id(actor_id: String) -> Dictionary:
	if not CAVE_ACTOR_CATALOG.has(actor_id):
		return {}
	return (CAVE_ACTOR_CATALOG[actor_id] as Dictionary).duplicate(true)


func on_wildlife_defeated(actor_id: String) -> void:
	if CAVE_ACTOR_CATALOG.has(actor_id):
		defeated_encounters[actor_id] = true
		if actor_id == SHRINE_BOSS_ID:
			_update_shortcut()
			_play_sfx("cave_rockfall_a", _local(Layout.SHORTCUT_GATE), 0.0, -6.0)
			GameState.push_log("A return passage opens behind the shrine.", "success")
		else:
			GameState.push_log("The cave encounter is over. Its harvest is now part of the campaign record.", "success")


func handle_leader_change(old_leader: Node3D, new_leader: Node3D, controller: Node) -> void:
	if not active or occupant_slot != 1 or old_leader == new_leader:
		return
	if is_instance_valid(old_leader):
		_set_torch_lit(false, old_leader, false)
		var outside := _safe_exterior_arrival(_pilot_cave())
		_teleport(old_leader, outside, controller if controller != null and controller.leader_unit == old_leader else null)
		_restore_loaned_offhand(old_leader, not bool(old_leader.get("is_dead")))
	active = false
	torch_lit = false
	_set_surface_mix_cave(false)
	_set_cave_actors_enabled(false)
	_unload_cave_kin()
	_retire_interior()
	_clear_held_effects()
	GameState.push_log("The cave torch and chamber were returned to the surface during succession.", "info")


func can_enter(leader: Node3D, controller: Node = null) -> bool:
	if GameState.shrines.regions.locked(PILOT_SITE_ID):
		return false
	if active or not GameState.game_active or GameState.is_paused or GameState.campaign_finished:
		return false
	if not is_instance_valid(leader) or GameState.actor_slot(leader) == 0 or leader.get("faction_id") != 0 \
			or leader.get("is_dead") == true or leader.get("is_wounded") == true \
			or leader.get("is_arena_combatant") == true or leader.has_method("is_out_of_commission") and leader.is_out_of_commission():
		return false
	if controller != null and (controller.is_mounted() or controller.is_airborne() or controller.is_build_mode \
			or controller.is_spectating_arena):
		return false
	if leader.get("_mounted") == true or leader.get("airborne") == true:
		return false
	if not leader is CharacterBody3D or not (leader as CharacterBody3D).is_on_floor():
		return false
	if not _world_position_is_safe(leader.global_position, true):
		return false
	var weapon_id := str(leader.get_equipped_weapon_id()) if leader.has_method("get_equipped_weapon_id") else str(leader.get("equipped_weapon_id"))
	return not bool(Data.WEAPON_DEFS.get(weapon_id, {}).get("uses_both_hands", false))


func get_outside_interact_target(leader: Node3D, controller: Node) -> Dictionary:
	if not _has_pilot_cave() or not is_instance_valid(leader):
		return {}
	var cave := _pilot_cave()
	if cave == null or leader.global_position.distance_squared_to(cave.global_position + Vector3(0.0, 0.0, 4.0)) > 5.5 * 5.5:
		return {}
	var gated: bool = GameState.shrines.regions.locked(PILOT_SITE_ID)
	if not gated and not can_enter(leader, controller):
		return {}
	return {
		"id": "outside:hollow_jaw",
		"target": cave,
		"position": cave.to_global(Vector3(0.0, 2.6, 4.6)),
		"verb": "Locked" if gated else "Enter",
		"label": "Hollow Jaw",
		"kind": "hollow_jaw_entry",
	}


func get_active_interact_target(leader: Node3D, _controller: Node) -> Dictionary:
	if not is_instance_valid(leader) or not is_hand_l_loaned(leader):
		return {}
	if not traversal_state.is_empty():
		return {"id": "hj:cancel", "target": null, "position": leader.global_position + Vector3.UP * 2.1, "verb": "Cancel", "label": "Squeeze", "kind": "hollow_jaw_cancel"}
	var local := leader.global_position - INTERIOR_ORIGIN
	if local.distance_to(Layout.EXIT) <= EXIT_REACH:
		return {"id": "hj:exit", "target": null, "position": INTERIOR_ORIGIN + Layout.EXIT + Vector3.UP * 2.2, "verb": "Exit", "label": "Return to Splitstone", "kind": "hollow_jaw_exit"}
	if local.distance_to(Layout.SHORTCUT) <= EXIT_REACH and defeated_encounters.has(SHRINE_BOSS_ID):
		return {"id": "hj:shortcut", "target": null, "position": INTERIOR_ORIGIN + Layout.SHORTCUT + Vector3.UP * 2.3, "verb": "Exit", "label": "Return Passage", "kind": "hollow_jaw_exit"}
	if local.distance_to(Layout.SHRINE) <= INTERACT_REACH:
		return {"id": "hj:shrine", "target": null, "position": INTERIOR_ORIGIN + Layout.SHRINE + Vector3.UP * 3.0, "verb": "Claim" if not shrine_claimed else "Inspect", "label": "Painted Shrine", "kind": "hollow_jaw_shrine"}
	if local.distance_to(Layout.FLOOD_TABLE) <= INTERACT_REACH:
		return {"id": "hj:flood", "target": null, "position": INTERIOR_ORIGIN + Layout.FLOOD_TABLE + Vector3.UP * 1.8, "verb": "Inspect", "label": "Flood Table", "kind": "hollow_jaw_flood"}
	if local.distance_to(Layout.EMBERS) <= INTERACT_REACH:
		return {"id": "hj:embers", "target": null, "position": INTERIOR_ORIGIN + Layout.EMBERS + Vector3.UP * 1.9, "verb": "Rest", "label": "Ember Pit", "kind": "hollow_jaw_embers"}
	if local.distance_to(Layout.FLINT) <= INTERACT_REACH and not flint_claimed:
		return {"id": "hj:flint", "target": null, "position": INTERIOR_ORIGIN + Layout.FLINT + Vector3.UP * 1.6, "verb": "Gather", "label": "Flint Cache", "kind": "hollow_jaw_flint"}
	if local.distance_to(Layout.SQUEEZE_NEAR) <= 1.25:
		return {"id": "hj:squeeze_near", "target": null, "position": INTERIOR_ORIGIN + Layout.SQUEEZE_NEAR + Vector3.UP * 1.9, "verb": "Squeeze", "label": "Narrow Squeeze", "kind": "hollow_jaw_squeeze"}
	if local.distance_to(Layout.SQUEEZE_FAR) <= 1.25:
		return {"id": "hj:squeeze_far", "target": null, "position": INTERIOR_ORIGIN + Layout.SQUEEZE_FAR + Vector3(0.0, 1.75, -0.5), "verb": "Squeeze", "label": "Narrow Squeeze", "kind": "hollow_jaw_squeeze"}
	var lore := _nearest_lore(leader.global_position)
	if not lore.is_empty():
		return {"id": "hj:lore", "target": null, "position": leader.global_position + Vector3.UP * 2.0, "verb": "Inspect", "label": "Cave Painting", "kind": "hollow_jaw_lore"}
	var adult := _nearby_dweller(leader)
	if adult != null:
		return {"id": "hj:" + str(adult.cave_kin_id), "target": adult, "position": adult.global_position + Vector3.UP * 2.0, "verb": "Offer food", "label": adult.unit_name, "kind": "hollow_jaw_kin"}
	return {}


func get_overlay_prompts(_leader_pos: Vector3) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not active or not is_instance_valid(_interior):
		return out
	var unlocked := defeated_encounters.has(SHRINE_BOSS_ID)
	var crouch_key := Preferences.keybind_text("crouch")
	out.append({"id": "hj:exit_lbl", "interact_id": "hj:exit", "position": INTERIOR_ORIGIN + Layout.EXIT + Vector3.UP * 2.0, "title": "Return to Splitstone", "subtitle": "", "tier": "landmark", "color": Color("f1ddbf"), "max_dist": 14.0, "interactable": true, "approach_dist": EXIT_REACH + 4.5})
	out.append({"id": "hj:embers_lbl", "interact_id": "hj:embers", "position": INTERIOR_ORIGIN + Layout.EMBERS + Vector3.UP * 1.85, "title": "Ember Pit", "subtitle": "Relight torch · Rest", "tier": "landmark", "color": Color(1.0, 0.85, 0.55), "max_dist": 12.0, "interactable": true, "approach_dist": INTERACT_REACH + 4.5})
	out.append({"id": "hj:flint_lbl", "interact_id": "hj:flint", "position": INTERIOR_ORIGIN + Layout.FLINT + Vector3.UP * 1.45, "title": "Flint Seam" if flint_claimed else "Flint Cache", "subtitle": "Worked" if flint_claimed else "", "tier": "landmark", "color": Color("f1ddbf"), "max_dist": 10.0, "interactable": not flint_claimed, "approach_dist": INTERACT_REACH + 4.0})
	out.append({"id": "hj:flood_lbl", "interact_id": "hj:flood", "position": INTERIOR_ORIGIN + Layout.FLOOD_TABLE + Vector3.UP * 1.6, "title": "Flood Table", "subtitle": room_state.capitalize(), "tier": "landmark", "color": Color("9fd6cf"), "max_dist": 11.0, "interactable": true, "approach_dist": INTERACT_REACH + 4.0})
	var ford_sub := "Flooded" if room_state == "FLOODED" else "Passable"
	out.append({"id": "hj:ford_s", "position": INTERIOR_ORIGIN + Layout.FORD_SOUTH + Vector3.UP * 2.45, "title": "Low Ford", "subtitle": ford_sub, "tier": "landmark", "color": Color("f1ddbf"), "max_dist": 12.0, "interactable": false})
	out.append({"id": "hj:ford_n", "position": INTERIOR_ORIGIN + Layout.FORD_NORTH + Vector3.UP * 2.4, "title": "Low Ford", "subtitle": ford_sub, "tier": "landmark", "color": Color("f1ddbf"), "max_dist": 11.0, "interactable": false})
	out.append({"id": "hj:shelf_s", "position": INTERIOR_ORIGIN + Layout.SHELF_SOUTH + Vector3.UP * 2.65, "title": "Raised Shelf", "subtitle": "", "tier": "landmark", "color": Color("f1ddbf"), "max_dist": 12.0, "interactable": false})
	out.append({"id": "hj:shelf_n", "position": INTERIOR_ORIGIN + Layout.SHELF_NORTH + Vector3.UP * 2.65, "title": "Raised Shelf", "subtitle": "", "tier": "landmark", "color": Color("f1ddbf"), "max_dist": 11.0, "interactable": false})
	out.append({"id": "hj:squeeze_n", "interact_id": "hj:squeeze_near", "position": INTERIOR_ORIGIN + Layout.SQUEEZE_NEAR + Vector3.UP * 1.95, "title": "Narrow Squeeze", "subtitle": "[%s] Crouch" % crouch_key, "tier": "landmark", "color": Color("f1ddbf"), "max_dist": 9.0, "interactable": true, "approach_dist": 5.0})
	out.append({"id": "hj:squeeze_f", "interact_id": "hj:squeeze_far", "position": INTERIOR_ORIGIN + Layout.SQUEEZE_FAR + Vector3(0.0, 1.75, -0.5), "title": "Narrow Squeeze", "subtitle": "[%s] Crouch" % crouch_key, "tier": "landmark", "color": Color("f1ddbf"), "max_dist": 8.0, "interactable": true, "approach_dist": 5.0})
	out.append({"id": "hj:alcove", "position": INTERIOR_ORIGIN + Vector3(33.5, 2.45, 11.3), "title": "Deep Dweller Hearth", "subtitle": "", "tier": "landmark", "color": Color("f1ddbf"), "max_dist": 10.0, "interactable": false})
	out.append({"id": "hj:shrine_lbl", "interact_id": "hj:shrine", "position": INTERIOR_ORIGIN + Layout.SHRINE + Vector3.UP * 3.4, "title": "Painted Shrine", "subtitle": "Offering collected" if shrine_claimed else ("Offering ready" if unlocked else "Guarded"), "tier": "boss", "color": Color(1.0, 0.93, 0.48), "max_dist": 18.0, "interactable": not shrine_claimed, "approach_dist": INTERACT_REACH + 5.0})
	out.append({"id": "hj:shortcut_lbl", "interact_id": "hj:shortcut", "position": INTERIOR_ORIGIN + (Layout.SHORTCUT if unlocked else Layout.SHORTCUT_GATE) + Vector3.UP * 2.2, "title": "Return Passage", "subtitle": "Open" if unlocked else "Sealed", "tier": "landmark", "color": Color("b6dbbf") if unlocked else Color("e1b598"), "max_dist": 14.0, "interactable": unlocked, "approach_dist": EXIT_REACH + 4.5})
	# Cave wildlife bosses (e.g. Shrine Guardian)
	if GameState.wildlife_container != null:
		for w_node: Node in GameState.wildlife_container.get_children():
			var w := w_node as Node3D
			if not is_instance_valid(w) or not w.visible or w.get("is_dead") == true:
				continue
			if str(w.get("cave_actor_id")).is_empty():
				continue
			var is_boss: bool = w.get("is_boss") == true
			out.append({
				"boss_actor": w if is_boss else null,
				"id": "hj:fauna:%d" % w.get_instance_id(),
				"position": w.global_position + Vector3.UP * (2.9 if is_boss else 1.7),
				"title": str(w.get("animal_name")),
				"subtitle": "Guardian" if is_boss else "",
				"tier": "boss" if is_boss else "regular",
				"color": Color(0.96, 0.56, 0.42) if is_boss else Color("f1ddbf"),
				"max_dist": 24.0 if is_boss else 9.0,
				"interactable": false,
			})
	return out


func try_interact_outside(leader: Node3D, controller: Node) -> bool:
	if not _has_pilot_cave() or not is_instance_valid(leader):
		return false
	var cave := _pilot_cave()
	if cave == null or leader.global_position.distance_squared_to(cave.global_position + Vector3(0.0, 0.0, 4.0)) > 5.5 * 5.5:
		return false
	if not can_enter(leader, controller):
		GameState.push_log(_entry_refusal(leader, controller), "warning")
		return true
	return _enter(leader, controller, cave)


func interact(leader: Node3D, controller: Node) -> bool:
	if not is_instance_valid(leader) or not is_hand_l_loaned(leader):
		return false
	if not traversal_state.is_empty():
		_cancel_traversal(leader)
		return true
	var local := leader.global_position - INTERIOR_ORIGIN
	if local.distance_to(Layout.EXIT) <= EXIT_REACH:
		return exit(leader, controller)
	if local.distance_to(Layout.SHORTCUT) <= EXIT_REACH and defeated_encounters.has(SHRINE_BOSS_ID):
		return exit(leader, controller)
	if local.distance_to(Layout.SHORTCUT_GATE) <= EXIT_REACH and not defeated_encounters.has(SHRINE_BOSS_ID):
		GameState.push_log("The shrine guardian holds the return passage closed.", "info")
		return true
	if local.distance_to(Layout.SHRINE) <= INTERACT_REACH:
		return _claim_shrine(leader)
	if local.distance_to(Layout.FLOOD_TABLE) <= INTERACT_REACH:
		_advance_room_state(true)
		return true
	if local.distance_to(Layout.EMBERS) <= INTERACT_REACH:
		return _use_rest_light(leader)
	if local.distance_to(Layout.FLINT) <= INTERACT_REACH:
		return _collect_flint(leader)
	var near_squeeze := local.distance_to(Layout.SQUEEZE_NEAR) <= 1.25
	var far_squeeze := local.distance_to(Layout.SQUEEZE_FAR) <= 1.25
	if near_squeeze or far_squeeze:
		return _begin_squeeze(leader, near_squeeze)
	var lore := _nearest_lore(leader.global_position)
	if not lore.is_empty():
		return _discover_lore(lore)
	if _interact_deep_dweller(leader):
		return true
	GameState.push_log("Follow the pale glow-worms back to the entrance.", "info")
	return true


func toggle_torch(leader: Node3D) -> bool:
	if not is_instance_valid(leader) or not is_hand_l_loaned(leader):
		return false
	if str(leader.get("equipped_offhand_id")) != "TORCH":
		GameState.push_log("Equip the torch in Hand.L to carry its light.", "warning")
		return true
	if torch_fuel <= 0.0:
		GameState.push_log("The torch has no resin left. Find the ember pit or return outside.", "warning")
		return true
	_set_torch_lit(not torch_lit, leader, true)
	return true


func play_footstep(at: Vector3, crouched: bool = false) -> void:
	var cue := "cave_footstep_stone_echo_b" if (_step_index & 1) == 0 else "cave_footstep_stone_echo_c"
	_step_index += 1
	_play_sfx(cue, at, 0.06, -24.0 if crouched else -19.0)


func rock_hit(from: Vector3, to: Vector3) -> Dictionary:
	return CaveCommon.rock_hit(self, from, to, Layout.ROCK_LAYER)


func ground_aim_point(origin: Vector3, direction: Vector3) -> Vector3:
	return CaveCommon.ground_aim_point(self, origin, direction, Layout.ROCK_LAYER)


func serialize() -> Dictionary:
	if not initialized and not active and not flint_claimed and not discovery_claimed and not rest_used:
		return {}
	return {
		"active": active,
		"site_id": site_id,
		"arrival_position": CampaignSave.pack_position(arrival_position) if arrival_position.is_finite() else [],
		"torch_fuel": snappedf(clampf(torch_fuel, 0.0, STARTER_FUEL), 0.01),
		"torch_lit": torch_lit,
		"prior_offhand_id": prior_offhand_id,
		"flint_claimed": flint_claimed,
		"discovery_claimed": discovery_claimed,
		"shrine_claimed": shrine_claimed,
		"rest_used": rest_used,
		"room_state": room_state,
		"room_cycle_elapsed": snappedf(maxf(0.0, room_cycle_elapsed), 0.01),
		"defeated_encounters": _defeated_actor_ids(),
		"recruited_cave_kin_ids": _recruited_cave_kin_ids(),
	}


func restore_from_save(saved: Dictionary, leader: Node3D, controller: Node) -> void:
	occupant_slot = 1
	_guest_controller = null
	if saved.is_empty():
		if is_instance_valid(leader) and _is_cave_space(leader.global_position):
			_restore_safe_exterior({}, leader, controller)
		else:
			reset()
		return
	initialized = true
	site_id = str(saved.get("site_id", PILOT_SITE_ID))
	var raw_arrival: Variant = saved.get("arrival_position", [])
	arrival_position = raw_arrival if raw_arrival is Vector3 else _unpack_position(raw_arrival)
	torch_fuel = clampf(float(saved.get("torch_fuel", STARTER_FUEL)), 0.0, STARTER_FUEL)
	torch_lit = saved.get("torch_lit") == true and torch_fuel > 0.0
	prior_offhand_id = str(saved.get("prior_offhand_id", ""))
	flint_claimed = saved.get("flint_claimed") == true
	discovery_claimed = saved.get("discovery_claimed") == true
	shrine_claimed = saved.get("shrine_claimed") == true
	rest_used = saved.get("rest_used") == true
	room_state = str(saved.get("room_state", "DRY")) if str(saved.get("room_state", "DRY")) in FLOOD_STATE_ORDER else "DRY"
	room_cycle_elapsed = maxf(0.0, float(saved.get("room_cycle_elapsed", 0.0)))
	defeated_encounters.clear()
	for raw_id in saved.get("defeated_encounters", []):
		var actor_id := str(raw_id)
		if CAVE_ACTOR_CATALOG.has(actor_id):
			defeated_encounters[actor_id] = true
	recruited_cave_kin_ids.clear()
	for raw_id in saved.get("recruited_cave_kin_ids", []):
		var kin_id := str(raw_id)
		if kin_id in ["deeproot_listener", "gloomcap_tender"]:
			recruited_cave_kin_ids[kin_id] = true
	if saved.get("active") != true:
		active = false
		torch_lit = false
		_set_surface_mix_cave(false)
		if is_instance_valid(leader) and _is_cave_space(leader.global_position):
			_restore_safe_exterior(saved, leader, controller)
		else:
			prior_offhand_id = ""
		return
	var cave := _pilot_cave()
	if site_id != PILOT_SITE_ID or cave == null or not is_instance_valid(leader):
		_restore_safe_exterior(saved, leader, controller)
		return
	var weapon_id := str(leader.get_equipped_weapon_id()) if leader.has_method("get_equipped_weapon_id") else str(leader.get("equipped_weapon_id"))
	if bool(Data.WEAPON_DEFS.get(weapon_id, {}).get("uses_both_hands", false)) \
			or controller != null and controller.is_mounted():
		_restore_safe_exterior(saved, leader, controller)
		return
	arrival_position = _resnap_safe_arrival(arrival_position, cave)
	_build_interior()
	active = true
	_set_surface_mix_cave(occupant_slot == 1)
	_ensure_cave_actors()
	_set_cave_actors_enabled(true)
	_ensure_cave_kin()
	if str(leader.get("equipped_offhand_id")) != "TORCH":
		leader.equipped_offhand_id = "TORCH"
		leader.equip_loadout("__KEEP__", "__KEEP__", {"equipped_offhand_id": "TORCH"})
	var spawn := _safe_interior_position(leader.global_position) if _is_valid_interior_position(leader.global_position) else INTERIOR_ORIGIN + SAFE_INTERIOR_SPAWN
	_teleport(leader, spawn, controller)
	_set_torch_lit(torch_lit, leader, false)


func reset() -> void:
	occupant_slot = 1
	_guest_controller = null
	_set_cave_actors_enabled(false)
	_unload_cave_kin()
	active = false
	initialized = false
	site_id = PILOT_SITE_ID
	arrival_position = Vector3.INF
	torch_fuel = STARTER_FUEL
	torch_lit = false
	prior_offhand_id = ""
	flint_claimed = false
	discovery_claimed = false
	shrine_claimed = false
	rest_used = false
	room_state = "DRY"
	room_cycle_elapsed = 0.0
	traversal_state = ""
	traversal_elapsed = 0.0
	defeated_encounters.clear()
	recruited_cave_kin_ids.clear()
	_step_index = 0
	_set_surface_mix_cave(false)
	_retire_interior()
	_clear_held_effects()
	_update_hud()


func safe_exterior_arrival(site: String = PILOT_SITE_ID) -> Vector3:
	var layout: RefCounted = GameState.valley_layout
	var source: Dictionary = layout.source.item_by_id(layout.source.landmarks, site)
	if source.is_empty() or source.get("kind") != "cave":
		source = layout.source.item_by_id(layout.source.landmarks, PILOT_SITE_ID)
	if source.is_empty():
		return layout.camp_position(0)
	var center: Vector3 = layout.at(source["at"])
	return _find_safe_world_position(center + Vector3(0.0, 0.0, 5.4))


func _enter(leader: Node3D, controller: Node, cave: Node3D) -> bool:
	if active or GameState.actor_slot(leader) == 0 or GameState.shrines.regions.locked(PILOT_SITE_ID):
		return false
	occupant_slot = GameState.actor_slot(leader)
	_guest_controller = controller if occupant_slot == 2 else null
	initialized = true
	site_id = PILOT_SITE_ID
	arrival_position = _safe_exterior_arrival(cave)
	prior_offhand_id = str(leader.get("equipped_offhand_id"))
	leader.equipped_offhand_id = "TORCH"
	leader.equip_loadout("__KEEP__", "__KEEP__", {"equipped_offhand_id": "TORCH"})
	leader.is_crouching = false
	_build_interior()
	active = true
	_set_surface_mix_cave(occupant_slot == 1)
	_ensure_cave_actors()
	_set_cave_actors_enabled(true)
	_ensure_cave_kin()
	_teleport(leader, _local(SAFE_INTERIOR_SPAWN), controller)
	_set_torch_lit(true, leader, true)
	GameState.push_log("Hollow Jaw Bone Cave · The torch will burn for about three in-game hours. Follow the pale worm trail home.", "info")
	return true


func exit(leader: Node3D, controller: Node, use_saved_arrival: bool = true) -> bool:
	if not is_instance_valid(leader) or not is_hand_l_loaned(leader):
		return false
	_set_torch_lit(false, leader, false)
	var outside := _resnap_safe_arrival(arrival_position, _pilot_cave()) if use_saved_arrival else _safe_exterior_arrival(_pilot_cave())
	active = false
	_set_surface_mix_cave(false)
	_set_cave_actors_enabled(false)
	_unload_cave_kin()
	_teleport(leader, outside, controller)
	_restore_loaned_offhand(leader, not bool(leader.get("is_dead")))
	_retire_interior()
	_clear_held_effects()
	GameState.push_log("You return to the canyon with the cave entrance still behind you.", "success")
	return true


func _restore_safe_exterior(saved: Dictionary, leader: Node3D, controller: Node) -> void:
	active = false
	torch_lit = false
	_set_surface_mix_cave(false)
	_set_cave_actors_enabled(false)
	_unload_cave_kin()
	var outside := _resnap_safe_arrival(arrival_position, _pilot_cave())
	if is_instance_valid(leader):
		_teleport(leader, outside, controller)
		prior_offhand_id = str(saved.get("prior_offhand_id", prior_offhand_id))
		_restore_loaned_offhand(leader, not bool(leader.get("is_dead")))
	else:
		prior_offhand_id = ""
	_retire_interior()
	_clear_held_effects()
	GameState.push_log("The saved cave chamber has been retired. You were returned to the safe entrance.", "warning")


func _teleport(leader: Node3D, at: Vector3, controller: Node) -> void:
	CaveCommon.teleport(leader, at, controller)


func _update_fuel(delta: float) -> void:
	if not active or not torch_lit or GameState.is_paused or GameState.campaign_finished or not GameState.game_active:
		return
	torch_fuel = maxf(0.0, torch_fuel - delta * FUEL_RATE)
	if torch_fuel <= 0.0:
		var leader: Node3D = GameState.commander(occupant_slot)
		_set_torch_lit(false, leader, true)
		_play_sfx("cave_torch_die_b", leader.global_position if is_instance_valid(leader) else INTERIOR_ORIGIN)
		GameState.push_log("The pine resin gives out. The pale glow-worms still lead back to the entrance.", "warning")


func _set_torch_lit(value: bool, leader: Node3D, play_sound: bool) -> void:
	var next := value and torch_fuel > 0.0
	var changed := next != torch_lit
	torch_lit = next
	if is_instance_valid(_held_light):
		_held_light.visible = torch_lit
	if is_instance_valid(_held_flame):
		_held_flame.visible = torch_lit
	if is_instance_valid(_occupant_controller()) and _occupant_controller()._fp_viewmodel != null:
		_occupant_controller()._fp_viewmodel.set_torch_lit(torch_lit)
	if changed and play_sound and is_instance_valid(leader):
		_play_cave_movement_clip("Torch_Light" if torch_lit else "Torch_Out")
		_play_sfx("cave_torch_ignite_a" if torch_lit else "cave_torch_gutter_a", leader.global_position)


func _sync_torch_light() -> void:
	if not active:
		_clear_held_effects()
		return
	var leader: Node3D = GameState.commander(occupant_slot)
	if not is_instance_valid(leader) or str(leader.get("equipped_offhand_id")) != "TORCH":
		if torch_lit:
			_set_torch_lit(false, leader, true)
		return
	var rig: Node3D = leader.get("_skinned_trial")
	if rig == null:
		return
	var skeleton: Skeleton3D = rig.get("_skeleton")
	var mount := skeleton.get_node_or_null("Offhand") as BoneAttachment3D if skeleton != null else null
	if mount == null or mount.get_child_count() == 0:
		return
	var torch := mount.get_child(0) as Node3D
	var grip := torch.get_node_or_null("Grip") as Marker3D
	var tip := torch.get_node_or_null("FlameTip") as Marker3D
	if grip == null or tip == null:
		return
	var hand_location := mount.to_global(Vector3(0.0, 0.035, 0.0))
	var upright := leader.global_basis.orthonormalized() * Basis.from_euler(Vector3(-0.14, 0.0, 0.14))
	torch.global_transform = Transform3D(upright, hand_location - upright * grip.position)
	var mount_id := mount.get_instance_id()
	if _held_mount_id == mount_id and is_instance_valid(_held_light):
		_held_light.visible = torch_lit and not leader.is_first_person_hidden()
		return
	_clear_held_effects()
	_held_mount_id = mount_id
	_held_light = OmniLight3D.new()
	_held_light.name = "CaveTorchLight"
	_held_light.light_color = Color("f1a45b")
	_held_light.light_energy = 1.75
	_held_light.omni_range = 9.5
	_held_light.shadow_enabled = false
	_held_light.visible = torch_lit and not leader.is_first_person_hidden()
	tip.add_child(_held_light)
	_held_flame = torch.find_child("torch_bone_handle_flame", true, false) as MeshInstance3D
	if is_instance_valid(_held_flame):
		_held_flame.visible = torch_lit


func _clear_held_effects() -> void:
	if is_instance_valid(_held_light):
		_held_light.get_parent().remove_child(_held_light)
		_held_light.queue_free()
	if is_instance_valid(_held_flame):
		_held_flame.hide()
	_held_mount_id = 0
	_held_light = null
	_held_flame = null


func _use_rest_light(leader: Node3D) -> bool:
	if str(leader.get("equipped_offhand_id")) != "TORCH":
		leader.equipped_offhand_id = "TORCH"
		leader.equip_loadout("__KEEP__", "__KEEP__", {"equipped_offhand_id": "TORCH"})
	if not rest_used:
		torch_fuel = minf(STARTER_FUEL, torch_fuel + REST_REFILL)
		rest_used = true
	if torch_fuel > 0.0:
		_set_torch_lit(true, leader, true)
		GameState.push_log("The ember pit kindles your torch and lends a little pine resin.", "success")
	else:
		GameState.push_log("The ember pit is cold. The glow-worm trail still points home.", "warning")
	return true


func _collect_flint(leader: Node3D = null) -> bool:
	if flint_claimed:
		GameState.push_log("The flint seam has already been worked clean.", "info")
		return true
	flint_claimed = true
	GameState.chieftain_inventory.receive(GameState, leader, "flint", 8.0)
	GameState.push_log("Knapped +8 Flint from the cave seam.", "success")
	_play_sfx("stone_mine", _local(Layout.FLINT))
	return true


func _discover_lore(lore: Dictionary) -> bool:
	if not discovery_claimed:
		discovery_claimed = true
		var text := str(lore.get("text", "Read a story carved into Hollow Jaw Cave."))
		GameState.world_history.record(GameState.day_count, "cave_discovery", text)
		GameState.push_log("Chronicle added · " + text, "success")
	else:
		GameState.push_log(str(lore.get("text", "The cave wall is worn smooth.")), "info")
	return true


func _claim_shrine(leader: Node3D = null) -> bool:
	if not defeated_encounters.has(SHRINE_BOSS_ID):
		GameState.push_log("Defeat the shrine guardian to approach the offering.", "info")
	elif not shrine_claimed:
		shrine_claimed = true
		GameState.shrines.regions.advance(GameState)
		GameState.chieftain_inventory.receive(GameState, leader, "flint", SHRINE_FLINT_REWARD)
		var entry := "At the painted shrine, the chieftain defeated Hollow Jaw's guardian and found a hidden way home."
		GameState.world_history.record(GameState.day_count, "cave_shrine", entry)
		GameState.push_log("Shrine offering · +%d Flint · Chronicle added" % SHRINE_FLINT_REWARD, "success")
		_update_shortcut()
	else:
		GameState.push_log("The shrine offering has already been collected.", "info")
	return true


func _nearest_lore(at: Vector3) -> Dictionary:
	var best := INTERACT_REACH
	var selected := {}
	for row: Array in Dressing.MURALS:
		var distance := at.distance_to(_local(row[5]))
		if distance <= best:
			best = distance
			selected = {"text": row[6]}
	return selected


func _entry_refusal(leader: Node3D, controller: Node) -> String:
	if GameState.shrines.regions.locked(PILOT_SITE_ID):
		return GameState.shrines.regions.refusal()
	if controller != null and controller.is_mounted(): return "Dismount before entering the bone cave."
	if controller != null and controller.is_airborne(): return "Land before entering the bone cave."
	if leader.get("is_wounded") == true or leader.has_method("is_out_of_commission") and leader.is_out_of_commission():
		return "Your chieftain needs to recover before entering the bone cave."
	if leader.get("is_arena_combatant") == true or (controller != null and controller.is_spectating_arena):
		return "Finish the Arena bout before entering the bone cave."
	var weapon_id := str(leader.get_equipped_weapon_id()) if leader.has_method("get_equipped_weapon_id") else str(leader.get("equipped_weapon_id"))
	if bool(Data.WEAPON_DEFS.get(weapon_id, {}).get("uses_both_hands", false)):
		return "Free Hand.L by equipping a one-handed weapon before entering."
	return "The cave is closed while the campaign is paused or the chieftain is unavailable."


func _valid_arrival(point: Vector3, cave: Node3D) -> bool:
	return point.is_finite() and _position_is_safe(point) and is_instance_valid(cave) \
		and Vector2(point.x - cave.global_position.x, point.z - cave.global_position.z).length() <= 24.0


func _position_is_safe(point: Vector3) -> bool:
	return _world_position_is_safe(point, false)


func _safe_exterior_arrival(cave: Node3D) -> Vector3:
	if is_instance_valid(cave):
		return _find_safe_world_position(cave.global_position + Vector3(0.0, 0.0, 5.4))
	return safe_exterior_arrival(PILOT_SITE_ID)


func _find_safe_world_position(origin: Vector3) -> Vector3:
	return CaveCommon.find_safe_world_position(origin, true)


func _world_position_is_safe(point: Vector3, require_ground_contact: bool) -> bool:
	return CaveCommon.world_position_is_safe(point, require_ground_contact)


func _resnap_safe_arrival(point: Vector3, cave: Node3D) -> Vector3:
	if is_instance_valid(cave) and point.is_finite() \
			and Vector2(point.x - cave.global_position.x, point.z - cave.global_position.z).length() <= 24.0:
		var nav: RefCounted = GameState.get_overhaul_navigation()
		if nav != null:
			var grounded: Vector3 = nav.ground(point)
			if _world_position_is_safe(grounded, false):
				return grounded
	return _safe_exterior_arrival(cave)


func _unpack_position(value: Variant) -> Vector3:
	if value is Array and (value as Array).size() == 3:
		var values: Array = value
		for coordinate in values:
			if (typeof(coordinate) != TYPE_FLOAT and typeof(coordinate) != TYPE_INT) or not is_finite(float(coordinate)):
				return Vector3.INF
		return Vector3(float(values[0]), float(values[1]), float(values[2]))
	return Vector3.INF


func is_legacy_cave_position(point: Vector3) -> bool:
	var local := point - Layout.PILOT_ORIGIN
	return point.is_finite() and Vector2(local.x, local.z).length_squared() < 1600.0


func _is_cave_space(point: Vector3) -> bool:
	var local := point - INTERIOR_ORIGIN
	return point.is_finite() and (Vector2(local.x, local.z).length_squared() < 8100.0 or is_legacy_cave_position(point))


func _is_valid_interior_position(point: Vector3) -> bool:
	if not point.is_finite():
		return false
	var local := point - INTERIOR_ORIGIN
	if local.y < -0.18 or local.y > 17.5 or absf(local.x) > 60.0 or absf(local.z) > 70.0:
		return false
	return not Layout.sector_at(Vector2(local.x, local.z)).is_empty()


func _safe_interior_position(point: Vector3) -> Vector3:
	if not _is_valid_interior_position(point):
		return _local(SAFE_INTERIOR_SPAWN)
	var local := point - INTERIOR_ORIGIN
	var xz := Vector2(local.x, local.z)
	if Layout.sector_at(xz) == "Squeeze":
		return _local(Layout.SQUEEZE_NEAR if local.z > -17.0 else Layout.SQUEEZE_FAR)
	if room_state == "FLOODED" and _overlaps_flood_gate(local):
		return _local(_ford_safe_bank(local))
	local.y = Layout.floor_y(xz) + 0.04
	return _local(local)


func _overlaps_flood_gate(local: Vector3) -> bool:
	return absf(local.x - Layout.FORD_X) <= 2.05 and absf(local.z - Layout.FORD_BARRIER_Z) <= 1.0


func _ford_safe_bank(local: Vector3) -> Vector3:
	return Layout.FORD_NORTH if local.z < Layout.FORD_BARRIER_Z else Layout.FORD_SOUTH


func movement_multiplier(point: Vector3) -> float:
	var local := point - INTERIOR_ORIGIN
	if room_state in ["PUDDLED", "FLOODED"] and absf(local.x - Layout.FORD_X) <= 2.1 and local.z < -21.0 and local.z > -31.0:
		return 0.68
	return 1.0


func _restore_loaned_offhand(leader: Node3D, animate: bool) -> void:
	if not is_instance_valid(leader):
		prior_offhand_id = ""
		return
	var old_slot := prior_offhand_id if Data.OFFHAND_DEFS.has(prior_offhand_id) else ""
	leader.equipped_offhand_id = old_slot
	if animate and leader.has_method("equip_loadout"):
		leader.equip_loadout("__KEEP__", "__KEEP__", {"equipped_offhand_id": old_slot})
	prior_offhand_id = ""


func _retire_interior() -> void:
	_player_cave_action = ""
	_player_cave_action_remaining = 0.0
	traversal_state = ""
	traversal_elapsed = 0.0
	if is_instance_valid(_interior):
		remove_child(_interior)
		_interior.queue_free()
	_interior = null


func _build_interior() -> void:
	if is_instance_valid(_interior):
		return
	_interior = Node3D.new()
	_interior.name = "HollowJawInterior"
	_interior.position = INTERIOR_ORIGIN
	add_child(_interior)
	Layout.build(_interior)
	Dressing.build(self, _interior)
	_add_shrine_dressing()
	_add_shrine_sample()
	_add_imported_dressing()
	_add_cave_site("FlintSeam", "cave_flint_vein", Layout.FLINT, 0.85)
	_add_cave_site("OchreSeam", "cave_ochre_vein", Vector3(46.0, 0.0, -61.5), 0.85)
	_add_glow_markers()
	_add_marker("EntranceMarker", Layout.EXIT + Vector3.UP * 2.0, 10.0)
	_add_marker("EmberMarker", Layout.EMBERS + Vector3.UP * 1.85, 8.0)
	_add_marker("FlintMarker", Layout.FLINT + Vector3.UP * 1.45, 6.0)
	_add_marker("FloodStateMarker", Layout.FLOOD_TABLE + Vector3.UP * 1.6, 8.0)
	_add_marker("FordSouthMarker", Layout.FORD_SOUTH + Vector3.UP * 2.45, 10.0)
	_add_marker("FordNorthMarker", Layout.FORD_NORTH + Vector3.UP * 2.4, 9.0)
	_add_marker("ShelfSouthMarker", Layout.SHELF_SOUTH + Vector3.UP * 2.65, 10.0).text = "Raised shelf"
	_add_marker("ShelfNorthMarker", Layout.SHELF_NORTH + Vector3.UP * 2.65, 9.0).text = "Raised shelf"
	_add_marker("SqueezeTraversalMarker", Layout.SQUEEZE_NEAR + Vector3.UP * 1.95, 7.0)
	_add_marker("SqueezeFarMarker", Layout.SQUEEZE_FAR + Vector3(0.0, 1.75, -0.5), 5.5)
	_add_marker("AlcoveMarker", Vector3(33.5, 2.45, 11.3), 8.5).text = "Deep Dweller hearth"
	_add_marker("ShrineMarker", Layout.SHRINE + Vector3.UP * 3.4, 14.0)
	_add_marker("ShortcutMarker", Layout.SHORTCUT_GATE + Vector3.UP * 2.2, 12.0)

	_room_state_visual(room_state)
	_update_shortcut()


func _add_marker(label: String, at: Vector3, reach: float) -> Label3D:
	var marker := Label3D.new()
	marker.name = label
	marker.position = at
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.font_size = 25
	marker.outline_size = 6
	marker.pixel_size = 0.011
	marker.modulate = Color("f1ddbf")
	marker.visibility_range_end = reach
	marker.visibility_range_end_margin = 1.0
	marker.layers = 0
	_interior.add_child(marker)
	return marker


func _add_box_collision(label: String, size: Vector3, at: Vector3, yaw: float = 0.0) -> void:
	var body := StaticBody3D.new()
	body.name = label + "Collision"
	body.position = at
	body.rotation.y = yaw
	body.collision_layer = 1 | Layout.ROCK_LAYER
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	_interior.add_child(body)


func _add_fixed_light(label: String, at: Vector3, color: Color, energy: float, radius: float) -> void:
	var light := OmniLight3D.new()
	light.name = label
	light.position = at
	light.light_color = color
	light.light_energy = energy
	light.omni_range = radius
	light.shadow_enabled = false
	_interior.add_child(light)


func _add_shrine_dressing() -> void:
	const SHRINE_MODELS := "res://assets/models/cave/shrine/"
	const LIGHT_MODELS := "res://assets/models/cave/cave_entry_and_light/"
	var altar := Vector3(39.5, 0.0, -65.05)
	_add_asset(SHRINE_MODELS + "shrine_altar.glb", "PaintedAltar", altar, 1.0)
	# The painted face leans back as it rises and turns slightly toward +X, so two courses follow it.
	_add_box_collision("PaintedOutcrop", Vector3(7.1, 1.6, 2.15), altar + Vector3(0.0, 0.8, -0.175), -0.068)
	_add_box_collision("PaintedOutcropUpper", Vector3(6.4, 1.6, 1.95), altar + Vector3(0.0, 2.4, -0.275), -0.068)
	_add_box_collision("OfferingPedestal", Vector3(2.25, 0.27, 1.03), altar + Vector3(1.5, 0.135, 1.84))
	var gate_yaw := atan2(4.0, 3.0)
	_add_asset(SHRINE_MODELS + "shrine_return_gate.glb", "ShrineReturnGate", Layout.SHORTCUT_GATE, 1.0, gate_yaw)
	_add_box_collision("ShortcutStone", Vector3(5.1, 4.02, 0.72), Layout.SHORTCUT_GATE + Vector3(0.0, 2.01, 0.0), gate_yaw)
	for ledge: Array in [[Vector3(22.7, 0, -61.6), 0.77, 0.39], [Vector3(51.2, 0, -59.2), 0.96, -0.69],
			[Vector3(27.0, 0, -39.0), 0.87, 2.76], [Vector3(46.5, 0, -41.4), 0.68, 1.3]]:
		var at: Vector3 = ledge[0]
		var scale: float = ledge[1]
		var yaw: float = ledge[2]
		_add_asset(SHRINE_MODELS + "shrine_splitstone_ledge.glb", "ShrineFallenStrata", at, scale, yaw)
		_add_box_collision("ShrineLedge", Vector3(2.75, 1.95, 1.65) * scale, at + Vector3.UP * 0.975 * scale, yaw)
	_add_asset(LIGHT_MODELS + "cave_light_ember_pit.glb", "ShrineLeftEmbers", Vector3(35.3, 0.01, -62.7), 1.35)
	_add_asset(LIGHT_MODELS + "cave_light_ember_pit.glb", "ShrineRightEmbers", Vector3(45.1, 0.01, -62.4), 1.24)
	_add_asset(LIGHT_MODELS + "cave_light_glow_fungus.glb", "ReturnFungus", Layout.SHORTCUT + Vector3(1.3, 0.03, -0.85), 1.3)
	_add_fixed_light("ShrineVaultFill", Vector3(35.0, 9.5, -49.0), Color("a9b8ba"), 1.7, 25.0)
	_add_fixed_light("ShrineRim", Vector3(50.0, 5.7, -51.0), Color("a8b9c3"), 1.34, 17.3)
	_add_fixed_light("GuardianRim", Vector3(40.4, 3.8, -51.6), Color("c1c5b5"), 1.4, 10.7)
	var rim := _interior.get_node("GuardianRim") as OmniLight3D
	rim.shadow_enabled = true
	_add_fixed_light("ShrineLeftFire", Vector3(35.3, 1.2, -62.7), Color("f2b781"), 2.3, 10.8)
	_add_fixed_light("ShrineRightFire", Vector3(45.1, 1.6, -62.4), Color("ef9a58"), 2.8, 13.0)
	_add_fixed_light("ShrineApproachFill", Vector3(24.0, 4.7, -54.0), Color("e5b587"), 1.24, 15.0)
	_add_fixed_light("ShrineReturnLight", Layout.SHORTCUT + Vector3.UP * 2.7, Color("b5e6cb"), 2.6, 12.5)


## Phase 4 Shrine Cavern sample. Fractured strata courses run along six walls above head height, painted panels
## stand at the approach and on the north wall, and seep pools lie in the damp east. Each wall piece is fitted to
## the measured wall surface: it juts into the chamber and its back stays buried in the rock.
## Strata: [wall start, wall end, position along the wall, height of the lower course].
const SHRINE_STRATA := [
	[Vector2(13, -59), Vector2(22, -65), 0.52, 2.85], [Vector2(22, -65), Vector2(33, -67), 0.5, 3.3],
	[Vector2(43, -66), Vector2(51, -63), 0.5, 2.7], [Vector2(57, -56), Vector2(58, -46), 0.45, 3.1],
	[Vector2(36, -39), Vector2(26, -36), 0.5, 2.95], [Vector2(26, -36), Vector2(17, -42), 0.55, 3.4],
]
## Painted panels: [wall start, wall end, position along the wall].
const SHRINE_PANELS := [[Vector2(13, -59), Vector2(22, -65), 0.4], [Vector2(36, -39), Vector2(26, -36), 0.52]]
## Seep pools: [position, size, yaw].
const SHRINE_WET := [[Vector3(47.5, 0.012, -49.5), 1.0, 0.3], [Vector3(52.0, 0.012, -54.5), 0.8, 1.0],
	[Vector3(44.5, 0.012, -58.6), 0.7, 2.2]]
const STRATA_LENGTH := 8.0


func _add_shrine_sample() -> void:
	const SHRINE_MODELS := "res://assets/models/cave/shrine/"
	var vault := _interior.get_node_or_null("ShrineVault") as MeshInstance3D
	if vault == null or vault.mesh == null:
		return
	var faces := vault.mesh.get_faces()
	for i in SHRINE_STRATA.size():
		var row: Array = SHRINE_STRATA[i]
		var a: Vector2 = row[0]
		var b: Vector2 = row[1]
		var lift: float = row[3]
		var width := minf(STRATA_LENGTH, a.distance_to(b) * 0.72)
		var piece := _add_wall_piece(faces, SHRINE_MODELS + "shrine_wall_strata.glb", "ShrineStrata%d" % (i + 1),
			a, b, row[2], width, STRATA_LENGTH, [lift + 0.3, lift + 1.25], lift, 0.62, 1.2, 0.3)
		if piece == null:
			continue
		# One collider per course, from inside the rock to the visible front of each course.
		_add_piece_collision(piece, "ShrineStrataLower%d" % (i + 1), Vector3(width * 0.94, 0.6, 1.0), Vector3(0.0, 0.3, 0.05))
		_add_piece_collision(piece, "ShrineStrataUpper%d" % (i + 1), Vector3(width * 0.94, 0.4, 0.78), Vector3(0.0, 1.25, -0.06))
	for i in SHRINE_PANELS.size():
		var row: Array = SHRINE_PANELS[i]
		var piece := _add_wall_piece(faces, SHRINE_MODELS + "shrine_painted_panel.glb", "ShrinePaintedPanel%d" % (i + 1),
			row[0], row[1], row[2], 3.2, 3.2, [0.4, 1.0, 1.8], 0.0, 0.36, 1.3, 0.2)
		if piece != null:
			_add_piece_collision(piece, "ShrinePaintedPanel%d" % (i + 1), Vector3(3.0, 2.0, 0.9), Vector3(0.0, 1.0, -0.1))
	for i in SHRINE_WET.size():
		var row: Array = SHRINE_WET[i]
		_add_asset(SHRINE_MODELS + "shrine_wet_patch.glb", "ShrineSeepPool%d" % (i + 1), row[0], row[1], row[2])


## A wall piece whose local +Z faces into the chamber. front and back are how far its visible face stands in front
## of its origin and how far it reaches back into the rock; clearance is how far the face stands proud of the most
## protruding wall point sampled behind it.
func _add_wall_piece(faces: PackedVector3Array, path: String, label: String, a: Vector2, b: Vector2, along: float,
		width: float, authored_width: float, heights: Array, lift: float, front: float, back: float, clearance: float) -> Node3D:
	var inward := shrine_wall_inward(a, b)
	var line := a.lerp(b, along)
	var relief := shrine_wall_relief(faces, a, b, along, width, heights)
	if not is_finite(relief.x):
		return null
	var offset := relief.y + clearance - front
	var piece := _add_asset(path, label, Vector3(line.x + inward.x * offset, lift, line.y + inward.y * offset), 1.0,
		atan2(inward.x, inward.y))
	if piece == null:
		return null
	piece.scale = Vector3(width / authored_width, 1.0, 1.0)
	piece.set_meta("wall_relief", relief)
	piece.set_meta("wall_offset", offset)
	piece.set_meta("wall_front", front)
	piece.set_meta("wall_back", back)
	return piece


func _add_piece_collision(piece: Node3D, label: String, size: Vector3, local_center: Vector3) -> void:
	_add_box_collision(label, size, piece.position + Basis(Vector3.UP, piece.rotation.y) * local_center, piece.rotation.y)


## The unit XZ direction from a shrine wall into the chamber.
static func shrine_wall_inward(a: Vector2, b: Vector2) -> Vector2:
	var direction := (b - a).normalized()
	var inward := Vector2(-direction.y, direction.x)
	return inward if Layout.sector_at(a.lerp(b, 0.5) + inward * 1.5) == "Shrine Cavern" else -inward


## How far the shrine wall surface stands into the chamber from its nominal line, sampled across a piece's width at
## each height: x is the most recessed point and y the most protruding one. INF when no wall surface was found.
static func shrine_wall_relief(faces: PackedVector3Array, a: Vector2, b: Vector2, along: float, width: float, heights: Array) -> Vector2:
	return Dressing.wall_relief(faces, a, b, shrine_wall_inward(a, b), along, width, heights)


func _add_imported_dressing() -> void:
	const LORE_MODELS := "res://assets/models/cave/cave_sound_and_lore/"
	_add_asset(LORE_MODELS + "shroom_inkcap.glb", "Inkcap", Vector3(26.0, 0.0, 9.0), 0.82)
	_add_asset(LORE_MODELS + "shroom_ochre_bracket.glb", "OchreBracket", Vector3(-11.2, 0.0, 19.0), 0.85)
	_add_asset(LORE_MODELS + "shroom_shelf_fungus.glb", "ShelfFungus", Vector3(-7.45, 1.8, -23.0), 0.9)
	_add_asset(LORE_MODELS + "tipped_pot.glb", "TippedPot", Vector3(38.5, 0.0, 11.0), 0.76)
	_add_asset(LORE_MODELS + "cave_stalagmite_small.glb", "ShrineStalagmites", Vector3(50.6, 0.0, -58.0), 2.5)


func _add_asset(path: String, label: String, at: Vector3, size: float, yaw: float = 0.0, host: Node3D = null) -> Node3D:
	var selected := CaveArt.prop(path)
	if not ResourceLoader.exists(selected, "PackedScene"):
		return null
	var packed := load(selected) as PackedScene
	var node := packed.instantiate() as Node3D if packed != null else null
	if node == null and selected != path and ResourceLoader.exists(path, "PackedScene"):
		packed = load(path) as PackedScene
		node = packed.instantiate() as Node3D if packed != null else null
	if node == null:
		return null
	node.name = label
	node.position = at
	node.rotation.y = yaw
	node.scale = Vector3.ONE * size
	(host if host != null else _interior).add_child(node)
	return node


func _add_cave_site(label: String, asset: String, at: Vector3, size: float) -> void:
	var node := Node3D.new()
	node.name = label
	node.position = at
	node.set_meta("cave_interact_id", label.to_snake_case())
	_interior.add_child(node)
	_add_asset("res://assets/models/cave/cave_sound_and_lore/%s.glb" % asset, label + "Model", Vector3.ZERO, size, 0.0, node)


func _add_glow_markers() -> void:
	for ground: Vector2 in [Vector2(-1, 52), Vector2(-2, 48), Vector2(1, 43), Vector2(3, 39),
			Vector2(1, 34), Vector2(-2, 29), Vector2(-2, 25), Vector2(-3, 22), Vector2(-5, 18),
			Vector2(-8, 13), Vector2(-12, 8), Vector2(-13, 1), Vector2(-13, -5)]:
		var marker := Vector3(ground.x, Layout.floor_y(ground) + 0.11, ground.y)
		var mesh := MeshInstance3D.new()
		var orb := SphereMesh.new()
		orb.radius = 0.06
		orb.height = 0.12
		mesh.mesh = orb
		mesh.position = marker
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = Color("a7c8af")
		material.emission_enabled = true
		material.emission = Color("739c86")
		material.emission_energy_multiplier = 1.2
		mesh.material_override = material
		_interior.add_child(mesh)


func _advance_room_state(from_interaction: bool) -> void:
	room_cycle_elapsed = 0.0
	var current := maxi(0, FLOOD_STATE_ORDER.find(room_state))
	var next_state: String = FLOOD_STATE_ORDER[(current + 1) % FLOOD_STATE_ORDER.size()]
	_room_state_visual(next_state)
	var ford := _local(Vector3(Layout.FORD_X, 0.0, Layout.FORD_BARRIER_Z))
	if next_state == "PUDDLED":
		_play_sfx("cave_rockfall_a", ford, 0.0, -12.0)
	elif next_state == "FLOODED":
		var leader: Node3D = GameState.commander(occupant_slot)
		if is_instance_valid(leader):
			var local := leader.global_position - INTERIOR_ORIGIN
			if _overlaps_flood_gate(local):
				_teleport(leader, _local(_ford_safe_bank(local)), _occupant_controller())
		_play_sfx("cave_rockfall_c", ford, 0.0, -7.0)
	var source := "The flood table" if from_interaction else "The cave flood cycle"
	var route := "Water blocks the ford. Take the raised shelf." if next_state == "FLOODED" else "Both crossings are open."
	GameState.push_log("%s · %s. %s" % [source, next_state.capitalize(), route],
		"warning" if next_state in ["PUDDLED", "FLOODED"] else "info")


func _begin_squeeze(leader: Node3D, near_bank: bool) -> bool:
	if leader.get("is_crouching") != true:
		GameState.push_log("Crouch first, then use Interact to squeeze through the low passage.", "info")
		return true
	traversal_state = "SQUEEZE"
	traversal_elapsed = 0.0
	_traversal_from = _local(Layout.SQUEEZE_NEAR if near_bank else Layout.SQUEEZE_FAR)
	_traversal_to = _local(Layout.SQUEEZE_FAR if near_bank else Layout.SQUEEZE_NEAR)
	GameState.push_log("Walk through the slot. Interact cancels at a standing-clear bank.", "info")
	return true


func _process_traversal(delta: float) -> void:
	if traversal_state.is_empty():
		return
	var leader: Node3D = GameState.commander(occupant_slot)
	if not is_instance_valid(leader):
		traversal_state = ""
		traversal_elapsed = 0.0
		return
	traversal_elapsed += delta
	var local := leader.global_position - INTERIOR_ORIGIN
	var going_north := _traversal_to.z < _traversal_from.z
	var reached_bank := local.z <= Layout.SQUEEZE_FAR.z + 0.15 if going_north else local.z >= Layout.SQUEEZE_NEAR.z - 0.15
	if reached_bank and absf(local.x - Layout.SQUEEZE_NEAR.x) < 1.2:
		traversal_state = ""
		traversal_elapsed = 0.0
		leader.set("is_crouching", false)
		GameState.push_log("You slip through the low slot and reach solid ground.", "success")
	elif traversal_elapsed >= 18.0 or absf(local.x - Layout.SQUEEZE_NEAR.x) > 1.4 \
			or local.z < Layout.SQUEEZE_FAR.z - 1.4 or local.z > Layout.SQUEEZE_NEAR.z + 1.4:
		_cancel_traversal(leader)


func _cancel_traversal(leader: Node3D) -> void:
	traversal_state = ""
	traversal_elapsed = 0.0
	if not is_instance_valid(leader):
		return
	var at := leader.global_position
	var return_point := _traversal_to if at.distance_squared_to(_traversal_to) < at.distance_squared_to(_traversal_from) else _traversal_from
	_teleport(leader, return_point, _occupant_controller())
	leader.set("is_crouching", false)
	GameState.push_log("Traversal cancelled at the nearest safe ledge.", "info")


func _play_cave_movement_clip(clip_name: String) -> void:
	if clip_name == "Torch_Ward" and _player_cave_action == "Torch_Light" and _player_cave_action_remaining > 0.0:
		return
	var animation := load("res://assets/models/cave/clips/%s.res" % clip_name) as Animation
	if animation != null:
		_player_cave_action = clip_name
		_player_cave_action_remaining = animation.length


func player_animation(leader: Node3D, speed: float) -> String:
	if not active or str(leader.get("equipped_offhand_id")) != "TORCH":
		return ""
	if _player_cave_action_remaining > 0.0:
		return "cave/" + _player_cave_action
	if traversal_state == "SQUEEZE" and speed > 0.25:
		return "cave/Squeeze_Sidestep-loop"
	if leader.get("is_crouching") == true:
		return "cave/Crouch_Walk-loop" if speed > 0.25 else ""
	return "cave/Torch_Walk-loop" if speed > 0.25 else "cave/Torch_Idle-loop"


func _room_state_visual(state: String) -> void:
	room_state = state
	if not is_instance_valid(_interior):
		return
	for old_stage: Node in _interior.find_children("FloodStage_*", "Node3D", false, false):
		_interior.remove_child(old_stage)
		old_stage.queue_free()
	var wet_index := maxi(0, FLOOD_STATE_ORDER.find(state))
	var levels: Array[float] = [0.012, 0.033, 0.10, 0.32]
	var levels_z: Array[float] = [1.8, 3.5, 7.5, 9.6]
	for suffix: String in ["12", "16"]:
		var path := "res://assets/models/cave/traversal/flood_%s_%s.glb" % [state.to_lower(), suffix]
		var patch := Vector3(Layout.FORD_X, 0.008, -24.0 if suffix == "12" else -28.5)
		_add_asset(path, "FloodStage_%s_%s" % [suffix, state.to_lower()], patch, 1.0)
	var water := _interior.get_node_or_null("FordWater") as MeshInstance3D
	if water == null:
		water = MeshInstance3D.new()
		water.name = "FordWater"
		var patch := PlaneMesh.new()
		patch.size = Vector2(3.96, 1.0)
		water.mesh = patch
		var material := StandardMaterial3D.new()
		material.albedo_color = Color("648b8c", 0.66)
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.roughness = 0.34
		water.material_override = material
		_interior.add_child(water)
	water.position = Vector3(Layout.FORD_X, levels[wet_index], -26.0)
	water.scale.z = levels_z[wet_index]
	water.visible = wet_index > 0
	var gate := _interior.get_node_or_null("FordBlockerCollision") as StaticBody3D
	if gate == null:
		gate = Dressing.add_ford_barrier(_interior)
	var blocked := state == "FLOODED"
	gate.collision_layer = (1 | Layout.ROCK_LAYER) if blocked else 0
	gate.visible = blocked
	_interior.get_node("FordBlockerVisual").visible = blocked
	_marker("FordSouthMarker").text = "Low ford · Flooded" if blocked else "Low ford"
	_marker("FordNorthMarker").text = _marker("FordSouthMarker").text


func _marker(label: String) -> Label3D:
	return _interior.get_node(label) as Label3D


func _update_shortcut() -> void:
	if not is_instance_valid(_interior):
		return
	var unlocked := defeated_encounters.has(SHRINE_BOSS_ID)
	_interior.get_node("ShortcutStoneCollision").collision_layer = 0 if unlocked else (1 | Layout.ROCK_LAYER)
	var gate := _interior.find_child("Seal", true, false) as Node3D
	if gate != null:
		gate.visible = not unlocked
	_interior.get_node("ShrineReturnLight").visible = unlocked
	var offering := _interior.find_child("OfferingFlint", true, false) as Node3D
	if offering != null:
		offering.visible = not shrine_claimed
	_marker("ShortcutMarker").modulate = Color("b6dbbf") if unlocked else Color("e1b598")


func _update_interior_prompts() -> void:
	if not is_instance_valid(_interior):
		return
	var key := Preferences.keybind_text("interact")
	_marker("EntranceMarker").text = "[%s] Return to Splitstone" % key
	_marker("EmberMarker").text = "[%s] Ember pit" % key
	_marker("FlintMarker").text = "Flint seam · Worked" if flint_claimed else "[%s] Flint cache" % key
	_marker("FloodStateMarker").text = "[%s] Flood table · %s" % [key, room_state.capitalize()]
	var squeeze := "[%s] Squeeze · [%s] Crouch" % [key, Preferences.keybind_text("crouch")]
	_marker("SqueezeTraversalMarker").text = squeeze
	_marker("SqueezeFarMarker").text = squeeze
	var unlocked := defeated_encounters.has(SHRINE_BOSS_ID)
	var marker := _marker("ShortcutMarker")
	marker.position = (Layout.SHORTCUT if unlocked else Layout.SHORTCUT_GATE) + Vector3.UP * 2.2
	marker.text = "[%s] Return passage" % key if unlocked else "Return passage · Sealed"
	_marker("ShrineMarker").text = "Painted shrine · Offering collected" if shrine_claimed else (
		"[%s] Painted shrine · Offering" % key if unlocked else "Painted shrine")


func _ensure_cave_actors() -> void:
	if GameState.wildlife_container == null:
		return
	for actor_id: String in CAVE_ACTOR_CATALOG:
		if defeated_encounters.has(actor_id) or is_instance_valid(_find_cave_actor(actor_id)):
			continue
		var entry: Dictionary = CAVE_ACTOR_CATALOG[actor_id]
		var actor := WildlifeEntity.new()
		actor.cave_actor_id = actor_id
		actor.cave_visual_path = visual_path_for_actor(actor_id)
		actor.name = "CaveWildlife_" + actor_id
		GameState.wildlife_container.add_child(actor)
		var local: Vector3 = entry["at"]
		actor.setup(str(entry["type"]), INTERIOR_ORIGIN + local)
		actor.global_position = INTERIOR_ORIGIN + local
		actor.home_pos = actor.global_position
		actor.animal_name = str(entry["name"])
		actor.max_hp = float(entry["health"])
		actor.hp = actor.max_hp
		actor.is_aggro = bool(entry["aggro"])
		actor.flees_when_hit = actor_id == "salamander"
		actor.set_meta("cave_actor_id", actor_id)
		actor.set_meta("cave_attack_cd", 2.0 + float(CAVE_ACTOR_CATALOG.keys().find(actor_id)))
		actor.set_meta("cave_mode", "ORBIT" if actor_id == "giant_bat" else "IDLE")
		actor.set_meta("cave_timer", 0.0)
		actor.set_meta("cave_orbit_angle", float(CAVE_ACTOR_CATALOG.keys().find(actor_id)) * 0.91)
		actor.refresh_health_bar()
		GameState.spatial_index.update_wildlife(actor)


func _find_cave_actor(actor_id: String) -> Node:
	if GameState.wildlife_container == null:
		return null
	for animal: Node in GameState.wildlife_container.get_children():
		if str(animal.get("cave_actor_id")) == actor_id and not animal.is_queued_for_deletion():
			return animal
	return null


func _set_cave_actors_enabled(enabled: bool) -> void:
	if GameState.wildlife_container == null:
		return
	for animal: Node in GameState.wildlife_container.get_children():
		var actor_id := str(animal.get("cave_actor_id"))
		if actor_id.is_empty() or not CAVE_ACTOR_CATALOG.has(actor_id):
			continue
		animal.process_mode = Node.PROCESS_MODE_INHERIT if enabled else Node.PROCESS_MODE_DISABLED
		if animal is CollisionObject3D:
			var collides: bool = enabled and animal.get("is_dead") != true
			(animal as CollisionObject3D).collision_layer = 1 if collides else 0
			(animal as CollisionObject3D).collision_mask = 1 if collides else 0


func _defeated_actor_ids() -> Array[String]:
	var result: Array[String] = []
	for actor_id: String in CAVE_ACTOR_CATALOG:
		if defeated_encounters.has(actor_id):
			result.append(actor_id)
	return result


func _recruited_cave_kin_ids() -> Array[String]:
	var result: Array[String] = []
	for kin_id: String in ["deeproot_listener", "gloomcap_tender"]:
		if recruited_cave_kin_ids.has(kin_id):
			result.append(kin_id)
	return result


func process_cave_animal(actor: CharacterBody3D, delta: float) -> void:
	var actor_id := str(actor.get("cave_actor_id"))
	if actor.get("is_dead") == true:
		if actor_id == "giant_bat":
			actor.global_position.y = move_toward(actor.global_position.y, INTERIOR_ORIGIN.y + 0.35, delta * 11.0)
		actor._process_dead_wildlife(delta)
		return
	if not CAVE_ACTOR_CATALOG.has(actor_id):
		return
	_apply_cave_knockback(actor, actor_id, delta)
	var entry: Dictionary = CAVE_ACTOR_CATALOG[actor_id]
	var leader: Node3D = GameState.commander(occupant_slot)
	if not is_instance_valid(leader):
		return
	var cooldown := maxf(0.0, float(actor.get_meta("cave_attack_cd", 1.5)) - delta)
	actor.set_meta("cave_attack_cd", cooldown)
	if actor_id == "salamander":
		Fauna.tick_salamander(actor, _cave_anim_clock, delta)
	elif actor_id == "giant_bat":
		Fauna.tick_bat(self, actor, leader, delta, cooldown)
	elif actor_id == SHRINE_BOSS_ID:
		ShrineBear.tick(self, actor, leader, delta, cooldown, BossMechanics)
	else:
		Fauna.tick_predator(self, actor, leader, entry, delta, cooldown)
	GameState.spatial_index.update_wildlife(actor)


## Strike knockback inside the chamber slides against the rock and never carries an animal out of a walkable room.
func _apply_cave_knockback(actor: CharacterBody3D, actor_id: String, delta: float) -> void:
	var push: Vector3 = actor.get("_knockback_vel")
	push.y = 0.0
	if push.length_squared() <= 0.04:
		actor.set("_knockback_vel", Vector3.ZERO)
		return
	var before := actor.global_position
	actor.move_and_collide(push * delta)
	var local := actor.global_position - INTERIOR_ORIGIN
	var xz := Vector2(local.x, local.z)
	var sector := Layout.sector_at(xz)
	if sector.is_empty() or sector == "Squeeze" or (room_state == "FLOODED" and _overlaps_flood_gate(local)):
		actor.global_position = before
		actor.set("_knockback_vel", Vector3.ZERO)
		return
	if actor_id != "giant_bat":
		# Keep each animal's own clearance above the floor as the push carries it over sloped stone.
		var lift := before.y - INTERIOR_ORIGIN.y - Layout.floor_y(Vector2(before.x - INTERIOR_ORIGIN.x, before.z - INTERIOR_ORIGIN.z))
		actor.global_position.y = INTERIOR_ORIGIN.y + Layout.floor_y(xz) + lift
	actor.set("_knockback_vel", push.lerp(Vector3.ZERO, minf(1.0, 10.0 * delta)))
	GameState.spatial_index.update_wildlife(actor)


func _face_cave_actor(actor: Node3D, point: Vector3) -> void:
	var flat := point - actor.global_position
	flat.y = 0.0
	if flat.length_squared() > 0.01:
		actor.rotation.y = atan2(-flat.x, -flat.z)


func _apply_cave_strike(actor: CharacterBody3D, leader: Node3D, damage: float) -> void:
	var direction := (leader.global_position - actor.global_position).normalized()
	var controller: Node = _occupant_controller()
	var scale := 1.0
	if is_instance_valid(controller):
		scale = controller.defend_melee(actor, {"point": leader.global_position + Vector3.UP, "direction": direction}, true)
	if scale > 0.0:
		leader.take_damage(damage * scale, actor, -1, {}, direction, GameData.HitZone.TORSO, {})
	GameState.notify_combat_audio(14.0)


func _has_cave_line_of_sight(actor: Node3D, target: Node3D) -> bool:
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(actor.global_position + Vector3.UP * 0.85,
		target.global_position + Vector3.UP * 0.85, 1)
	query.exclude = [actor.get_rid(), target.get_rid()]
	return space.intersect_ray(query).is_empty()


func process_cave_kin(unit: CharacterBody3D, delta: float) -> void:
	if not active or not is_instance_valid(unit) or unit.get("is_dead") == true:
		return
	var kin_id := str(unit.get("cave_kin_id"))
	if kin_id not in ["deeproot_listener", "gloomcap_tender", "gloomcap_child"]:
		return
	unit.velocity = Vector3.ZERO
	unit.food_offer_cd = maxf(0.0, unit.food_offer_cd - delta)
	if unit.get("is_child") != true and int(unit.get("faction_id")) == -1 and unit.has_meta("cave_retreat_started"):
		var destination: Vector3 = unit.get("travel_target")
		var movement := destination - unit.global_position
		movement.y = 0.0
		if movement.length() > 0.5:
			var step := movement.normalized() * minf(1.0 * delta, movement.length())
			unit.move_and_collide(step)
			unit.velocity = step / maxf(delta, 0.001)
		else:
			unit.set_meta("cave_retreat_started", false)
			unit.set("hold_position", unit.global_position)
			unit.set("travel_target", Vector3.ZERO)
	unit._update_procedural_animation(delta)
	GameState.spatial_index.update_unit(unit)


func _ensure_cave_kin() -> void:
	if not active or GameState.units_container == null:
		return
	var deeproot := _find_cave_kin("deeproot_listener")
	if not is_instance_valid(deeproot) and not recruited_cave_kin_ids.has("deeproot_listener"):
		_spawn_cave_kin("deeproot_listener", "Deeproot Listener", "deeproot", GameData.Gender.FEMALE, false, Vector3(37.0, 0.04, 10.0))
	var gloomcap := _find_cave_kin("gloomcap_tender")
	if not is_instance_valid(gloomcap) and not recruited_cave_kin_ids.has("gloomcap_tender"):
		_spawn_cave_kin("gloomcap_tender", "Gloomcap Tender", "gloomcap", GameData.Gender.MALE, false, Vector3(41.0, 0.04, 11.0))
	var child := _find_cave_kin("gloomcap_child")
	if not is_instance_valid(child):
		_spawn_cave_kin("gloomcap_child", "Gloomcap Child", "gloomcap", GameData.Gender.FEMALE, true, Vector3(46.0, 0.04, 14.0))


func _find_cave_kin(kin_id: String) -> Node3D:
	if GameState.units_container == null:
		return null
	for unit: Node in GameState.units_container.get_children():
		if str(unit.get("cave_kin_id")) == kin_id and not unit.is_queued_for_deletion():
			return unit as Node3D
	return null


func _spawn_cave_kin(kin_id: String, stable_name: String, kit: String, gender: int, child: bool, local: Vector3) -> Node3D:
	var unit := CharacterBody3D.new()
	unit.set_script(HumanUnitScript)
	unit.name = "CaveKin_" + stable_name.to_snake_case()
	GameState.units_container.add_child(unit)
	var at := INTERIOR_ORIGIN + local
	var weapon := "UNARMED" if child else ("DEEP_SHIV" if kit == "deeproot" else "GLOOM_CLUB")
	unit.setup({"faction_id": -1, "original_faction_id": -1, "pos": at, "hold_position": at,
		"_preserve_cave_position": true, "equipped_weapon_id": weapon,
		"feral_state": "wary", "gender": gender, "lineage": GameData.Lineage.CRAG_BORN,
		"role": GameData.Role.FORAGER, "unit_name": stable_name, "is_caveman": true, "is_child": child,
		"curated_outfit_id": kit, "outfit_kit": kit, "cave_kin_id": kin_id,
		"appearance_seed": 713 if kit == "deeproot" else 1407})
	unit.global_position = at
	return unit


func _nearby_dweller(leader: Node3D) -> Node3D:
	var nearest: Node3D = null
	var best := 3.7 * 3.7
	if GameState.units_container == null:
		return null
	for unit: Node in GameState.units_container.get_children():
		if str(unit.get("cave_kin_id")) not in ["deeproot_listener", "gloomcap_tender"] or unit.get("is_child") == true \
				or unit.get("is_dead") == true or int(unit.get("faction_id")) != -1:
			continue
		var d2 := leader.global_position.distance_squared_to((unit as Node3D).global_position)
		if d2 <= best:
			best = d2
			nearest = unit as Node3D
	return nearest


func _interact_deep_dweller(leader: Node3D) -> bool:
	var nearest := _nearby_dweller(leader)
	if nearest == null:
		return false
	FeralRecruitment.offer_food(GameState, nearest)
	return true


func record_cave_kin_recruitment(unit: Node3D) -> void:
	var kin_id := str(unit.get("cave_kin_id"))
	if kin_id in ["deeproot_listener", "gloomcap_tender"]:
		recruited_cave_kin_ids[kin_id] = true


func _sync_cave_kin_retreat() -> void:
	var leader: Node3D = GameState.commander(occupant_slot)
	if not is_instance_valid(leader) or GameState.units_container == null:
		return
	for unit: Node in GameState.units_container.get_children():
		if str(unit.get("cave_kin_id")) not in ["deeproot_listener", "gloomcap_tender"] or int(unit.get("faction_id")) != -1:
			continue
		var distance := leader.global_position.distance_to((unit as Node3D).global_position)
		if distance <= 8.0:
			unit.set_meta("cave_player_approached", true)
		if unit.has_meta("cave_player_approached") and distance > 15.0 and not unit.has_meta("cave_retreat_started"):
			var retreat := Vector3(44.0, 0.04, 16.7) if str(unit.get("cave_kin_id")) == "deeproot_listener" else Vector3(47.0, 0.04, 15.0)
			unit.set("feral_state", "roaming")
			unit.set("travel_target", _local(retreat))
			unit.set_meta("cave_retreat_started", true)
			GameState.push_log("The cave dwellers withdraw into the darker tunnels.", "info")


func _unload_cave_kin() -> void:
	if GameState.units_container == null:
		return
	for unit: Node in GameState.units_container.get_children():
		var kin_id := str(unit.get("cave_kin_id"))
		if kin_id not in ["deeproot_listener", "gloomcap_tender", "gloomcap_child"]:
			continue
		if int(unit.get("faction_id")) == 0:
			if not _is_cave_space(unit.global_position):
				continue
			var outside := _safe_exterior_arrival(_pilot_cave())
			unit.global_position = outside
			unit.set("hold_position", outside)
			unit.set("travel_target", Vector3.ZERO)
			GameState.spatial_index.update_unit(unit)
		else:
			GameState.spatial_index.unregister_unit(unit)
			GameState.units_container.remove_child(unit)
			unit.queue_free()


func _build_hud() -> void:
	_hud_panel = PanelContainer.new()
	_hud_panel.name = "TorchStatus"
	_hud_panel.custom_minimum_size = Vector2(0.0, 28.0)
	_hud_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_panel.add_theme_stylebox_override("panel", _hud_panel_style())
	add_child(_hud_panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	_hud_panel.add_child(row)
	_hud_icon = TextureRect.new()
	_hud_icon.name = "FuelIcon"
	_hud_icon.custom_minimum_size = Vector2(19.0, 19.0)
	_hud_icon.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	_hud_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_hud_icon.texture = load("res://assets/icons/cave/torch_fuel.svg") as Texture2D
	row.add_child(_hud_icon)
	_hud_label = Label.new()
	_hud_label.name = "FuelText"
	_hud_label.add_theme_color_override("font_color", Color("f3ead7"))
	_hud_label.add_theme_font_size_override("font_size", 11)
	row.add_child(_hud_label)
	_hud_panel.hide()
	_dock_hud_badge()


func _hud_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("211f20", 0.88)
	style.border_color = Color("896742", 0.92)
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.set_content_margin_all(4)
	return style


func _update_hud() -> void:
	if not is_instance_valid(_hud_panel):
		return
	_dock_hud_badge()
	var status_bar := _status_pills_bar()
	_hud_panel.visible = active and occupant_slot == 1 and is_instance_valid(status_bar) and status_bar.visible \
			and not GameState.is_paused and not GameState.campaign_finished
	var percent := roundi(clampf(torch_fuel / STARTER_FUEL, 0.0, 1.0) * 100.0)
	var state := "LIT" if torch_lit else "OUT"
	_hud_label.text = "TORCH %02d%% · %s [%s]" % [percent, state, Preferences.keybind_text("torch")]
	_hud_panel.tooltip_text = "Hand.L is loaned to the expedition torch until you return. Toggle the flame with [%s]." % Preferences.keybind_text("torch")


func _dock_hud_badge() -> void:
	if not is_instance_valid(_hud_panel):
		return
	var status_bar := _status_pills_bar()
	if not is_instance_valid(status_bar) or _hud_panel.get_parent() == status_bar:
		return
	if is_instance_valid(_hud_panel.get_parent()):
		_hud_panel.get_parent().remove_child(_hud_panel)
	status_bar.add_child(_hud_panel)
	if is_instance_valid(GameState.hud_controller) and GameState.hud_controller.has_method("_align_upper_hud"):
		GameState.hud_controller._align_upper_hud()


func _status_pills_bar() -> HBoxContainer:
	if is_instance_valid(GameState.hud_controller):
		return GameState.hud_controller.get("_status_pills_bar") as HBoxContainer
	return null


func _release_hud_badge() -> void:
	if not is_instance_valid(_hud_panel):
		return
	var parent := _hud_panel.get_parent()
	if is_instance_valid(parent):
		parent.remove_child(_hud_panel)
	_hud_panel.queue_free()
	_hud_panel = null
	_hud_label = null
	_hud_icon = null


func _update_prompt() -> void:
	if active:
		if is_instance_valid(_prompt):
			_prompt.hide()
		return
	var cave := _pilot_cave()
	if not is_instance_valid(cave) or not is_instance_valid(GameState.player_controller) \
			or not is_instance_valid(GameState.player_controller.leader_unit):
		if is_instance_valid(_prompt): _prompt.hide()
		return
	var leader: Node3D = GameState.player_controller.leader_unit
	var distance := leader.global_position.distance_to(cave.global_position + Vector3(0.0, 0.0, 4.0))
	if distance > PROMPT_REACH:
		if is_instance_valid(_prompt): _prompt.hide()
		return
	if not is_instance_valid(_prompt) or _prompt_site != cave:
		_prompt_site = cave
		_prompt = Label3D.new()
		_prompt.name = "CaveExpeditionPrompt"
		_prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_prompt.font_size = 32
		_prompt.pixel_size = 0.006
		_prompt.outline_size = 8
		_prompt.modulate = Color("f3ead7")
		_prompt.position = Vector3(0.0, 4.5, 4.6)
		_prompt.layers = 0
		cave.add_child(_prompt)
	var can := can_enter(leader, GameState.player_controller)
	_prompt.text = "[%s] Enter · Torch %d%%" % [Preferences.keybind_text("interact"), roundi(torch_fuel / STARTER_FUEL * 100.0)] \
		if can else _entry_prompt_refusal(leader, GameState.player_controller)
	_prompt.visible = GameState.game_active and not GameState.is_paused and not GameState.campaign_finished


func _entry_prompt_refusal(leader: Node3D, controller: Node) -> String:
	if GameState.shrines.regions.locked(PILOT_SITE_ID):
		return "Region locked"
	if controller.is_mounted(): return "Dismount to enter"
	if controller.is_airborne(): return "Land to enter"
	if leader.get("is_wounded") == true or leader.is_out_of_commission(): return "Recover before entering"
	var weapon_id := str(leader.get_equipped_weapon_id())
	if bool(Data.WEAPON_DEFS.get(weapon_id, {}).get("uses_both_hands", false)): return "Free Hand.L to enter"
	return "Cave closed"


func _build_ambient_players() -> void:
	for key: String in AMBIENCE:
		var spec: Array = AMBIENCE[key]
		var stream := load(str(spec[0])) as AudioStream
		if stream == null:
			continue
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		var player := AudioStreamPlayer.new()
		player.name = "CaveAmbience_" + key
		player.bus = SoundManager.BUS_AMBIENCE
		player.stream = stream
		player.volume_db = -80.0
		add_child(player)
		_ambient_players[key] = player
		_ambient_gain[key] = 0.0


func _update_ambient(delta: float) -> void:
	for key: String in _ambient_players:
		var player := _ambient_players[key] as AudioStreamPlayer
		var target := float(AMBIENCE[key][1]) if active else 0.0
		var gain := move_toward(float(_ambient_gain.get(key, 0.0)), target, delta * AMBIENCE_FADE_RATE)
		_ambient_gain[key] = gain
		player.volume_db = linear_to_db(maxf(gain, 0.0001))
		if gain > 0.0 and not player.playing:
			player.play()
		elif gain <= 0.0 and player.playing:
			player.stop()


func _set_surface_mix_cave(value: bool) -> void:
	if not is_instance_valid(GameState.world_node):
		return
	if GameState.world_node.has_method("set_cave_lighting"):
		GameState.world_node.set_cave_lighting(value)
	var mixer := GameState.world_node.find_child("RegionalAmbience", true, false)
	if mixer != null and mixer.has_method("set_cave_active"):
		mixer.set_cave_active(value)


func _play_sfx(cue: String, at: Vector3, jitter: float = 0.07, volume_db: float = -2.0) -> void:
	CaveCommon.play_sfx(self, cue, at, jitter, volume_db)


func _pilot_cave() -> Node3D:
	if GameState.resources_container == null:
		return null
	for child: Node in GameState.resources_container.get_children():
		if child is Node3D and str(child.get_meta("site_id", "")) == PILOT_SITE_ID:
			return child as Node3D
	return null


func _has_pilot_cave() -> bool:
	return _pilot_cave() != null


func _local(offset: Vector3) -> Vector3:
	return INTERIOR_ORIGIN + offset
