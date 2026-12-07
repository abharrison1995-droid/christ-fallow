extends Node3D
## The Waking Hollow opening cavern and its additive v5 state (docs/design/OPENING_CAVERN_DESIGN.md).
## New Game can start the chieftain just outside its mouth. The valley clock holds at 07:30 on Day 1
## until the chieftain leaves through the Exit Slope; a rockfall then seals the cavern.
## Phase 1 blockout: the hunter's cache, Bone-Tooth and the captive are labelled stand-ins that grant
## the rewards their real beats will grant in later phases.

const Data = preload("res://scripts/core/game_data.gd")
const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const Walkability = preload("res://scripts/core/overhaul_walkability.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")
const Layout = preload("res://scripts/systems/opening_cavern_layout.gd")
const Look = preload("res://scripts/ui/fallow_theme.gd")

const INTERIOR_ORIGIN := Layout.ORIGIN
const STATES := ["", "pending", "completed", "skipped"]
const MOUTH_REACH := 5.5
const PROMPT_REACH := 16.0
## Unique landmarks the mouth never clears or overlaps; the world generator keeps references to them.
const PROTECTED_NODE_TYPES := ["CAVEMAN_CAVE", "SIGNATURE_DEPOSIT", "SEASONAL_DEPOSIT", "SEASONAL_SCENERY"]
const LANDMARK_CLEARANCE := 16.0
const ENTRY_PROMPT_ARM := 9.0
const ENTRY_PROMPT_REACH := 5.0
const INTERACT_REACH := 2.8
const SPAWN_DISTANCE := 6.5
const LEVEL_MILESTONE := "opening_cavern_alpha"
const XP_SOURCE := "Waking Hollow"
const CACHE_POINT := Vector3(21.5, 0.0, 4.5)
const CAPTIVE_POINT := Vector3(25.0, 0.0, -43.5)
const OBJECTIVE_TEXT := [
	"Enter the cave",
	"Defeat Bone-Tooth, the Alpha of the Hollow",
	"Take in a tribesman",
	"Leave the cave",
	"Found your own place, wherever you wish",
]

var state := ""
var active := false
## Contract with PlayerController and the camera rig: embers, fungus and daylight light this cave.
var torch_lit := false
var entered := false
var cache_taken := false
var boss_defeated := false
var tribesman_taken := false
var left_cave := false
var checkpoint := 0
var mouth_position := Vector3.INF
var mouth_yaw := 0.0
var _interior: Node3D
var _exterior: Node3D
var _rubble: Node3D
var _prompt: Label3D
var _gate: Node3D
var _cache_standin: Node3D
var _boss_standin: Node3D
var _captive_standin: Node3D
var _labels: Dictionary = {}
## The entry prompt appears only on the way back, once the leader has walked into the Hollow.
var _entry_prompt_armed := false
var _step_index := 0


func _ready() -> void:
	set_process(true)


func _exit_tree() -> void:
	if active:
		_set_cave_mode(false)


func _process(_delta: float) -> void:
	if state.is_empty():
		return
	var leader: Node3D = GameState.get_faction_leader(0) as Node3D
	if active and is_instance_valid(leader):
		var local := leader.global_position - INTERIOR_ORIGIN
		if local.y < Layout.CHASM_DEPTH - 1.5 or local.y > 20.0 or not is_cave_position(leader.global_position):
			_teleport(leader, _checkpoint_position(), GameState.player_controller)
		else:
			var room := Layout.room_index_at(local)
			if room > checkpoint:
				checkpoint = room
			var from_entry := Vector2(local.x - Layout.ENTRY.x, local.z - Layout.ENTRY.z).length()
			if from_entry > ENTRY_PROMPT_ARM:
				_entry_prompt_armed = true
			var entry_label: Label3D = _labels.get("EntryPrompt")
			if is_instance_valid(entry_label):
				entry_label.visible = _entry_prompt_armed and from_entry <= ENTRY_PROMPT_REACH
		_update_interior_labels()
	_update_exterior_prompt(leader)
	if state == "pending" and left_cave and GameState.factions.has(0) and GameState.factions[0].get("is_founded") == true:
		state = "completed"
		GameState.push_log("Your tribe has a home of its own. The Awakening Guide continues.", "success")
		_refresh_hud()


# ---- Campaign API ------------------------------------------------------------------------------

func is_pending() -> bool:
	return state == "pending"


## True while the opening holds the valley clock, Peace Buffer and rival timers.
func holds_world() -> bool:
	return state == "pending" and not left_cave


func is_active() -> bool:
	return active


func objective_rows() -> Array[Dictionary]:
	var founded: bool = GameState.factions.has(0) and GameState.factions[0].get("is_founded") == true
	var done := [entered, boss_defeated, tribesman_taken, left_cave, founded]
	var rows: Array[Dictionary] = []
	for i in OBJECTIVE_TEXT.size():
		rows.append({"text": OBJECTIVE_TEXT[i], "done": bool(done[i])})
	return rows


func current_hint() -> String:
	var interact := Preferences.keybind_text("interact")
	if left_cave:
		return "Open [%s] Build and light a Campfire anywhere you choose. This is your tribe's home." % Preferences.keybind_text("build_drawer")
	if not active:
		if entered:
			return "Return to the cave mouth and press [%s] to go back into the Waking Hollow." % interact
		return "The Waking Hollow lies before you. Walk to the cave mouth and press [%s] to enter." % interact
	if not boss_defeated:
		return "Follow the glow through the Hollow to Bone-Tooth's den, past the low lip ([%s] crouch)." % Preferences.keybind_text("crouch")
	if not tribesman_taken:
		return "The bone gate is open. Find the captive in the Captive Pen and press [%s]." % interact
	return "Climb the Exit Slope and press [%s] to step out into daylight." % interact


