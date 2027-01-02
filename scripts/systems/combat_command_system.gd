extends Node

const Data = preload("res://scripts/core/game_data.gd")
const MountedSteering = preload("res://scripts/entities/mounted_steering.gd")
const GroundRiding = preload("res://scripts/entities/ground_riding.gd")
const ScoutAutopilot = preload("res://scripts/entities/scout_autopilot.gd")

signal selection_changed(selected_class: int, last_order: int, fire_at_will: bool, warhorn: bool)

const RALLY_COLOR := Color("86e2cb")
const CombatVFX = preload("res://scripts/core/combat_vfx.gd")
const ORDER_CALL_COLOR := Color(0.95, 0.88, 0.62)
const ORDER_WAR_CRY_SECONDS := 1.1
const RALLY_WINDOW := 45.0
const RALLY_SLOT_SPACING := 1.8
const RALLY_SLOT_RINGS := 6

var selected_warrior_class: int = -1 # -1 = All Warriors
var last_issued_order: int = GameData.SquadOrder.FOLLOW
var global_fire_at_will: bool = true
var _rally_marker: Node3D
var _reforming_units: Dictionary = {}
var _rally_remaining := 0.0
## The chieftain's travel direction, kept while they stand still.
var follow_heading := Vector3.FORWARD
var _follow_riders: Array = []
var _follow_frame := -1


## One order context per commander, including independent Rally and rider caches.
var slot := 1
var _second: Node


func for_slot(requested: int) -> Node:
	if requested == slot:
		return self
	if slot != 1 or requested != 2 or GameState.second_player_id() <= 0:
		return null
	if not is_instance_valid(_second):
		_second = get_script().new()
		_second.slot = 2
		_second.name = "SecondCommander"
		add_child(_second)
	return _second


func _owns(unit: Node) -> bool:
	return unit.commander_slot == slot and unit.unit_id != GameState.second_player_id() and not unit.is_leader and not unit.has_meta("personal_party_duty")


func _ready() -> void:
	if slot == 1:
		GameState.combat_command_system = self
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	if not GameState.game_active or GameState.campaign_finished:
		_clear_rally()
		return
	if GameState.is_paused:
		return
	_rally_remaining -= delta
	if _rally_remaining <= 0.0:
		_clear_rally()
		return
	for id in _reforming_units.keys():
		var unit := instance_from_id(id) as Node
		if not _can_reform(unit) or unit.squad_order != GameData.SquadOrder.HOLD:
			_reforming_units.erase(id)
	if _reforming_units.is_empty():
		_clear_rally()


func _play_ui_sfx(cue: String, pitch_jitter: float = 0.04) -> void:
	var sm: Node = GameState.get_node_or_null("/root/SoundManager")
	if sm != null:
		sm.play_ui_sfx(cue, pitch_jitter)


func serialize() -> Dictionary:
	var state := {
		"selected_warrior_class": selected_warrior_class,
		"last_issued_order": last_issued_order,
		"global_fire_at_will": global_fire_at_will,
	}
	if is_instance_valid(_second):
		state["second"] = _second.serialize()
	return state


func restore_from_save(saved: Dictionary) -> void:
	_follow_frame = -1
	_follow_riders.clear()
	if slot == 1:
		if GameState.second_player_id() > 0:
			for_slot(2).restore_from_save(saved.get("second", {}))
		elif is_instance_valid(_second):
			remove_child(_second)
			_second.queue_free()
			_second = null
	_clear_rally()
	selected_warrior_class = int(saved.get("selected_warrior_class", -1))
	last_issued_order = int(saved.get("last_issued_order", GameData.SquadOrder.FOLLOW))
	global_fire_at_will = bool(saved.get("global_fire_at_will", true))
	selection_changed.emit(selected_warrior_class, last_issued_order, global_fire_at_will, GameState.warhorn_active)


func select_squad(w_class: int) -> void:
	selected_warrior_class = w_class
	_play_ui_sfx("ui_click", 0.04)
	var label := "All Warriors"
	if w_class == GameData.RIDERS_SQUAD:
		label = "Riders"
	elif w_class >= 0:
		label = GameData.WARRIOR_CLASS_NAMES.get(w_class, "Warriors") + "s"
	GameState.push_log("Selected Squad: %s" % label, "info")
	selection_changed.emit(selected_warrior_class, last_issued_order, global_fire_at_will, GameState.warhorn_active)


