extends RefCounted
## Distant rival colony abstraction (> 460m exit / <= 400m enter hysteresis, O4b Step 5).
## Player faction (0) and ALL player outposts/buildings are never simplified.

const Data = preload("res://scripts/core/game_data.gd")
const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")
const OutpostRules = preload("res://scripts/core/outpost_rules.gd")
const Layout = preload("res://scripts/core/world_layout.gd")
const Farming = preload("res://scripts/core/farming_rules.gd")
const DiplomacyConquestRules = preload("res://scripts/core/diplomacy_conquest_rules.gd")
const Member = preload("res://scripts/core/colony_member.gd")
const Rules = preload("res://scripts/core/rival_colony_rules.gd")

const DETAIL_ENTER_M := 400.0
const DETAIL_EXIT_M := 460.0
const TICK_INTERVAL := 0.25
const HYSTERESIS_INTERVAL := 1.0
const HYSTERESIS_STARTUP_DELAY := 0.4
const BIRTH_CHECK_INTERVAL := 14.0 * Data.DAILY_INTERVAL_MULT
const BIRTH_FOOD_COST := 10.0
const SHAMAN_PRAYER_INTERVAL := 4.0 * Data.DAILY_INTERVAL_MULT
const SIMPLIFIABLE_FACTIONS := [1, 2, 3, 4, 6]
## Staged releases and captures share this much of a frame. Releases go first, and each
## pending job still makes progress of at least one entity per frame.
const STAGED_FRAME_BUDGET_USEC := 6000
## Rig scenes for a simplified colony start loading in the background inside this radius.
const RIG_PREFETCH_M := 560.0
## A staged release holds member spawns this many frames at most for background rig loads.
const RELEASE_LOAD_WAIT_FRAMES := 90

## Tunable live-to-simplified calibration parameters (verified via verify_distant_colonies.gd).
static var trip_overhead: float = 2.4
static var food_trip_factor: float = 1.25

var colonies: Dictionary = {}
var auto_hysteresis: bool = true
var _tick_accum: float = 0.0
var _hyst_accum: float = HYSTERESIS_INTERVAL
var _campaign_elapsed: float = 0.0
var _last_state: Node = null
var last_battle_reports: Array = []
var _releasing: Dictionary = {} # fid -> {"buildings": spawned building records, "units": spawned members}
# Loaded on first use; entity scripts reach GameState, which preloads this helper.
var _building_script: Script = null
var _unit_script: Script = null
var _rig_script: Script = null
var _mesh_builder: Script = null
## fid -> {"buildings": {building instance id: its record}} while live entities are still leaving.
var _capturing: Dictionary = {}


func reset() -> void:
	colonies.clear()
	_releasing.clear()
	_capturing.clear()
	last_battle_reports.clear()
	auto_hysteresis = true
	_tick_accum = 0.0
	_hyst_accum = HYSTERESIS_INTERVAL
	_campaign_elapsed = 0.0
	_last_state = null


func is_simplified(fid: int) -> bool:
	return fid != 0 and colonies.has(fid)


func get_members(fid: int) -> Array:
	if not colonies.has(fid):
		return []
	return (colonies[fid] as Dictionary).get("members", [])


func get_buildings(fid: int) -> Array:
	if not colonies.has(fid):
		return []
	return (colonies[fid] as Dictionary).get("buildings", [])


func has_building(fid: int, b_type: String, constructed_only: bool = true) -> bool:
	if not colonies.has(fid):
		return false
	for b in get_buildings(fid):
		var bd: Dictionary = b
		if float(bd.get("hp", 0.0)) <= 0.0:
			continue
		if (b_type.is_empty() or str(bd["building_type"]) == b_type) and (not constructed_only or bool(bd["is_constructed"])):
			return true
	return false


func housing_capacity(state: Node, fid: int) -> int:
	if not colonies.has(fid):
		return 2
	var faction: Dictionary = state.factions.get(fid, {})
	var cap := 2
	for b in get_buildings(fid):
		var bd: Dictionary = b
		if bool(bd["is_constructed"]) and float(bd.get("hp", 0.0)) > 0.0:
			var b_type := str(bd["building_type"])
			if Data.BUILDINGS.has(b_type):
				cap += int(Data.BUILDINGS[b_type]["housing"]) + PerkSystem.get_extra_housing(faction, b_type)
	return cap


func military_power(fid: int) -> float:
	if not colonies.has(fid):
		return 0.0
	var power := 0.0
	for m in get_members(fid):
		if int(m.role) == Data.Role.WARRIOR or bool(m.is_leader):
			power += float(m.max_hp) * 0.4 + float(m.attack_damage) * 3.0
	return power


func is_site_claimed(site_id: String) -> bool:
	if site_id.is_empty():
		return false
	for fid: int in colonies:
		for b in get_buildings(fid):
			var bd: Dictionary = b
			if str(bd.get("outpost_site_id", "")) == site_id and float(bd.get("hp", 0.0)) > 0.0:
				return true
	return false


func has_site_outpost(fid: int, site_id: String) -> bool:
	if site_id.is_empty() or not colonies.has(fid):
		return false
	return not _find_outpost_building(colonies[fid], site_id).is_empty()


func leader_info(fid: int) -> Dictionary:
	if not colonies.has(fid):
		return {}
	for m in get_members(fid):
		if bool(m.is_leader):
			return {
				"unit_id": int(m.unit_id),
				"unit_name": str(m.snapshot.get("unit_name", "")),
				"hp": float(m.hp),
				"max_hp": float(m.max_hp),
			}
	return {}


func collect_ledger_ids(add_fn: Callable) -> void:
	for fid: int in colonies:
		for m in get_members(fid):
			add_fn.call(int(m.unit_id), "sim:%d" % fid)


func tick(state: Node, delta: float) -> void:
	if state == null or not state.game_active or state.is_paused or state.campaign_finished:
		return
	_last_state = state
	if _rig_script != null and _rig_script.has_scene_requests():
		_rig_script.poll_scene_requests()
	if _mesh_builder != null:
		if _mesh_builder.has_building_scene_requests():
			_mesh_builder.poll_building_scene_requests()
		if _releasing.is_empty():
			_prepare_building_templates(state)
	if not _releasing.is_empty() or not _capturing.is_empty():
		# One budget for both, so a colony leaving detail and another entering it never stack
		# their entity work in the same frame.
		var deadline := Time.get_ticks_usec() + STAGED_FRAME_BUDGET_USEC
		if not _releasing.is_empty():
			_step_pending_releases(state, deadline)
		if not _capturing.is_empty():
			_step_pending_captures(state, deadline)
	_campaign_elapsed += delta
	_tick_accum += delta
	if _tick_accum < TICK_INTERVAL:
		return
	var dt := _tick_accum
	_tick_accum = 0.0

	if auto_hysteresis and _campaign_elapsed >= HYSTERESIS_STARTUP_DELAY and state._conquest_pending_factions.is_empty():
		_hyst_accum += dt
		if _hyst_accum >= HYSTERESIS_INTERVAL:
			_hyst_accum = 0.0
			step_hysteresis(state, true)

	advance(state, dt)


## staged spreads a release over the next frames, as the campaign tick does.
## Direct calls release synchronously.
func step_hysteresis(state: Node, staged: bool = false) -> void:
	if state == null:
		return
	_last_state = state
	var sources := _detail_sources(state)
	for fid: int in SIMPLIFIABLE_FACTIONS:
		var fdata: Dictionary = state.factions.get(fid, {})
		if fdata.is_empty() or not bool(fdata.get("is_founded", false)) or bool(fdata.get("is_defeated", false)):
			if colonies.has(fid):
				release(state, fid)
			continue
		var camp: Vector3 = fdata["camp_position"]
		if colonies.has(fid):
			if _near(camp, sources, RIG_PREFETCH_M) and not _capturing.has(fid):
				_request_rigs(colonies[fid])
			if _near(camp, sources, DETAIL_ENTER_M):
				if staged:
					begin_release(state, fid)
				else:
					release(state, fid)
		else:
			if not _near(camp, sources, DETAIL_EXIT_M) and not _has_hostile_live_unit_near(state, fid, camp, 35.0):
				if staged:
					begin_capture(state, fid)
				else:
					capture(state, fid)


## Simplifies a live colony in one call. Tests and direct callers use this path;
## it also completes a staged capture.
func capture(state: Node, fid: int) -> bool:
	if not begin_capture(state, fid):
		return false
	_step_capture(state, fid, -1)
	return true