## The next route point toward the current objective, in world space, for the in-cave ground pointer.
## INF outside the cave or once the leader stands at the goal.
func route_waypoint(from_world: Vector3) -> Vector3:
	if not active or state != "pending":
		return Vector3.INF
	var goal := Layout.ROUTE_DEN if not boss_defeated else (Layout.ROUTE_PEN if not tribesman_taken else Layout.ROUTE_EXIT)
	var here := from_world - INTERIOR_ORIGIN
	var flat := Vector2(here.x, here.z)
	# The leg the leader is nearest to; head for its far end, or the goal if that lies behind.
	var best_leg := 0
	var best_d := INF
	for i in Layout.ROUTE.size() - 1:
		var a: Vector3 = Layout.ROUTE[i]
		var b: Vector3 = Layout.ROUTE[i + 1]
		var d := flat.distance_to(Geometry2D.get_closest_point_to_segment(flat, Vector2(a.x, a.z), Vector2(b.x, b.z)))
		if d < best_d:
			best_d = d
			best_leg = i
	var next := mini(best_leg + 1, goal) if best_leg < goal else goal
	var point: Vector3 = Layout.ROUTE[next]
	if next < goal and flat.distance_to(Vector2(point.x, point.z)) < 2.5:
		point = Layout.ROUTE[next + 1]
	return _local(Vector3(point.x, Layout.floor_y(Vector2(point.x, point.z)), point.z))


## Puts the chieftain back at the start of the furthest room reached, keeping all progress.
func return_to_checkpoint() -> bool:
	var leader: Node3D = GameState.get_faction_leader(0) as Node3D
	if not active or not is_instance_valid(leader):
		return false
	_teleport(leader, _checkpoint_position(), GameState.player_controller)
	GameState.push_log("Back at the last checkpoint: %s." % str(Layout.ROOMS[clampi(checkpoint, 0, Layout.ROOMS.size() - 1)][0]), "info")
	return true


## Where the guide beacon should point while the opening is pending outside the cave.
func mouth_target() -> Vector3:
	if not mouth_position.is_finite():
		return Vector3.INF
	return mouth_position + _facing() * 3.0


func begin_new_campaign(leader: Node3D, controller: Node) -> bool:
	reset()
	if not is_instance_valid(leader) or GameState.valley_layout == null:
		return false
	var site := _choose_mouth_site(GameState.valley_layout.camp_position(0))
	if site.is_empty():
		GameState.push_log("The Waking Hollow could not be placed; the campaign begins in the valley.", "warning")
		return false
	mouth_position = site["at"]
	mouth_yaw = site["yaw"]
	state = "pending"
	_clear_mouth_ground()
	# The Chieftain's own tree and rock stand clear of the approach the mouth just cleared.
	if is_instance_valid(GameState.world_node) and GameState.world_node.has_method("place_player_nodes"):
		GameState.world_node.place_player_nodes(mouth_position, mouth_yaw)
	_build_exterior()
	_teleport(leader, _exterior_spawn(), controller, mouth_yaw)
	_remove_day_one_wanderers()
	GameState.push_log("You wake before the Waking Hollow. Enter the cave, defeat Bone-Tooth, take in a tribesman, then found your own place.", "info")
	_refresh_hud()
	return true


func try_interact_outside(leader: Node3D, controller: Node) -> bool:
	if state.is_empty() or active or not is_instance_valid(leader) or not is_instance_valid(_exterior):
		return false
	if leader.global_position.distance_squared_to(mouth_target()) > MOUTH_REACH * MOUTH_REACH:
		return false
	if state != "pending" or left_cave:
		GameState.push_log("Fallen rock seals the Waking Hollow.", "info")
		return true
	var refusal := _entry_refusal(leader, controller)
	if not refusal.is_empty():
		GameState.push_log(refusal, "warning")
		return true
	return _enter(leader, controller)


func interact(leader: Node3D, controller: Node) -> bool:
	if not active or not is_instance_valid(leader):
		return false
	var local := leader.global_position - INTERIOR_ORIGIN
	if _near(local, Layout.ENTRY, 3.0):
		return step_outside(leader, controller)
	if _near(local, Layout.EXIT, 3.2):
		return emerge(leader, controller)
	if not cache_taken and _near(local, CACHE_POINT, INTERACT_REACH):
		return _take_cache_standin(leader)
	if not boss_defeated and _near(local, Layout.DEN, 3.2):
		return _defeat_boss_standin()
	if boss_defeated and not tribesman_taken and _near(local, CAPTIVE_POINT, INTERACT_REACH):
		return _take_in_standin()
	GameState.push_log(current_hint(), "info")
	return true


func step_outside(leader: Node3D, controller: Node) -> bool:
	if not active:
		return false
	active = false
	_set_cave_mode(false)
	_teleport(leader, _exterior_spawn(), controller, mouth_yaw + PI)
	_retire_interior()
	GameState.push_log("You step back into the clearing. The Waking Hollow waits behind you.", "info")
	_refresh_hud()
	return true


func emerge(leader: Node3D, controller: Node) -> bool:
	if not active:
		return false
	active = false
	_set_cave_mode(false)
	left_cave = true
	entered = true
	var outside := _emerge_position()
	_teleport(leader, outside, controller, mouth_yaw + PI)
	_retire_interior()
	_apply_seal()
	_play_sfx("cave_rockfall_a", mouth_target(), 0.0, -4.0)
	if tribesman_taken:
		_spawn_follower(outside)
	GameState.push_log("Daylight! A rockfall seals the Waking Hollow behind you. Found your own place: light a Campfire anywhere you choose.", "success")
	_refresh_hud()
	return true


