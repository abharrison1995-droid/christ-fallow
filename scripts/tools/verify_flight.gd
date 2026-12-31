extends SceneTree
## O11 Sky Roost and chieftain flight through live input, AI, succession and v5.
## --timed flies a straight course and reads the frame times instead.

const Farming = preload("res://scripts/core/farming_rules.gd")
const PROBE := "user://flight-v5.json"
const STEP := 1.0 / 30.0
const TAKEOFF := 1
const CRUISE := 2
const LANDING := 3

## Loaded at run time, because they compile against the GameState autoload.
var _flight: Script
var _riding: Script
var _perks: Script
var _state: Node
var _main: Node
var _hud: Control
var _colony: Node
var _player: Node
var _failures := 0
var _checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if not _check(not scratch.is_empty() and OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/")
			and RenderingServer.get_rendering_device() != null, "Isolated campaign data and Forward+"):
		quit(1)
		return
	_state = root.get_node("GameState")
	_flight = load("res://scripts/entities/flight_controller.gd")
	_riding = load("res://scripts/entities/ground_riding.gd")
	_perks = load("res://scripts/core/perk_system.gd")
	root.get_node("Preferences").set_value("ui_scale", 1.1 if "--large-ui" in OS.get_cmdline_user_args() else 0.9)
	seed(1108)
	_mount_scene()
	await process_frame
	_state.start_new_campaign("Enoch", "Flyers", GameData.Lineage.CRAG_BORN)
	_bind()
	# New campaigns start unarmed. Equip the hand gear used in the air/ground visibility probe.
	_leader().equip_loadout("GREAT_SPEAR", "NONE", {"equipped_offhand_id": "HIDE_BUCKLER"})
	_state.factions[0]["level"] = 14
	for i in range(10):
		await physics_frame
	var field := _open_field(_leader().global_position)
	if _check(field != Vector3.INF, "An open field for takeoff"):
		if "--timed" in OS.get_cmdline_user_args():
			await _verify_frames(field)
		else:
			await _verify_roost(field)
			await _verify_takeoff(field)
			await _verify_band(field)
			_verify_endurance(field)
			await _verify_landings(field)
			await _verify_forced_landings(field)
			await _verify_sight_and_limits(field)
			await _verify_interception(field)
			await _verify_travel_and_panels(field)
			await _verify_riders(field)
			await _verify_succession(field)
			await _verify_reload(field)
	_unmount_scene()
	await process_frame
	DirAccess.remove_absolute(PROBE)
	if _failures == 0:
		print("FLIGHT VERIFICATION PASSED (%d checks)" % _checks)
	quit(0 if _failures == 0 else 1)


func _mount_scene() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)


func _unmount_scene() -> void:
	_state.end_campaign()
	root.remove_child(_main)
	_main.queue_free()


func _bind() -> void:
	_colony = _state.faction_controllers[0]
	_player = _state.player_controller
	_hud = _state.hud_controller


func _leader() -> CharacterBody3D:
	return _state.get_faction_leader(0)


func _verify_roost(field: Vector3) -> void:
	_state.factions[0]["level"] = 12
	_check(_perks.get_building_lock_reason(_state.factions[0], "SKY_ROOST") == "Requires Tribal Level 13", "The Sky Roost needs Level 13")
	_state.factions[0]["level"] = 13
	_check(_perks.is_building_unlocked(_state.factions[0], "SKY_ROOST"), "The Sky Roost unlocks at Level 13")
	var data: Dictionary = GameData.BUILDINGS["SKY_ROOST"]
	_check(_same_cost(data["costs"], {"wood": 48, "stone": 30, "bone": 12, "heartwood": 4}),
		"The Sky Roost costs 48 Wood, 30 Stone, 12 Bone and 4 Heartwood")
	_check(float(data["radius"]) == 3.4 and float(data["max_hp"]) == 520.0 and float(data["build_time"]) == 14.0, "The Sky Roost has 520 HP, a 3.4 m radius and a 14 s build")
	var leader := _leader()
	_teleport(leader, field)
	var bird: CharacterBody3D = _state.world_node._spawn_animal("TERATORN", field + Vector3(2.5, 0, 0))
	await physics_frame
	_check(bird._nests_in_wild and bird.get_node_or_null("Nest") != null, "A wild teratorn sits on its nest")
	_state.factions[0]["resources"]["food"] = 500.0
	_check(not bird.attempt_tame(leader) and bird.owner_faction < 0, "Taming needs a Sky Roost")
	var site := field + Vector3(26, 0, 0)
	var roost: Node3D = _colony.spawn_building("SKY_ROOST", _state.ground_for_overhaul(site), 0.0, true)
	var pen: Node3D = _colony.spawn_building("ANIMAL_PEN", _state.ground_for_overhaul(field + Vector3(-26, 0, 0)), 0.0, true)
	var nav: RefCounted = _state.get_overhaul_navigation()
	_check(nav.is_cell_blocked(nav.world_to_cell(roost.global_position)), "The Sky Roost is solid")
	var refused := false
	seed(_losing_seed())
	for i in range(80):
		bird._tame_cooldown = 0.0
		if bird.attempt_tame(leader):
			break
		refused = refused or (not bird.is_aggro and bird._flee_timer <= 0.0)
	_check(bird.owner_faction == 0 and bird._pen == roost, "A nesting bird is tamed for the Roost and not the pen")
	_check(refused and not bird.is_aggro, "A failed taming neither scares nor angers the bird")
	_check(bird.get_node_or_null("Nest") == null, "The tamed bird leaves its nest")
	_check(roost.get_herd() == [bird] and pen.get_herd().is_empty(), "The Roost houses the bird")
	var highest := 0.0
	var airborne := false
	for i in range(1500):
		await physics_frame
		airborne = airborne or bird.flight.airborne()
		highest = maxf(highest, _flight.height(bird.global_position))
		if airborne and not bird.flight.airborne():
			break
	_check(airborne and highest > 10.0, "The riderless bird flies to its Roost (%.1f m high)" % highest)
	_check(not bird.flight.airborne() and _flat(bird.global_position - roost.global_position) <= Farming.ROOST_RADIUS,
		"The bird lands beside its Roost (%.1f m)" % _flat(bird.global_position - roost.global_position))
	bird.training_feeds = 0
	roost._feed_and_breed()
	roost._feed_and_breed()
	_check(bird.training_feeds >= Farming.MOUNT_TRAINING, "Two Roost feedings train the bird")
	var other := _perched("TERATORN", roost, Vector3(0, 0, 6.6))
	var herd: int = roost.get_herd().size()
	for i in range(12):
		roost._feed_and_breed()
	_check(roost.get_herd().size() == herd, "Flyers do not breed at the Roost")
	_perched("AZHDARCHID", roost, Vector3(0, 0, -6.6))
	_perched("TERATORN", roost, Vector3(-6.6, 0, 0))
	var extra: CharacterBody3D = _state.world_node._spawn_animal("TERATORN", leader.global_position + Vector3(2.0, 0, 0))
	var full := true
	for i in range(30):
		extra._tame_cooldown = 0.0
		full = not extra.attempt_tame(leader) and full
	_check(full and extra.owner_faction < 0, "A fifth flyer finds no perch")
	extra.queue_free()
	other.queue_free()
	_state.factions[0]["level"] = 14
	await physics_frame


## A seed whose first roll fails a 45% taming.
func _losing_seed() -> int:
	for value in range(1, 200):
		seed(value)
		if randf() > 0.6:
			return value
	return 1