## Starts a staged capture. The colony is simplified at once with a record for every
## standing building, so has_building() and housing_capacity() stay correct while the
## building nodes wait their turn. Each member leaves the live world in the same call
## that records it, so the conservation ledger sees every member exactly once.
func begin_capture(state: Node, fid: int) -> bool:
	if fid == 0 or not (fid in SIMPLIFIABLE_FACTIONS) or colonies.has(fid):
		return false
	if state == null or not state.factions.has(fid):
		return false
	var fdata: Dictionary = state.factions[fid]
	if not bool(fdata.get("is_founded", false)) or bool(fdata.get("is_defeated", false)):
		return false
	_last_state = state
	var camp: Vector3 = fdata["camp_position"]
	var fc: Node = state.faction_controllers.get(fid)
	var buildings_out := []
	var recorded := {}
	for b in _live_buildings(state, fid):
		var rec := _building_record(b)
		buildings_out.append(rec)
		recorded[b.get_instance_id()] = rec
	colonies[fid] = {
		"fid": fid,
		"camp": camp,
		"members": [],
		"buildings": buildings_out,
		"nodes": _measure_nodes(state, camp),
		"claims": {},
		"ai_timer": float(fc.get("_ai_timer")) if fc != null else 2.5,
		"raid_cooldown": float(fc.get("_raid_cooldown")) if fc != null else 55.0,
		"scout_cooldown": float(fc.get("_scout_cooldown")) if fc != null else 65.0,
		"diplomacy_cd": float(fc.get("_diplomacy_event_cd")) if fc != null else 45.0,
		"gear_timer": 3.0,
		"perk_sig": str(fdata.get("perks", {})),
	}
	_capturing[fid] = {"buildings": recorded}
	return true


func is_capturing(fid: int) -> bool:
	return _capturing.has(fid)


## Completes one staged capture immediately, before code that needs the whole record.
func finish_capture(state: Node, fid: int) -> void:
	if _capturing.has(fid):
		_step_capture(state, fid, -1)


func _step_pending_captures(state: Node, deadline: int) -> void:
	for fid: int in _capturing.keys():
		if not _step_capture(state, fid, deadline):
			return


## Returns true once no live entity of the colony is left. deadline < 0 removes everything now.
## Live members and buildings are found again on each step, so a unit born or a building
## raised during the capture is recorded too.
func _step_capture(state: Node, fid: int, deadline: int) -> bool:
	if not colonies.has(fid) or not _capturing.has(fid):
		_capturing.erase(fid)
		return true
	var c: Dictionary = colonies[fid]
	var recorded: Dictionary = _capturing[fid]["buildings"]
	var removed := 0
	for u in _live_members(state, fid):
		if deadline >= 0 and removed > 0 and Time.get_ticks_usec() >= deadline:
			return false
		(c["members"] as Array).append(Member.from_unit(state, u))
		state.units_container.remove_child(u)
		u.queue_free()
		removed += 1
	var buildings: Array = c["buildings"]
	if state.buildings_container != null:
		for b in state.buildings_container.get_children():
			if not is_instance_valid(b) or b.is_queued_for_deletion() or int(b.get("faction_id")) != fid:
				continue
			var id: int = b.get_instance_id()
			var standing: bool = float(b.get("hp")) > 0.0 and b.get("is_destroyed") != true
			if not standing:
				# Rubble stays live and finishes collapsing, as it did before the capture.
				if recorded.has(id):
					_erase_record(buildings, recorded[id])
					recorded.erase(id)
				continue
			if deadline >= 0 and removed > 0 and Time.get_ticks_usec() >= deadline:
				return false
			var rec := _building_record(b)
			if recorded.has(id):
				var old: Dictionary = recorded[id]
				old.clear()
				old.merge(rec)
				recorded.erase(id)
			else:
				buildings.append(rec)
			state.buildings_container.remove_child(b)
			b.queue_free()
			removed += 1
	for id: int in recorded:
		_erase_record(buildings, recorded[id])
	# remove_child() already unregistered each entity from the spatial index and navigation.
	_capturing.erase(fid)
	return true


func _live_members(state: Node, fid: int) -> Array:
	var out: Array = []
	if state.units_container == null:
		return out
	for u in state.units_container.get_children():
		if is_instance_valid(u) and not u.is_queued_for_deletion() and int(u.get("faction_id")) == fid:
			if u.get("is_dead") == true or float(u.get("hp")) <= 0.0:
				continue
			if int(u.get("travel_group_id")) >= 0:
				continue
			if u.get("is_leader") == true:
				out.push_front(u) # leader_info() answers from the record as soon as possible
			else:
				out.append(u)
	return out


func _live_buildings(state: Node, fid: int) -> Array:
	var out: Array = []
	if state.buildings_container == null:
		return out
	for b in state.buildings_container.get_children():
		if is_instance_valid(b) and not b.is_queued_for_deletion() and int(b.get("faction_id")) == fid:
			if float(b.get("hp")) <= 0.0 or b.get("is_destroyed") == true:
				continue
			out.append(b)
	return out


static func _building_record(b: Node) -> Dictionary:
	var rec: Dictionary = b.serialize()
	rec["build_time"] = float(b.build_time)
	rec["max_hp"] = float(b.max_hp)
	rec["repro_timer"] = float(b.get("_repro_timer"))
	rec["outpost_porter_cd"] = float(b.get("_outpost_porter_cd"))
	return rec


static func _erase_record(records: Array, rec: Dictionary) -> void:
	for i in range(records.size()):
		if is_same(records[i], rec):
			records.remove_at(i)
			return


## Restores a simplified colony as live buildings and units in one call.
## Conquest, defeat and tests use this path; it also completes a staged release.
func release(state: Node, fid: int) -> bool:
	if not begin_release(state, fid):
		return false
	_step_release(state, fid, -1)
	return true


## Starts a staged release. The colony stays simplified until every record is live:
## building records keep answering has_building() and housing_capacity(), and each
## member leaves the simulated list in the same call that spawns its unit, so the
## conservation ledger sees every member exactly once on every frame.
func begin_release(state: Node, fid: int) -> bool:
	if not colonies.has(fid) or state == null:
		return false
	_last_state = state
	finish_capture(state, fid)
	if not _releasing.has(fid):
		_releasing[fid] = {"buildings": 0, "units": 0, "load_waits": 0}
		_request_rigs(colonies[fid])
	return true


## Loads the colony's rig scenes on a background thread so the first unit of
## each kit does not read its files from disk during a release.
func _request_rigs(c: Dictionary) -> void:
	if c.get("rigs_requested") == true:
		return
	c["rigs_requested"] = true
	if _rig_script == null:
		_rig_script = load("res://scripts/entities/crag_born_trial.gd")
	var paths := PackedStringArray()
	for m in c["members"]:
		var lineage := Data.resolve_effective_lineage(int(m.lineage), bool(m.is_caveman))
		var class_key := Data.resolve_class_key(int(m.role), int(m.warrior_class), bool(m.is_leader), bool(m.is_caveman))
		if bool(m.is_caveman) and str(m.archetype) == Data.FLINTMASK_SCOUT:
			class_key = Data.FLINTMASK_SCOUT
		var variant: String = _rig_script.select_body_variant(int(m.gender), bool(m.is_child), int(m.unit_id))
		var weapon_id: String = str(m.equipped_weapon_id)
		if weapon_id.is_empty():
			weapon_id = Data.resolve_default_weapon_id(int(m.role), int(m.warrior_class), bool(m.is_leader), bool(m.is_caveman))
		paths.append_array(_rig_script.rig_scene_paths(lineage, variant, class_key, weapon_id, str(m.equipped_armor_id)))
	_rig_script.request_scenes(paths)
	if _mesh_builder == null:
		_mesh_builder = load("res://scripts/core/world_mesh_builder.gd")
	var types: Array = []
	for rec in c["buildings"]:
		var b_type := str((rec as Dictionary).get("building_type", ""))
		if not types.has(b_type):
			types.append(b_type)
	_mesh_builder.request_building_scenes(types)