func issue_player_order(order: int) -> void:
	_play_ui_sfx("ui_click", 0.04)
	var leader := GameState.commander(slot)
	if leader == null:
		return
	var origin: Vector3 = GameState.get_faction_world_anchor(0) if slot == 1 else GameState.actor_focus(leader)
	issue_order(order, origin)


func _selected_squad() -> Array[Node]:
	var squad: Array[Node] = []
	if slot == 2 and GameState.commander(slot) == null:
		return squad
	for u in GameState.get_faction_units(0, true):
		var warrior_class := _command_class(u)
		if warrior_class >= 0 and (selected_warrior_class < 0 or warrior_class == selected_warrior_class):
			squad.append(u)
	return squad


func _command_class(unit: Node) -> int:
	if not _owns(unit) or unit.is_child or unit.is_arena_combatant or unit.is_out_of_commission() or not unit.scout_task.is_empty():
		return -1
	if unit.role == GameData.Role.WARRIOR:
		return GameData.RIDERS_SQUAD if GroundRiding.rides_ground(unit) else int(unit.warrior_class)
	return GameData.WarriorClass.SPEARMAN if GameState.warhorn_active else -1


func get_squad_status() -> Dictionary:
	var counts := {-1: 0}
	var order := -1
	var mixed := false
	var reforming := 0
	for unit in GameState.get_faction_units(0, true):
		var warrior_class := _command_class(unit)
		if warrior_class < 0:
			continue
		counts[-1] += 1
		counts[warrior_class] = int(counts.get(warrior_class, 0)) + 1
		if selected_warrior_class < 0 or warrior_class == selected_warrior_class:
			mixed = mixed or (order >= 0 and order != unit.squad_order)
			order = int(unit.squad_order)
			reforming += int(is_reforming(unit))
	var count := int(counts.get(selected_warrior_class, 0))
	var caption: String = "No available warriors" if count == 0 else (
		"Mixed" if mixed else GameData.SQUAD_ORDER_NAMES[order])
	if reforming > 0:
		caption = "Rallying %d/%d" % [reforming, count]
	return {"counts": counts, "order": -1 if mixed or reforming > 0 else order,
		"selected_count": count, "caption": caption, "rally_point": get_rally_position() if reforming > 0 else null}


func issue_order(order: int, leader_pos: Vector3) -> void:
	last_issued_order = order
	var squad := _selected_squad()
	if order == GameData.SquadOrder.HOLD:
		_form_hold_wedge(squad, leader_pos)
	for u in squad:
		finish_reform(u)
		u.squad_order = order
		if order == GameData.SquadOrder.RETREAT:
			u.clear_combat_target()
		if order == GameData.SquadOrder.HOLD and not _is_riding(u):
			u.hold_position = GameState.ground_for_overhaul(leader_pos + Vector3(randf_range(-3.0, 3.0), 0.0, randf_range(-3.0, 3.0)))

	SoundManager.play_order_acknowledgement(squad)
	var order_name: String = GameData.SQUAD_ORDER_NAMES.get(order, "Order")
	# Job 35: each warrior calls the order out, so the squad reads at a glance. Charge is a war cry.
	for u in squad:
		CombatVFX.spawn_damage_popup(u, order_name + "!", ORDER_CALL_COLOR, 0.85, 1.6)
		if order == GameData.SquadOrder.CHARGE and not u._mounted and u._npc_melee_swing == null:
			u.village_emote = "WAR_CRY"
			u.village_emote_seconds = ORDER_WAR_CRY_SECONDS
	var message := "%s · %d %s" % [order_name, squad.size(), "warrior" if squad.size() == 1 else "warriors"]
	if squad.is_empty():
		message = "%s · No available warriors" % order_name
	GameState.push_log(message, "info")
	selection_changed.emit(selected_warrior_class, last_issued_order, global_fire_at_will, GameState.warhorn_active)