func _hud_tick() -> void:
	for i in range(30):
		await process_frame


func _same_cost(a: Dictionary, b: Dictionary) -> bool:
	if a.size() != b.size():
		return false
	for key: String in b:
		if not is_equal_approx(float(a.get(key, -1.0)), float(b[key])):
			return false
	return true


func _verify_takeoff(field: Vector3) -> void:
	var leader := _leader()
	var animal := _chieftain_flyer("TERATORN", field)
	await _hud_tick()
	_check(_hud._javelin_label.text == "[Space] Take off" and "[E] Dismount" in _hud._blessing_label.text, "The dock offers takeoff and dismount on the ground")
	_check(_flight.takeoff_refusal(animal) == "", "Open dry ground allows takeoff")
	animal.hp = animal.max_hp * 0.2
	_check(_flight.takeoff_refusal(animal) == "Too hurt to fly", "A badly hurt bird refuses takeoff")
	animal.hp = animal.max_hp
	animal.flight_stamina = 0.0
	_check(_flight.takeoff_refusal(animal) == "Too tired to fly", "A spent bird refuses takeoff")
	animal.flight_stamina = 1.0
	var hut: Node3D = _colony.spawn_building("SLEEPING_HUT", field + Vector3(4.8, 0, 0), 0.0, true)
	_key(KEY_SPACE)
	await _hud_tick()
	_check(not leader.airborne and _hud._javelin_label.text == "Too close to a building", "Space near a building keeps the bird down and the dock names the reason")
	hut.queue_free()
	for i in range(3):
		await physics_frame
	var wet := _find_ground(func(p: Vector3) -> bool: return (_state.get_overhaul_navigation().contact_flags(p) & 16) != 0)
	_check(wet != Vector3.INF and _flight.ground_problem(wet, 1.5) == "wet", "Shallow water refuses takeoff and landing")
	var steep := _find_ground(func(p: Vector3) -> bool: return _flight.ground_problem(p, 1.5) == "steep")
	_check(steep != Vector3.INF, "Ground over 12° refuses takeoff and landing")
	if steep != Vector3.INF:
		animal.global_position = steep
		_check(_flight.takeoff_refusal(animal) == "Too steep to take off", "The refusal names the slope")
		animal.global_position = leader.global_position
	_key(KEY_E)
	for i in range(3):
		await physics_frame
	_check(not leader._mounted, "E dismounts from a landed flyer")
	_verify_flyer_saddle(animal, "after dismount")
	_player._mount_livestock(animal, true)
	for i in range(3):
		await physics_frame
	var sound: Node = root.get_node("SoundManager")
	sound.reset_telemetry()
	var skeleton: Skeleton3D = leader._skinned_trial._skeleton
	var weapon := skeleton.get_node_or_null("Weapon") as Node3D
	var offhand := skeleton.get_node_or_null("Offhand") as Node3D
	_key(KEY_SPACE)
	_check(leader.airborne and animal.flight_state == "airborne" and animal.flight.phase == TAKEOFF, "Space takes off")
	_check(weapon != null and offhand != null and not weapon.visible and not offhand.visible,
		"Takeoff stows the third-person weapon and offhand")
	_check(sound.get_cue_play_count("mount_takeoff") == 1, "Takeoff plays its positional cue")
	var start: Vector3 = leader.global_position
	for i in range(30):
		await physics_frame
	_verify_flyer_saddle(animal, "during powered takeoff")
	var rise: float = leader.global_position.y - start.y
	_check(rise > 1.0 and rise < 2.2, "The teratorn climbs at 3.5 m/s (%.2f m in half a second)" % rise)
	_check(leader.global_position.distance_to(animal.global_position) < 0.5, "The bird carries its rider")
	_check(sound.get_cue_play_count("mount_wing_flap") > 0, "Powered flight plays a wingbeat cue")
	for i in range(300):
		await physics_frame
		if animal.flight.phase == CRUISE:
			break
	_check(animal.flight.phase == CRUISE and _height() >= 11.9, "Takeoff ends at the 12 m floor (%.1f m)" % _height())
	await _hud_tick()
	_check(_hud._javelin_label.text in ["[E] Land", "Too steep to land", "No clear ground to land", "Too wet to land"] and "[Space] Climb" in _hud._blessing_label.text, "The dock shows the flight controls")
	_check(_hud._flight_row.visible and "% Flight  ·  " in _hud._flight_label.text, "The dock shows stamina and height")
	# Space and Shift climb and descend.
	var low := _height()
	_hold(KEY_SPACE, true)
	for i in range(120):
		await physics_frame
	_hold(KEY_SPACE, false)
	await physics_frame
	_check(_height() > low + 5.0, "Holding Space climbs")
	low = _height()
	_hold(KEY_SHIFT, true)
	for i in range(60):
		await physics_frame
	_hold(KEY_SHIFT, false)
	await physics_frame
	_check(_height() < low - 2.0, "Holding Shift descends")
	_player.cam_yaw = 90.0
	_hold(KEY_W, true)
	var before: float = animal.flight.heading
	for i in range(15):
		await physics_frame
	var turned := absf(angle_difference(before, animal.flight.heading))
	for i in range(200):
		await physics_frame
	_hold(KEY_W, false)
	var facing := absf(angle_difference(deg_to_rad(90.0), animal.flight.heading))
	_check(turned <= deg_to_rad(80.0) * 16.0 / 60.0 + 0.01 and facing < 0.05, "The bird turns to the camera heading at no more than 80°/s")
	_check(animal.flight.speed > 13.5 and animal.flight.speed <= 14.01, "Cruise is 14 m/s (%.2f)" % animal.flight.speed)
	for i in range(120):
		await physics_frame
	_check(absf(animal.flight.speed - 8.0) < 0.1, "Releasing the keys glides at 8 m/s (%.2f)" % animal.flight.speed)
	await _verify_flight_wind()
	_clear_mount()
	await physics_frame


func _verify_flight_wind() -> void:
	var world: Node = _state.world_node
	var particles := world.get_node_or_null("FlightWindParticles") as GPUParticles3D
	if not _check(particles != null and particles.emitting, "Flying emits camera-following wind particles"):
		return
	var sound: Node = root.get_node("SoundManager")
	var wind: AudioStreamPlayer = sound._flight_wind_player
	_check(wind.playing and particles.global_position.distance_to(_player.camera.global_position) < 6.0,
		"Live flight starts the wind loop and keeps the streaks near the camera")
	var prefs: Node = root.get_node("Preferences")
	var original: bool = prefs.get_value("reduced_motion")
	_player.set_physics_process(false)
	prefs.set_value("reduced_motion", false)
	await process_frame
	await process_frame
	var density := particles.amount_ratio
	var material: ParticleProcessMaterial = particles.process_material
	var speed := material.initial_velocity_max
	prefs.set_value("reduced_motion", true)
	await process_frame
	await process_frame
	_check(is_equal_approx(particles.amount_ratio, density * 0.5) and is_equal_approx(material.initial_velocity_max, speed * 0.5),
		"Reduced Motion halves streak density and speed")
	prefs.set_value("reduced_motion", original)
	_state.set_manual_pause(true)
	for i in range(70):
		await process_frame
	_check(not particles.emitting and not wind.playing, "Pausing flight stops streak emission and fades out the loop")
	_state.set_manual_pause(false)
	_player.set_physics_process(true)