## Prepares one building appearance per frame for colonies inside the prefetch radius, so
## their staged release instantiates finished templates instead of tinting GLBs.
func _prepare_building_templates(state: Node) -> void:
	for fid: int in colonies:
		var c: Dictionary = colonies[fid]
		if c.get("rigs_requested") != true:
			continue
		if not c.has("template_queue"):
			c["template_queue"] = _template_looks(state, fid, c)
		var queue: Array = c["template_queue"]
		while not queue.is_empty():
			var look: Array = queue[0]
			if not _mesh_builder.is_building_scene_ready(look[0]):
				return # wait for the background load rather than reading the file here
			queue.pop_front()
			if _mesh_builder.has_building_template(look[0], look[1], look[2], look[3]):
				continue
			_mesh_builder.prepare_building_template(state.get_node("/root/MeshFactory"), look[0], look[1], look[2], look[3])
			return


## The distinct constructed building appearances one simplified colony will release.
func _template_looks(state: Node, fid: int, c: Dictionary) -> Array:
	var looks: Array = []
	var seen := {}
	var color: Color = Data.FACTION_COLORS.get(fid, Color.WHITE)
	var faction: Dictionary = state.factions.get(fid, {})
	var lineage: int = faction.get("primary_lineage", Data.Lineage.CRAG_BORN)
	for rec in c["buildings"]:
		var bd: Dictionary = rec
		if bd.get("is_constructed") != true or float(bd.get("hp", 0.0)) <= 0.0:
			continue
		var raw_pos: Variant = CampaignSave._position(bd.get("pos"))
		if not raw_pos is Vector3:
			continue
		var pos: Vector3 = raw_pos
		var region: String = state.valley_layout.source.region_at(Vector2(pos.x, pos.z)) if state.valley_layout != null else "home"
		var look := [str(bd["building_type"]), color, lineage, region]
		var key := "%s|%s" % [look[0], region]
		if not seen.has(key):
			seen[key] = true
			looks.append(look)
	return looks


func is_releasing(fid: int) -> bool:
	return _releasing.has(fid)


## Completes one staged release immediately, before code that needs the live colony.
func finish_release(state: Node, fid: int) -> void:
	finish_capture(state, fid)
	if _releasing.has(fid):
		release(state, fid)


## Completes every staged capture and release, as save_game() does before it serializes live entities.
func finish_pending_releases(state: Node) -> void:
	for fid: int in _capturing.keys():
		finish_capture(state, fid)
	for fid: int in _releasing.keys():
		release(state, fid)


## Spawns staged records until the frame budget is spent, always making progress.
func _step_pending_releases(state: Node, deadline: int) -> void:
	for fid: int in _releasing.keys():
		if not _step_release(state, fid, deadline):
			return


## Returns true once the colony is fully live. deadline < 0 spawns everything now.
func _step_release(state: Node, fid: int, deadline: int) -> bool:
	if not colonies.has(fid):
		_releasing.erase(fid)
		return true
	var c: Dictionary = colonies[fid]
	var job: Dictionary = _releasing[fid]
	var buildings: Array = c["buildings"]
	var members: Array = c["members"]
	var spawned := 0
	while int(job["buildings"]) < buildings.size():
		if deadline >= 0 and spawned > 0 and Time.get_ticks_usec() >= deadline:
			return false
		_spawn_building(state, buildings[int(job["buildings"])])
		job["buildings"] = int(job["buildings"]) + 1
		spawned += 1
	while not members.is_empty():
		if deadline >= 0 and spawned > 0 and Time.get_ticks_usec() >= deadline:
			return false
		if (deadline >= 0 and _rig_script != null and _rig_script.has_scene_requests()
				and int(job["load_waits"]) < RELEASE_LOAD_WAIT_FRAMES):
			job["load_waits"] = int(job["load_waits"]) + 1
			return false
		var m: RefCounted = members.pop_front()
		_release_claim(c, m)
		_spawn_member(state, c, m, int(job["units"]))
		job["units"] = int(job["units"]) + 1
		spawned += 1
	_complete_release(state, fid, c)
	return true


func _spawn_building(state: Node, rec_d: Dictionary) -> void:
	var b := StaticBody3D.new()
	if _building_script == null:
		_building_script = load("res://scripts/entities/building_entity.gd")
	b.set_script(_building_script)
	state.buildings_container.add_child(b)
	var snap: Dictionary = rec_d.duplicate(true)
	snap.erase("repro_timer")
	snap.erase("outpost_porter_cd")
	snap.erase("build_time")
	snap.erase("max_hp")
	snap["pos"] = CampaignSave._position(snap["pos"])
	# restore_snapshot() registers the building in the spatial index and navigation.
	b.restore_snapshot(snap)
	b.set("_repro_timer", float(rec_d.get("repro_timer", 0.0)))
	b.set("_outpost_porter_cd", float(rec_d.get("outpost_porter_cd", 0.0)))


func _spawn_member(state: Node, c: Dictionary, m: RefCounted, i: int) -> void:
	var camp: Vector3 = c["camp"]
	var u := CharacterBody3D.new()
	if _unit_script == null:
		_unit_script = load("res://scripts/entities/human_unit.gd")
	u.set_script(_unit_script)
	state.units_container.add_child(u)
	var ang := float(i) * 2.399
	var pos := camp + Vector3(cos(ang), 0.0, sin(ang)) * (3.0 + 0.45 * float(i))
	pos = state.ground_for_overhaul(pos)
	var snap: Dictionary = m.to_snapshot(pos)
	snap.erase("travel_move_speed")
	CampaignSave._unpack_unit(snap)
	# restore_snapshot() registers the unit, including a leader, in the spatial index.
	u.restore_snapshot(snap)


func _complete_release(state: Node, fid: int, c: Dictionary) -> void:
	var fc: Node = state.faction_controllers.get(fid)
	if fc != null:
		fc.set("_ai_timer", float(c["ai_timer"]))
		fc.set("_raid_cooldown", float(c["raid_cooldown"]))
		fc.set("_scout_cooldown", float(c["scout_cooldown"]))
		fc.set("_diplomacy_event_cd", float(c["diplomacy_cd"]))
	colonies.erase(fid)
	_releasing.erase(fid)
	state.restore_rival_leadership()


func advance(state: Node, dt: float) -> void:
	for fid: int in colonies.keys():
		if not state.factions.has(fid) or state.factions[fid].get("is_defeated") == true:
			release(state, fid)
			continue
		if _releasing.has(fid) or _capturing.has(fid):
			continue # members spawn or leave the live world over the next few frames
		advance_colony(state, colonies[fid], dt)