## Returns an empty string on success or a reason to show on the World Map.
func issue_rally(point: Vector3) -> String:
	if not GameState.game_active or GameState.is_paused or GameState.campaign_finished or not GameState.valley_nav.is_ready():
		return "Rally is available during active play."
	if not point.is_finite() or not _is_rally_ground(point):
		return "Choose walkable ground within the valley."
	var destination := GameState.ground_for_overhaul(point)
	var squad := _selected_squad().filter(_can_reform)
	if squad.is_empty():
		return "The selected squad has no available warriors."
	var riders := squad.filter(_is_riding)
	var walkers := squad.filter(func(u: Node) -> bool: return not _is_riding(u))
	var slots := _rally_slots(destination, walkers.size())
	var heading := _direction_from(squad, destination)
	if slot == 2:
		heading = _direction_from([GameState.commander(slot)], destination)
	var wedge := _wedge_slots(_wedge_apex(destination, walkers.size(), heading), heading, riders)
	if slots.size() < walkers.size() or wedge.size() < riders.size():
		return "Choose more open ground for this squad."

	_clear_rally()
	last_issued_order = GameData.SquadOrder.HOLD
	_assign_slots(walkers, slots)
	_assign_slots(riders, wedge)
	for unit in squad:
		unit.clear_combat_target()
		unit.squad_order = GameData.SquadOrder.HOLD
		unit._hold_heading = heading
		unit._nav_revision = -1
		_reforming_units[unit.get_instance_id()] = true

	if _rally_marker == null:
		_build_rally_marker()
	_rally_marker.global_position = destination
	_rally_marker.show()
	_rally_remaining = RALLY_WINDOW
	set_physics_process(true)
	_play_ui_sfx("warhorn", 0.03)
	GameState.push_log("Rally ordered for %d warriors." % squad.size(), "info")
	selection_changed.emit(selected_warrior_class, last_issued_order, global_fire_at_will, GameState.warhorn_active)
	return ""


## Send the nearest free scout. Returns an empty string on success or a reason to show on the World Map.
func issue_scout(point: Vector3) -> String:
	if slot == 2 and GameState.commander(slot) == null:
		return "Commander unavailable."
	if not GameState.game_active or GameState.is_paused or GameState.campaign_finished:
		return "Scout is available during active play."
	var limit := GameState.valley_layout.unit_half_extent
	if not point.is_finite() or absf(point.x) > limit or absf(point.z) > limit:
		return "Choose a point within the valley."
	if GameState.is_chieftain_trial_active():
		return "Scout is disabled during a Chieftain's Trial."
	var reason := ""
	var best: Node3D
	var best_score := INF
	for unit: Node3D in GameState.get_faction_units(0, true):
		if not _owns(unit) or not ScoutAutopilot.has_flyer(unit):
			continue
		var problem := ScoutAutopilot.refusal(unit)
		if not problem.is_empty():
			reason = problem if reason.is_empty() else reason
			continue
		var offset: Vector3 = point - unit.global_position
		# A scout already out takes the order only when no scout is free.
		var score := Vector2(offset.x, offset.z).length() + (0.0 if unit.scout_task.is_empty() else 100000.0)
		if score < best_score:
			best_score = score
			best = unit
	if best == null:
		return reason if not reason.is_empty() else "No warrior is bonded to a scout bird."
	ScoutAutopilot.order(best, GameState.ground_for_overhaul(point), ScoutAutopilot.home_point(best._bonded_mount))
	finish_reform(best)
	_play_ui_sfx("warhorn", 0.03)
	GameState.push_log("%s flies out to scout." % best.unit_name, "info")
	selection_changed.emit(selected_warrior_class, last_issued_order, global_fire_at_will, GameState.warhorn_active)
	return ""


func _is_riding(unit: Node) -> bool:
	return unit._mounted and GroundRiding.rides_ground(unit)


func _assign_slots(units: Array, slots: Array[Vector3]) -> void:
	for unit in units:
		var closest := 0
		var best_distance := INF
		var unit_pos: Vector3 = unit.global_position
		for i in range(slots.size()):
			var distance := unit_pos.distance_squared_to(slots[i])
			if distance < best_distance:
				best_distance = distance
				closest = i
		unit.hold_position = slots.pop_at(closest)