## Fly a course straight at the steepest ridge on the map.
func _verify_band(field: Vector3) -> void:
	var course := _steepest_course()
	_player.set_physics_process(false)
	for species: String in ["TERATORN", "AZHDARCHID"]:
		var animal := _chieftain_flyer(species, field)
		_aloft(animal, course[0], 14.0)
		animal.flight.heading = atan2(-course[1].x, -course[1].z)
		var low := INF
		var high := 0.0
		var rise: float = -_leader().global_position.y
		for i in range(900):
			animal.flight_stamina = 1.0
			animal.flight.step(animal, _leader(), course[1], 0.0, STEP)
			low = minf(low, _height())
			high = maxf(high, _height())
		rise += _leader().global_position.y
		_check(low >= 11.95, "%s keeps 12 m over a steep ridge (lowest %.2f m, rose %.0f m)" % [species, low, rise])
		_aloft(animal, field, 20.0)
		for i in range(900):
			animal.flight_stamina = 1.0
			animal.flight.step(animal, _leader(), Vector3.ZERO, 1.0, STEP)
		_check(_height() <= 50.6 and _height() > 44.0, "%s stops climbing at 50 m (%.2f m)" % [species, _height()])
		for i in range(600):
			animal.flight_stamina = 1.0
			animal.flight.step(animal, _leader(), course[1] * -1.0, -1.0, STEP)
			low = minf(low, _height())
		_check(low >= 11.95, "%s cannot descend below 12 m (%.2f m)" % [species, low])
		# A flat field, for the climb and descent rates.
		_aloft(animal, field, 20.0)
		animal.flight.step(animal, _leader(), Vector3.ZERO, 1.0, STEP)
		_check(is_equal_approx(animal.flight.climb, float(Farming.FLIGHT[species]["climb_speed"])), "%s climbs at its own rate" % species)
		animal.flight.step(animal, _leader(), Vector3.ZERO, -1.0, STEP)
		_check(is_equal_approx(animal.flight.climb, -6.0), "%s descends at 6 m/s" % species)
		_clear_mount()
		await physics_frame
	_player.set_physics_process(true)


func _verify_endurance(field: Vector3) -> void:
	_player.set_physics_process(false)
	var rows := [["TERATORN", true, 360.0, 0.5], ["AZHDARCHID", true, 480.0, 0.25], ["TERATORN", false, 240.0, 0.5]]
	for row: Array in rows:
		var species: String = row[0]
		var rider: CharacterBody3D
		var animal: CharacterBody3D
		if row[1]:
			animal = _chieftain_flyer(species, field)
			rider = _leader()
		else:
			rider = _scout(field)
			animal = rider._bonded_mount
		_aloft(animal, field, 30.0, rider)
		var level := _drain(animal, rider, Vector3.FORWARD, 0.0)
		var glide := _drain(animal, rider, Vector3.ZERO, 0.0)
		_aloft(animal, field, 14.0, rider)
		var climb := _drain(animal, rider, Vector3.FORWARD, 1.0)
		var who := "chieftain" if row[1] else "scout"
		_check(absf(1.0 / level - float(row[2])) < 1.0, "A %s cruises for %d s on the %s (%.1f)" % [who, row[2], species, 1.0 / level])
		_check(absf(glide / level - float(row[3])) < 0.01, "%s glide drain is ×%.2f (%.3f)" % [species, row[3], glide / level])
		_check(absf(climb / level - 1.5) < 0.01, "%s climb drain is ×1.5 (%.3f)" % [species, climb / level])
		animal.flight.settle(animal, rider, _state.ground_for_overhaul(field))
		animal.flight_stamina = 0.2
		_flight.rest(animal, rider, 1.0)
		_check(absf((animal.flight_stamina - 0.2) / level - 2.0) < 0.01, "%s recovers at twice the cruise drain on the ground" % species)
		if row[1]:
			_clear_mount()
		else:
			_discard(rider)
	_player.set_physics_process(true)


## Stamina per second, averaged over level flight or a held climb.
func _drain(animal: CharacterBody3D, rider: CharacterBody3D, wanted: Vector3, lift: float) -> float:
	var used := 0.0
	var seconds := 0.0
	for i in range(240):
		animal.flight_stamina = 1.0
		animal.flight.step(animal, rider, wanted, lift, STEP)
		var climbing: bool = animal.flight.climb > 0.5
		if climbing == (lift > 0.0) and i > 60:
			used += 1.0 - animal.flight_stamina
			seconds += STEP
	return used / maxf(seconds, STEP)


func _verify_landings(field: Vector3) -> void:
	var leader := _leader()
	var animal := _chieftain_flyer("TERATORN", field)
	_player.set_physics_process(false)
	_aloft(animal, field, 25.0)
	var camp: Variant = _state.factions[0]["camp_position"]
	_check(_flight.landing_refusal(animal, leader.global_position, leader) == "", "Open ground allows landing")
	var rival: Vector3 = _state.factions[1]["camp_position"]
	_state.set_diplomatic_state(0, 1, GameData.DiplomaticState.NEUTRAL)
	var open_spot := _landable(rival, animal)
	_check(open_spot != Vector3.INF, "Clear ground near a rival camp")
	if open_spot != Vector3.INF:
		_state.set_diplomatic_state(0, 1, GameData.DiplomaticState.AT_WAR)
		_check(_flight.landing_refusal(animal, open_spot, null) == "Too close to a hostile camp", "A hostile camp refuses a landing within 80 m")
		_check(_flight.in_hostile_camp(rival + Vector3(79, 0, 0), 0) and not _flight.in_hostile_camp(rival + Vector3(81, 0, 0), 0), "The camp radius is 80 m")
		_state.set_diplomatic_state(0, 1, GameData.DiplomaticState.NEUTRAL)
		_check(_flight.landing_refusal(animal, open_spot, null) == "", "A neutral camp allows a landing")
	_check(camp is Vector3 and not _flight.in_hostile_camp(camp, 0), "The home camp is never hostile")
	_aloft(animal, field, 25.0)
	_player.set_physics_process(true)
	animal.flight.speed = 8.0
	_key(KEY_E)
	_check(animal.flight.phase == LANDING, "E starts a landing")
	for i in range(22):
		await process_frame
	_check("Landing" in _hud._javelin_label.text, "The dock shows the landing")
	_hold(KEY_SPACE, true)
	for i in range(4):
		await physics_frame
	_hold(KEY_SPACE, false)
	_check(animal.flight.phase != LANDING, "Space climbs away from a landing")
	for i in range(60):
		await physics_frame
	var seen := ""
	for i in range(1800):
		if animal.flight.phase == CRUISE and _flight.landing_refusal(animal, leader.global_position, leader).is_empty():
			_key(KEY_E)
		await physics_frame
		seen = _player.get_flight_status().get("refusal", "")
		if not leader.airborne:
			break
	_check(not leader.airborne and leader._mounted and animal.flight_state == "grounded", "The landing ends on the ground in the saddle %s" % seen)
	_check(absf(_height()) < 0.4 and _flight.ground_problem(leader.global_position, 1.0) == "", "Touchdown is on dry level ground")
	var skeleton: Skeleton3D = leader._skinned_trial._skeleton
	var weapon := skeleton.get_node_or_null("Weapon") as Node3D
	var offhand := skeleton.get_node_or_null("Offhand") as Node3D
	var sound: Node = root.get_node("SoundManager")
	_check(weapon != null and offhand != null and weapon.visible and offhand.visible,
		"Touchdown restores the third-person hand gear")
	_check(sound.get_cue_play_count("mount_land") > 0, "Touchdown plays its positional cue")
	for i in range(70):
		await process_frame
	var wind: AudioStreamPlayer = sound._flight_wind_player
	_check(not wind.playing, "Touchdown fades out the flight wind loop")
	_clear_mount()
	await physics_frame


