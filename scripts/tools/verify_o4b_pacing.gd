extends SceneTree

const Stroke = preload("res://scripts/tools/verify_harness.gd")
## P11 campaign-clock playtest. Chieftain positions and cursor locations are staged.
## The player uses production interaction, construction, role, equipment and combat paths.

const Data = preload("res://scripts/core/game_data.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")
const DistanceRingRules = preload("res://scripts/core/distance_ring_rules.gd")
const OpeningProbe = preload("res://scripts/tools/overhaul_opening_probe.gd")
const TimeHarness = preload("res://scripts/tools/time_harness.gd")
const AwakeningGuide = preload("res://scripts/core/awakening_guide.gd")
const PlayerGathering = preload("res://scripts/core/player_gathering.gd")
const STARTING_BUILDINGS := ["CAMPFIRE", "SLEEPING_HUT", "SLEEPING_HUT", "STORAGE_PIT"]
const DEVELOPMENT_BUILDINGS := ["FORAGER_LODGE", "CRAFTING_PIT", "CROP_FIELD", "SACRED_TOTEM", "WEAPON_RACK", "BARRACKS", "ANIMAL_PEN", "GRAND_ARENA"]
const CHECKPOINTS := [1, 3, 4, 8, 10, 20, 25, 40, 46, 53]
const MILESTONE_DAYS := {"level_2": 1, "armed_6": 4, "level_5": 8,
	"first_ride": 10, "level_8": 20, "army_30": 25, "level_12": 40, "level_13": 46, "level_14": 53}
const CLASSES_BY_RECIPE := {
	"spears": Data.WarriorClass.SPEARMAN, "knives": Data.WarriorClass.KNIFE_RAIDER,
	"bows": Data.WarriorClass.ARCHER, "clubs": Data.WarriorClass.BRUTE,
	"javelins": Data.WarriorClass.JAVELINEER,
}
const HARVEST_TYPES := {"food": "BERRY_BUSH"}

var _state: Node
var _player: Node
var _home: Vector3
var _opening: String
var _first := {}
var _last_counts := {}
var _contact_index := 0
var _peace_snapshot := false
var _seen_grace := false
var _combat_attempted := false
var _active_bp: Node3D
var _ride_start := Vector3.INF
var _ride_attempt_clock := ""
var _next_action := 0.0
var _started_ms: int
var _sampled := {}
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _arg(prefix: String, fallback: String) -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(prefix):
			return arg.trim_prefix(prefix)
	return fallback


func _clock() -> String:
	return "%d@%05.2f" % [_state.day_count, _state.time_of_day]


func _xp(fid: int) -> float:
	var total := 0.0
	for amount in (_state.factions[fid]["xp_by_source"] as Dictionary).values():
		total += float(amount)
	return total


func _measure_rivals(event: String) -> void:
	var tg: RefCounted = _state.travelling_groups
	var sim: RefCounted = _state.colony_simulation
	var ledger: Dictionary = tg.build_ledger(_state)
	if not (ledger["dupes"] as Array).is_empty():
		_failures += 1
		push_error("Duplicate unit IDs at rival snapshot: %s" % str(ledger["dupes"]))
	for fid in [1, 2, 3, 4]:
		var fdata: Dictionary = _state.factions[fid]
		var ring: String = DistanceRingRules.faction_ring(_state, fid)
		var home := {}
		var transit := {}
		var warriors := {}
		for member: RefCounted in sim.get_members(fid):
			home[int(member.unit_id)] = true
			if member.role == Data.Role.WARRIOR or member.is_leader:
				warriors[int(member.unit_id)] = true
		for unit: Node in _state.get_faction_units(fid, true):
			var uid := int(unit.unit_id)
			if unit.travel_group_id < 0:
				home[uid] = true
			else:
				transit[uid] = true
			if unit.role == Data.Role.WARRIOR or unit.is_leader:
				warriors[uid] = true
		for group: Dictionary in tg.groups.values():
			if group["finished"] or group["home_fid"] != fid:
				continue
			for member: Dictionary in group["members"]:
				var uid := int(member["unit_id"])
				transit[uid] = true
				if member["role"] == Data.Role.WARRIOR or member["is_leader"]:
					warriors[uid] = true
		for uid: int in transit:
			home.erase(uid)
		print("RIVAL %s clock=%s fid=%d ring=%s mode=%s level=%d xp=%.1f home=%d transit=%d total=%d warriors=%d power=%.1f food=%.1f" % [
			event, _clock(), fid, ring, "distant" if sim.is_simplified(fid) else "live",
			PerkSystem.get_level(fdata), _xp(fid), home.size(), transit.size(), home.size() + transit.size(),
			warriors.size(), _state.get_faction_military_power(fid), float(fdata["resources"]["food"]),
		])


