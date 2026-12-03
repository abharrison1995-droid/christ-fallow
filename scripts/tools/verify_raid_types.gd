extends SceneTree
## Phase 2 live raids, player-facing choices and additive save v5.

const Save = preload("res://scripts/core/campaign_save.gd")
const Farming = preload("res://scripts/core/farming_rules.gd")
const Weather = preload("res://scripts/core/weather_system.gd")
const Sites = preload("res://scripts/core/raid_sites.gd")
const Placement = preload("res://scripts/core/world_placement.gd")
const PROBE := "user://raid-types-v5.json"
const LEGACY := "user://raid-types-legacy-v5.json"

var _state: Node
var _rules: Script
var _main: Node
var _checks := 0
var _failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if not _check(not scratch.is_empty() and OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/") \
			and RenderingServer.get_rendering_device() != null, "Isolated campaign data and Forward+"):
		quit(1)
		return
	_state = root.get_node("GameState")
	_rules = load("res://scripts/core/raid_parley_rules.gd")
	root.get_node("Preferences").set_value("auto_daily_report", false)
	root.get_node("Preferences").set_value("reduced_motion", true)
	await _mount()
	if not _check(_state.start_new_campaign("Enoch", "Raid Review", GameData.Lineage.CRAG_BORN), "Start a live Crown Ridges campaign"):
		quit(1)
		return
	await physics_frame
	_check(not _state.animal_raids.launch(_state) and not _state.nomadic_raids.launch(_state), "Peace Buffer blocks both new raid directors")
	_check(_state.save_game(LEGACY), "Write a v5 snapshot for compatibility")
	var legacy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LEGACY))
	legacy.erase("animal_raid")
	legacy.erase("nomadic_raid")
	_write_fixture(LEGACY, legacy)
	var forged := legacy.duplicate(true)
	forged["nomadic_raid"] = {"remaining": -1.0}
	_check(Save.unpack(forged).is_empty(), "v5 refuses a negative nomadic cooldown")
	forged["nomadic_raid"] = {"pending": [2147483000]}
	_check(Save.unpack(forged).is_empty(), "v5 refuses a pending survivor without a live identity")
	_state.bandit_grace_remaining = 0.0
	_state.colony_simulation.auto_hysteresis = false
	await _animals()
	await _nomads()
	await _parley("resource", 1)
	await _parley("villager", 2)
	await _parley("mount", 3)
	await _parley("refuse_button", 4)
	await _parley("refuse", 4)
	_verify_dynamic_factions()
	_unmount()
	await process_frame
	await _mount()
	_check(_state.load_game(LEGACY) and _state.nomadic_raids.members.is_empty() and _state.nomadic_raids.pending.is_empty() \
		and not _state.animal_raids.active and _state.animal_raids.remaining > 0.0, "Cold load of pre-Phase 2 v5 defaults the raid fields")
	_unmount()
	await process_frame
	DirAccess.remove_absolute(PROBE)
	DirAccess.remove_absolute(LEGACY)
	if _failures == 0:
		print("RAID TYPES VERIFICATION PASSED (%d checks)" % _checks)
	quit(0 if _failures == 0 else 1)