## Skip from the Awakening Guide: leave the cave and receive everything it would have given.
func skip_opening() -> void:
	if state != "pending":
		return
	var leader: Node3D = GameState.get_faction_leader(0) as Node3D
	var controller: Node = GameState.player_controller
	if active:
		active = false
		_set_cave_mode(false)
		if is_instance_valid(leader):
			_teleport(leader, _emerge_position(), controller, mouth_yaw + PI)
		_retire_interior()
	var needs_follower := not left_cave or not tribesman_taken
	entered = true
	left_cave = true
	if not cache_taken and is_instance_valid(leader):
		cache_taken = true
		_equip_cache(leader)
	if not boss_defeated:
		boss_defeated = true
		_grant_level_two()
	if needs_follower and is_instance_valid(leader):
		tribesman_taken = true
		_spawn_follower(leader.global_position)
	GameState.tutorial_harvest_count = maxi(int(GameState.tutorial_harvest_count), 3)
	GameState.tutorial_ordered = true
	state = "skipped"
	_apply_seal()


func handle_leader_change(old_leader: Node3D, new_leader: Node3D, controller: Node) -> void:
	if not active or old_leader == new_leader:
		return
	active = false
	_set_cave_mode(false)
	if is_instance_valid(old_leader):
		_teleport(old_leader, _exterior_spawn(), controller if controller != null and controller.leader_unit == old_leader else null)
	_retire_interior()


# ---- Interior contract shared with CaveExpedition ----------------------------------------------

func map_focus() -> Vector3:
	return mouth_target() if mouth_position.is_finite() else GameState.valley_layout.camp_position(0)


func is_cave_position(point: Vector3) -> bool:
	var local := point - INTERIOR_ORIGIN
	return point.is_finite() and Vector2(local.x, local.z).length() < Layout.SPACE_RADIUS


func is_valid_saved_actor_position(point: Vector3) -> bool:
	return _is_valid_interior_position(point)


func is_hand_l_loaned(_unit: Node = null) -> bool:
	return false


func movement_multiplier(_point: Vector3) -> float:
	return 1.0


func player_animation(_leader: Node3D, _speed: float) -> String:
	return ""


func toggle_torch(_leader: Node3D) -> bool:
	if active:
		GameState.push_log("No torch is needed here. Embers, glow fungus and daylight light the Waking Hollow.", "info")
	return active


func play_footstep(at: Vector3) -> void:
	var cue := "cave_footstep_stone_echo_b" if (_step_index & 1) == 0 else "cave_footstep_stone_echo_c"
	_step_index += 1
	_play_sfx(cue, at, 0.08, -12.0)


func rock_hit(from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, Layout.ROCK_LAYER)
	query.hit_back_faces = true
	return get_world_3d().direct_space_state.intersect_ray(query)


func ground_aim_point(origin: Vector3, direction: Vector3) -> Vector3:
	var hit := rock_hit(origin, origin + direction * 80.0)
	return hit.get("position", origin + direction * 24.0)


# ---- Save -------------------------------------------------------------------------------------

func serialize() -> Dictionary:
	if state.is_empty():
		return {}
	return {
		"state": state,
		"active": active,
		"entered": entered,
		"cache_taken": cache_taken,
		"boss_defeated": boss_defeated,
		"tribesman_taken": tribesman_taken,
		"left_cave": left_cave,
		"checkpoint": checkpoint,
		"mouth_position": CampaignSave.pack_position(mouth_position),
		"mouth_yaw": snappedf(mouth_yaw, 0.0001),
	}


## CampaignSave has already validated the block. A missing block leaves the opening off; a pending
## opening without a usable mouth is treated as completed so the campaign continues in the valley.
func restore_from_save(saved: Dictionary, leader: Node3D, controller: Node) -> void:
	reset()
	if saved.is_empty():
		_rescue_leader(leader, controller)
		return
	var mouth: Vector3 = saved.get("mouth_position", Vector3.INF)
	state = str(saved.get("state", ""))
	if not state in STATES or state.is_empty():
		state = ""
		_rescue_leader(leader, controller)
		return
	mouth_position = mouth
	mouth_yaw = float(saved.get("mouth_yaw", 0.0))
	entered = saved.get("entered") == true
	cache_taken = saved.get("cache_taken") == true
	boss_defeated = saved.get("boss_defeated") == true
	tribesman_taken = saved.get("tribesman_taken") == true
	left_cave = saved.get("left_cave") == true
	checkpoint = clampi(int(saved.get("checkpoint", 0)), 0, Layout.ROOMS.size() - 1)
	if not mouth_position.is_finite():
		if state == "pending":
			state = "completed"
			left_cave = true
		_rescue_leader(leader, controller)
		return
	_build_exterior()
	if state != "pending" or left_cave:
		_apply_seal()
	if saved.get("active") == true and state == "pending" and not left_cave and is_instance_valid(leader):
		_build_interior()
		active = true
		entered = true
		_set_cave_mode(true)
		var point := leader.global_position
		_teleport(leader, _safe_interior_position(point), controller)
	else:
		_rescue_leader(leader, controller)
	_refresh_hud()


func reset() -> void:
	if active:
		_set_cave_mode(false)
	active = false
	state = ""
	entered = false
	cache_taken = false
	boss_defeated = false
	tribesman_taken = false
	left_cave = false
	checkpoint = 0
	mouth_position = Vector3.INF
	mouth_yaw = 0.0
	_step_index = 0
	_retire_interior()
	_retire_exterior()


# ---- Transitions -------------------------------------------------------------------------------