func _verify_forced_landings(field: Vector3) -> void:
	var leader := _leader()
	for species: String in ["TERATORN", "AZHDARCHID"]:
		var animal := _chieftain_flyer(species, field)
		_aloft(animal, field, 30.0)
		_player.set_physics_process(false)
		animal.flight_stamina = 0.2
		await _hud_tick()
		_check(_hud._flight_banner.visible and "Low flight stamina" in _hud._flight_banner_label.text and _hud._flight_label.text.begins_with("▲"),
			"%s warns at 25%% stamina" % species)
		animal.flight_stamina = 0.0
		animal.flight.step(animal, leader, Vector3.ZERO, 0.0, STEP)
		await _hud_tick()
		_check(animal.flight.cause == "Out of stamina" and "Forced landing  ·  Out of stamina" in _hud._flight_banner_label.text and _hud._javelin_label.text == "Forced landing",
			"%s at zero stamina starts a forced landing and the banner names the cause" % species)
		var fell := _glide_down(animal, leader)
		_check(fell[0] and absf(fell[1] - 6.0) < 0.7, "%s comes down at about 6 m/s (%.2f)" % [species, fell[1]])
		_check(_dry(leader.global_position), "%s lands on dry walkable ground" % species)
		animal.flight_stamina = 1.0
		_aloft(animal, field, 30.0)
		animal.hp = animal.max_hp * 0.24
		animal.flight.step(animal, leader, Vector3.ZERO, 0.0, STEP)
		_check(animal.flight.cause == "Mount badly hurt", "%s below 25%% HP starts a forced landing" % species)
		_glide_down(animal, leader)
		_clear_mount()
		_player.set_physics_process(true)
		await physics_frame
	# Over the lake the glide goes on until there is land in range.
	var bird := _chieftain_flyer("TERATORN", field)
	_player.set_physics_process(false)
	for name_and_spot: Array in [["a lake", _wet_center(4)], ["lava", _wet_center(8)]]:
		var spot: Vector3 = name_and_spot[1]
		if not _check(spot != Vector3.INF, "Found %s" % name_and_spot[0]):
			continue
		_aloft(bird, spot, 30.0)
		bird.hp = bird.max_hp
		bird.flight_stamina = 0.0
		var lowest := INF
		var over := 0
		for i in range(9000):
			bird.flight.step(bird, leader, Vector3.ZERO, 0.0, STEP)
			if not leader.airborne:
				break
			if not _dry(leader.global_position):
				lowest = minf(lowest, _height())
				over += 1
			if i % 30 == 0:
				await physics_frame
				_hold_terrain()
		_check(not leader.airborne and _dry(leader.global_position), "A forced landing over %s ends on dry ground" % name_and_spot[0])
		_check(over > 0 and lowest > 2.5, "The flyer stays above %s (%.1f m)" % [name_and_spot[0], lowest])
		bird.flight_stamina = 1.0
	# Hostile camps are avoided while there is other ground, and used when there is none.
	var camp: Vector3 = _state.factions[1]["camp_position"]
	_state.set_diplomatic_state(0, 1, GameData.DiplomaticState.AT_WAR)
	var away: Vector3 = _flight.nearest_landing(camp, 0)
	_check(away != Vector3.INF and not _flight.in_hostile_camp(away, 0), "A forced landing avoids a hostile camp")
	var inside: Vector3 = _flight.nearest_landing(camp, 0, 50.0)
	_check(inside != Vector3.INF and _flight.in_hostile_camp(inside, 0) and _dry(inside), "With no other ground it may come down inside a hostile camp")
	_state.set_diplomatic_state(0, 1, GameData.DiplomaticState.NEUTRAL)
	# C6: a killing blow in the air.
	_aloft(bird, field, 30.0)
	_hold_terrain_at(field)
	await physics_frame
	bird.hp = bird.max_hp
	leader.hp = leader.max_hp
	var hp: float = leader.hp
	bird.take_damage(5000.0, null, -1)
	_check(not bird.is_dead and bird.hp == 1.0 and bird.flight.cause == "Mount dying", "A killing blow in the air leaves 1 HP")
	bird.take_damage(5000.0, null, -1)
	_check(not bird.is_dead and bird.hp == 1.0, "A second blow does not kill it either")
	var dive := _glide_down(bird, leader)
	_check(dive[0] and absf(dive[1] - 12.0) < 1.5, "The dying flyer comes down at 12 m/s (%.2f)" % dive[1])
	_check(bird.is_dead and not leader._mounted and not leader.airborne, "It dies on touchdown and throws its rider")
	_check(leader.hp < hp and leader.is_staggered() and absf(_height()) < 0.5, "The fall hurts and staggers the rider on the ground")
	_player.set_physics_process(true)
	leader.hp = leader.max_hp
	for i in range(150):
		await physics_frame


func _verify_sight_and_limits(field: Vector3) -> void:
	var leader := _leader()
	var animal := _chieftain_flyer("AZHDARCHID", field)
	_player.set_physics_process(false)
	_state.map_exploration.enabled = true
	var sight: RefCounted = _state.map_exploration
	sight.update_sight([leader], [])
	_check(sight.is_visible(leader.global_position + Vector3(50, 0, 0)) and not sight.is_visible(leader.global_position + Vector3(100, 0, 0)), "Grounded sight stays at 60 m")
	_aloft(animal, field, 30.0)
	sight.update_sight([leader], [])
	_check(sight.is_visible(leader.global_position + Vector3(140, 0, 0)) and not sight.is_visible(leader.global_position + Vector3(170, 0, 0)), "Airborne sight reaches 150 m")
	# The flyer is sighted by the detail ring, a flying scout is not.
	var scout := _scout(field + Vector3(6, 0, 6))
	_aloft(scout._bonded_mount, field + Vector3(6, 0, 6), 30.0, scout)
	scout.set_physics_process(false)
	for system: Object in [_state.colony_simulation, _state.travelling_groups]:
		var sources: Array = system._detail_sources(_state)
		_check(sources.has(leader.global_position) and not sources.has(scout.global_position), "The flying chieftain raises colony detail and a flying scout does not")
	_discard(scout)
	_player.set_physics_process(true)
	var shots: int = _state.projectiles_container.get_child_count()
	var cooldown: float = _player._javelin_cd
	for code: Key in [KEY_Q, KEY_R, KEY_F, KEY_G]:
		_key(code)
	_player._try_god_blessing()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = Vector2(800, 450)
	for pressed: bool in [true, false]:
		click = click.duplicate()
		click.pressed = pressed
		root.push_input(click, true)
	for i in range(20):
		await physics_frame
	_check(leader.airborne and _state.projectiles_container.get_child_count() == shots and _player._javelin_cd <= cooldown and not _player._chieftain_combat.active(),
		"No swing, javelin or blessing in the air")
	_player.enter_build_mode("CAMPFIRE")
	_check(not _player.is_build_mode, "Building waits for the ground")
	_check(_player.is_airborne() and _player._mounted_animal == animal, "E and the attack keys do not dismount")
	_clear_mount()
	await physics_frame