func _direction_from(units: Array, destination: Vector3) -> Vector3:
	var sum := Vector3.ZERO
	for unit in units:
		sum += unit.global_position
	var offset := destination - sum / maxf(1.0, float(units.size()))
	offset.y = 0.0
	return offset.normalized() if offset.length_squared() > 1.0 else follow_heading


## Riders form up behind any warriors on foot who share the destination.
func _wedge_apex(destination: Vector3, walkers: int, heading: Vector3) -> Vector3:
	if walkers == 0:
		return destination
	var rings := ceilf((sqrt(float(walkers)) - 1.0) * 0.5)
	return GameState.ground_for_overhaul(destination - heading * (rings * RALLY_SLOT_SPACING + MountedSteering.WEDGE_SPACING))


## Walkable wedge slots, skipping positions on blocked ground.
func _wedge_slots(apex: Vector3, heading: Vector3, riders: Array) -> Array[Vector3]:
	var slots: Array[Vector3] = []
	var nav = _rider_navigation(riders)
	if riders.is_empty() or not _is_rally_ground(apex, nav):
		return slots
	var spacing := MountedSteering.wedge_spacing(riders)
	var apex_cell: Vector2i = nav.world_to_cell(apex)
	for i in range(riders.size() * 3 + 12):
		var slot := GameState.ground_for_overhaul(apex + MountedSteering.wedge_offset(i, heading, spacing))
		if i == 0 or (_is_rally_ground(slot, nav) and nav.has_line_of_sight(apex_cell, nav.world_to_cell(slot)) and nav.has_gate_clearance(apex, slot)):
			slots.append(slot)
			if slots.size() == riders.size():
				break
	return slots


func _form_hold_wedge(squad: Array[Node], leader_pos: Vector3) -> void:
	var riders := squad.filter(_is_riding)
	if riders.is_empty():
		return
	_track_heading(GameState.commander(slot))
	var slots := _wedge_slots(GameState.ground_for_overhaul(leader_pos), follow_heading, riders)
	if slots.size() < riders.size():
		for unit in riders:
			unit.hold_position = GameState.ground_for_overhaul(unit.global_position)
	else:
		_assign_slots(riders, slots)
	for unit in riders:
		unit._hold_heading = follow_heading


func _track_heading(leader: Node3D) -> void:
	if not is_instance_valid(leader):
		return
	var direction: Vector3 = leader.velocity
	direction.y = 0.0
	if direction.length_squared() < 0.25:
		direction = -leader.global_basis.z
		direction.y = 0.0
	if direction.length_squared() > 0.01:
		follow_heading = direction.normalized()


## A riding follower's place in the wedge behind the chieftain, or INF when it has none.
func rider_follow_slot(unit: Node, leader: Node3D) -> Vector3:
	var frame := Engine.get_physics_frames()
	if _follow_frame != frame:
		_follow_frame = frame
		_track_heading(leader)
		_follow_riders = GameState.get_faction_units(0, true).filter(func(u: Node) -> bool:
			return _owns(u) and _is_riding(u) and u.squad_order == GameData.SquadOrder.FOLLOW)
		_follow_riders.sort_custom(func(a: Node, b: Node) -> bool: return a.unit_id < b.unit_id)
	var index := _follow_riders.find(unit)
	if index < 0:
		return Vector3.INF
	var leader_anchor := GameState.get_faction_world_anchor(0) if slot == 1 else GameState.actor_focus(leader)
	var apex: Vector3 = leader_anchor - follow_heading * MountedSteering.FOLLOW_TRAIL
	var slot := apex + MountedSteering.wedge_offset(index, follow_heading, MountedSteering.wedge_spacing(_follow_riders))
	for point: Vector3 in [slot, apex]:
		if _is_rally_ground(point, unit.agent_navigation()):
			return GameState.ground_for_overhaul(point)
	return Vector3.INF


func get_rally_position() -> Variant:
	return _rally_marker.global_position if _rally_remaining > 0.0 else null


func is_reforming(unit: Node) -> bool:
	return _reforming_units.has(unit.get_instance_id())


func finish_reform(unit: Node) -> void:
	if _reforming_units.erase(unit.get_instance_id()) and _reforming_units.is_empty():
		_clear_rally()