func _record_first(key: String, present_at_resume: bool = false) -> void:
	if not _first.has(key):
		_first[key] = "before resume" if present_at_resume else _clock()
		print("FIRST opening=%s %s clock=%s xp=%.1f" % [_opening, key, _first[key], _xp(0)])


func _measure_player(event: String) -> void:
	var player: Dictionary = _state.factions[0]
	var level := PerkSystem.get_level(player)
	var members: Array = _state.get_faction_units(0, true)
	var warriors := 0
	var armed := 0
	for unit: Node in members:
		if unit.is_leader or unit.is_child or unit.is_wounded or unit.role != Data.Role.WARRIOR:
			continue
		warriors += 1
		if unit.has_equipped_weapon:
			armed += 1
	var buildings := {}
	for building: Node in _state.get_faction_buildings(0, "", true):
		var kind: String = building.building_type
		buildings[kind] = int(buildings.get(kind, 0)) + 1
		if int(buildings[kind]) > int(_last_counts.get(kind, 0)):
			print("BUILD opening=%s clock=%s type=%s count=%d" % [_opening, _clock(), kind, int(buildings[kind])])
	_last_counts = buildings
	var present_at_resume := event == "resume"
	for target: int in [2, 5, 8, 12, 13, 14]:
		if level >= target:
			_record_first("level_%d" % target, present_at_resume)
	if members.size() in range(6, 9) and int(buildings.get("SLEEPING_HUT", 0)) >= 2 \
			and buildings.has("CAMPFIRE") and buildings.has("STORAGE_PIT"):
		_record_first("starting_settlement", present_at_resume)
	if warriors >= 30:
		_record_first("army_30", present_at_resume)
	if armed >= 6:
		_record_first("armed_6", present_at_resume)
	if not event.is_empty():
		print("PLAYER %s opening=%s clock=%s level=%d xp=%.1f pop=%d warriors=%d armed=%d food=%.1f rations=%.1f guide=%s buildings=%s equipment=%s sources=%s" % [
			event, _opening, _clock(), level, _xp(0), members.size(), warriors, armed, float(player["resources"]["food"]),
			_state.get_daily_food_cost(0), _state.tutorial_completed, buildings, player["stockpile"], player["xp_by_source"],
		])