func _verify_interception(field: Vector3) -> void:
	var leader := _leader()
	var animal := _chieftain_flyer("TERATORN", field)
	_player.set_physics_process(false)
	animal.set_physics_process(false)
	_state.set_diplomatic_state(0, 1, GameData.DiplomaticState.AT_WAR)
	leader.max_hp = 4000.0
	animal.max_hp = 4000.0
	var spear := _foe(field + Vector3(2, 0, 0), GameData.WarriorClass.SPEARMAN, "STONE_SPEAR")
	var archer := _foe(field + Vector3(4, 0, 2), GameData.WarriorClass.ARCHER, "HUNTING_BOW")
	var thrower := _foe(field + Vector3(-4, 0, 2), GameData.WarriorClass.JAVELINEER, "BARBED_JAVELIN")
	for wild: Node3D in _state.spatial_index.query_wildlife_in_radius(field, 35.0):
		if wild.owner_faction < 0:
			wild.get_parent().remove_child(wild)
			wild.queue_free()
	var wolf: CharacterBody3D = _state.world_node._spawn_animal("WOLF", field + Vector3(3, 0, -3))
	wolf.set_physics_process(false)
	wolf.max_hp = 4000.0
	wolf.hp = 4000.0
	for high: float in [14.0, 40.0]:
		leader.hp = leader.max_hp
		animal.hp = animal.max_hp
		_aloft(animal, field, high)
		animal.sync_ridden_transform(leader, Vector3.ZERO, STEP)
		_check(not _flight.may_target(spear, leader), "A spearman ignores a flyer %d m up" % high)
		_check(_flight.out_of_reach(leader), "Wildlife ignores a flyer %d m up" % high)
		wolf._target_unit = null
		wolf.is_aggro = false
		if high < 20.0:
			_check(_flight.may_target(archer, leader), "An archer may target a flyer at 14 m")
		else:
			_check(not _flight.may_target(archer, leader) and not _flight.may_target(thrower, leader), "An archer and a javelineer cannot reach a flyer at 40 m")
		for foe: CharacterBody3D in [spear, archer, thrower]:
			foe.hp = foe.max_hp
			foe.set_physics_process(true)
		var tower: Node3D = _state.faction_controllers[1].spawn_building("WATCHTOWER", _state.ground_for_overhaul(field + Vector3(9, 0, 0)), 0.0, true)
		var chased := false
		var picked := false
		archer._scan_enemy = null
		var shooters := {}
		var tower_aimed_at_flyer := false
		for i in range(420):
			for foe: CharacterBody3D in [spear, archer, thrower]:
				foe.hp = foe.max_hp
			_hold_at(animal, field, high)
			await physics_frame
			picked = picked or archer._scan_enemy == leader
			for shot in _state.projectiles_container.get_children():
				shooters[shot.shooter] = true
				if shot.shooter == tower:
					var to_rider: Vector3 = leader.projectile_aim_point() - shot.global_position
					var arrow: Vector3 = shot.velocity
					tower_aimed_at_flyer = tower_aimed_at_flyer or arrow.normalized().dot(to_rider.normalized()) > 0.95
			chased = chased or spear._scan_enemy == leader
		var lost: float = leader.max_hp - leader.hp + animal.max_hp - animal.hp
		if high < 20.0:
			_check(lost > 0.0, "Arrows hit at 14 m (%.0f)" % lost)
			_check(picked and shooters.has(archer) and tower_aimed_at_flyer, "The archer and the Watchtower shoot at the flyer")
		else:
			_check(not picked, "An archer does not pick a flyer at 40 m")
			_check(lost == 0.0, "Nothing hits at 40 m (%.0f)" % lost)
		var tower_offset: Vector3 = leader.global_position - tower.global_position
		var within_reach := tower_offset.length() < 22.0
		_check(_flat(tower_offset) < 22.0 and (within_reach and tower_aimed_at_flyer if high < 20.0
			else not within_reach and tower._find_nearest_hostile(22.0) != leader and not tower_aimed_at_flyer),
			"The Watchtower uses its 22 m range in 3D at %d m altitude" % high)
		for foe: CharacterBody3D in [spear, archer, thrower]:
			foe.set_physics_process(false)
		tower.get_parent().remove_child(tower)
		tower.queue_free()
		for shot in _state.projectiles_container.get_children():
			shot.queue_free()

		# Let the wolf scan the flyer after the tower is gone, so the wolf cannot intercept its shots.
		wolf.global_position = _state.ground_for_overhaul(field + Vector3(3, 0, -3))
		_state.spatial_index.update_wildlife(wolf)
		wolf._prey_scan_cd = 0.0
		wolf.is_aggro = true
		wolf.set_physics_process(true)
		for i in range(30):
			_hold_at(animal, field, high)
			await physics_frame
			chased = chased or wolf._target_unit == leader
		wolf.set_physics_process(false)
		_check(not chased, "Spearmen and wolves do not chase a flyer at %d m" % high)
	# Stage a fresh javelineer within 3D range after the longer interception trials.
	thrower.get_parent().remove_child(thrower)
	thrower.queue_free()
	thrower = _foe(field + Vector3(-4, 0, 2), GameData.WarriorClass.JAVELINEER, "BARBED_JAVELIN")
	wolf.is_aggro = false
	wolf._target_unit = null
	leader.hp = leader.max_hp
	animal.hp = animal.max_hp
	_hold_at(animal, field, 8.0)
	_check(_flight.may_target(thrower, leader) and not _flight.may_target(spear, leader), "A javelineer may target a low flyer")
	thrower.set_physics_process(true)
	var threw := false
	for i in range(300):
		_hold_at(animal, field, 8.0)
		await physics_frame
		threw = threw or _state.projectiles_container.get_children().any(func(shot: Node) -> bool: return shot.shooter == thrower)
	_check(threw and leader.hp + animal.hp < leader.max_hp + animal.max_hp, "Javelins hit a low flyer (%.0f)" % (leader.max_hp + animal.max_hp - leader.hp - animal.hp))
	_state.set_diplomatic_state(0, 1, GameData.DiplomaticState.NEUTRAL)
	for foe: Node in [spear, archer, thrower, wolf]:
		foe.queue_free()
	leader.max_hp = 200.0
	leader.hp = 200.0
	animal.max_hp = 120.0
	animal.hp = 120.0
	_clear_mount()
	_player.set_physics_process(true)
	await physics_frame