func _clear_rally() -> void:
	_reforming_units.clear()
	_rally_remaining = 0.0
	if _rally_marker != null:
		_rally_marker.hide()
	set_physics_process(false)


func _can_reform(unit: Node) -> bool:
	return is_instance_valid(unit) and not unit.is_queued_for_deletion() and unit.faction_id == 0 \
		and _owns(unit) and not (unit.is_dead or unit.is_wounded or unit.is_leader or unit.is_child or unit.is_arena_combatant or unit.is_out_of_commission()) \
		and (unit.role == GameData.Role.WARRIOR or unit._is_warhorn_militia())


## Slots use the strictest layer in the squad, so the wedge keeps its shape.
func _rider_navigation(riders: Array) -> RefCounted:
	for rider in riders:
		if rider.is_on_large_mount:
			return rider.agent_navigation()
	return GameState.valley_nav


func _is_rally_ground(point: Vector3, nav: RefCounted = GameState.valley_nav) -> bool:
	var limit := GameState.valley_layout.unit_half_extent
	return absf(point.x) <= limit and absf(point.z) <= limit \
		and not nav.is_cell_blocked(nav.world_to_cell(point)) and nav.has_gate_clearance(point, point)


func _rally_slots(center: Vector3, count: int) -> Array[Vector3]:
	var slots: Array[Vector3] = []
	if count == 0:
		return slots
	slots.append(center)
	if count == 1:
		return slots
	var nav = GameState.valley_nav
	var center_cell: Vector2i = nav.world_to_cell(center)
	for ring in range(1, RALLY_SLOT_RINGS + 1):
		for z in range(-ring, ring + 1):
			for x in range(-ring, ring + 1):
				if maxi(absi(x), absi(z)) != ring:
					continue
				var slot := GameState.ground_for_overhaul(center + Vector3(x, 0, z) * RALLY_SLOT_SPACING)
				if _is_rally_ground(slot) and nav.has_line_of_sight(center_cell, nav.world_to_cell(slot)) and nav.has_gate_clearance(center, slot):
					slots.append(slot)
					if slots.size() == count:
						return slots
	return slots


func _build_rally_marker() -> void:
	_rally_marker = Node3D.new()
	_rally_marker.name = "WarbandRallyMarker"
	add_child(_rally_marker)

	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 1.3
	ring_mesh.outer_radius = 1.5
	ring_mesh.rings = 24
	ring_mesh.ring_segments = 6
	var material := StandardMaterial3D.new()
	material.albedo_color = RALLY_COLOR
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var ring := MeshInstance3D.new()
	ring.mesh = ring_mesh
	ring.material_override = material
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position.y = 0.14
	_rally_marker.add_child(ring)

	var label := Label3D.new()
	label.text = "Rally"
	label.modulate = RALLY_COLOR
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 40
	label.pixel_size = 0.018
	label.outline_size = 8
	label.position.y = 2.6
	label.layers = 0
	_rally_marker.add_child(label)


func toggle_fire_at_will() -> void:
	if GameState.is_gauntlet_review():
		return
	if slot == 2 and GameState.commander(slot) == null:
		return
	global_fire_at_will = not global_fire_at_will
	_play_ui_sfx("ui_click", 0.04)
	for u in GameState.get_faction_units(0, true):
		if _owns(u):
			u.fire_at_will = global_fire_at_will
	GameState.push_log("Archers: %s" % ("Fire at Will" if global_fire_at_will else "Hold Fire"), "info")
	selection_changed.emit(selected_warrior_class, last_issued_order, global_fire_at_will, GameState.warhorn_active)


func toggle_warhorn() -> void:
	if GameState.is_gauntlet_review():
		return
	if slot != 1:
		return
	GameState.warhorn_active = not GameState.warhorn_active
	for u in GameState.get_faction_units(0, true):
		if u.role != GameData.Role.WARRIOR and not u.is_leader and not u.is_caveman and not u.is_child:
			u.recalculate_stats(false)
		if not u.is_arena_combatant and not u.is_out_of_commission() and u._is_warhorn_militia():
			u.squad_order = GameData.SquadOrder.GUARD_BASE
	if GameState.warhorn_active:
		_play_ui_sfx("warhorn", 0.03)
		GameState.push_log("WARHORN SOUNDED! Civilians defend the colony with their work tools.", "warning")
	else:
		_play_ui_sfx("ui_click", 0.04)
		GameState.push_log("Warhorn stood down. Civilians return to their tasks.", "info")
	selection_changed.emit(selected_warrior_class, last_issued_order, global_fire_at_will, GameState.warhorn_active)