func _run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if scratch.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/"):
		push_error("Use isolated campaign data")
		quit(1)
		return
	_opening = _arg("--opening=", "guided")
	var variant := ["guided", "settlement", "combat"].find(_opening)
	if variant < 0:
		push_error("Use --opening=guided, settlement or combat")
		quit(1)
		return
	_state = root.get_node("GameState")
	var scene: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	seed(6001 + variant)
	var resume := _arg("--pacing-save=", "")
	var started: bool = _state.start_new_campaign("Ena", "P11 " + _opening, Data.Lineage.CRAG_BORN) if resume.is_empty() else _state.load_game(resume)
	if not started:
		push_error("P11 campaign could not start")
		quit(1)
		return
	_player = _state.player_controller
	_home = _state.factions[0]["camp_position"]
	if _opening != "guided" and resume.is_empty():
		_state.skip_awakening_guide()
	_seen_grace = _state.is_raid_grace_active()
	if not resume.is_empty():
		_restore_observations(resume)
	var end_day := clampi(_arg("--through-day=", "40").to_int(), 1, 53)
	var wall_seconds := _arg("--wall-seconds=", "0").to_int()
	_started_ms = Time.get_ticks_msec()
	var scale := TimeHarness.apply_time_scale(TimeHarness.time_scale_from_args(32.0))
	print("PACING opening=%s clock=%s day_seconds=%.1f peace_remaining_seconds=%.1f scale=%.1f physics_delta=%.5f end_day=%d" % [
		_opening, _clock(), _state.day_length_seconds, _state.bandit_grace_remaining, scale,
		scale / Engine.physics_ticks_per_second, end_day,
	])
	_measure_rivals("opening" if resume.is_empty() else "resume")
	_measure_player("opening" if resume.is_empty() else "resume")
	var end_reason := "configured day reached"
	var save_path := "user://o4b-pacing-%s.json" % _opening
	var previous_day := int(_state.day_count)
	while _state.day_count <= end_day:
		if wall_seconds > 0 and Time.get_ticks_msec() - _started_ms >= wall_seconds * 1000:
			end_reason = "wall limit"
			break
		if _state.is_paused or _state.campaign_finished:
			end_reason = "campaign paused or over"
			break
		var day := int(_state.day_count)
		if day != previous_day:
			print("DAY opening=%s clock=%s wall=%.1fs" % [_opening, _clock(), (Time.get_ticks_msec() - _started_ms) / 1000.0])
			_save_checkpoint(save_path)
			previous_day = day
		if _seen_grace and not _peace_snapshot and not _state.is_raid_grace_active():
			_peace_snapshot = true
			_measure_rivals("peace_expired")
		if day == 10 and not _sampled.has("rival_day10"):
			_sampled["rival_day10"] = true
			_measure_rivals("day_10")
		if day in CHECKPOINTS and _state.time_of_day >= 23.85 and not _sampled.has(str(day)):
			_sampled[str(day)] = true
			_measure_player("day_%d_end" % day)
		# Job 34: the guided player sleeps once the day is sampled, as a player would. Exhaustion no longer
		# refuses actions, so without sleep the run would stall on halved yields and no XP.
		if float(_state.time_of_day) >= 23.9 and load("res://scripts/core/daily_cycle.gd").can_sleep_now(_state).is_empty():
			var slept: Dictionary = _state.sleep_until_dawn()
			print("SLEEP opening=%s clock=%s ok=%s" % [_opening, _clock(), slept.get("ok", false)])
			_next_action = (float(_state.day_count - 1) * 24.0 + float(_state.time_of_day)) * float(_state.day_length_seconds) / 24.0
			await process_frame
			continue
		var stamp := (float(day - 1) * 24.0 + float(_state.time_of_day)) * float(_state.day_length_seconds) / 24.0
		if stamp >= _next_action:
			_next_action = stamp + 4.0
			await _play_day(day)
			_measure_player("")
		await process_frame
	_measure_player("last_measured")
	_save_checkpoint(save_path)
	for key: String in MILESTONE_DAYS:
		var fallback := "missed by target day" if _state.day_count > int(MILESTONE_DAYS[key]) else "unmeasured"
		print("MILESTONE opening=%s %s target_day=%d measured=%s" % [_opening, key, int(MILESTONE_DAYS[key]), _first.get(key, fallback)])
	print("PACING_END opening=%s clock=%s reason=%s save=%s" % [_opening, _clock(), end_reason, ProjectSettings.globalize_path(save_path)])
	_ride_input(false)
	TimeHarness.restore_time_scale()
	_state.end_campaign()
	root.remove_child(scene)
	scene.queue_free()
	await process_frame
	quit(0 if end_reason == "configured day reached" and _failures == 0 else 1)