func _enter(leader: Node3D, controller: Node) -> bool:
	if controller != null and controller.has_method("exit_build_mode"):
		controller.exit_build_mode()
	leader.is_crouching = false
	_build_interior()
	_entry_prompt_armed = false
	active = true
	entered = true
	_set_cave_mode(true)
	_teleport(leader, _local(Layout.SPAWN), controller, 0.0)
	GameState.push_log("The Waking Hollow · Embers and glow fungus light the way north to Bone-Tooth's den.", "info")
	_refresh_hud()
	return true


func _entry_refusal(leader: Node3D, controller: Node) -> String:
	if not GameState.game_active or GameState.is_paused or GameState.campaign_finished:
		return "The cave is closed while the campaign is paused."
	if controller != null and controller.is_mounted():
		return "Dismount before entering the Waking Hollow."
	if controller != null and controller.is_airborne():
		return "Land before entering the Waking Hollow."
	if leader.get("is_dead") == true or leader.get("is_wounded") == true \
			or leader.has_method("is_out_of_commission") and leader.is_out_of_commission():
		return "Your chieftain needs to recover before entering the Waking Hollow."
	if leader.get("is_arena_combatant") == true or (controller != null and controller.is_spectating_arena):
		return "Finish the Arena bout before entering the Waking Hollow."
	return ""


func _teleport(leader: Node3D, at: Vector3, controller: Node, face_yaw: float = INF) -> void:
	if controller != null:
		controller._stop_auto_travel("cave transition")
		controller.interrupt_leader_attack()
		controller._dash_timer = 0.0
	leader.velocity = Vector3.ZERO
	leader.global_position = at
	if is_finite(face_yaw):
		leader.rotation.y = face_yaw
		if controller != null:
			# Units and the camera both look along -Z of their yaw.
			controller.cam_yaw = rad_to_deg(face_yaw)
	if leader.has_method("set_first_person_view"):
		leader.set_first_person_view(controller != null and controller.is_first_person)
	if GameState.spatial_index != null:
		GameState.spatial_index.update_unit(leader)
	if controller != null:
		if is_instance_valid(controller.camera_pivot):
			controller.camera_pivot.global_position = at + Vector3(0.0, 1.4, 0.0)
		controller._last_cam_pivot = Vector3.INF
		controller._last_cam_desired = Vector3.INF
		controller._last_cam_pos = Vector3.INF
		controller._update_camera(0.0)


func _rescue_leader(leader: Node3D, controller: Node) -> void:
	if is_instance_valid(leader) and is_cave_position(leader.global_position):
		var outside := _exterior_spawn() if mouth_position.is_finite() else _find_safe_world_position(GameState.valley_layout.camp_position(0))
		_teleport(leader, outside, controller)


func _set_cave_mode(value: bool) -> void:
	if not is_instance_valid(GameState.world_node):
		return
	if GameState.world_node.has_method("set_cave_lighting"):
		GameState.world_node.set_cave_lighting(value)
	var mixer := GameState.world_node.find_child("RegionalAmbience", true, false)
	if mixer != null and mixer.has_method("set_cave_active"):
		mixer.set_cave_active(value)


func _refresh_hud() -> void:
	if is_instance_valid(GameState.hud_controller) and GameState.hud_controller.has_method("refresh_awakening_guide"):
		GameState.hud_controller.refresh_awakening_guide()


# ---- Stand-ins (replaced by the real beats in Phases 2-4) ---------------------------------------

func _take_cache_standin(leader: Node3D) -> bool:
	cache_taken = true
	_equip_cache(leader)
	if is_instance_valid(_cache_standin):
		_cache_standin.hide()
	GameState.push_log("You take the Fallen Hunter's Stone Spear and Wood Shield. (Blockout stand-in for Phase 2.)", "success")
	return true


func _defeat_boss_standin() -> bool:
	boss_defeated = true
	_grant_level_two()
	if is_instance_valid(_boss_standin):
		_boss_standin.hide()
	_open_gate()
	_play_sfx("cave_rockfall_c", _local(Vector3((Layout.GATE_A.x + Layout.GATE_B.x) * 0.5, 1.0, (Layout.GATE_A.y + Layout.GATE_B.y) * 0.5)), 0.0, -6.0)
	GameState.push_log("Bone-Tooth is down and the bone gate swings open. (Blockout stand-in for the Phase 3 fight.)", "success")
	_refresh_hud()
	return true


func _take_in_standin() -> bool:
	tribesman_taken = true
	if is_instance_valid(_captive_standin):
		_captive_standin.hide()
	GameState.push_log("The captive is freed and will follow you out of the cave. (Blockout stand-in for the Phase 4 dialogue.)", "success")
	_refresh_hud()
	return true


func _equip_cache(leader: Node3D) -> void:
	if leader.has_method("equip_loadout"):
		leader.equip_loadout("STONE_SPEAR", "__KEEP__", {"equipped_offhand_id": "WOOD_SHIELD"})


func _grant_level_two() -> void:
	if not GameState.factions.has(0):
		return
	var faction: Dictionary = GameState.factions[0]
	var need := 0.0
	if PerkSystem.get_level(faction) < 2:
		need = PerkSystem.xp_for_next_level(1) - PerkSystem.get_xp(faction)
	GameState.award_milestone_xp(0, LEVEL_MILESTONE, maxf(need, 1.0), XP_SOURCE)


func _spawn_follower(near: Vector3) -> void:
	var controllers: Dictionary = GameState.faction_controllers
	var fc0: Node = controllers.get(0)
	if not is_instance_valid(fc0) or not fc0.has_method("spawn_colonist"):
		return
	var spot := _find_safe_world_position(near + Basis(Vector3.UP, mouth_yaw) * Vector3(1.8, 0.0, 1.2))
	var lineage := int(GameState.factions[0].get("primary_lineage", Data.Lineage.CRAG_BORN))
	var unit: Node = fc0.spawn_colonist(spot, lineage, Data.Gender.FEMALE, Data.Role.FORAGER)
	if is_instance_valid(unit):
		GameState.push_log("%s joins your tribe and follows you into the valley." % str(unit.get("unit_name")), "success")