func _animals() -> void:
	var sound: Node = root.get_node("SoundManager")
	sound.reset_telemetry()
	if not _check(_state.animal_raids.launch(_state), "The seeded animal pack launches"):
		return
	var camp: Vector3 = _state.factions[0]["camp_position"]
	var pack := _pack()
	_check(pack.size() >= 3 and pack.all(func(animal: Node3D) -> bool:
		var offset := animal.global_position - camp
		var distance := Vector2(offset.x, offset.z).length()
		return distance >= 55.0 and distance <= 85.0 and not animal.has_meta("shrine_opponent")
	), "The untethered pack appears 55 to 85 metres out with normal hunt rewards")
	_check(_state.hud_controller._raid_banner.text == "Wild Beasts Attacking!" and sound.get_cue_play_count("animal_roar") == 1,
		"Animal raids show their banner and roar")
	var beast: CharacterBody3D = pack[0]
	var starting_distance: float = beast.global_position.distance_to(beast.raid_target_pos)
	for i in range(65):
		await physics_frame
	_check(beast.global_position.distance_to(beast.raid_target_pos) < starting_distance - 2.0, "A distant raider marches towards the camp")

	var base_damage: float = beast.damage
	_check(Weather.promote_rare_alpha(beast) and is_equal_approx(beast.damage, base_damage * 1.30), "Alpha promotion boosts real bite damage")
	var target: Vector3 = beast.raid_target_pos
	var festivals: Script = load("res://scripts/core/festival_system.gd")
	var threat: Node = festivals.nearby_hostile(_state, beast.global_position, 6.0)
	_check(threat != null and threat.get("is_raiding") == true, "The festival defense scan sees the raiding pack")
	_check(_state.save_game(PROBE), "Save a live animal pack")
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PROBE))
	for snap: Dictionary in raw["wildlife"]:
		if snap.get("is_raiding") == true:
			snap["raid_target_pos"] = ["invalid", 0, 0]
			break
	_check(Save.unpack(raw).is_empty(), "v5 refuses a malformed beast raid target")
	_check(_state.load_game(PROBE), "Active animal and alpha flags pass the v5 warm load")
	pack = _pack()
	if not _check(pack.size() >= 3 and _state.animal_raids.active and pack[0].raid_target_pos == target and pack[0].is_rare_alpha,
			"Warm load restores the pack, target and alpha"):
		return
	beast = pack[0]
	_check(is_equal_approx(beast.damage, base_damage * 1.30), "Restored alpha applies its damage bonus once")
	var point: Vector3 = beast.global_position
	for animal: Node3D in pack:
		animal.set_physics_process(false)
	var fc: Node = _state.faction_controllers[0]
	var pen: Node3D = fc.spawn_building("ANIMAL_PEN", _ground(point + Vector3(4, 0, 0)), 0.0, true)
	var pen_hp: float = pen.hp
	var near_pen := pen.global_position + Vector3.BACK * 2.2
	_place_animal(beast, near_pen)
	beast._prey_scan_cd = 0.0
	beast._attack_cd = 0.0
	beast.set_physics_process(true)
	for i in range(85):
		await physics_frame
		if pen.hp < pen_hp:
			break
	_check(pen.hp < pen_hp, "A raiding beast attacks a nearby pen when no colonists are in reach")
	var villager: Node3D = fc.spawn_colonist(_ground(beast.global_position + Vector3.FORWARD), GameData.Lineage.CRAG_BORN,
		GameData.Gender.FEMALE, GameData.Role.FORAGER, false, false, false, "Raid witness")
	villager.set_physics_process(false)
	var health: float = villager.hp
	for i in range(100):
		await physics_frame
		if villager.hp < health:
			break
	_check(villager.hp < health, "The beast switches to a villager in bite range")
	beast.set_physics_process(false)
	var gains := _loot()
	var yields: Dictionary = GameData.WILDLIFE_DATA[beast.animal_type]["yield"]
	beast.take_damage(100000.0, _state.get_faction_leader(0), 0)
	var after := _loot()
	for key: String in ["food", "hide", "bone"]:
		var actual := float(after[key]) - float(gains[key])
		_check(is_equal_approx(actual, float(yields.get(key, 0.0)) * 1.35), "The alpha awards full %s and its 35%% trophy bonus" % key)
	for animal: Node in pack.slice(1):
		animal.take_damage(100000.0, _state.get_faction_leader(0), 0)
	_check(not _state.animal_raids.active and _pack().is_empty(), "Defeating the last beast closes the raid and clears its loot ledger")
	pen.get_parent().remove_child(pen)
	pen.queue_free()


