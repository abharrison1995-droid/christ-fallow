extends Node

signal selection_changed(selected_class: int, last_order: int, fire_at_will: bool, warhorn: bool)

const RALLY_COLOR := Color("86e2cb")
const RALLY_WINDOW := 45.0
const RALLY_SLOT_SPACING := 1.8
const RALLY_SLOT_RINGS := 6

var selected_warrior_class: int = -1 # -1 = All Warriors
var last_issued_order: int = GameData.SquadOrder.FOLLOW
var global_fire_at_will: bool = true
var _rally_marker: Node3D
var _reforming_units: Dictionary = {}
var _rally_remaining := 0.0


func _ready() -> void:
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
	return {
		"selected_warrior_class": selected_warrior_class,
		"last_issued_order": last_issued_order,
		"global_fire_at_will": global_fire_at_will,
	}


func restore_from_save(saved: Dictionary) -> void:
	_clear_rally()
	selected_warrior_class = int(saved.get("selected_warrior_class", -1))
	last_issued_order = int(saved.get("last_issued_order", GameData.SquadOrder.FOLLOW))
	global_fire_at_will = bool(saved.get("global_fire_at_will", true))
	selection_changed.emit(selected_warrior_class, last_issued_order, global_fire_at_will, GameState.warhorn_active)


func select_squad(w_class: int) -> void:
	selected_warrior_class = w_class
	_play_ui_sfx("ui_click", 0.04)
	var label := "All Warriors"
	if w_class >= 0:
		label = GameData.WARRIOR_CLASS_NAMES.get(w_class, "Warriors") + "s"
	GameState.push_log("Selected Squad: %s" % label, "info")
	selection_changed.emit(selected_warrior_class, last_issued_order, global_fire_at_will, GameState.warhorn_active)


func issue_player_order(order: int) -> void:
	_play_ui_sfx("ui_click", 0.04)
	var leader := GameState.get_faction_leader(0)
	var origin: Vector3 = leader.global_position if leader != null else Vector3.ZERO
	issue_order(order, origin)


func _selected_squad() -> Array[Node]:
	var squad: Array[Node] = []
	for u in GameState.get_faction_units(0, true):
		var warrior_class := _command_class(u)
		if warrior_class >= 0 and (selected_warrior_class < 0 or warrior_class == selected_warrior_class):
			squad.append(u)
	return squad


func _command_class(unit: Node) -> int:
	if unit.is_leader or unit.is_child or unit.is_arena_combatant or unit.is_out_of_commission():
		return -1
	if unit.role == GameData.Role.WARRIOR:
		return int(unit.warrior_class)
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
	for u in squad:
		finish_reform(u)
		u.squad_order = order
		if order == GameData.SquadOrder.RETREAT:
			u.clear_combat_target()
		if order == GameData.SquadOrder.HOLD:
			u.hold_position = GameState.ground_for_overhaul(leader_pos + Vector3(randf_range(-3.0, 3.0), 0.0, randf_range(-3.0, 3.0)))

	var order_name: String = GameData.SQUAD_ORDER_NAMES.get(order, "Order")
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
	var slots := _rally_slots(destination, squad.size())
	if slots.size() < squad.size():
		return "Choose more open ground for this squad."

	_clear_rally()
	last_issued_order = GameData.SquadOrder.HOLD
	for unit in squad:
		var closest := 0
		var best_distance := INF
		var unit_pos: Vector3 = unit.global_position
		for i in range(slots.size()):
			var distance := unit_pos.distance_squared_to(slots[i])
			if distance < best_distance:
				best_distance = distance
				closest = i
		unit.clear_combat_target()
		unit.squad_order = GameData.SquadOrder.HOLD
		unit.hold_position = slots.pop_at(closest)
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
		and not (unit.is_dead or unit.is_wounded or unit.is_leader or unit.is_child or unit.is_arena_combatant or unit.is_out_of_commission()) \
		and (unit.role == GameData.Role.WARRIOR or unit._is_warhorn_militia())


func _is_rally_ground(point: Vector3) -> bool:
	var limit := GameState.valley_layout.unit_half_extent
	var nav = GameState.valley_nav
	return absf(point.x) <= limit and absf(point.z) <= limit \
		and not nav.is_cell_blocked(nav.world_to_cell(point)) and nav.has_gate_clearance(point, point)


func _rally_slots(center: Vector3, count: int) -> Array[Vector3]:
	var slots: Array[Vector3] = [center]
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
	_rally_marker.add_child(label)


func toggle_fire_at_will() -> void:
	global_fire_at_will = not global_fire_at_will
	_play_ui_sfx("ui_click", 0.04)
	for u in GameState.get_faction_units(0, true):
		if u.get("is_leader") != true:
			u.fire_at_will = global_fire_at_will
	GameState.push_log("Archers: %s" % ("Fire at Will" if global_fire_at_will else "Hold Fire"), "info")
	selection_changed.emit(selected_warrior_class, last_issued_order, global_fire_at_will, GameState.warhorn_active)


func toggle_warhorn() -> void:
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
	var cost := {"food": 8, "faith": 5}
	if not GameState.spend_resources(0, cost):
		GameState.push_log("Need 8 Food and 5 Faith to enlighten a captured caveman.", "warning")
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
