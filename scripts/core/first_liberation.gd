extends RefCounted
## One story encounter, separate from the region shrine IDs and their clear counters.
const Road = preload("res://scripts/systems/hollow_footpath.gd")
const Recovery = preload("res://scripts/systems/liberated_camp.gd")
const Life = preload("res://scripts/systems/tainted_camp_life.gd")
const Placement = preload("res://scripts/core/world_placement.gd")
const Props = preload("res://scripts/systems/settlement_props.gd")
const ID := "first_liberation"
# Provisional playtest distances in metres. Never move a reported camp.
const NEAR := 70.0
const FAR := 125.0
const BUFFER := 32.0
const SCOUT := 24.0
const CONTACT := 13.0
const CONTACT_REENTRY := CONTACT + 3.0
# The six bits index stable work lanes, never transient HumanUnit instance IDs.
var living := 63
var sheltered := false
var village: RefCounted
var contact := ""
var life := Life.new()
var warning_pending := false
var track_selected := false
var _warning_delay := 0.0
var stage := ""
var origin := Vector3.ZERO
var point := Vector3.ZERO
var model: Node3D
var marker: Label3D
var _retry := 0.0
var _attempt := 0
var road := PackedVector3Array()


func prepare_road(state, start: Vector3, leader: Node3D) -> void:
	if not is_instance_valid(leader) or not start.is_finite():
		return
	var nav = state.valley_nav
	var room = state.opening_cavern()
	var reach: float = leader.move_speed * Road.SECONDS + CONTACT
	var facing: Vector3 = room._facing()
	# Inspect a fan from the actual exit first. Keep a shorter dry alternative on constrained seeds.
	for i in 64:
		var direction := facing.rotated(Vector3.UP, (1 if i%2 else -1) * ceilf(i*0.5) * 0.155 + _attempt * 0.53)
		var candidate: Vector3 = nav.ground(start + direction * reach * (1.0 if i < 40 else 0.83))
		if not suitable(state, candidate):
			continue
		var path := Road.trace(nav, start, candidate)
		if not path.is_empty() and nav.can_traverse(path[-8], candidate):
			road = path
			Road.mount(room, nav, road)
			return


func begin(state, fire: Node3D) -> void:
	var room: Node = state.opening_cavern()
	if stage != "" or not is_instance_valid(room) or not room.left_cave or room.state != "pending" \
			or not room.boss_defeated or not is_instance_valid(room.story) or room.story.beat != "joined":
		return
	if not fire.is_constructed or fire.building_type != "CAMPFIRE" or fire.faction_id != 0 or state.factions[0].is_founded != true:
		return
	origin = fire.global_position
	stage = "searching"
	warning_pending = true
	_warning_delay = 2.1


func pack() -> Dictionary:
	var data := {"stage": stage, "origin": [origin.x, origin.y, origin.z]}
	if warning_pending:
		data.warning_pending = true
	if pending():
		if wayfinding_review() and track_selected:
			data.track_selected = true
		data.shift_time = life.clock
		if contact != "":
			data.contact = contact
	if stage == "free" and village != null:
		data.rebuild = village.pack()
	if village != null or contact == "hostile":
		data.living = living
		data.sheltered = sheltered
	if stage != "searching":
		data["point"] = [point.x, point.y, point.z]
	return data


func restore(state, data: Dictionary) -> void:
	if data.is_empty() or state.factions[0].get("is_founded") != true:
		return
	var bounds: Rect2 = state.valley_layout.source.bounds()
	origin = data.origin
	if not bounds.has_point(Vector2(origin.x, origin.z)):
		return
	stage = data.stage
	living = int(data.get("living", 63))
	sheltered = data.get("sheltered") == true
	if data.has("rebuild"):
		village = Recovery.new()
		village.restore(data.rebuild)
	contact = data.get("contact", "")
	if contact == "deferred" and not _transition_review():
		contact = "lesson"
	warning_pending = data.get("warning_pending") == true
	life.clock = float(data.get("shift_time", 0.0))
	if stage == "searching":
		return
	point = data.point
	if not bounds.has_point(Vector2(point.x, point.z)):
		stage = ""
		return
	track_selected = wayfinding_review() and pending() and data.get("track_selected") == true
	var room = state.opening_cavern()
	road = Road.trace(state.valley_nav, room._emerge_position(), point, true)
	Road.mount(room, state.valley_nav, road)
	_mount(state)


func wayfinding_review() -> bool:
	return "--opening-wayfinding-review" in OS.get_cmdline_user_args()


func pending() -> bool:
	return stage in ["reported", "scouted"]


func _xz(at: Vector3) -> Vector2:
	return Vector2(at.x, at.z)