func _save_checkpoint(path: String) -> void:
	if not _state.save_game(path):
		_failures += 1
		push_error("Pacing save failed at %s" % _clock())
		return
	var file := FileAccess.open(path + ".pacing.json", FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"first": _first, "sampled": _sampled, "contact_index": _contact_index}))


func _restore_observations(path: String) -> void:
	if FileAccess.file_exists(path + ".pacing.json"):
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path + ".pacing.json"))
		if data is Dictionary:
			_first = data.get("first", {})
			_sampled = data.get("sampled", {})
			_contact_index = int(data.get("contact_index", 0))
	else:
		var milestones: Dictionary = _state.factions[0]["xp_milestones"]
		for fid: int in [2, 4]:
			if milestones.has("contact:%d" % fid):
				_contact_index += 1
		for level: int in [2, 5, 8, 12, 13, 14]:
			if PerkSystem.get_level(_state.factions[0]) >= level:
				_first["level_%d" % level] = "before resume"


func _play_day(day: int) -> void:
	if not is_instance_valid(_state.get_faction_leader(0)):
		return
	if _ride_start != Vector3.INF:
		_finish_ride()
		return
	if _opening == "combat" and not _combat_attempted and not _state.has_building(0, "CAMPFIRE"):
		var hunting_xp: Dictionary = _state.factions[0]["xp_by_source"]
		if float(hunting_xp.get("Hunted wildlife", 0.0)) <= 0.0 and _state.time_of_day < 9.5:
			await _hunt()
			return
		_combat_attempted = true
		print("OPENING_HUNT clock=%s earned_hunting_xp=%.1f" % [_clock(), float(hunting_xp.get("Hunted wildlife", 0.0))])
	var members: Array = _state.get_faction_units(0, true)
	var wanderers: Array = _state.get_faction_units(-1, true)
	if is_instance_valid(_active_bp) and not _active_bp.is_constructed:
		_interact_near(_active_bp)
		return
	if _opening == "guided" and _state.tutorial_harvest_count < 3:
		if _gather_for_guide():
			return
	var huts := 0
	for kind: String in STARTING_BUILDINGS:
		var minimum := 1
		if kind == "SLEEPING_HUT":
			huts += 1
			minimum = huts
		if _state.get_faction_buildings(0, kind, true).size() < minimum:
			await _build_or_supply(kind)
			return
	if _opening == "guided" and not _state.has_building(0, "SHAMAN_SHACK", true):
		await _build_or_supply("SHAMAN_SHACK")
		return
	if not wanderers.is_empty() and bool(_state.factions[0].get("is_founded", false)) and PerkSystem.get_level(_state.factions[0]) >= 2:
		var ready_feral: Node = null
		for fw in wanderers:
			if float(fw.get("food_offer_cd")) <= 0.0 and str(fw.get("feral_state")) in ["", "roaming", "wary"]:
				ready_feral = fw
				break
		if ready_feral != null and float(_state.factions[0]["resources"]["food"]) >= 3.0:
			_interact_near(ready_feral)
			return
	var work: Array = members.filter(func(u: Node): return _state.can_assign_player_role(u))
	_grow_workforce(work, day)
	if _opening == "guided" and not _state.tutorial_completed:
		if not _state.tutorial_cleaved:
			_player.set_first_person(true)
			await Stroke.thrust(self)
			_player.set_first_person(false)
		if not _state.tutorial_thrown:
			_player._try_throw_javelin()
		if not _state.tutorial_ordered:
			for code in [KEY_G, KEY_1]:
				var event := InputEventKey.new()
				event.keycode = code
				event.pressed = true
				root.push_input(event, true)
	if day >= 2 and (_opening != "guided" or _state.tutorial_completed) \
			and work.any(func(u: Node): return u.role == Data.Role.WARRIOR and u.squad_order != Data.SquadOrder.GUARD_BASE):
		_state.combat_command_system.issue_order(Data.SquadOrder.GUARD_BASE, _home)
	if _contact_index < 2 and _state.time_of_day >= 18.0 + _contact_index * 2 and day == 1:
		_visit_contact()
		return
	if day >= 2 and _state.time_of_day >= 7.0 and _state.time_of_day < 18.0:
		await _develop(work, members.size(), day)