func _verify_travel_and_panels(field: Vector3) -> void:
	var leader := _leader()
	var animal := _chieftain_flyer("AZHDARCHID", field)
	_aloft(animal, field, 25.0)
	for i in range(3):
		await physics_frame
	# Drawers and the World Map leave the flyer gliding.
	_hud.toggle_drawer("COLONY")
	var from: Vector3 = leader.global_position
	for i in range(60):
		await physics_frame
	_check(_player._world_input_blocked() or _hud._drawer_panel.visible, "The Colony drawer is open")
	_check(_flat(leader.global_position - from) > 4.0 and animal.flight_stamina < 1.0, "The flyer glides on behind a drawer")
	_hud.close_drawer()
	_hud.toggle_world_map()
	from = leader.global_position
	for i in range(60):
		await physics_frame
	_check(_flat(leader.global_position - from) > 4.0, "The flyer glides on behind the World Map")
	_hud.toggle_world_map()
	for i in range(3):
		await physics_frame
	_state.set_manual_pause(true)
	from = leader.global_position
	var share: float = animal.flight_stamina
	for i in range(30):
		await physics_frame
	_check(leader.global_position == from and animal.flight_stamina == share, "Pause stops the flyer")
	_state.set_manual_pause(false)
	# Auto-travel.
	_clear_hostiles()
	_aloft(animal, field, 25.0)
	var goal: Vector3 = _state.ground_for_overhaul(field + Vector3(150, 0, 40))
	var map: Control = _hud._world_map
	map.set_waypoint(goal)
	_player.set_auto_travel(true)
	_check(_player.is_auto_travel_active(), "Auto-travel starts in the air")
	var line: Vector3 = (goal - leader.global_position)
	line.y = 0.0
	line = line.normalized()
	animal.flight.heading = atan2(-line.x, -line.z)
	var wide := 0.0
	var arrived := false
	var origin: Vector3 = leader.global_position
	for i in range(1600):
		await physics_frame
		var offset: Vector3 = leader.global_position - origin
		offset.y = 0.0
		if i > 180:
			wide = maxf(wide, (offset - line * offset.dot(line)).length())
		if not _player.is_auto_travel_active():
			arrived = true
			break
	_check(arrived and _flat(leader.global_position - goal) <= 21.0, "Auto-travel flies to the waypoint (%.1f m)" % _flat(leader.global_position - goal))
	_check(wide < 12.0, "The route is a straight line (%.1f m off)" % wide)
	var near := INF
	var far := 0.0
	var swept := 0.0
	var last: float = animal.flight.heading
	for i in range(600):
		await physics_frame
		swept += absf(angle_difference(last, animal.flight.heading))
		last = animal.flight.heading
		if i > 200:
			near = minf(near, _flat(leader.global_position - goal))
			far = maxf(far, _flat(leader.global_position - goal))
	_check(animal.flight.circle != Vector3.INF and far < 45.0 and swept > TAU * 0.4, "The flyer circles the waypoint (%.0f to %.0f m)" % [near, far])
	map.set_waypoint(_state.ground_for_overhaul(field))
	_player.set_auto_travel(true)
	_check(_player.is_auto_travel_active(), "Auto-travel starts again")
	animal.flight_stamina = 0.14
	for i in range(3):
		await physics_frame
	_check(not _player.is_auto_travel_active(), "Auto-travel stops below 15% stamina")
	_player.set_auto_travel(true)
	_check(not _player.is_auto_travel_active(), "Auto-travel refuses to start below 15% stamina")
	map.clear_waypoint()
	_clear_mount()
	await physics_frame


## Bonded riders in the air and the frill.
func _verify_riders(field: Vector3) -> void:
	var leader := _leader()
	_teleport(leader, field)
	var scout := _scout(field + Vector3(5, 0, 5))
	var bird: CharacterBody3D = scout._bonded_mount
	_aloft(bird, field + Vector3(60, 0, 60), 25.0, scout)
	var roost: Node3D = _state.get_faction_buildings(0, "SKY_ROOST", true)[0]
	for i in range(1800):
		await physics_frame
		if not scout.airborne:
			break
	_check(not scout.airborne and _flat(bird.global_position - roost.global_position) <= Farming.ROOST_RADIUS + 1.0, "A flying rider without an order returns to the Roost")
	_discard(scout)
	scout = _scout(field + Vector3(5, 0, 5))
	bird = scout._bonded_mount
	_aloft(bird, field + Vector3(60, 0, 60), 25.0, scout)
	await physics_frame
	_check(not _state.release_player_rider(bird) and scout._bonded_mount == bird, "A bond is not released in the air")
	scout.take_damage(scout.hp + 5.0, null, -1)
	if scout.is_dead:
		_check(not scout.airborne, "A killed rider is laid on the ground")
	else:
		_check(scout.is_wounded and scout._mounted and scout.airborne, "A downed rider stays in the saddle")
		for i in range(1800):
			await physics_frame
			if not scout.airborne:
				break
		_check(not scout._mounted and absf(_flight.height(scout.global_position)) < 0.6, "The downed rider is set down after the landing")
	_discard(scout)
	var trike: CharacterBody3D = _state.world_node._spawn_animal("TRICERATOPS", field + Vector3(-8, 0, 0))
	trike.max_hp = 4000.0
	trike.hp = 4000.0
	trike.armor = 0.0
	trike.take_damage(40.0, null, -1, {"damage_type": GameData.DamageType.SLASH}, 0)
	_check(is_equal_approx(4000.0 - trike.hp, 30.0), "Head hits on a Triceratops do ×0.75 (%.1f)" % (4000.0 - trike.hp))
	trike.queue_free()
	await physics_frame


func _verify_succession(field: Vector3) -> void:
	_teleport(_leader(), field)
	for unit: CharacterBody3D in _state.get_faction_units(0, true):
		if unit != _leader() and not unit.is_dead and _flight.out_of_reach(unit):
			_discard(unit)
	_colony.spawn_colonist(_state.ground_for_overhaul(field + Vector3(-6, 0, 0)), GameData.Lineage.CRAG_BORN, GameData.Gender.FEMALE, GameData.Role.WARRIOR)
	var scout := _scout(field + Vector3(6, 0, 0))
	var bird: CharacterBody3D = scout._bonded_mount
	scout.set_physics_process(false)
	_aloft(bird, field + Vector3(20, 0, 20), 30.0, scout)
	var old := _leader()
	var own := _chieftain_flyer("TERATORN", field)
	_aloft(own, field, 25.0)
	await physics_frame
	_player.set_first_person(true)
	old._die(null, -1)
	await physics_frame
	var next := _leader()
	_check(next != null and next != old and not next.airborne and next != scout, "A chieftain killed in the air is followed by someone on the ground")
	_check(old.is_dead and absf(_flight.height(old.global_position)) < 0.6 and _dry(old.global_position), "The body is placed on dry ground")
	_check(own.rider_unit_id == 0 and own.flight.airborne() and not own.is_dead, "The riderless flyer stays in the air")
	_check(_player.leader_unit == next and not _player.is_airborne() and _player.is_first_person, "Control and the point of view follow the successor")
	_player.set_first_person(false)
	for i in range(2400):
		await physics_frame
		if not own.flight.airborne():
			break
	_check(not own.flight.airborne(), "The riderless flyer lands by itself")
	# Only the airborne scout is left.
	for unit: CharacterBody3D in _state.get_faction_units(0, true):
		if unit != _leader() and unit != scout and not unit.is_dead:
			unit.airborne = true
	var others: Array = _state.get_faction_units(0, true).filter(func(u: Node) -> bool: return u != _leader() and u != scout)
	for unit: CharacterBody3D in others:
		unit.airborne = false
		unit.is_dead = true
	old = _leader()
	_teleport(old, field)
	old._die(null, -1)
	await physics_frame
	next = _leader()
	_check(next == scout and next.airborne and next._mounted, "The last rider in the air becomes chieftain in the air")
	_check(_player._mounted_animal == bird and bird.bonded_rider_id == 0 and scout.bonded_mount_id == 0, "The bond becomes the chieftain's ride")
	_check(_player.is_airborne() and not _player.get_flight_status().is_empty(), "The new chieftain can fly on")
	scout.set_physics_process(true)
	for unit: CharacterBody3D in others:
		unit.is_dead = false
	for i in range(30):
		await physics_frame
	_check(next.airborne and _height() > 11.0, "The new chieftain stays in the air")
	_clear_mount()
	# Cavalry promoted in the saddle keep their mount.
	var rider: CharacterBody3D = _colony.spawn_colonist(_state.ground_for_overhaul(field + Vector3(3, 0, 8)), GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.WARRIOR)
	rider.set_role_and_class(GameData.Role.WARRIOR, GameData.WarriorClass.SPEARMAN)
	var deer: CharacterBody3D = _state.world_node._spawn_animal("DEER", rider.global_position)
	deer.domesticate(0, rider.global_position)
	deer.training_feeds = Farming.MOUNT_TRAINING
	_riding.link(rider, deer)
	rider.riding_drill = Farming.RIDING_DRILL_TIME
	_riding.mount(rider, deer)
	others = _state.get_faction_units(0, true).filter(func(u: Node) -> bool: return u != _leader() and u != rider)
	for unit: CharacterBody3D in others:
		unit.is_dead = true
	old = _leader()
	old._die(null, -1)
	await physics_frame
	_check(_leader() == rider and rider._mounted and _player._mounted_animal == deer and deer.bonded_rider_id == 0, "Riding cavalry promoted to chieftain keep their mount")
	for unit: CharacterBody3D in others:
		unit.is_dead = false
	_clear_mount()
	await physics_frame