func _nomads() -> void:
	if not _check(_state.nomadic_raids.launch(_state), "An independent nomadic warband launches"):
		return
	var fid := GameData.NOMADIC_FACTION_ID
	var raiders: Array = _state.get_faction_units(fid)
	_check(raiders.size() >= 3 and not _state.factions.has(fid) and _state.is_hostile(0, fid) \
		and _state.hud_controller._raid_banner.text == "Nomadic Raiders!", "Nomads use their own hostility rules and alert")
	var leader: Node3D = _state.get_faction_leader(0)
	var raider: CharacterBody3D = raiders[0]
	_place_unit(raider, leader.global_position + Vector3(0, 0, 2.2))
	raider.equip_loadout("STONE_SPEAR")
	_check(_state.raid_parley_cutscene == null and raider._find_nearest_enemy_unit(8.0) != null, "A nomad acquires a player target on sight without parley")
	_check(raider.base_hp_stat <= 86.0 and raider.melee_rank == 0, "Raiders start with reduced health and no melee rank")

	var fc: Node = _state.faction_controllers[0]
	var camp: Vector3 = _state.factions[0]["camp_position"]
	for i in range(4):
		fc.spawn_building("SLEEPING_HUT", _ground(camp + Vector3(8 + i * 5, 0, 8)), 0.0, true)
	for unit: Node in raiders:
		unit.take_damage(100000.0, leader, 0)
	_state.nomadic_raids.tick(_state, 0.0)
	var hud: Node = _state.hud_controller
	var overlays: Node = hud._overlays
	if not _check(_state.is_paused and _state.nomadic_raids.pending.size() == raiders.size() \
			and overlays._recruit_panel.visible and overlays._recruit_panel.title_label.text == "Recruit Nomadic Survivors",
			"Defeating the warband pauses and opens the survivor picker"):
		return
	var chosen: int = _state.nomadic_raids.pending[0]
	var declined: int = _state.nomadic_raids.pending[1]
	_check(_state.save_game(PROBE) and _state.load_game(PROBE) and overlays._recruit_panel.visible \
		and _state.is_paused, "Warm load reopens the pending nomadic picker")
	var pick: Button = overlays._recruit_checks.get(chosen)
	if not _check(pick != null and not pick.disabled, "Free beds enable survivor selection"):
		return
	pick.button_pressed = true
	overlays._recruit_confirm.pressed.emit()
	var recruit := _unit(chosen)
	var wanderer := _unit(declined)
	_check(recruit != null and recruit.faction_id == 0 and not recruit.is_wounded and is_equal_approx(recruit.hp, recruit.max_hp),
		"The chosen survivor heals and joins the tribe")
	_check(wanderer != null and wanderer.faction_id == -1 and wanderer.feral_state == "roaming" and wanderer.travel_target != Vector3.ZERO \
		and not _state.is_paused and not overlays._recruit_panel.visible, "Declined survivors leave peacefully and the campaign resumes")