func advance_colony(state: Node, c: Dictionary, dt: float) -> void:
	var fid := int(c["fid"])
	var fdata: Dictionary = state.factions[fid]
	var members: Array = c["members"]
	var buildings: Array = c["buildings"]
	var phase := int(state.current_phase)
	var at_hearth := phase == Data.SchedulePhase.DUSK_HEARTH
	var campfire_care := at_hearth and has_building(fid, "CAMPFIRE")
	var shack_care := at_hearth and has_building(fid, "SHAMAN_SHACK")
	for m in members:
		var at_home: bool = m.assigned_outpost_id.is_empty()
		m.advance_wounds(state, dt, campfire_care and at_home, shack_care and at_home)

	if phase == Data.SchedulePhase.DAY_WORK:
		for m in members:
			_work_member(state, c, m, dt)
	elif phase == Data.SchedulePhase.DUSK_HEARTH:
		for m in members:
			if int(m.dusk_eaten_day) != int(state.day_count):
				m.dusk_eaten_day = int(state.day_count)
				if int(m.hungry_days) == 0:
					m.heal(15.0)
					m.modify_morale(12.0)
	else:
		var pop := members.size() + _travelling_member_count(state, fid)
		var hcap := housing_capacity(state, fid)
		for m in members:
			if int(m.night_morale_day) != int(state.day_count):
				m.night_morale_day = int(state.day_count)
				m.modify_morale(8.0 if pop <= hcap else -12.0)
		for b in buildings:
			var bd: Dictionary = b
			if str(bd["building_type"]) == "SLEEPING_HUT" and bool(bd["is_constructed"]):
				bd["repro_timer"] = float(bd.get("repro_timer", 0.0)) + dt
				if float(bd["repro_timer"]) >= BIRTH_CHECK_INTERVAL:
					bd["repro_timer"] = 0.0
					_try_reproduce(state, c)

	# Crops passive growth & ripeness (always ticks when constructed)
	for b in buildings:
		var bd: Dictionary = b
		if str(bd["building_type"]) == "CROP_FIELD" and bool(bd["is_constructed"]):
			if int(bd.get("crop_stage", Farming.CropStage.EMPTY)) == Farming.CropStage.GROWING:
				var gp := minf(Farming.CROP_GROW_TIME, float(bd.get("crop_progress", 0.0)) + dt)
				bd["crop_progress"] = gp
				if gp >= Farming.CROP_GROW_TIME:
					bd["crop_stage"] = Farming.CropStage.RIPE
					bd["crop_work"] = 0.0
		elif str(bd["building_type"]) == "OUTPOST" and bool(bd["is_constructed"]):
			_tick_outpost_porter(state, c, bd, dt)

	# Youth 3-day growth
	for m in members:
		if bool(m.is_child):
			m.growth_progress += dt / Data.CHILD_GROWTH_SECONDS
			if float(m.growth_progress) >= 1.0:
				m.is_child = false
				m.recalculate_stats(state, false)
				m.apply_recruit_perks(state, PerkSystem.get_recruit_stat_mult(fdata))
				state.award_xp(fid, 4.0, "Coming of age")

	# Re-derive stats on perk changes & re-equip from stockpile every 3s
	var sig := str(fdata.get("perks", {}))
	if sig != str(c["perk_sig"]):
		c["perk_sig"] = sig
		for m in members:
			m.recalculate_stats(state, false)

	c["gear_timer"] = float(c["gear_timer"]) - dt
	if float(c["gear_timer"]) <= 0.0:
		c["gear_timer"] = 3.0
		for m in members:
			if int(m.role) == Data.Role.WARRIOR or bool(m.is_leader):
				m.try_equip_from_stockpile(state)

	c["ai_timer"] = float(c["ai_timer"]) - dt
	c["raid_cooldown"] = maxf(0.0, float(c["raid_cooldown"]) - dt)
	c["scout_cooldown"] = maxf(0.0, float(c["scout_cooldown"]) - dt)
	c["diplomacy_cd"] = maxf(0.0, float(c["diplomacy_cd"]) - dt)
	if float(c["ai_timer"]) <= 0.0:
		c["ai_timer"] = 5.0
		_run_ai(state, c)


func _work_member(state: Node, c: Dictionary, m: RefCounted, delta: float) -> void:
	var dt := delta * (0.75 if int(m.hungry_days) >= 2 else 1.0)
	var fid := int(c["fid"])
	var fdata: Dictionary = state.factions[fid]
	var lin: Dictionary = Data.LINEAGE_DATA[int(m.lineage)]
	var role_i := int(m.role)

	if bool(m.is_leader):
		return

	# Outpost stationed duty
	var site_id := str(m.assigned_outpost_id)
	if not site_id.is_empty():
		var ob := _find_outpost_building(c, site_id)
		if ob.is_empty():
			m.assigned_outpost_id = ""
		else:
			var res_key := Data.signature_resource_for(str(OutpostRules.site_by_id(state.valley_layout, site_id).get("region", "")))
			if res_key.is_empty():
				var sr := OutpostRules.site_by_id(state.valley_layout, site_id)
				res_key = OutpostRules.site_resource(sr)
			var g_spd := float(lin["gather_mult"]) * PerkSystem.get_work_speed_mult(fdata)
			m.outpost_work_timer += dt * g_spd
			if float(m.outpost_work_timer) >= Data.OUTPOST_EXTRACT_INTERVAL:
				m.outpost_work_timer = 0.0
				var storage: Dictionary = ob.get("outpost_storage", {})
				storage[res_key] = float(storage.get(res_key, 0.0)) + Data.OUTPOST_EXTRACT_YIELD
				ob["outpost_storage"] = storage
			return

	if role_i == Data.Role.WARRIOR or role_i == Data.Role.TRAINEE:
		if has_building(fid, "BARRACKS", true):
			_train_member_at_barracks(state, fdata, m, dt)
		return

	if role_i == Data.Role.SHAMAN:
		if str(m.job_key) != "pray":
			_release_claim(c, m)
			m.job_key = "pray"
			m.job_progress = 0.0
		m.job_progress += dt
		if float(m.job_progress) >= SHAMAN_PRAYER_INTERVAL:
			m.job_progress = 0.0
			var gain := 2.5 if has_building(fid, "SACRED_TOTEM", true) else 1.0
			if state.has_tenet(fid, "PEACEFUL_OFFERING"):
				gain *= 1.30
			state.add_resource(fid, "faith", gain)
			m.modify_morale(3.0)
		return

	if role_i == Data.Role.BUILDER_CRAFTER and _work_builder(state, c, m, dt, lin):
		return

	if role_i == Data.Role.FARMER and _work_farmer(state, c, m, dt):
		return

	_work_gatherer(state, c, m, dt, lin)


func _work_builder(state: Node, c: Dictionary, m: RefCounted, dt: float, lin: Dictionary) -> bool:
	var fid := int(c["fid"])
	var fdata: Dictionary = state.factions[fid]
	var camp: Vector3 = c["camp"]
	for b in c["buildings"]:
		var bd: Dictionary = b
		if not bool(bd["is_constructed"]):
			var bp_pos: Variant = CampaignSave._position(bd["pos"])
			var b_pos: Vector3 = bp_pos as Vector3 if bp_pos != null else camp
			if str(m.job_key) != "build":
				_release_claim(c, m)
				m.job_key = "build"
				m.job_progress = -maxf(0.0, camp.distance_to(b_pos) - 3.2) / maxf(float(m.move_speed), 0.1)
			m.job_progress += dt
			if float(m.job_progress) > 0.0:
				var spd := float(lin["gather_mult"]) * PerkSystem.get_build_speed_mult(fdata)
				bd["build_progress"] = minf(float(bd["build_time"]), float(bd["build_progress"]) + dt * spd)
				if float(bd["build_progress"]) >= float(bd["build_time"]):
					bd["is_constructed"] = true
					bd["hp"] = float(bd["max_hp"])
					state.award_construction_xp(fid, str(bd["building_type"]))
					m.job_key = ""
			return true

	var queue: Array = fdata.get("craft_queue", [])
	if has_building(fid, "CRAFTING_PIT", true) and not queue.is_empty():
		var item := str(queue[0])
		if str(m.job_key) != "craft:" + item:
			_release_claim(c, m)
			m.job_key = "craft:" + item
			m.job_progress = 0.0
		m.job_progress += dt * PerkSystem.get_work_speed_mult(fdata)
		var recipe: Dictionary = Data.CRAFT_RECIPES.get(item, {})
		if float(m.job_progress) >= float(recipe.get("craft_time", 3.2)):
			m.job_key = ""
			var crafted := str(queue.pop_front())
			fdata["stockpile"][crafted] = int(fdata["stockpile"].get(crafted, 0)) + 1
			state.award_xp(fid, 1.0, "Equipment crafted")
		return true
	return false


func _work_farmer(state: Node, c: Dictionary, m: RefCounted, dt: float) -> bool:
	var fid := int(c["fid"])
	for b in c["buildings"]:
		var bd: Dictionary = b
		if str(bd["building_type"]) != "CROP_FIELD" or not bool(bd["is_constructed"]):
			continue
		var stage := int(bd.get("crop_stage", Farming.CropStage.EMPTY))
		var gp := float(bd.get("crop_progress", 0.0))
		var tended := bool(bd.get("crop_tended", false))
		var needs := stage != Farming.CropStage.GROWING or (not tended and gp >= Farming.CROP_GROW_TIME * Farming.CROP_TEND_FRACTION)
		if not needs:
			continue
		bd["crop_work"] = float(bd.get("crop_work", 0.0)) + dt
		if float(bd["crop_work"]) < float(Farming.CROP_WORK_TIMES[stage]):
			return true
		bd["crop_work"] = 0.0
		if stage == Farming.CropStage.EMPTY:
			bd["crop_stage"] = Farming.CropStage.GROWING
		elif stage == Farming.CropStage.GROWING:
			bd["crop_tended"] = true
			gp = minf(Farming.CROP_GROW_TIME, gp + Farming.CROP_TEND_BOOST)
			bd["crop_progress"] = gp
			if gp >= Farming.CROP_GROW_TIME:
				bd["crop_stage"] = Farming.CropStage.RIPE
		elif stage == Farming.CropStage.RIPE:
			var mult := PerkSystem.get_lodge_crop_yield_mult(state.factions.get(fid, {}))
			var harvested := (24.0 if tended else 18.0) * mult
			bd["crop_stage"] = Farming.CropStage.EMPTY
			bd["crop_progress"] = 0.0
			bd["crop_tended"] = false
			state.add_resource(fid, "food", harvested)
			state.award_xp(fid, 3.0, "Crop harvest")
		return true
	return false