func _verify_reload(field: Vector3) -> void:
	var lake := _wet_center(4)
	var lava := _wet_center(8)
	var roost: Vector3 = _state.get_faction_buildings(0, "SKY_ROOST", true)[0].global_position
	for row: Array in [["open land", field], ["a lake", lake], ["lava", lava], ["a building", roost]]:
		var spot: Vector3 = row[1]
		var animal := _chieftain_flyer("TERATORN", field)
		var id: int = animal.livestock_id
		_player.set_physics_process(false)
		_aloft(animal, spot, 30.0)
		animal.sync_ridden_transform(_leader(), Vector3.ZERO, STEP)
		animal.flight_stamina = 0.6
		_check(_state.save_game(PROBE) and _state.load_game(PROBE), "Warm reload in the air over %s" % row[0])
		for i in range(40):
			await process_frame
		_bind()
		_check_landed(id, spot, "over %s" % row[0])
		_clear_mount()
		await physics_frame
	var flyer := _chieftain_flyer("AZHDARCHID", field)
	var flyer_id: int = flyer.livestock_id
	_player.set_physics_process(false)
	_aloft(flyer, lake, 30.0)
	flyer.sync_ridden_transform(_leader(), Vector3.ZERO, STEP)
	flyer.flight_stamina = 0.6
	_check(_state.save_game(PROBE), "Save in the air")
	_unmount_scene()
	for i in range(60):
		await process_frame
	_mount_scene()
	await process_frame
	_check(_state.load_game(PROBE), "Cold load of a campaign saved in the air")
	await physics_frame
	_bind()
	_check_landed(flyer_id, lake, "after a cold load")
	_key(KEY_E)
	for i in range(5):
		await physics_frame
	_check(not _leader()._mounted and _dry(_leader().global_position), "The chieftain can dismount after a cold load")


func _check_landed(id: int, spot: Vector3, where: String) -> void:
	var leader := _leader()
	var animal: CharacterBody3D
	for other in _state.wildlife_container.get_children():
		if other.livestock_id == id:
			animal = other
	_check(animal != null and leader._mounted and _player._mounted_animal == animal and not leader.airborne
		and animal.flight_state == "grounded" and not animal.flight.airborne(), "The flyer restores landed with its rider %s" % where)
	_check(_dry(leader.global_position) and absf(_height()) < 0.6, "Rider and flyer stand on dry ground %s (%.0f m away)" % [where, _flat(leader.global_position - spot)])
	_check(animal != null and absf(animal.flight_stamina - 0.6) < 0.02, "Flight stamina survives %s" % where)
	_verify_flyer_saddle(animal, where)
	var inside := false
	for building: Node3D in _state.spatial_index.query_buildings_in_radius(leader.global_position, 3.0):
		inside = inside or not building.building_type in ["CROP_FIELD", "ANIMAL_PEN", "ARENA"]
	_check(not inside, "The landing spot is clear of buildings %s" % where)


func _verify_flyer_saddle(animal: CharacterBody3D, stage: String) -> void:
	var tack := animal._animal_pivot.get_node_or_null("Saddle") as Node3D if animal != null else null
	var expected := "res://assets/models/gear/mounts/saddle_flyer.glb"
	if animal != null:
		var slug := str(animal._visual_root.get_meta("mount_fit_slug", ""))
		var profile: Dictionary = preload("res://scripts/entities/mount_rider_fit.gd").profile(slug)
		expected = profile.get("saddle", expected)
	_check(tack != null and tack.is_visible_in_tree() and tack.scene_file_path == expected,
		"Flyer saddle stays visible " + stage)


## Straight flight over new terrain. No frame may pass 50 ms.
func _verify_frames(field: Vector3) -> void:
	var leader := _leader()
	for first_person: bool in [false, true]:
		var animal := _chieftain_flyer("AZHDARCHID", field)
		_aloft(animal, field, 48.0)
		_player.set_first_person(first_person)
		for i in range(90):
			await process_frame
		_player.cam_yaw = -45.0
		_hold(KEY_W, true)
		var frames: Array[float] = []
		var last := Time.get_ticks_usec()
		var started := last
		while Time.get_ticks_usec() - started < 45_000_000:
			animal.flight_stamina = 1.0
			await process_frame
			var now := Time.get_ticks_usec()
			frames.append(float(now - last) / 1000.0)
			last = now
		_hold(KEY_W, false)
		frames.sort()
		var count := frames.size()
		var view := "first person" if first_person else "third person"
		print("FLIGHT FRAMES %s: %d frames, p50 %.1f, p95 %.1f, p99 %.1f, max %.1f ms, %.0f m" % [view, count, frames[count / 2],
			frames[int(count * 0.95)], frames[int(count * 0.99)], frames[-1], _flat(leader.global_position - field)])
		_check(leader.airborne and _flat(leader.global_position - field) > 300.0, "The %s course covers new ground" % view)
		_check(frames[-1] <= 50.0, "No frame over 50 ms in %s" % view)
		_player.set_first_person(false)
		_clear_mount()
		for i in range(30):
			await process_frame


# --- Helpers ---------------------------------------------------------------

func _chieftain_flyer(species: String, point: Vector3) -> CharacterBody3D:
	_clear_mount()
	var leader := _leader()
	leader.hp = leader.max_hp
	_teleport(leader, point)
	var animal: CharacterBody3D = _state.world_node._spawn_animal(species, leader.global_position)
	animal.domesticate(0, _roost_point(point))
	animal.training_feeds = Farming.MOUNT_TRAINING
	_player._mount_livestock(animal, true)
	return animal


func _roost_point(fallback: Vector3) -> Vector3:
	var roosts: Array = _state.get_faction_buildings(0, "SKY_ROOST", true)
	return fallback if roosts.is_empty() else (roosts[0] as Node3D).global_position


func _clear_mount() -> void:
	var animal: Variant = _player._mounted_animal
	if not is_instance_valid(animal):
		return
	var leader := _leader()
	if leader.airborne:
		animal.flight.settle(animal, leader, _state.ground_for_overhaul(leader.global_position))
	_player.dismount_from(animal)
	animal.free()


func _perched(species: String, roost: Node3D, offset: Vector3) -> CharacterBody3D:
	var animal: CharacterBody3D = _state.world_node._spawn_animal(species, _state.ground_for_overhaul(roost.global_position + offset))
	animal.domesticate(0, roost.global_position)
	animal._pen = roost
	animal.training_feeds = Farming.MOUNT_TRAINING
	return animal