func enlighten_captured_caveman() -> bool:
	if not GameState.factions.has(0):
		return false
	var f0: Dictionary = GameState.factions[0]
	if int(f0.get("captured_cavemen", 0)) <= 0:
		GameState.push_log("No captured cavemen waiting for enlightenment.", "warning")
		return false
	if GameState.get_faction_units(0, true).size() >= GameState.get_max_population_cap(0):
		GameState.push_log("Your tribe has reached its population limit.", "warning")
		return false
	if not GameState.has_building(0, "CAMPFIRE", true) and not GameState.has_building(0, "SACRED_TOTEM", true):
		GameState.push_log("Build a Campfire or Sacred Totem first to enlighten captives!", "warning")
		return false
	var cost := Data.without_deferred_costs({"food": 8, "faith": 5})
	if not GameState.spend_resources(0, cost):
		GameState.push_log("Need 8 Food and 5 Faith to enlighten a captured caveman." if Data.FAITH_ENABLED else "Need 8 Food to enlighten a captured caveman.", "warning")
		return false

	f0["captured_cavemen"] = int(f0["captured_cavemen"]) - 1
	var fc = GameState.faction_controllers.get(0)
	if fc != null and fc.has_method("spawn_colonist"):
		var pos: Vector3 = f0["camp_position"] + Vector3(randf_range(-2.5, 2.5), 0.0, randf_range(-2.5, 2.5))
		var gender := GameData.Gender.MALE if randf() < 0.5 else GameData.Gender.FEMALE
		var unit = fc.spawn_colonist(pos, GameData.Lineage.CAVEMAN, gender, GameData.Role.FORAGER, false, false)
		if unit != null:
			if GameState.has_tenet(0, "KINSHIP"):
				unit.weapon_tier = maxi(unit.weapon_tier, 2)
			GameState.apply_recruit_perks(0, unit)
			GameState.award_xp(0, 8.0, "Enlightened captive")
		GameState.push_log("Enlightened a captured Caveman! %s joined your tribe." % (unit.unit_name if unit else "A convert"), "success")
	GameState.resources_changed.emit(0)
	return true


func send_gift(target_fid: int) -> void:
	if not GameState.spend_resources(0, {"food": 20, "wood": 15}):
		GameState.push_log("Need 20 Food & 15 Wood to send a tribal gift.", "warning")
		return
	GameState.add_resource(target_fid, "food", 20.0)
	GameState.add_resource(target_fid, "wood", 15.0)
	GameState.modify_opinion(0, target_fid, 25)
	GameState.push_log("Sent gifts to %s (+25 Opinion)." % GameState.factions[target_fid]["name"], "success")


func propose_trade(target_fid: int) -> int:
	return GameState.execute_trade(target_fid)


func preach_religion(target_fid: int) -> void:
	if not Data.FAITH_ENABLED:
		return
	if GameState.factions[0]["patron_god"] == GameData.PatronGod.NONE:
		GameState.push_log("Choose a Patron God in [R] Religion before preaching to rivals!", "warning")
		return
	if not GameState.spend_resources(0, {"faith": 15}):
		GameState.push_log("Need 15 Faith to send a Shaman Envoy.", "warning")
		return
	GameState.modify_opinion(0, target_fid, 18)
	# Chance to shift one tenet or convert small opinion
	if GameState.get_diplomatic_opinion(0, target_fid) >= 35 and randf() < 0.45:
		GameState.factions[target_fid]["patron_god"] = GameState.factions[0]["patron_god"]
		for u in GameState.get_faction_units(target_fid, true):
			u.recalculate_stats(false)
		GameState.religion_changed.emit(target_fid)
		GameState.push_log("Envoy converted %s to your Patron God!" % GameState.factions[target_fid]["name"], "success")
	else:
		GameState.push_log("Shaman preached to %s (+18 Opinion)." % GameState.factions[target_fid]["name"], "info")
	GameState.diplomacy_changed.emit()