func _work_gatherer(state: Node, c: Dictionary, m: RefCounted, dt: float, lin: Dictionary) -> void:
	var fid := int(c["fid"])
	var fdata: Dictionary = state.factions[fid]
	if not str(m.job_key).begins_with("gather:"):
		m.job_key = ""
	if str(m.job_key).is_empty():
		var types := _gather_types(m, fdata)
		var key := _claim_node(c, types)
		if key.is_empty():
			# Fallback rate if no resource nodes were sampled within range
			m.job_key = "gather:FALLBACK:0"
			m.job_length = 14.0
			m.job_progress = 0.0
		else:
			m.job_key = "gather:" + key
			var parts := key.split(":")
			var node_d: Dictionary = c["nodes"][parts[0]][int(parts[1])]
			var spd := float(lin["gather_mult"]) * PerkSystem.get_work_speed_mult(fdata)
			var length := 2.0 * float(node_d["path_m"]) / maxf(float(m.move_speed), 0.1) + 3.2 / maxf(spd, 0.01) + trip_overhead
			if parts[0] == "BERRY_BUSH":
				length *= food_trip_factor
			m.job_length = length
			m.job_progress = 0.0

	m.job_progress += dt
	if float(m.job_progress) >= float(m.job_length):
		var parts := str(m.job_key).substr(7).split(":")
		var ntype := parts[0]
		_release_claim(c, m)
		m.job_key = ""
		var res_out := "food"
		var amt := 5.0
		if ntype == "TREE":
			res_out = "wood"
		elif ntype == "FLINT":
			res_out = "flint"
		elif ntype == "STONE":
			res_out = "stone"
		if res_out == "food":
			if has_building(fid, "FORAGER_LODGE", true):
				amt *= 1.25 * PerkSystem.get_lodge_crop_yield_mult(fdata)
			if int(fdata.get("patron_god", Data.PatronGod.NONE)) == Data.PatronGod.GAIA_MAR:
				amt *= 1.25
		elif (res_out == "stone" or res_out == "flint") and int(fdata.get("patron_god", Data.PatronGod.NONE)) == Data.PatronGod.KRAG_UL:
			amt *= 1.20
		state.add_resource(fid, res_out, amt)


func _train_member_at_barracks(state: Node, fdata: Dictionary, m: RefCounted, dt: float) -> void:
	var max_rank := PerkSystem.get_training_max_rank(fdata)
	var ranged := bool(m.is_ranged_weapon) if int(m.role) == Data.Role.WARRIOR else PerkSystem.trains_ranged(int(m.warrior_class))
	var rank := int(m.ranged_rank if ranged else m.melee_rank)
	if rank >= max_rank:
		return
	m.training_xp += dt * PerkSystem.BARRACKS_XP_PER_SECOND * PerkSystem.get_training_xp_mult(fdata)
	var orig := rank
	while rank < max_rank and float(m.training_xp) >= PerkSystem.training_xp_to_next(rank):
		m.training_xp -= PerkSystem.training_xp_to_next(rank)
		rank += 1
	if rank >= max_rank:
		m.training_xp = 0.0
	if rank != orig:
		if ranged:
			m.ranged_rank = rank
		else:
			m.melee_rank = rank
		m.recalculate_stats(state, false)


func _try_reproduce(state: Node, c: Dictionary) -> void:
	var fid := int(c["fid"])
	var fdata: Dictionary = state.factions[fid]
	var members: Array = c["members"]
	var total_pop := members.size() + _travelling_member_count(state, fid)
	var hcap := mini(housing_capacity(state, fid), state.get_max_population_cap(fid))
	if total_pop >= hcap:
		return
	var daily_food := float(state.get_daily_food_cost(fid))
	if float(fdata["resources"]["food"]) < BIRTH_FOOD_COST + daily_food + 1.0:
		return
	var males := []
	var females := []
	for m in members:
		if not bool(m.is_child):
			if int(m.gender) == Data.Gender.MALE:
				males.append(m)
			else:
				females.append(m)
	if males.is_empty() or females.is_empty():
		return
	var dad: RefCounted = males[randi() % males.size()]
	var mom: RefCounted = females[randi() % females.size()]
	var mult := (float(Data.LINEAGE_DATA[int(dad.lineage)]["repro_mult"]) + float(Data.LINEAGE_DATA[int(mom.lineage)]["repro_mult"])) * 0.5
	if int(fdata.get("patron_god", Data.PatronGod.NONE)) == Data.PatronGod.GAIA_MAR:
		mult *= 1.35
	mult *= PerkSystem.get_repro_chance_mult(fdata)
	if randf() > clampf(0.28 * mult, 0.10, 0.85):
		return
	state.spend_resources(fid, {"food": BIRTH_FOOD_COST})
	var camp: Vector3 = c["camp"]
	var snap: Dictionary = dad.to_snapshot(camp)
	snap["unit_id"] = state.allocate_unit_id()
	snap["unit_name"] = "Child of %s" % str(dad.snapshot.get("unit_name", "Tribesfolk"))
	snap["gender"] = Data.Gender.MALE if randf() < 0.5 else Data.Gender.FEMALE
	snap["lineage"] = int(dad.lineage) if randf() < 0.5 else int(mom.lineage)
	snap["role"] = Data.Role.FORAGER
	snap["is_leader"] = false
	snap["is_child"] = true
	snap["growth_progress"] = 0.0
	snap["hungry_days"] = 0
	snap["melee_rank"] = 0
	snap["ranged_rank"] = 0
	snap["training_xp"] = 0.0
	snap["has_equipped_weapon"] = false
	snap["has_armor"] = false
	snap["equipped_weapon_id"] = ""
	snap["equipped_armor_id"] = ""
	snap["weapon_tier"] = 1
	snap["morale"] = 78.0
	snap["recruit_perks_mult"] = 1.0
	snap["assigned_outpost_id"] = ""
	snap["base_hp_stat"] = clampf(((float(dad.base_hp_stat) + float(mom.base_hp_stat)) * 0.5) * randf_range(0.94, 1.06), 80.0, 145.0)
	snap["base_melee_stat"] = clampf(((float(dad.base_melee_stat) + float(mom.base_melee_stat)) * 0.5) * randf_range(0.94, 1.06), 8.0, 22.0)
	snap["base_ranged_stat"] = clampf(((float(dad.base_ranged_stat) + float(mom.base_ranged_stat)) * 0.5) * randf_range(0.94, 1.06), 8.0, 21.0)
	var child := Member.new()
	child.load_snapshot(state, snap)
	child.recalculate_stats(state, true)
	child.apply_recruit_perks(state, PerkSystem.get_recruit_stat_mult(fdata))
	members.append(child)
	state.award_xp(fid, 3.0, "Birth")


func _tick_outpost_porter(state: Node, c: Dictionary, bd: Dictionary, dt: float) -> void:
	bd["outpost_porter_cd"] = maxf(0.0, float(bd.get("outpost_porter_cd", 0.0)) - dt)
	if float(bd["outpost_porter_cd"]) > 0.0:
		return
	var storage: Dictionary = bd.get("outpost_storage", {})
	if OutpostRules.total_stored(storage) < Data.OUTPOST_PORTER_BATCH:
		return
	var site_id := str(bd.get("outpost_site_id", ""))
	if site_id.is_empty():
		return
	var snaps := take_members(int(c["fid"]), 1, func(m: RefCounted) -> bool:
		return str(m.assigned_outpost_id) == site_id and not bool(m.is_leader) and not bool(m.is_child) and not bool(m.is_wounded)
	)
	if snaps.is_empty():
		return
	var batch := {}
	var needed := Data.OUTPOST_PORTER_BATCH
	for rk: String in storage.keys():
		var avail := float(storage[rk])
		if avail <= 0.0:
			continue
		var take := minf(avail, needed)
		batch[rk] = take
		storage[rk] = maxf(0.0, avail - take)
		needed -= take
		if needed <= 0.001:
			break
	if batch.is_empty():
		add_members(int(c["fid"]), snaps, site_id)
		return
	var origin: Variant = CampaignSave._position(bd["pos"])
	var orig_v: Vector3 = origin as Vector3 if origin != null else c["camp"]
	if state.travelling_groups != null:
		var gid: int = state.travelling_groups.launch_abstract_group(
			state, "porter", int(c["fid"]), snaps, orig_v, c["camp"], int(c["fid"]), batch, site_id)
		if gid >= 0:
			bd["outpost_porter_cd"] = Data.OUTPOST_PORTER_COOLDOWN
			return
	add_members(int(c["fid"]), snaps, site_id)