func suitable(state, at: Vector3) -> bool:
	var nav = state.valley_nav
	var layout = state.valley_layout
	var flat := _xz(at)
	var distance := flat.distance_to(_xz(origin))
	if not at.is_finite() or (stage != "" and distance < NEAR) or not layout.source.bounds().has_point(flat):
		return false
	# The approach is validated from the exit, independently of where the player built.
	if not Placement.is_dry(nav, at):
		return false
	for collection in [layout.source.landmarks, layout.source.shrine_candidates]:
		for landmark in collection:
			if flat.distance_to(landmark.at) < BUFFER:
				return false
	for band in state.wild_bands.values():
		if flat.distance_to(_xz(band.home)) < BUFFER:
			return false
	for faction in state.factions.values():
		var home: Variant = faction.get("camp_position")
		if home is Vector3 and flat.distance_to(_xz(home)) < BUFFER:
			return false
	if not state.spatial_index.query_buildings_in_radius(at, BUFFER).is_empty():
		return false
	# Include the outer stations and the chief's patrol, not just the fire.
	if not state.world_node.footprint_obstruction(at, 10.0).is_empty():
		return false
	for i in 8:
		var edge: Vector3 = nav.ground(at + Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 8.0) * 10.0)
		if absf(edge.y - at.y) > 2.0 or not Placement.is_dry(nav, edge) or not nav.can_traverse(at, edge):
			return false
	return true


func worker_hit(unit: Node3D) -> bool:
	var bit := 1 << int(unit.get_meta("camp_lane"))
	if living != bit:
		living &= ~bit
		return false
	# Stop the last fatal hit before death, loot, ragdoll or casualty bookkeeping.
	if not sheltered:
		sheltered = true
		if GameState.physical_tiers != null:
			GameState.physical_tiers.demote_unit(unit, true)
		unit.is_wounded = true
		unit.hp = 1.0
		unit.clear_combat_target()
		unit._unregister_from_index()
		unit._npc_melee_swing = null
		unit.collision_layer = 0
		unit.collision_mask = 0
		unit.process_mode = Node.PROCESS_MODE_DISABLED
		unit.hide()
		_show_shelter()
		GameState.push_log("The last worker has fallen out of the fight alive.", "success")
	return true


func _show_shelter() -> void:
	if not model.has_node("Sheltered"):
		var actor := Recovery.resident(model, Recovery.first_lane(living))
		actor.name = "Sheltered"
		actor.global_position = GameState.valley_nav.ground(point + Vector3.BACK * 3.0)
		actor.update_action("RELAX_SIT", 0.0, 0.1, false)


func tick(state, delta: float) -> void:
	if stage == "" or not state.shrines.infestation._campaign(state):
		return
	if stage == "free":
		if village != null:
			village.tick(self, state, delta)
		return
	if stage == "searching":
		_retry -= delta
		if _retry > 0.0:
			return
		_retry = 2.0
		_attempt += 1
		var room = state.opening_cavern()
		if not road.is_empty():
			var checked := Road.trace(state.valley_nav, road[0], road[-1])
			if checked != road:
				road = checked
				Road.mount(room, state.valley_nav, road)
		if road.is_empty() or not suitable(state, road[-1]):
			road.clear()
			prepare_road(state, room._emerge_position(), state.get_faction_leader(0))
		if not road.is_empty():
			point = road[-1]
			stage = "reported"
			_mount(state)
			return
		# Preserve founding on terrain with no long clear corridor.
		var rng := Placement.seeded_rng(state.campaign_seed, ID + str(_attempt))
		for i in 32:
			var candidate := Placement.dry_point(state.valley_nav, state.valley_layout, origin, NEAR, FAR, rng)
			var approach: Vector3 = state.valley_nav.ground(origin.move_toward(candidate, 9.0))
			if suitable(state, candidate) and state.valley_nav.can_start_leg(origin, approach) and state.valley_nav.can_traverse(approach, candidate):
				road = Road.trace(state.valley_nav, room._emerge_position(), candidate)
				Road.mount(room, state.valley_nav, road)
				point = candidate
				stage = "reported"
				_mount(state)
				break
		return
	life.tick(state, self, delta)
	if warning_pending:
		_warning_delay = maxf(0.0, _warning_delay - delta)
		if _warning_delay <= 0.0 and state.shrines.active.is_empty() and not state.is_pipeline_warmup_pending() \
				and not state.hud_controller.blocks_world_input() and not state.player_controller.is_build_mode:
			var story = state.opening_cavern().story
			if is_instance_valid(story) and story.play_camp_warning(self):
				return
	var chief: Node3D = state.get_faction_leader(0)
	if stage == "reported" and is_instance_valid(chief) and chief.global_position.distance_to(point) <= SCOUT:
		stage = "scouted"
		state.push_log("Six workers and a possessed chieftain. Prepare your party before approaching.", "warning")
	if contact == "deferred":
		if is_instance_valid(chief) and chief.global_position.distance_to(point) > CONTACT_REENTRY:
			contact = "lesson"
		else:
			return
	if warning_pending or stage != "scouted" or not state.shrines._eligible_leader(state, chief) \
			or chief.global_position.distance_to(point) > CONTACT or not is_instance_valid(life.chief) \
			or state.is_pipeline_warmup_pending() or state.hud_controller.blocks_world_input() \
			or state.player_controller.is_build_mode or state.interior_at(chief.global_position) != null:
		return
	match contact:
		"hostile":
			state.shrines.start(state, ID, chief)
		"lesson":
			show_lesson(state)
		_:
			var story = state.opening_cavern().story
			if is_instance_valid(story) and story.play_contact(self):
				contact = "meeting"