func propose_alliance(target_fid: int) -> void:
	var op := GameState.get_diplomatic_opinion(0, target_fid)
	if op >= 35:
		if not GameState.set_diplomatic_state(0, target_fid, GameData.DiplomaticState.ALLIED):
			return
		GameState.award_milestone_xp(0, "alliance:%d" % target_fid, 65.0, "Alliance")
		GameState.push_log("%s agreed to a Tribal Alliance!" % GameState.factions[target_fid]["name"], "success")
		GameState.check_victory_conditions()
	else:
		GameState.push_log("%s refused Alliance (Need +35 Opinion; currently %d)." % [GameState.factions[target_fid]["name"], op], "warning")


func declare_war(target_fid: int) -> void:
	if GameState.has_truce(0, target_fid):
		GameState.push_log("The truce still bars a declaration of war.", "warning")
		return
	if not GameState.set_diplomatic_state(0, target_fid, GameData.DiplomaticState.AT_WAR):
		return
	GameState.modify_opinion(0, target_fid, -40)
	GameState.push_log("Declared War on %s!" % GameState.factions[target_fid]["name"], "danger")


func offer_peace_tribute(target_fid: int) -> void:
	if GameState.get_diplomatic_state(0, target_fid) != GameData.DiplomaticState.AT_WAR:
		return
	if not GameState.spend_resources(0, {"food": 25, "flint": 15}):
		GameState.push_log("Need 25 Food & 15 Flint to offer a Peace Tribute.", "warning")
		return
	GameState.add_resource(target_fid, "food", 25.0)
	GameState.add_resource(target_fid, "flint", 15.0)
	GameState.begin_truce(0, target_fid)
	GameState.modify_opinion(0, target_fid, 20)
	GameState.award_milestone_xp(0, "truce:%d" % target_fid, 25.0, "Peace tribute")
	GameState.push_log("%s accepted a two-day truce (+20 Opinion)." % GameState.factions[target_fid]["name"], "success")


func adjust_role_count(role_id: int, warrior_class_id: int, delta: int) -> bool:
	var units: Array = GameState.get_faction_units(0, true)
	if delta > 0:
		var candidate: Node = null
		# First look for a non-warrior civilian (not already the target role)
		for u in units:
			if not GameState.can_assign_player_role(u):
				continue
			if u.get("role") != GameData.Role.WARRIOR and u.get("role") != role_id:
				candidate = u
				break
		# Fallback: pull from another warrior class or any eligible adult not matching target
		if candidate == null:
			for u in units:
				if not GameState.can_assign_player_role(u):
					continue
				if role_id == GameData.Role.WARRIOR:
					if u.get("role") != GameData.Role.WARRIOR or int(u.get("warrior_class")) != warrior_class_id:
						candidate = u
						break
				elif u.get("role") != role_id:
					candidate = u
					break
		if GameState.assign_player_role(candidate, role_id, warrior_class_id):
			GameState.resources_changed.emit(0)
			return true
	elif delta < 0:
		for u in units:
			if not GameState.can_assign_player_role(u):
				continue
			if u.get("role") == role_id:
				if role_id == GameData.Role.WARRIOR and int(u.get("warrior_class")) != warrior_class_id:
					continue
				var fallback_role: int = GameData.Role.LUMBERJACK if role_id == GameData.Role.FORAGER else GameData.Role.FORAGER
				GameState.assign_player_role(u, fallback_role)
				GameState.resources_changed.emit(0)
				return true
	return false


func call_ally_to_war(ally_fid: int, enemy_fid: int) -> void:
	if not GameState.is_treaty_ally(0, ally_fid):
		return
	if not GameState.set_diplomatic_state(ally_fid, enemy_fid, GameData.DiplomaticState.AT_WAR):
		GameState.push_log("Your ally has a truce with that tribe.", "warning")
		return
	var fc = GameState.faction_controllers.get(ally_fid)
	if fc != null and fc.has_method("launch_raid_against"):
		fc.launch_raid_against(enemy_fid)
	GameState.push_log("%s marches to war against %s!" % [GameState.factions[ally_fid]["name"], GameState.factions[enemy_fid]["name"]], "success")