func _run_ai(state: Node, c: Dictionary) -> void:
	var fid := int(c["fid"])
	var fdata: Dictionary = state.factions[fid]
	if not bool(fdata.get("is_founded", false)) or (c["members"] as Array).is_empty():
		return
	var camp: Vector3 = c["camp"]
	var home_under_attack := _has_hostile_live_unit_near(state, fid, camp, 28.0)

	var adults := []
	for m in c["members"]:
		if not bool(m.is_leader) and not bool(m.is_child):
			adults.append(m)
	var travel_w := _travelling_warrior_count(state, fid)
	var travel_civ := _travelling_member_count(state, fid) - travel_w
	var desired_w := Rules.desired_warriors(adults.size() + travel_w + travel_civ)
	var sig_class := int(fdata["weapon_specialty"])
	var warriors := []
	var civilians := []
	for m in adults:
		if int(m.role) == Data.Role.WARRIOR:
			warriors.append(m)
		else:
			civilians.append(m)

	var pop := (c["members"] as Array).size() + _travelling_member_count(state, fid)
	var hcap := housing_capacity(state, fid)
	while warriors.size() + travel_w < desired_w and not civilians.is_empty():
		var rec: RefCounted = civilians.pop_back()
		var tcls := Rules.warrior_class_for_slot(warriors.size() + travel_w, sig_class)
		if not rec.assign_role_from_colony(state, Data.Role.WARRIOR, tcls, pop, hcap):
			civilians.append(rec)
			break
		warriors.append(rec)

	for w in warriors:
		w.try_equip_from_stockpile(state)
	for m in c["members"]:
		if bool(m.is_leader):
			m.try_equip_from_stockpile(state)

	var has_bp := false
	for b in c["buildings"]:
		if not bool((b as Dictionary)["is_constructed"]):
			has_bp = true
			break
	var assignable := []
	for civ in civilians:
		if str(civ.assigned_outpost_id).is_empty():
			assignable.append(civ)
	var roles := Rules.desired_civilian_roles(
		assignable.size(),
		float(fdata["resources"].get("food", 0.0)),
		float(state.get_daily_food_cost(fid)),
		has_building(fid, "SACRED_TOTEM", true),
		has_bp,
		(fdata["craft_queue"] as Array).size(),
		has_building(fid, "CROP_FIELD", true),
		float(fdata["resources"].get("wood", 0.0)),
		float(fdata["resources"].get("stone", 0.0))
	)
	for idx in range(assignable.size()):
		var civ: RefCounted = assignable[idx]
		var target_r := int(roles[idx])
		if int(civ.role) != target_r:
			_release_claim(c, civ)
			civ.set_role_and_class(state, target_r)

	if int(fdata.get("skill_points", 0)) > 0:
		state._auto_spend_rival_perks(fid)

	if not has_bp:
		var project := Rules.pick_building_project(state, fid, pop, hcap, func(k: String) -> bool:
			return has_building(fid, k, false)
		)
		if not project.is_empty():
			var costs: Dictionary = Data.BUILDINGS[project]["costs"]
			if state.spend_resources(fid, costs, true):
				var binfo: Dictionary = Data.BUILDINGS[project]
				var b_ang := float((c["buildings"] as Array).size()) * 1.1
				var b_pos: Vector3 = state.ground_for_overhaul(camp + Vector3(cos(b_ang) * 14.0, 0.0, sin(b_ang) * 14.0))
				c["buildings"].append({
					"building_type": project, "faction_id": fid, "pos": CampaignSave.pack_position(b_pos),
					"rot_y": 0.0, "is_constructed": false, "build_progress": 0.0,
					"hp": float(binfo.get("max_hp", 100.0)) * 0.25,
					"build_time": float(binfo.get("build_time", 5.0)),
					"max_hp": float(binfo.get("max_hp", 100.0)),
					"repro_timer": 0.0, "outpost_porter_cd": 0.0,
				})

	_manage_rival_outpost(state, c, civilians)

	if int(fdata["tech_tier"]) < 3 and has_building(fid, "CRAFTING_PIT", true):
		var next_t := int(fdata["tech_tier"]) + 1
		if PerkSystem.get_level(fdata) >= int(Data.TIER_UNLOCK_LEVELS[next_t]):
			if state.spend_resources(fid, Data.TIER_UPGRADE_COSTS[next_t]):
				fdata["tech_tier"] = next_t
				for m in c["members"]:
					if bool(m.is_leader):
						m.weapon_tier = next_t
						m.recalculate_stats(state, false)
				state.award_xp(fid, 35.0, "Advanced Tech Tier")

	var craft_key := Rules.pick_craft_item(state, fid, fdata, desired_w)
	if not craft_key.is_empty() and has_building(fid, "CRAFTING_PIT", true):
		if state.spend_resources(fid, Data.CRAFT_RECIPES[craft_key]["costs"]):
			fdata["craft_queue"].append(craft_key)

	if float(c["diplomacy_cd"]) <= 0.0 and state.factions.has(0) and bool(state.factions[0]["is_founded"]):
		c["diplomacy_cd"] = randf_range(50.0, 80.0)
		var p_op: int = state.get_diplomatic_opinion(fid, 0)
		var p_state: int = state.get_diplomatic_state(fid, 0)
		if p_state == Data.DiplomaticState.NEUTRAL and p_op >= 40:
			state.add_resource(0, "food", 10.0)
			state.modify_opinion(0, fid, 5)

	if not home_under_attack and not state.is_raid_grace_active() and float(c["scout_cooldown"]) <= 0.0 and warriors.size() >= 3:
		if _launch_scout(state, c):
			c["scout_cooldown"] = randf_range(80.0, 120.0)

	if float(c["raid_cooldown"]) > 0.0 or home_under_attack or state.is_raid_grace_active() or warriors.size() < 2 or _has_active_group_kind(state, fid, "raid"):
		return
	var personality := int(fdata["ai_personality"])
	var target_fid := Rules.pick_ai_target(state, fid, personality)
	if target_fid >= 0:
		if state.get_diplomatic_state(fid, target_fid) != Data.DiplomaticState.AT_WAR \
				and not state.set_diplomatic_state(fid, target_fid, Data.DiplomaticState.AT_WAR):
			return
		launch_raid(state, fid, target_fid)
		c["raid_cooldown"] = Rules.raid_cooldown(state, personality)


func _manage_rival_outpost(state: Node, c: Dictionary, civilians: Array) -> void:
	var fid := int(c["fid"])
	if fid < 1 or fid > 4 or not state.is_building_unlocked(fid, "OUTPOST"):
		return
	var camp: Vector3 = c["camp"]
	var out_b := {}
	for b in c["buildings"]:
		var bd: Dictionary = b
		if str(bd["building_type"]) == "OUTPOST" and float(bd.get("hp", 0.0)) > 0.0:
			out_b = bd
			break
	if out_b.is_empty():
		var site := Rules.pick_outpost_site(state, camp)
		if not site.is_empty():
			var costs: Dictionary = Data.BUILDINGS["OUTPOST"]["costs"]
			var site_pos := OutpostRules.site_world_pos(state, site)
			if site_pos != Vector3.INF and state.spend_resources(fid, costs, true):
				var binfo: Dictionary = Data.BUILDINGS["OUTPOST"]
				c["buildings"].append({
					"building_type": "OUTPOST", "faction_id": fid,
					"pos": CampaignSave.pack_position(site_pos), "rot_y": 0.0,
					"is_constructed": false, "build_progress": 0.0,
					"hp": float(binfo.get("max_hp", 200.0)) * 0.25,
					"build_time": float(binfo.get("build_time", 12.0)),
					"max_hp": float(binfo.get("max_hp", 200.0)),
					"outpost_site_id": str(site["id"]), "outpost_storage": {},
					"repro_timer": 0.0, "outpost_porter_cd": 0.0,
				})
		return

	if not bool(out_b["is_constructed"]):
		return
	var site_id := str(out_b.get("outpost_site_id", ""))
	if site_id.is_empty():
		return
	var stationed := 0
	var home_civs := []
	for civ in civilians:
		if str(civ.assigned_outpost_id) == site_id:
			stationed += 1
		elif str(civ.assigned_outpost_id).is_empty():
			home_civs.append(civ)
	while stationed < 2 and home_civs.size() >= 3:
		var pick: RefCounted = home_civs.pop_back()
		_release_claim(c, pick)
		pick.assigned_outpost_id = site_id
		stationed += 1