# ---- Exterior mouth ----------------------------------------------------------------------------

func _facing() -> Vector3:
	return Vector3(sin(mouth_yaw), 0.0, cos(mouth_yaw))


func _exterior_spawn() -> Vector3:
	return _find_safe_world_position(mouth_position + _facing() * SPAWN_DISTANCE)


func _emerge_position() -> Vector3:
	return _find_safe_world_position(mouth_position + Basis(Vector3.UP, mouth_yaw) * Vector3(6.5, 0.0, 4.5))


func _choose_mouth_site(camp: Vector3) -> Dictionary:
	var nav: RefCounted = GameState.get_overhaul_navigation()
	if nav == null:
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("waking_hollow:%d" % int(GameState.campaign_seed))
	var start := rng.randf() * TAU
	for distance: float in [11.0, 13.5, 9.0, 16.0, 19.5, 24.0]:
		for i in 16:
			var angle := start + TAU * float(i) / 16.0
			var away := Vector3(cos(angle), 0.0, sin(angle))
			var center: Vector3 = nav.ground(camp + away * distance)
			# The mouth faces back toward the Awakening clearing.
			var yaw := atan2(-away.x, -away.z)
			if _site_is_clear(center, yaw):
				return {"at": center, "yaw": yaw}
	return {}


func _site_is_clear(center: Vector3, yaw: float) -> bool:
	var nav: RefCounted = GameState.get_overhaul_navigation()
	var basis := Basis(Vector3.UP, yaw)
	var low := INF
	var high := -INF
	var lane_low := INF
	var lane_high := -INF
	for ix in range(-4, 5):
		for iz in range(-4, 7):
			var local := Vector3(float(ix) * 1.75, 0.0, float(iz) * 1.5)
			var point: Vector3 = nav.ground(center + basis * local)
			if not _world_position_is_safe(point):
				return false
			low = minf(low, point.y)
			high = maxf(high, point.y)
			if absi(ix) <= 1 and iz >= -1:
				lane_low = minf(lane_low, point.y)
				lane_high = maxf(lane_high, point.y)
	if high - low > 3.2 or lane_high - lane_low > 1.1:
		return false
	# Keep the mouth clear of unique landmarks, which the world generator still tracks.
	if GameState.resources_container != null:
		for child: Node in GameState.resources_container.get_children():
			if child is Node3D and str(child.get_meta("node_type", "")) in PROTECTED_NODE_TYPES 					and (child as Node3D).global_position.distance_squared_to(center) < LANDMARK_CLEARANCE * LANDMARK_CLEARANCE:
				return false
	return true


func _clear_mouth_ground() -> void:
	if GameState.resources_container == null:
		return
	var basis := Basis(Vector3.UP, mouth_yaw)
	var removed := 0
	for child: Node in GameState.resources_container.get_children():
		if not child is Node3D or str(child.get_meta("node_type", "")) in [""] + PROTECTED_NODE_TYPES \
				or child.has_meta("player_node_id"):
			continue
		var local := basis.inverse() * ((child as Node3D).global_position - mouth_position)
		if absf(local.x) <= 9.0 and local.z >= -8.0 and local.z <= SPAWN_DISTANCE + 4.0:
			GameState.resources_container.remove_child(child)
			child.queue_free()
			removed += 1
	if removed > 0:
		GameState.rebuild_spatial_systems()


## The valley start's Day 1 wanderers are its first recruits. Here the Waking Hollow's captive replaces
## them, so the chieftain is not crowded at camp; later wanderers arrive each midnight far out in the valley.
func _remove_day_one_wanderers() -> void:
	for unit: Variant in GameState.get_faction_units(-1, false):
		if not is_instance_valid(unit) or not unit is Node3D or (unit as Node).get_parent() != GameState.units_container:
			continue
		GameState.spatial_index.unregister_unit(unit as Node3D)
		GameState.units_container.remove_child(unit)
		(unit as Node).queue_free()


func _ground_sampler() -> Callable:
	var layout: RefCounted = GameState.valley_layout
	var origin := mouth_position
	var basis := Basis(Vector3.UP, mouth_yaw)
	return func(local: Vector2) -> float:
		var world := origin + basis * Vector3(local.x, 0.0, local.y)
		return layout.at(Vector2(world.x, world.z)).y - origin.y


func _build_exterior() -> void:
	_retire_exterior()
	if not mouth_position.is_finite():
		return
	_exterior = Node3D.new()
	_exterior.name = "WakingHollowMouth"
	add_child(_exterior)
	_exterior.global_position = mouth_position
	_exterior.rotation.y = mouth_yaw
	var sites: Variant = GameState.world_node.get("_world_sites") if is_instance_valid(GameState.world_node) else null
	var ground := _ground_sampler()
	if sites is Node and (sites as Node).has_method("build_cave_mouth"):
		sites.build_cave_mouth(_exterior, ground, "forest")
		var landmark: Node3D = sites.build_cave_landmark(ground, "forest")
		landmark.name = "WakingHollowLandmark"
		_exterior.add_child(landmark)
	_rubble = Node3D.new()
	_rubble.name = "Rockfall"
	_rubble.visible = false
	_exterior.add_child(_rubble)
	var stone := Color("6f6558")
	for row: Array in [[Vector3(-1.2, 0.55, -1.1), Vector3(1.6, 1.3, 1.3)], [Vector3(0.5, 0.75, -1.3), Vector3(1.9, 1.6, 1.4)],
			[Vector3(1.45, 0.45, -0.8), Vector3(1.2, 1.0, 1.1)], [Vector3(-0.2, 1.75, -1.6), Vector3(2.6, 1.1, 1.0)],
			[Vector3(-1.7, 0.25, 0.4), Vector3(0.9, 0.6, 0.8)], [Vector3(1.0, 0.2, 0.9), Vector3(0.7, 0.45, 0.6)]]:
		_box(_rubble, "Boulder", row[0], row[1], stone.darkened(randf_range(0.0, 0.2)), 0.35)