func _grow_workforce(work: Array, day: int) -> void:
	var needed := [Data.Role.BUILDER_CRAFTER, Data.Role.FORAGER, Data.Role.LUMBERJACK, Data.Role.STONEKNAPPER]
	if _state.has_building(0, "CROP_FIELD"):
		needed.append(Data.Role.FARMER)
	for role: int in needed:
		if work.any(func(u: Node): return u.role == role):
			continue
		for unit: Node in work:
			if unit.role == Data.Role.FORAGER and (role == Data.Role.FORAGER or work.filter(func(u: Node): return u.role == Data.Role.FORAGER).size() > 1):
				_state.assign_player_role(unit, role)
				break
	if day < 2 or work.size() <= needed.size():
		return
	var w_count := work.filter(func(u: Node): return u.role == Data.Role.WARRIOR).size()
	var target := 6 if day <= 5 else mini(30, maxi(6, work.size() - needed.size()))
	if w_count >= target:
		return
	var stock: Dictionary = _state.factions[0]["stockpile"]
	for recipe: String in CLASSES_BY_RECIPE:
		if int(stock.get(recipe, 0)) <= 0:
			continue
		for unit: Node in work:
			var same_role := work.filter(func(u: Node): return u.role == unit.role).size()
			if unit.role != Data.Role.WARRIOR and (unit.role not in needed or same_role > 1):
				_state.assign_player_role(unit, Data.Role.WARRIOR, CLASSES_BY_RECIPE[recipe])
				return


func _develop(work: Array, population: int, day: int) -> void:
	var level := PerkSystem.get_level(_state.factions[0])
	var res: Dictionary = _state.factions[0]["resources"]
	if PerkSystem.get_perk_rank(_state.factions[0], "CALL_OF_THE_HEARTH") < 3:
		_state.unlock_perk(0, "CALL_OF_THE_HEARTH")
	var capacity: int = _state.get_housing_capacity(0)
	if (population >= capacity - 2 or day >= 4 and capacity < 18) and capacity < _state.get_max_population_cap(0):
		await _build_or_supply("SLEEPING_HUT")
		return
	if level >= PerkSystem.NOMAD_HIRE_LEVEL and _state.get_nomad_hires_remaining() > 0 \
			and population < mini(capacity, _state.get_max_population_cap(0)) and float(res["food"]) > 100.0:
		_state.hire_nomad_villager()
	for kind: String in DEVELOPMENT_BUILDINGS:
		if _state.is_building_unlocked(0, kind) and not _state.has_building(0, kind):
			if await _build_or_supply(kind):
				return
	if _state.has_building(0, "CRAFTING_PIT"):
		var fc: Node = _state.faction_controllers[0]
		var stock: Dictionary = _state.factions[0]["stockpile"]
		if int(stock["spears"]) < 3 and _state.factions[0]["craft_queue"].is_empty():
			fc.queue_craft("spears")
		for unit: Node in work:
			if unit.role == Data.Role.WARRIOR and not unit.has_equipped_weapon:
				var weapon := Data.resolve_default_weapon_id(Data.Role.WARRIOR, unit.warrior_class, false, false)
				_state.equip_unit_weapon(unit, weapon)
	if _state.has_building(0, "ANIMAL_PEN") and not _first.has("first_ride") and _try_ride():
		return
	if float(res["food"]) < maxf(50.0, _state.get_daily_food_cost(0) * 2.0):
		_harvest("food")
	elif day <= 10 or int(_state.time_of_day * 12.0) % 6 == 0:
		await _hunt()