func show_lesson(state) -> void:
	contact = "lesson"
	var box: Control = state.hud_controller.open_dialogue({"lesson": "tainted"})
	if is_instance_valid(box):
		if _transition_review():
			box.combat_choice.connect(_combat_choice, CONNECT_ONE_SHOT)
			box.tree_exiting.connect(_defer_unanswered_lesson, CONNECT_ONE_SHOT)
		else:
			box.closed.connect(_dismissed, CONNECT_ONE_SHOT)


func _transition_review() -> bool:
	return "--opening-transition-review" in OS.get_cmdline_user_args()


func _combat_choice(accepted: bool) -> void:
	if contact == "lesson":
		contact = "hostile" if accepted else "deferred"


func _defer_unanswered_lesson() -> void:
	# Modal replacement, teardown or generic cancellation is never combat consent.
	if contact == "lesson":
		contact = "deferred"


func _dismissed() -> void:
	if contact == "lesson":
		contact = "hostile"


func _mount(state) -> void:
	if is_instance_valid(model):
		model.get_parent().remove_child(model)
		model.queue_free()
	if village != null:
		model = Node3D.new()
		state.opening_cavern().add_child(model)
		model.global_position = point
	else:
		model = Props.mount_band_camp(state.opening_cavern(), ID, point, state.valley_nav)
	model.name = "FirstLiberation"
	var safe := stage == "free"
	if not safe:
		if sheltered:
			_show_shelter()
		var light: OmniLight3D = model.get_node("FireLight")
		light.light_color = Color("f43318")
		light.light_energy = 5.0
	for side in ([] if village != null else [-1, 1]):
		var slot: Vector3 = state.valley_nav.ground(point + Vector3(2.5 * side, 0, -1.5)) - point
		Props._instantiate_prop(model, "feast_bench" if safe else "practice_mask", slot, 1.0)
	# Household clusters sit between the six work lanes. The same sites are
	# reoccupied as survivors finish their fire, store and lodge.
	if not safe:
		for milestone in 3:
			dress_home(state.valley_nav, milestone)
	marker = Label3D.new()
	model.add_child(marker)
	marker.position = Vector3.UP * 3.3
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.font_size = 40
	marker.outline_size = 10
	marker.pixel_size = 0.006
	marker.visibility_range_end = 42.0
	marker.modulate = Color("9ee6b0") if safe else Color("ffb083")
	marker.text = "Camp liberated" if safe else "Tainted camp"


func dress_home(nav, milestone: int) -> void:
	var homes := [
		[["shelter_windbreak", -4.0, 7.3], ["water_sling", -2.2, 7.8]],
		[["wattle_hurdle", 4.1, 7.5], ["seed_hampers", 2.5, 7.5]],
		[["shelter_leanto", -4.0, -7.2], ["clothesline", -2.1, -8.4]],
	]
	for row in homes[milestone]:
		var slot: Vector3 = nav.ground(point + Vector3(row[1],0,row[2])) - point
		var item := Props._instantiate_prop(model, row[0], slot, 1.0)
		if is_instance_valid(item):
			item.rotation.y = atan2(-slot.x,-slot.z)


func pressure(state) -> int:
	var threat = state.shrines.infestation
	return maxi(0, int(threat.fronts.get(threat.target(), 0)))


func finish(state) -> void:
	if not pending():
		return
	stage = "free"
	track_selected = false
	village = Recovery.new()
	warning_pending = false
	life.clear()
	_mount(state)
	var threat = state.shrines.infestation
	var front: String = threat.target()
	if not front.is_empty() and pressure(state) > 0:
		threat.fronts[front] -= 1
	state.add_resource(0, "food", threat.COST)
	var message := "Camp liberated. Survivors: %d. +%d Food for the settlement." % [Recovery.count(living), threat.COST]
	state.world_history.record(int(state.day_count), "shrine", message)
	state.daily_report.record_event(message)
	state.push_log(message, "success")
	if is_instance_valid(state.hud_controller):
		state.hud_controller.show_shrine_victory("Camp liberated", "%d survived · +%d Food" % [Recovery.count(living), threat.COST])