func _apply_seal() -> void:
	if is_instance_valid(_rubble):
		_rubble.visible = true


func _retire_exterior() -> void:
	if is_instance_valid(_exterior):
		remove_child(_exterior)
		_exterior.queue_free()
	_exterior = null
	_rubble = null
	if is_instance_valid(_prompt):
		_prompt.queue_free()
	_prompt = null


func _update_exterior_prompt(leader: Node3D) -> void:
	if not is_instance_valid(_exterior):
		return
	var show := is_instance_valid(leader) and not active and GameState.game_active and not GameState.is_paused \
		and not GameState.campaign_finished and leader.global_position.distance_to(mouth_target()) <= PROMPT_REACH
	if not show:
		if is_instance_valid(_prompt):
			_prompt.hide()
		return
	if not is_instance_valid(_prompt):
		_prompt = Label3D.new()
		_prompt.name = "WakingHollowPrompt"
		_prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_prompt.font = Look.body_font()
		_prompt.font_size = 32
		# Readable from the spawn 6.5 m out through the pixel filter, above the nameplate and guide diamond in both views.
		# Fixed screen size: the same height from the first-person eye and the farther third-person boom.
		_prompt.fixed_size = true
		_prompt.pixel_size = 0.0015
		_prompt.outline_size = 10
		_prompt.outline_modulate = Look.INK
		_prompt.no_depth_test = true
		_prompt.render_priority = 3
		_prompt.modulate = Color(1.0, 0.93, 0.48)
		_prompt.position = Vector3(0.0, 4.4, 1.2)
		_exterior.add_child(_prompt)
	if state != "pending" or left_cave:
		_prompt.text = "The Waking Hollow · sealed by rockfall"
	else:
		var refusal := _entry_refusal(leader, GameState.player_controller)
		_prompt.text = ("[%s] Enter the Waking Hollow" % Preferences.keybind_text("interact")) if refusal.is_empty() else refusal
	_prompt.show()


# ---- Interior blockout -------------------------------------------------------------------------

func _build_interior() -> void:
	if is_instance_valid(_interior):
		return
	_interior = Node3D.new()
	_interior.name = "WakingHollowInterior"
	_interior.position = INTERIOR_ORIGIN
	add_child(_interior)
	Layout.build(_interior)
	_labels.clear()
	_add_lights()
	_add_room_labels()
	_add_props()
	_update_interior_labels()


func _retire_interior() -> void:
	if is_instance_valid(_interior):
		remove_child(_interior)
		_interior.queue_free()
	_interior = null
	_gate = null
	_cache_standin = null
	_boss_standin = null
	_captive_standin = null
	_labels.clear()


func _add_lights() -> void:
	for row: Array in [
			["MouthDaylight", Vector3(0.0, 3.0, 61.5), "dfe8f2", 2.2, 12.0],
			["HollowEmbers", Layout.EMBERS + Vector3(0.0, 0.7, 0.0), "ff9a4f", 2.6, 13.0],
			["HollowFill", Vector3(4.0, 5.0, 41.0), "d9a476", 0.9, 14.0],
			["CrawlGlow", Vector3(8.0, 1.0, 33.5), "b9cfae", 1.2, 8.0],
			["LipGlow", Layout.LIP + Vector3(0.0, 0.6, 0.0), "c8d6b0", 0.9, 5.5],
			["NookGlow", Layout.NOOK + Vector3(0.0, 2.0, 0.0), "c2d4b4", 1.4, 11.0],
			["HunterCrack", Layout.HUNTER + Vector3(0.0, 5.5, 0.0), "cfe0ef", 1.9, 15.0],
			["ApproachGlow", Vector3(23.0, 2.0, -9.0), "c2d4b4", 1.1, 9.0],
			["GalleryFill", Layout.GALLERY + Vector3(0.0, 7.0, 0.0), "c9b49a", 1.7, 21.0],
			["ChasmGlow", Vector3(25.0, -3.0, -35.7), "6fd6e0", 1.6, 10.0],
			["DenFireA", Vector3(51.0, 1.2, -23.5), "ff9a4f", 2.5, 14.0],
			["DenFireB", Vector3(61.0, 1.2, -34.5), "ff8a3f", 2.5, 14.0],
			["PenGlow", Layout.PEN + Vector3(0.0, 3.5, 0.0), "e2b07c", 1.5, 14.0],
			["ExitDaylight", Layout.EXIT + Vector3(0.0, 2.2, 0.0), "eef3f7", 3.2, 16.0]]:
		var light := OmniLight3D.new()
		light.name = row[0]
		light.position = row[1]
		light.light_color = Color(row[2])
		light.light_energy = row[3]
		light.omni_range = row[4]
		light.shadow_enabled = false
		_interior.add_child(light)