func launch_raid(state: Node, fid: int, target_fid: int) -> int:
	if not colonies.has(fid) or not state.factions.has(target_fid) or state.has_truce(fid, target_fid):
		return -1
	var c: Dictionary = colonies[fid]
	var snaps := take_members(fid, 5, func(m: RefCounted) -> bool:
		return int(m.role) == Data.Role.WARRIOR and not bool(m.is_leader) and not bool(m.is_wounded)
	)
	if snaps.is_empty() or state.travelling_groups == null:
		add_members(fid, snaps)
		return -1
	var target_camp: Vector3 = state.factions[target_fid]["camp_position"]
	var gid: int = state.travelling_groups.launch_abstract_group(state, "raid", fid, snaps, c["camp"], target_camp, target_fid)
	if gid < 0:
		add_members(fid, snaps)
		return -1
	var msg := "RAID ALERT: %s (%s) sent %d warriors against %s!" % [
		str(state.factions[fid]["leader_name"]), str(state.factions[fid]["name"]), snaps.size(), str(state.factions[target_fid]["name"])]
	state.raid_alert.emit(fid, target_fid, msg)
	return gid


func _launch_scout(state: Node, c: Dictionary) -> bool:
	var fid := int(c["fid"])
	if state.travelling_groups == null:
		return false
	var candidates := []
	for other_fid: int in state.factions:
		if other_fid != fid and other_fid != 5 and bool(state.factions[other_fid].get("is_founded", false)) and not bool(state.factions[other_fid].get("is_defeated", false)):
			candidates.append({"pos": state.factions[other_fid]["camp_position"], "fid": other_fid})
	if candidates.is_empty():
		return false
	var pick: Dictionary = candidates[randi() % candidates.size()]
	var snaps := take_members(fid, 1, func(m: RefCounted) -> bool:
		return int(m.role) == Data.Role.WARRIOR and not bool(m.is_leader) and not bool(m.is_wounded)
	)
	if snaps.is_empty():
		return false
	var gid: int = state.travelling_groups.launch_abstract_group(state, "scout", fid, snaps, c["camp"], pick["pos"], int(pick["fid"]))
	if gid < 0:
		add_members(fid, snaps)
		return false
	return true


func resolve_abstract_battle(state: Node, raid_group: Dictionary, defender_fid: int) -> Dictionary:
	if not colonies.has(defender_fid) or state == null:
		return {"attacker_losses": 0, "defender_losses": 0}
	var c: Dictionary = colonies[defender_fid]
	var attacker_fid := int(raid_group["home_fid"])

	# Collect attacker power & list
	var atk_power := 0.0
	var is_live_atk := str(raid_group["state"]) == "live"
	var live_attackers := []
	if is_live_atk:
		for uid in raid_group["live_ids"]:
			var u: Node = state.travelling_groups._unit(state, int(uid))
			if u != null and u.get("is_dead") != true:
				live_attackers.append(u)
				atk_power += float(u.max_hp) * 0.4 + float(u.attack_damage) * 3.0
	else:
		for m_s in raid_group["members"]:
			var sd: Dictionary = m_s
			var hp_est := float(sd.get("base_hp_stat", 100.0))
			var dmg_est := float(sd.get("base_melee_stat", 14.0))
			atk_power += hp_est * 0.4 + dmg_est * 3.0

	# Collect defenders (warriors + leader + watchtower bonus)
	var def_warriors := []
	var def_leader: RefCounted = null
	var def_power := 0.0
	for m in c["members"]:
		if bool(m.is_leader):
			def_leader = m
			def_power += float(m.max_hp) * 0.4 + float(m.attack_damage) * 3.0
		elif int(m.role) == Data.Role.WARRIOR and not bool(m.is_child):
			def_warriors.append(m)
			def_power += float(m.max_hp) * 0.4 + float(m.attack_damage) * 3.0
	for b in c["buildings"]:
		if str((b as Dictionary)["building_type"]) == "WATCHTOWER" and bool((b as Dictionary)["is_constructed"]):
			def_power += 60.0

	var total_pwr := maxf(1.0, atk_power + def_power)
	var atk_share := atk_power / total_pwr
	var def_share := def_power / total_pwr

	var atk_count := live_attackers.size() if is_live_atk else (raid_group["members"] as Array).size()
	var atk_losses := mini(atk_count, int(round(float(atk_count) * def_share * 0.85)))
	var def_losses := mini(def_warriors.size(), int(round(float(def_warriors.size()) * atk_share * 0.85)))
	if atk_count > 0 and def_power > 0.0 and atk_losses == 0 and def_share >= 0.35:
		atk_losses = 1
	if not def_warriors.is_empty() and atk_power > 0.0 and def_losses == 0 and atk_share >= 0.35:
		def_losses = 1

	# Apply permanent attacker casualties
	var atk_dead_ids: Array[int] = []
	var def_dead_ids: Array[int] = []
	if is_live_atk:
		for _i in range(atk_losses):
			var drop_u: Node = live_attackers.pop_back()
			if drop_u != null:
				atk_dead_ids.append(int(drop_u.unit_id))
				(raid_group["live_ids"] as Array).erase(int(drop_u.unit_id))
				state.units_container.remove_child(drop_u)
				drop_u.queue_free()
		for u in live_attackers:
			u.hp = maxf(8.0, float(u.hp) * (1.0 - def_share * 0.45))
		if atk_losses > 0:
			state.spatial_index.rebuild_from_world(state.world_node)
	else:
		for _i in range(atk_losses):
			var popped: Variant = (raid_group["members"] as Array).pop_back()
			if popped is Dictionary:
				atk_dead_ids.append(int((popped as Dictionary).get("unit_id", -1)))
		for m_s in raid_group["members"]:
			var sd: Dictionary = m_s
			sd["hp"] = maxf(8.0, float(sd.get("hp", 100.0)) * (1.0 - def_share * 0.45))

	# Apply permanent defender casualties
	for _i in range(def_losses):
		var lost: RefCounted = def_warriors.pop_back()
		if lost != null:
			def_dead_ids.append(int(lost.unit_id))
			_release_claim(c, lost)
			(c["members"] as Array).erase(lost)
	for dv in def_warriors:
		dv.hp = maxf(8.0, float(dv.hp) * (1.0 - atk_share * 0.45))
	if def_leader != null:
		def_leader.hp = maxf(12.0, float(def_leader.hp) * (1.0 - atk_share * 0.35))

	# Combat XP & loot
	if def_losses > 0 and state.factions.has(attacker_fid):
		state.award_xp(attacker_fid, float(def_losses) * 18.0, "Combat victory")
	if atk_losses > 0 and state.factions.has(defender_fid):
		state.award_xp(defender_fid, float(atk_losses) * 18.0, "Combat victory")
	if atk_share > def_share and state.factions.has(defender_fid) and state.factions.has(attacker_fid):
		var def_res: Dictionary = state.factions[defender_fid]["resources"]
		for k: String in ["food", "wood", "stone"]:
			var loot := clampf(float(def_res.get(k, 0.0)), 0.0, 12.0)
			if loot > 0.0:
				state.spend_resources(defender_fid, {k: loot})
				state.add_resource(attacker_fid, k, loot)
	last_battle_reports.append({
		"group_id": int(raid_group["id"]),
		"attacker_fid": attacker_fid,
		"defender_fid": defender_fid,
		"attacker_losses": atk_losses,
		"defender_losses": def_losses,
		"attacker_casualties": atk_dead_ids,
		"defender_casualties": def_dead_ids,
	})
	return {"attacker_losses": atk_losses, "defender_losses": def_losses}