func _parley(choice: String, fid: int) -> void:
	var camp: Vector3 = _state.factions[0]["camp_position"]
	var points := Sites.approach(_state, camp, Placement.seeded_rng(fid, "parley test"), 22.0, 27.0)
	if not _check(not points.is_empty(), "Walkable arrival for %s" % choice):
		return
	var actor: Node3D = _state.faction_controllers[fid].spawn_colonist(points[0], GameData.Lineage.CRAG_BORN,
		GameData.Gender.MALE, GameData.Role.WARRIOR, false, false, false, "Parley envoy")
	var id: int = _state.travelling_groups.launch_group(_state, "raid", fid, [actor], points[0], camp, 0)
	var group: Dictionary = _state.travelling_groups.groups[id]
	_state.set_diplomatic_state(0, fid, GameData.DiplomaticState.AT_WAR)
	var unit: Node
	var partner: Node
	var mount: Node3D
	var mount_id := 0
	if choice == "villager":
		var fc: Node = _state.faction_controllers[0]
		unit = fc.spawn_colonist(_ground(camp + Vector3(5, 0, 6)), GameData.Lineage.CRAG_BORN, 0, GameData.Role.FORAGER, false, false, false, "Tribute witness")
		partner = fc.spawn_colonist(_ground(camp + Vector3(6, 0, 6)), GameData.Lineage.CRAG_BORN, 1, GameData.Role.FORAGER, false, false, false, "Household witness")
		unit.partner_id = partner.unit_id
		partner.partner_id = unit.unit_id
		unit.bed_slot_index = 1
		unit.home_hut_pos = camp
		unit.household_id = 401
		_state.activity_registry.reserve(unit.unit_id, "festival", actor, 20.0, 4)
	elif choice == "mount":
		var player: Node = _state.player_controller
		mount = _state.world_node._spawn_animal("DEER", _ground(camp + Vector3(7, 0, 5)))
		mount.domesticate(0, camp)
		mount.training_feeds = Farming.MOUNT_TRAINING
		mount_id = mount.livestock_id
		player._mount_livestock(mount, true)

	var demand: Dictionary = _rules.offer(_state, group)
	var key: String = demand["resource"]
	var amount: int = demand["amount"]
	var resources: Dictionary = _state.factions[0]["resources"]
	resources[key] = 1000.0 if choice == "resource" else 0.0
	var before: float = float(_state.factions[fid]["resources"][key])
	var hud: Node = _state.hud_controller
	var camera := root.get_camera_3d()
	_state.travelling_groups.step(_state, 0.0)
	var parley: Node = _state.raid_parley_cutscene
	if not _check(is_instance_valid(parley) and _state.is_paused and paused and not hud.visible \
			and group.get("parley_pending") == true and group.get("raiding_engaged") != true and root.get_camera_3d() != camera,
			"An arrived established raid pauses for the %s choice" % choice):
		return
	_check(not _state.save_game(PROBE), "Active parley refuses save")
	var framing := root.get_camera_3d().global_transform
	await process_frame
	_check(root.get_camera_3d().global_transform.is_equal_approx(framing), "Reduced Motion holds the speech camera steady")

	match choice:
		"resource":
			parley._buttons["resource"].pressed.emit()
			parley.choose("resource")
			_check(is_equal_approx(float(resources[key]), 1000.0 - amount) and is_equal_approx(float(_state.factions[fid]["resources"][key]), before + amount),
				"Pay transfers the one resource exactly once")
		"villager", "mount":
			_check(parley._buttons["resource"].disabled and not parley._error.text.is_empty(), "The fee button explains its shortfall")
			parley._buttons[choice].pressed.emit()
			var items: Array = parley._picker_items
			var index := items.find(unit if choice == "villager" else mount)
			if not _check(parley._picker.visible and index >= 0, "The inline %s picker includes the eligible subject" % choice):
				parley.choose("refuse")
				return
			parley._choices.select(index)
			parley._buttons["confirm"].pressed.emit()
		"refuse_button":
			parley._buttons["refuse"].pressed.emit()
		"refuse":
			var event := InputEventKey.new()
			event.keycode = KEY_ESCAPE
			event.pressed = true
			root.push_input(event, true)

	_check(_state.raid_parley_cutscene == null and not _state.is_paused and not paused and hud.visible and root.get_camera_3d() == camera,
		"Resolving %s restores the camera, HUD and pause state" % choice)
	if choice in ["refuse", "refuse_button"]:
		_check(group.get("parley_done") == true and group.get("raiding_engaged") == true and actor.is_raiding and _state.is_hostile(0, fid),
			"%s refuses the offer and immediately engages the warband" % ("Escape" if choice == "refuse" else "Refuse & Fight"))
		actor.get_parent().remove_child(actor)
		actor.queue_free()
		_state.travelling_groups._finish(_state, group)
		return
	_check(group.get("parley_done") == true and group["leg"] == "back" and _state.has_truce(0, fid) \
		and _state.world_history.entries[-1]["kind"] == "parley", "Payment turns the raid back under a Chronicle-recorded truce")
	if choice == "villager":
		_check(unit.faction_id == fid and unit.travel_group_id == id and unit.unit_id in group["live_ids"] \
			and unit.partner_id < 0 and partner.partner_id < 0 and unit.bed_slot_index < 0 \
			and _state.activity_registry.unit_slot(unit.unit_id) < 0, "Villager transfer clears bed, lease and reciprocal partner links")
	elif choice == "mount":
		var cargo: Dictionary = group.get("tribute_mount", {})
		_check(not _state.player_controller.is_mounted() and cargo.get("livestock_id") == mount_id \
			and cargo.get("owner_faction") == fid and not cargo.has("pen_position"), "Handing over the ridden mount safely dismounts the Chieftain and stows the animal")
		var ledger: Dictionary = _state.travelling_groups.build_ledger(_state)
		_check(ledger["mounts"].get(mount_id) == "tribute:%d" % id and ledger["dupes"].is_empty(), "The conservation ledger counts one mount in transit")
		if not _check(_state.save_game(PROBE) and _state.load_game(PROBE), "Paid parley and returning mount survive a v5 warm load"):
			return
		_unmount()
		await process_frame
		await _mount()
		if not _check(_state.load_game(PROBE), "Cold load restores the returning raid and its mount cargo"):
			return
		group = _state.travelling_groups.groups[id]
		_state.colony_simulation.capture(_state, fid)
		_check(_state.colony_simulation.is_simplified(fid), "The returning raid delivers to a simplified rival")
		_state.travelling_groups._arrive(_state, group)
		var received := false
		for animal: Node in _state.wildlife_container.get_children():
			if animal.livestock_id == mount_id:
				received = animal.owner_faction == fid and animal.rider_unit_id == 0
		_check(received and group.get("finished") == true and not group.has("tribute_mount"), "The tribute mount arrives home once as rival livestock")