func _add_room_labels() -> void:
	var numbered := ["1 · Waking Hollow", "2 · Crawl Run", "3 · Fallen Hunter", "4 · Trial Gallery",
		"5 · Bone-Tooth's Den", "6 · Captive Pen", "7 · Exit Slope"]
	for i in Layout.ROOMS.size():
		# Room names read from across a room and fade once the leader is inside it, so they never
		# stack on top of the action prompts.
		var room_label := _label("Room%d" % (i + 1), (Layout.ROOMS[i][1] as Vector3) + Vector3.UP * 4.6, 16.0, numbered[i])
		room_label.visibility_range_begin = 6.0
		room_label.visibility_range_begin_margin = 1.0
		room_label.modulate = Color("d8c7aa", 0.85)
	_label("EntryPrompt", Layout.ENTRY + Vector3(0.0, 2.9, -0.4), 7.0, "")
	_label("ExitPrompt", Layout.EXIT + Vector3.UP * 3.3, 10.0, "")
	_label("LipMarker", Layout.LIP + Vector3.UP * 1.6, 7.0, "Low lip · crouch")
	_label("CacheMarker", CACHE_POINT + Vector3.UP * 1.4, 7.0, "")
	_label("BossMarker", Layout.DEN + Vector3.UP * 3.4, 14.0, "")
	_label("CaptiveMarker", CAPTIVE_POINT + Vector3.UP * 3.0, 18.0, "")
	_label("GateMarker", Vector3(53.0, 3.0, -40.0), 12.0, "")


func _update_interior_labels() -> void:
	if not is_instance_valid(_interior):
		return
	var interact := Preferences.keybind_text("interact")
	_set_label("EntryPrompt", "[%s] Step back outside" % interact)
	_set_label("ExitPrompt", "[%s] Climb out into daylight" % interact)
	_set_label("LipMarker", "Low lip · [%s] crouch" % Preferences.keybind_text("crouch"))
	_set_label("CacheMarker", "" if cache_taken else "Fallen Hunter's spear and shield · [%s] take\n(stand-in)" % interact)
	_set_label("BossMarker", "" if boss_defeated else "Bone-Tooth, Alpha of the Hollow · [%s]\n(stand-in: the fight arrives in Phase 3)" % interact)
	_set_label("CaptiveMarker", "" if tribesman_taken else ("Captive · [%s] take in\n(stand-in: dialogue arrives in Phase 4)" % interact if boss_defeated else "A captive behind the bone fence"))
	_set_label("GateMarker", "" if boss_defeated else "Bone gate · opens when Bone-Tooth falls")


func _add_props() -> void:
	var stone := Color("5d5146")
	var bone := Color("d8cdb4")
	# Ember pit in the Waking Hollow.
	_box(_interior, "EmberPit", Layout.EMBERS + Vector3(0.0, 0.06, 0.0), Vector3(1.6, 0.12, 1.6), Color("3a2a22"), 0.0)
	var glow := _box(_interior, "Embers", Layout.EMBERS + Vector3(0.0, 0.16, 0.0), Vector3(0.9, 0.1, 0.9), Color("ff7a2a"), 0.0)
	var glow_mat := glow.material_override as StandardMaterial3D
	glow_mat.emission_enabled = true
	glow_mat.emission = Color("ff6a1f")
	glow_mat.emission_energy_multiplier = 2.0
	# Den pillars break Bone-Tooth's line of approach.
	for at: Vector2 in Layout.DEN_PILLARS:
		_box(_interior, "DenPillar", Vector3(at.x, 4.0, at.y), Vector3(1.8, 8.0, 1.8), stone, 1.0)
	# The chasm keeps the captive in sight but out of reach until the gate opens.
	_barrier("ChasmLipNear", Layout.CHASM_NEAR[0], Layout.CHASM_NEAR[1], 0.55, stone.darkened(0.15), true)
	_barrier("BoneFence", Layout.CHASM_FAR[0], Layout.CHASM_FAR[1], 1.5, bone, false)
	_gate = _barrier("BoneGate", Layout.GATE_A, Layout.GATE_B, 3.4, bone, false)
	if boss_defeated:
		_open_gate()
	_cache_standin = _box(_interior, "FallenHunterCache", CACHE_POINT + Vector3(0.0, 0.25, 0.0), Vector3(1.4, 0.5, 0.8), Color("8a6a48"), 0.0)
	_cache_standin.visible = not cache_taken
	_boss_standin = _standin("BoneToothStandIn", Layout.DEN, Color("7a3326"), 1.2)
	_boss_standin.visible = not boss_defeated
	_captive_standin = _standin("CaptiveStandIn", CAPTIVE_POINT, Color("b9a07c"), 1.0)
	_captive_standin.visible = not tribesman_taken
	# Daylight at both ends of the route.
	for row: Array in [[Layout.ENTRY + Vector3(0.0, 1.6, 1.3), Vector3(4.6, 3.6, 0.1)], [Layout.EXIT + Vector3(0.0, 1.4, -1.3), Vector3(7.0, 3.6, 0.1)]]:
		var daylight := _box(_interior, "Daylight", row[0], row[1], Color("eef3f7"), 0.0)
		var mat := daylight.material_override as StandardMaterial3D
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.emission_enabled = true
		mat.emission = Color("f4f7fa")
		mat.emission_energy_multiplier = 1.6


func _open_gate() -> void:
	if not is_instance_valid(_gate):
		return
	_gate.hide()
	for body in _gate.find_children("*", "CollisionObject3D", true, false):
		(body as CollisionObject3D).collision_layer = 0