func take_members(fid: int, count: int, filter: Callable) -> Array:
	if not colonies.has(fid):
		return []
	var c: Dictionary = colonies[fid]
	var camp: Vector3 = c["camp"]
	var members: Array = c["members"]
	var out := []
	for m in members.duplicate():
		if out.size() >= count:
			break
		if filter.call(m):
			_release_claim(c, m)
			members.erase(m)
			out.append(m.to_snapshot(camp))
	return out


func add_members(fid: int, snapshots: Array, site_id: String = "") -> void:
	if not colonies.has(fid):
		return
	var c: Dictionary = colonies[fid]
	var members: Array = c["members"]
	for s in snapshots:
		var sd: Dictionary = (s as Dictionary).duplicate(true)
		sd["travel_group_id"] = -1
		sd["is_raiding"] = false
		sd["assigned_outpost_id"] = site_id if int(sd.get("role", 0)) not in [Data.Role.WARRIOR, Data.Role.TRAINEE] else ""
		var m := Member.new()
		m.load_snapshot(_last_state, sd)
		members.append(m)


func serialize() -> Dictionary:
	var out := {}
	for fid: int in colonies:
		var c: Dictionary = colonies[fid]
		var camp: Vector3 = c["camp"]
		var ms := []
		for m in c["members"]:
			ms.append(m.serialize_save_record(camp))
		var bs := []
		for b in c["buildings"]:
			var bd: Dictionary = (b as Dictionary).duplicate(true)
			if bd.get("pos") is Vector3:
				bd["pos"] = CampaignSave.pack_position(bd["pos"])
			bs.append(bd)
		out[str(fid)] = {
			"fid": fid,
			"camp": CampaignSave.pack_position(camp),
			"members": ms,
			"buildings": bs,
			"ai_timer": float(c["ai_timer"]),
			"raid_cooldown": float(c["raid_cooldown"]),
			"scout_cooldown": float(c["scout_cooldown"]),
			"diplomacy_cd": float(c["diplomacy_cd"]),
		}
	return out


func restore(data: Dictionary, state: Node) -> void:
	colonies.clear()
	_releasing.clear()
	_capturing.clear()
	last_battle_reports.clear()
	_last_state = state
	_tick_accum = 0.0
	_hyst_accum = HYSTERESIS_INTERVAL
	_campaign_elapsed = 0.0
	for k in data:
		var d: Dictionary = data[k]
		var fid := int(d["fid"])
		var camp_p: Variant = d["camp"]
		var camp: Vector3 = camp_p if camp_p is Vector3 else Vector3.ZERO
		var ms := []
		for s in d["members"]:
			var m := Member.new()
			m.load_snapshot(state, s)
			ms.append(m)
		var fdata: Dictionary = state.factions.get(fid, {})
		colonies[fid] = {
			"fid": fid,
			"camp": camp,
			"members": ms,
			"buildings": (d["buildings"] as Array).duplicate(true),
			"nodes": _measure_nodes(state, camp),
			"claims": {},
			"ai_timer": float(d.get("ai_timer", 2.5)),
			"raid_cooldown": float(d.get("raid_cooldown", 55.0)),
			"scout_cooldown": float(d.get("scout_cooldown", 65.0)),
			"diplomacy_cd": float(d.get("diplomacy_cd", 45.0)),
			"gear_timer": 3.0,
			"perk_sig": str(fdata.get("perks", {})),
		}


func _detail_sources(state: Node) -> Array[Vector3]:
	var sources: Array[Vector3] = []
	var leader := state.get_faction_leader(0) as Node3D
	if is_instance_valid(leader):
		sources.append(leader.global_position)
	for u in state.get_faction_units(0, true):
		if is_instance_valid(u):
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
	for s in sources:
		var dx := s.x - p.x
		var dz := s.z - p.z
		if dx * dx + dz * dz <= r_sq:
			return true
	return false


func _has_hostile_live_unit_near(state: Node, fid: int, camp: Vector3, radius: float) -> bool:
	if state.units_container == null:
		return false
	var r_sq := radius * radius
	for u in state.units_container.get_children():
		if not is_instance_valid(u) or u.get("is_dead") == true:
			continue
		var ofid := int(u.get("faction_id"))
		if ofid >= 0 and ofid != fid and state.is_hostile(fid, ofid):
			var p := (u as Node3D).global_position
			var dx := p.x - camp.x
			var dz := p.z - camp.z
			if dx * dx + dz * dz <= r_sq:
				return true
	return false


func _measure_nodes(state: Node, camp: Vector3) -> Dictionary:
	var nodes := {"BERRY_BUSH": [], "TREE": [], "FLINT": [], "STONE": []}
	if state == null or state.resources_container == null:
		return nodes
	for n in state.resources_container.get_children():
		if not is_instance_valid(n):
			continue
		var t: String = str(n.get_meta("node_type", ""))
		if not nodes.has(t):
			continue
		var p: Vector3 = (n as Node3D).global_position
		var d := camp.distance_to(p)
		if d >= Layout.SCAN_RANGE_GATHER:
			continue
		nodes[t].append({"pos": p, "camp_d": d, "path_m": maxf(0.0, d - 5.8)})
	return nodes


func _gather_types(m: RefCounted, fdata: Dictionary) -> Array:
	var r := int(m.role)
	if r == Data.Role.LUMBERJACK:
		return ["TREE"]
	if r == Data.Role.STONEKNAPPER:
		var res: Dictionary = fdata["resources"]
		var stone := float(res.get("stone", 0.0))
		var flint := float(res.get("flint", 0.0))
		var prefer_flint: bool = (int(m.unit_id) % 2 == 0) if is_equal_approx(flint, stone) else flint < stone
		return ["FLINT", "STONE"] if prefer_flint else ["STONE", "FLINT"]
	return ["BERRY_BUSH"]


func _claim_node(c: Dictionary, types: Array) -> String:
	var nodes: Dictionary = c["nodes"]
	var claims: Dictionary = c["claims"]
	for t in types:
		var list: Array = nodes.get(t, [])
		var best := -1
		var best_cost := INF
		for i in range(list.size()):
			var cost := 1.35 * float(list[i]["camp_d"]) + 7.0 * float(claims.get("%s:%d" % [t, i], 0))
			if cost < best_cost:
				best_cost = cost
				best = i
		if best >= 0:
			var key := "%s:%d" % [t, best]
			claims[key] = int(claims.get(key, 0)) + 1
			return key
	return ""


func _release_claim(c: Dictionary, m: RefCounted) -> void:
	var jk := str(m.job_key)
	if jk.begins_with("gather:") and jk != "gather:FALLBACK:0":
		var key := jk.substr(7)
		var claims: Dictionary = c["claims"]
		claims[key] = maxi(0, int(claims.get(key, 0)) - 1)


func _find_outpost_building(c: Dictionary, site_id: String) -> Dictionary:
	for b in c["buildings"]:
		var bd: Dictionary = b
		if str(bd["building_type"]) == "OUTPOST" and str(bd.get("outpost_site_id", "")) == site_id and float(bd.get("hp", 0.0)) > 0.0:
			return bd
	return {}


func _travelling_member_count(state: Node, fid: int) -> int:
	if state == null or state.travelling_groups == null:
		return 0
	var count := 0
	for gid: int in state.travelling_groups.groups:
		var g: Dictionary = state.travelling_groups.groups[gid]
		if g.get("finished") != true and int(g["home_fid"]) == fid:
			count += (g["members"] as Array).size() + (g["live_ids"] as Array).size()
	return count


func _travelling_warrior_count(state: Node, fid: int) -> int:
	if state == null or state.travelling_groups == null:
		return 0
	var count := 0
	for gid: int in state.travelling_groups.groups:
		var g: Dictionary = state.travelling_groups.groups[gid]
		if g.get("finished") != true and int(g["home_fid"]) == fid:
			for ms in g["members"]:
				if int((ms as Dictionary).get("role", 0)) == Data.Role.WARRIOR:
					count += 1
			for lid in g["live_ids"]:
				var lu: Node = state.travelling_groups._unit(state, int(lid))
				if lu != null and int(lu.get("role")) == Data.Role.WARRIOR:
					count += 1
	return count


func _has_active_group_kind(state: Node, fid: int, kind: String) -> bool:
	if state == null or state.travelling_groups == null:
		return false
	for gid: int in state.travelling_groups.groups:
		var g: Dictionary = state.travelling_groups.groups[gid]
		if g.get("finished") != true and int(g["home_fid"]) == fid and str(g["kind"]) == kind:
			return true
	return false