func _build_or_supply(kind: String) -> bool:
	var costs: Dictionary = Data.BUILDINGS[kind]["costs"]
	var res: Dictionary = _state.factions[0]["resources"]
	if not _state.can_afford(0, costs, true):
		for key: String in costs:
			if float(res.get(key, 0.0)) < float(costs[key]):
				if key == "hide" or key == "bone":
					return await _hunt()
				if key in ["wood", "stone", "flint", "food"]:
					return _harvest(key)
				return _sample(key)
		return false
	var previous: Array = _state.get_faction_buildings(0, kind, false)
	for building: Node3D in previous:
		if not building.is_constructed:
			_active_bp = building
			return true
	_player.enter_build_mode(kind)
	for radius: float in [9.0, 16.0, 23.0, 31.0, 38.0]:
		for slot in range(8):
			var angle := TAU * slot / 8.0
			var site := _home + Vector3(cos(angle), 0.0, sin(angle)) * radius
			_player._blueprint_ghost.global_position = _state.ground_for_overhaul(site)
			if _player.blueprint_placement_message().is_empty():
				_player._try_place_blueprint()
				break
		if not _player.is_build_mode:
			break
	_player.exit_build_mode()
	for building: Node3D in _state.get_faction_buildings(0, kind, false):
		if building not in previous:
			_active_bp = building
			return true
	return false


## Step 1 of the guide: the target AwakeningGuide picks, gathered by hand with Interact or by a swing.
func _gather_for_guide() -> bool:
	var leader: Node3D = _state.get_faction_leader(0)
	var lpos: Vector3 = leader.global_position if is_instance_valid(leader) else _home
	var gather: Dictionary = AwakeningGuide.find_gather_target(_state, lpos)
	if gather.is_empty():
		return false
	var node: Node3D = gather["node"] as Node3D
	if str(gather["mode"]) == "swing":
		return _swing_at(node)
	_interact_near(node)
	return true


## Seeded trees, rocks and flint no longer answer Interact (Job 5). The Chieftain picks up loose sticks, stones and flint
## by hand, then swings at the player tree or rock with the equipped weapon. Berries still come by Interact.
func _harvest(key: String) -> bool:
	if key != "food":
		var pickup: Node3D = _player_node_for(key, true)
		if pickup != null:
			_interact_near(pickup)
			return true
		var swing: Node3D = _player_node_for(key, false)
		return swing != null and _swing_at(swing)
	for node: Node3D in _state.resources_container.get_children():
		if node.get_meta("node_type", "") == HARVEST_TYPES[key] and node.global_position.distance_to(_home) < 350.0:
			_interact_near(node)
			return true
	return false


func _player_node_for(resource: String, by_hand: bool) -> Node3D:
	for node: Node3D in _state.world_node.player_nodes():
		var data: Dictionary = PlayerGathering.class_data(str(node.get_meta("player_node_class", "")))
		if str(data.get("resource", "")) != resource or PlayerGathering.is_hand_node(node) != by_hand:
			continue
		if PlayerGathering.hits_left(_state, str(node.get_meta("player_node_id"))) > 0:
			return node
	return null


func _swing_at(node: Node3D) -> bool:
	OpeningProbe._place_leader(_state, node.global_position + Vector3.BACK * 1.8)
	var tool_id: String = str(_player._chieftain_combat.weapon.get("id", "UNARMED"))
	var result: Dictionary = _state.harvest_player_node(str(node.get_meta("player_node_id")), _state.get_faction_leader(0), tool_id)
	if result.get("granted") == true:
		_player._credit_solo_harvest()
	return result.get("ok") == true


func _sample(resource: String) -> bool:
	for node: Node3D in _state.resources_container.get_children():
		if node.get_meta("signature_resource", "") == resource and not _state.signature_samples.has(resource):
			_interact_near(node)
			return true
	return false