## A wall of posts across a portal. Solid ones are low rock lips; the rest are bone posts.
func _barrier(label: String, a: Vector2, b: Vector2, height: float, color: Color, solid_lip: bool) -> Node3D:
	var root := Node3D.new()
	root.name = label
	_interior.add_child(root)
	var mid := (a + b) * 0.5
	var along := b - a
	var yaw := atan2(along.x, along.y)
	var base_y: float = Layout.floor_y(mid)
	if solid_lip:
		_box(root, "Lip", Vector3(mid.x, base_y + height * 0.5, mid.y), Vector3(0.6, height, along.length()), color, 0.0).rotation.y = yaw
	else:
		var posts := maxi(3, ceili(along.length() / 0.8))
		for i in posts + 1:
			var t := float(i) / float(posts)
			var at := a.lerp(b, t)
			_box(root, "Post", Vector3(at.x, base_y + height * 0.5, at.y), Vector3(0.18, height * (0.85 + 0.15 * sin(float(i) * 2.3)), 0.18), color, 0.0)
	# One invisible collider spans the whole portal, tall enough that nothing climbs over it.
	var body := StaticBody3D.new()
	body.name = "Collision"
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = Vector3(mid.x, base_y + 1.6, mid.y)
	body.rotation.y = yaw
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.5, 3.2, along.length() + 0.6)
	shape.shape = box
	body.add_child(shape)
	root.add_child(body)
	return root


func _standin(label: String, at: Vector3, color: Color, scale_factor: float) -> Node3D:
	var root := Node3D.new()
	root.name = label
	root.position = at
	_interior.add_child(root)
	var body := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.38 * scale_factor
	capsule.height = 1.8 * scale_factor
	body.mesh = capsule
	body.position = Vector3(0.0, 0.9 * scale_factor, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	body.material_override = mat
	root.add_child(body)
	return root


func _box(parent: Node3D, label: String, at: Vector3, size: Vector3, color: Color, solid: float) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = label
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.position = at
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.95
	mesh.material_override = mat
	parent.add_child(mesh)
	if solid > 0.0:
		var body := StaticBody3D.new()
		body.name = "Collision"
		body.collision_layer = 1 | Layout.ROCK_LAYER
		body.collision_mask = 0
		var shape := CollisionShape3D.new()
		var hit := BoxShape3D.new()
		hit.size = size * solid
		shape.shape = hit
		body.add_child(shape)
		mesh.add_child(body)
	return mesh


func _label(key: String, at: Vector3, reach: float, text: String) -> Label3D:
	var marker := Label3D.new()
	marker.name = key
	marker.position = at
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.font_size = 32
	marker.outline_size = 10
	marker.pixel_size = 0.0068
	marker.modulate = Color("f1ddbf")
	marker.visibility_range_end = reach
	marker.visibility_range_end_margin = 1.0
	marker.text = text
	_interior.add_child(marker)
	_labels[key] = marker
	return marker


func _set_label(key: String, text: String) -> void:
	var marker: Label3D = _labels.get(key)
	if is_instance_valid(marker) and marker.text != text:
		marker.text = text
		if key != "EntryPrompt":
			marker.visible = not text.is_empty()


# ---- Positions ---------------------------------------------------------------------------------

func _local(offset: Vector3) -> Vector3:
	return INTERIOR_ORIGIN + offset


func _near(local: Vector3, anchor: Vector3, reach: float) -> bool:
	return Vector2(local.x - anchor.x, local.z - anchor.z).length() <= reach and absf(local.y - anchor.y) <= 3.0


func _is_valid_interior_position(point: Vector3) -> bool:
	if not point.is_finite():
		return false
	var local := point - INTERIOR_ORIGIN
	if local.y < -0.3 or local.y > 12.0:
		return false
	return not Layout.walkable_sector_at(Vector2(local.x, local.z)).is_empty()


func _safe_interior_position(point: Vector3) -> Vector3:
	if not _is_valid_interior_position(point):
		return _checkpoint_position()
	var local := point - INTERIOR_ORIGIN
	local.y = Layout.floor_y(Vector2(local.x, local.z)) + 0.04
	return _local(local)


func _checkpoint_position() -> Vector3:
	if checkpoint <= 0:
		return _local(Layout.SPAWN)
	var anchor: Vector3 = Layout.ROOMS[clampi(checkpoint, 0, Layout.ROOMS.size() - 1)][1]
	return _local(Vector3(anchor.x, Layout.floor_y(Vector2(anchor.x, anchor.z)) + 0.04, anchor.z))


func _find_safe_world_position(origin: Vector3) -> Vector3:
	var nav: RefCounted = GameState.get_overhaul_navigation()
	if nav == null:
		return GameState.valley_layout.camp_position(0)
	var offsets: Array[Vector3] = [Vector3.ZERO, Vector3(0, 0, 2.5), Vector3(3.5, 0, 0), Vector3(-3.5, 0, 0),
		Vector3(0, 0, 5.0), Vector3(5.0, 0, 4.0), Vector3(-5.0, 0, 4.0), Vector3(0, 0, -3.0),
		Vector3(7.0, 0, 0), Vector3(-7.0, 0, 0)]
	for offset: Vector3 in offsets:
		var candidate: Vector3 = nav.ground(origin + offset)
		if _world_position_is_safe(candidate):
			return candidate
	return nav.ground(GameState.valley_layout.camp_position(0))


func _world_position_is_safe(point: Vector3) -> bool:
	var nav: RefCounted = GameState.get_overhaul_navigation()
	if nav == null or not point.is_finite():
		return false
	var cell: Vector2i = nav.world_to_cell(point)
	var blocked_flags := Walkability.OUTSIDE | Walkability.SLOPE | Walkability.DEEP_WATER | Walkability.CLIFF | Walkability.LAVA
	return (nav.terrain_flags(cell) & blocked_flags) == 0 and (nav.contact_flags(point) & blocked_flags) == 0 and not nav.is_cell_blocked(cell)


func _play_sfx(cue: String, at: Vector3, jitter: float = 0.07, volume_db: float = -2.0) -> void:
	var manager := get_node_or_null("/root/SoundManager")
	if manager != null and manager.has_method("play_sfx_3d"):
		manager.play_sfx_3d(cue, at, jitter, volume_db)