func _scout(point: Vector3) -> CharacterBody3D:
	var rider: CharacterBody3D = _colony.spawn_colonist(_state.ground_for_overhaul(point), GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.WARRIOR)
	rider.set_role_and_class(GameData.Role.WARRIOR, GameData.WarriorClass.ARCHER)
	rider.ranged_rank = 2
	var animal: CharacterBody3D = _state.world_node._spawn_animal("TERATORN", rider.global_position)
	animal.domesticate(0, _roost_point(rider.global_position))
	animal.training_feeds = Farming.MOUNT_TRAINING
	for roost in _state.get_faction_buildings(0, "SKY_ROOST", true):
		animal._pen = roost
	_riding.link(rider, animal)
	rider.riding_drill = Farming.RIDING_DRILL_TIME
	_riding.mount(rider, animal)
	return rider


func _discard(rider: CharacterBody3D) -> void:
	if not is_instance_valid(rider):
		return
	var animal: Variant = rider._bonded_mount
	if is_instance_valid(animal):
		_riding.release(rider)
		animal.queue_free()
	rider.queue_free()


func _foe(point: Vector3, cls: int, weapon: String) -> CharacterBody3D:
	var foe: CharacterBody3D = _state.faction_controllers[1].spawn_colonist(_state.ground_for_overhaul(point),
		GameData.Lineage.CRAG_BORN, GameData.Gender.MALE, GameData.Role.WARRIOR)
	foe.set_role_and_class(GameData.Role.WARRIOR, cls)
	foe.equip_loadout(weapon)
	foe.max_hp = 4000.0
	foe.hp = 4000.0
	foe.set_physics_process(false)
	return foe


func _clear_hostiles() -> void:
	for wild in _state.wildlife_container.get_children():
		wild.is_aggro = false
	_state.map_alerts._alerts.clear()


## Put a ridden flyer in level flight at a height.
func _aloft(animal: CharacterBody3D, point: Vector3, high: float, rider: CharacterBody3D = null) -> void:
	if rider == null:
		rider = _leader()
	animal.flight.take_off(animal, rider)
	animal.flight.phase = CRUISE
	animal.flight.speed = Farming.FLIGHT_GLIDE_SPEED
	_hold_at(animal, point, high, rider)


func _hold_at(animal: CharacterBody3D, point: Vector3, high: float, rider: CharacterBody3D = null) -> void:
	if rider == null:
		rider = _leader()
	rider.global_position = _state.ground_for_overhaul(point) + Vector3.UP * high
	animal.global_position = rider.global_position
	animal.velocity = Vector3.ZERO
	_state.spatial_index.update_unit(rider)
	_state.spatial_index.update_wildlife(animal)


## Step a forced landing to the ground. Returns whether it landed and the steady descent rate.
func _glide_down(animal: CharacterBody3D, rider: CharacterBody3D) -> Array:
	var rates: Array[float] = []
	for i in range(3000):
		var y: float = rider.global_position.y
		var high: float = _flight.height(rider.global_position)
		animal.flight.step(animal, rider, Vector3.ZERO, 0.0, STEP)
		if not rider.airborne:
			break
		var rate: float = (y - rider.global_position.y) / STEP
		if high > 6.0 and i > 2 and rate > 0.1:
			rates.append(rate)
	rates.sort()
	return [not rider.airborne, rates[rates.size() / 2] if not rates.is_empty() else 0.0]


## Terrain collision follows the chieftain while the physics tick of the controller is off.
func _hold_terrain() -> void:
	_state.world_node._ensure_terrain(_leader().global_position)


func _hold_terrain_at(point: Vector3) -> void:
	_state.world_node._ensure_terrain(point)


func _dry(point: Vector3) -> bool:
	return (_state.get_overhaul_navigation().contact_flags(_state.ground_for_overhaul(point)) & (4 | 8 | 16 | 32)) == 0


func _height() -> float:
	return _flight.height(_leader().global_position)


func _flat(offset: Vector3) -> float:
	return Vector2(offset.x, offset.z).length()


func _landable(center: Vector3, animal: CharacterBody3D) -> Vector3:
	for ring in range(2, 9):
		for turn in range(16):
			var spot: Vector3 = _state.ground_for_overhaul(center + Vector3.RIGHT.rotated(Vector3.UP, TAU * turn / 16.0) * ring * 8.0)
			if _flight.landing_refusal(animal, spot, null).is_empty():
				return spot
	return Vector3.INF


func _find_ground(test: Callable) -> Vector3:
	var home: Vector3 = _state.factions[0]["camp_position"]
	for ring in range(1, 120):
		for turn in range(24):
			var spot: Vector3 = _state.ground_for_overhaul(home + Vector3.RIGHT.rotated(Vector3.UP, TAU * turn / 24.0) * ring * 8.0)
			if test.call(spot) == true:
				return spot
	return Vector3.INF


## A point surrounded by one kind of hazard, so the nearest land is some way off.
func _wet_center(flag: int) -> Vector3:
	var center := Vector3(2480, 0, 80) if flag == 4 else Vector3(-485, 0, 2850)
	var nav: RefCounted = _state.get_overhaul_navigation()
	for ring in range(0, 12):
		for turn in range(16):
			var spot: Vector3 = _state.ground_for_overhaul(center + Vector3.RIGHT.rotated(Vector3.UP, TAU * turn / 16.0) * ring * 8.0)
			if (nav.contact_flags(spot) & flag) != 0:
				return spot
	return Vector3.INF


## Start and direction of the steepest 120 m rise on a coarse grid.
func _steepest_course() -> Array[Vector3]:
	var best: Array[Vector3] = [Vector3.ZERO, Vector3.FORWARD]
	var rise := 0.0
	for x in range(-1800, 1801, 60):
		for z in range(-1800, 1801, 60):
			var at: Vector3 = _state.ground_for_overhaul(Vector3(x, 0, z))
			for dir: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
				var up: float = _state.ground_for_overhaul(at + dir * 120.0).y - at.y
				if up > rise:
					rise = up
					best = [at - dir * 60.0, dir]
	print("STEEPEST %.0f m over 120 m at %s" % [rise, best[0]])
	return best


func _open_field(origin: Vector3) -> Vector3:
	var nav: RefCounted = _state.get_overhaul_navigation()
	for ring in range(2, 24):
		for step in range(16):
			var at := origin + Vector3.RIGHT.rotated(Vector3.UP, TAU * step / 16.0) * 14.0 * ring
			var center: Vector3 = _state.ground_for_overhaul(at)
			if not _flight.ground_problem(center, 4.0).is_empty():
				continue
			var clear := true
			for i in range(16):
				var rim: Vector3 = _state.ground_for_overhaul(center + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 16.0) * 36.0)
				if absf(rim.y - center.y) > 6.0 or not nav.can_traverse(center, rim):
					clear = false
					break
			if clear and _state.spatial_index.query_buildings_in_radius(center, 40.0).is_empty():
				return center
	return Vector3.INF


func _teleport(unit: Node3D, point: Vector3) -> void:
	unit.global_position = _state.ground_for_overhaul(point)
	unit.velocity = Vector3.ZERO
	_state.spatial_index.update_unit(unit)


func _hold(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = pressed
		root.push_input(event, true)


func _check(condition: bool, message: String) -> bool:
	_checks += 1
	if condition:
		print("PASS ", message)
	else:
		_failures += 1
		push_error("FAIL " + message)
	return condition