func _hunt() -> bool:
	var prey: Node3D
	var distance := 650.0 if _opening != "combat" or _state.day_count > 1 else 2200.0
	for animal: Node3D in _state.wildlife_container.get_children():
		if animal.is_dead or animal.owner_faction >= 0 or animal.is_boss:
			continue
		var to_home := _home.distance_to(animal.global_position)
		if to_home < distance:
			prey = animal
			distance = to_home
	if prey == null:
		return false
	OpeningProbe._place_leader(_state, prey.global_position + Vector3.RIGHT * 1.6)
	var leader: Node3D = _state.get_faction_leader(0)
	leader.look_at(Vector3(prey.global_position.x, leader.global_position.y, prey.global_position.z), Vector3.UP)
	_player._update_camera(1.0 / 14.0)
	_player.set_first_person(true)
	var line: Vector3 = prey.projectile_hit_center() - _player.camera.global_position
	_player.cam_yaw = rad_to_deg(atan2(-line.x, -line.z))
	_player.fp_pitch = rad_to_deg(atan2(line.y, Vector2(line.x, line.z).length()))
	_player._update_camera(0.0)
	await Stroke.thrust(self)
	_player.set_first_person(false)
	return true


func _try_ride() -> bool:
	var choice: Node3D
	var distance := INF
	for animal: Node3D in _state.wildlife_container.get_children():
		if animal.is_dead or animal.animal_type != "DEER" or not animal.can_interact(0):
			continue
		var near := _home.distance_squared_to(animal.global_position)
		if near < distance:
			choice = animal
			distance = near
		if animal.can_mount(0):
			choice = animal
			break
	if choice == null or choice.owner_faction == 0 and not choice.can_mount(0):
		return false
	_interact_near(choice)
	if _player.is_mounted():
		_ride_start = _state.get_faction_leader(0).global_position
		_ride_attempt_clock = _clock()
		_ride_input(true)
	return true


func _ride_input(pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_W
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _finish_ride() -> void:
	_ride_input(false)
	var leader: Node3D = _state.get_faction_leader(0)
	if _player.is_mounted():
		var end := leader.global_position
		var travelled := Vector2(end.x - _ride_start.x, end.z - _ride_start.z).length()
		if travelled >= 2.0:
			_record_first("first_ride")
			print("RIDE opening=%s mount_clock=%s clock=%s mount=%s metres=%.2f" % [
				_opening, _ride_attempt_clock, _clock(), _player.get_mount_name(), travelled,
			])
		_player._try_interact_or_harvest()
	_ride_start = Vector3.INF


func _visit_contact() -> void:
	var fid: int = [2, 4][_contact_index]
	var leader: Node3D = _state.get_faction_leader(fid)
	if not is_instance_valid(leader):
		OpeningProbe._place_leader(_state, _state.factions[fid]["camp_position"] + Vector3.BACK * 15.0)
		return
	_interact_near(leader)
	if _state.factions[0]["xp_milestones"].has("contact:%d" % fid):
		_measure_rivals("first_contact_f%d" % fid)
		_state.hud_controller.close_drawer()
		_contact_index += 1
		OpeningProbe._place_leader(_state, _home + Vector3.BACK * 7.0)


## Stand beside the target on the side away from any roaming feral. A feral in reach always takes Interact,
## so a player steps around one to reach a pickup; standing on a fixed side stalled seeds such as 1545921681.
func _interact_near(target: Node3D) -> void:
	var side := Vector3.BACK
	var nearest := 8.0
	for unit: Node in _state.get_faction_units(-1, true):
		var gap: Vector3 = target.global_position - (unit as Node3D).global_position
		gap.y = 0.0
		if gap.length() < nearest and gap.length() > 0.05:
			nearest = gap.length()
			side = gap.normalized()
	OpeningProbe._place_leader(_state, target.global_position + side * 1.8)
	_player._try_interact_or_harvest()