func _verify_dynamic_factions() -> void:
	var unit: Node = _state.get_faction_leader(0)
	var snap: Dictionary = unit.serialize()
	snap.merge({"faction_id": -3, "original_faction_id": 7, "downed_by_faction": 8, "is_wounded": true, "is_leader": false}, true)
	_check(Save._unpack_unit(snap.duplicate(true), {7: {}, 8: {}}) and not Save._unpack_unit(snap, {7: {}}),
		"v5 accepts known emergent-faction wound identities and rejects unknown ones")
	var home_flags := {}
	for id: int in _state.factions:
		home_flags[id] = _state.factions[id]["is_founded"]
		_state.factions[id]["is_founded"] = id == 1
	var emergent: Dictionary = (_state.factions[1] as Dictionary).duplicate(true)
	emergent["id"] = 7
	_state.factions[7] = emergent
	var rivals: Script = load("res://scripts/core/rival_colony_rules.gd")
	_check(rivals.pick_ai_target(_state, 1, GameData.AIPersonality.WARLORD) == 7, "Rival target selection includes an emergent tribe")
	_state.factions.erase(7)
	for id: int in home_flags:
		_state.factions[id]["is_founded"] = home_flags[id]


func _mount() -> void:
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await process_frame


func _unmount() -> void:
	_state.end_campaign()
	root.remove_child(_main)
	_main.queue_free()


func _pack() -> Array[CharacterBody3D]:
	var pack: Array[CharacterBody3D] = []
	for animal: CharacterBody3D in _state.wildlife_container.get_children():
		if animal.is_raiding and not animal.is_dead:
			pack.append(animal)
	return pack


func _loot() -> Dictionary:
	return (_state.factions[0]["resources"] as Dictionary).duplicate()


func _unit(uid: int) -> Node:
	for unit: Node in _state.units_container.get_children():
		if unit.unit_id == uid:
			return unit
	return null


func _ground(point: Vector3) -> Vector3:
	return _state.ground_for_overhaul(point)


func _place_unit(unit: Node3D, point: Vector3) -> void:
	unit.global_position = _ground(point)
	_state.spatial_index.update_unit(unit)


func _place_animal(animal: Node3D, point: Vector3) -> void:
	animal.global_position = _ground(point)
	_state.spatial_index.update_wildlife(animal)


func _write_fixture(path: String, data: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()


func _check(ok: bool, caption: String) -> bool:
	_checks += 1
	if ok:
		print("PASS ", caption)
	else:
		_failures += 1
		push_error("FAIL " + caption)
	return ok
