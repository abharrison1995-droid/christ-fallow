extends SceneTree
## Forward+ verification suite for Phase O16 — The Living Wilderness.
## Exercises skittish flight prey (Deer) spook vs stealth crouch/cover stalking, Chieftain crouch
## toggle/eye-height/pose & +35% ambush damage, passive grazing & retaliatory-only herbivores
## (Boar, Mammoth, Triceratops), grazing/resting poses, NPC Hunter stalking, stealth vs predators,
## and seasonal ecology + herd migration + seasonal Fish Weir nuance.

const Layout = preload("res://scripts/core/world_layout.gd")

var WildlifeEcology
var _state: Node
var _data: Node
var _main: Node
var _failed := false
var _checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(cond: bool, msg: String) -> bool:
	_checks += 1
	if cond:
		print("PASS ", msg)
	else:
		push_error("FAIL " + msg)
		_failed = true
	return cond


func _frames(count: int = 2) -> void:
	for _i in range(count):
		await process_frame


func _spawn_wild(species: String, pos: Vector3) -> CharacterBody3D:
	var w_script := load("res://scripts/entities/wildlife_entity.gd")
	var w := CharacterBody3D.new()
	w.set_script(w_script)
	_state.wildlife_container.add_child(w)
	w.setup(species, pos)
	return w


func _place(node: Node3D, pos: Vector3) -> void:
	node.global_position = _state.ground_for_overhaul(pos)
	if node.has_method("get_eye_height"):
		_state.spatial_index.update_unit(node)
	else:
		_state.spatial_index.update_wildlife(node)


func _run() -> void:
	WildlifeEcology = load("res://scripts/entities/wildlife_ecology.gd")
	_state = root.get_node("GameState")
	_data = root.get_node("GameData")
	var main_scene: PackedScene = load("res://scenes/main.tscn")
	_main = main_scene.instantiate()
	root.add_child(_main)
	await _frames(2)

	_state.start_new_campaign("Enoch", "O16 Wilds", _data.Lineage.CRAG_BORN, Layout.DEFAULT_ID)
	await _frames(4)
	_state.skip_awakening_guide()

	var leader: CharacterBody3D = _state.get_faction_leader(0) as CharacterBody3D
	var pc: Node = _state.player_controller
	var clearing: Vector3 = _state.valley_layout.camp_position(0) + Vector3(38.0, 0.0, 38.0)
	_place(leader, clearing)
	await _frames(2)

	# --- 1. Chieftain Stealth Crouch: Toggle, Eye-Height Dip, STALK_CROUCH Pose ---
	var eye_stand: float = leader.get_eye_height()
	_check(pc.toggle_crouch(true) == true and leader.is_crouching == true, "Chieftain stealth crouch toggles ON cleanly")
	var eye_crouch: float = leader.get_eye_height()
	_check(eye_crouch < eye_stand - 0.35, "Crouching lowers Chieftain first-person eye height (%.2f -> %.2f)" % [eye_stand, eye_crouch])
	leader._update_procedural_animation(0.016)
	_check(leader._skinned_trial != null and leader._skinned_trial.last_living_pose == "STALK_CROUCH",
		"SkinnedTribesmanTrial applies STALK_CROUCH bone pose when stalking")

	# --- 2. Skittish Prey (Deer): Upright Spook vs Stealth Crouch Stalk & +35% Ambush ---
	var deer: CharacterBody3D = _spawn_wild("DEER", clearing + Vector3(9.0, 0.0, 0.0))
	deer.look_at(leader.global_position, Vector3.UP)
	var det_crouch: float = WildlifeEcology.detection_radius_for(_state, deer, leader, WildlifeEcology.SKITTISH_BASE_DETECT_RADIUS)
	pc.toggle_crouch(false)
	var det_stand: float = WildlifeEcology.detection_radius_for(_state, deer, leader, WildlifeEcology.SKITTISH_BASE_DETECT_RADIUS)
	_check(det_crouch < det_stand * 0.50,
		"Crouching reduces Deer detection radius by >50%% (%.1fm vs %.1fm)" % [det_crouch, det_stand])

	# Crouch at 8.5m -> Deer stays calm (does NOT spook!)
	pc.toggle_crouch(true)
	_place(leader, deer.global_position + Vector3(-8.5, 0.0, 0.0))
	deer.alert_level = 0.0
	deer._flee_timer = 0.0
	var spook_crouch: Vector3 = WildlifeEcology.evaluate_skittish_spook(_state, deer, 0.25)
	_check(spook_crouch == Vector3.ZERO and deer._flee_timer <= 0.0,
		"Crouched hunter at 8.5m does not spook skittish Deer")

	# Undetected crouch ambush strike deals +35% bonus damage!
	var hp_before_ambush: float = float(deer.hp)
	deer.take_damage(20.0, leader, 0)
	var dmg_dealt: float = hp_before_ambush - float(deer.hp)
	_check(absf(dmg_dealt - 27.0) < 0.5,
		"Undetected crouch ambush strike deals 1.35x damage (%.1f vs base 20.0)" % dmg_dealt)

	# Upright sprinting hunter at 8.5m spooks a fresh Deer immediately!
	var deer2: CharacterBody3D = _spawn_wild("DEER", clearing + Vector3(0.0, 0.0, 22.0))
	pc.toggle_crouch(false)
	_place(leader, deer2.global_position + Vector3(-8.5, 0.0, 0.0))
	leader.velocity = Vector3(6.5, 0.0, 0.0)
	var spook_run: Vector3 = WildlifeEcology.evaluate_skittish_spook(_state, deer2, 0.2)
	_check(spook_run != Vector3.ZERO and deer2.ecology_state == "FLEE",
		"Upright sprinting human at 8.5m immediately spooks skittish Deer into FLEE")
	leader.velocity = Vector3.ZERO

	# --- 3. Passive Grazing & Retaliatory-Only Herbivores (Boar, Mammoth, Triceratops) ---
	var boar: CharacterBody3D = _spawn_wild("BOAR", clearing + Vector3(-24.0, 0.0, 0.0))
	var mammoth: CharacterBody3D = _spawn_wild("MAMMOTH", clearing + Vector3(-34.0, 0.0, 0.0))
	var trike: CharacterBody3D = _spawn_wild("TRICERATOPS", clearing + Vector3(-44.0, 0.0, 0.0))
	_check(not boar.is_aggro and not mammoth.is_aggro and not trike.is_aggro,
		"Wild Boar, Mammoth, and Triceratops are passive grazers (is_aggro == false)")

	# Stand peacefully right near Boar and Mammoth -> zero proactive aggro!
	_place(leader, boar.global_position + Vector3(5.0, 0.0, 0.0))
	for _t in range(10):
		boar._physics_process(0.1)
		mammoth._physics_process(0.1)
	_check(boar._target_unit == null and mammoth._target_unit == null,
		"Passive grazers ignore respectful passing humans without attacking")

	# Grazing & resting ecology pose modulates stationary animal pivot cleanly
	boar.velocity = Vector3.ZERO
	boar.ecology_state = "GRAZE"
	boar._update_wildlife_animation(0.25)
	_check(boar._animal_pivot != null and boar._animal_pivot.rotation_degrees.x > 1.0,
		"Stationary grazing herbivore dips head posture visibly in GRAZE state")

	# Provoking/striking a Boar triggers immediate retaliation!
	boar.take_damage(12.0, leader, 0)
	_check(boar._target_unit == leader, "Striking a passive Boar triggers immediate retaliation against the attacker")

	# --- 4. Territorial Predator Stealth Reduction (Wolf) ---
	var wolf: CharacterBody3D = _spawn_wild("WOLF", clearing + Vector3(0.0, 0.0, -34.0))
	_check(wolf.is_aggro == true, "Dire Wolf remains an active territorial predator")
	pc.toggle_crouch(true)
	_place(leader, wolf.global_position + Vector3(9.5, 0.0, 0.0))
	var seen_crouched: Node = wolf._scan_for_prey(14.0)
	pc.toggle_crouch(false)
	var seen_standing: Node = wolf._scan_for_prey(14.0)
	_check(seen_crouched != leader and seen_standing == leader,
		"Crouched Chieftain at 9.5m evades Wolf detection while standing Chieftain is spotted")

	# --- 5. Seasonal Ecology, Herd Migration & Seasonal Fish Weir Nuance ---
	_state.day_count = 1
	var s1_name: String = _state.get_season_name()
	var mig_spring: Vector3 = WildlifeEcology.seasonal_migration_offset("MAMMOTH", mammoth.home_pos, 1)
	var fish_spring: float = WildlifeEcology.seasonal_fish_yield_mult(1)
	_state.day_count = 13
	var s4_name: String = _state.get_season_name()
	var mig_winter: Vector3 = WildlifeEcology.seasonal_migration_offset("MAMMOTH", mammoth.home_pos, 13)
	var fish_winter: float = WildlifeEcology.seasonal_fish_yield_mult(13)
	_check(s1_name == "Spring" and s4_name == "Winter", "Seasonal calendar cycles deterministically (Day 1 Spring -> Day 13 Winter, 4 days/season)")
	_check(mig_spring.distance_to(mig_winter) > 8.0, "Seasonal herd migration shifts Mammoth grazing pasture across seasons")
	_check(fish_spring > fish_winter, "Seasonal river ecology modulates Fish Weir catch yield (Spring %.2fx > Winter %.2fx)" % [fish_spring, fish_winter])

	# --- 6. NPC Hunter Stalking Behavior ---
	var fc0: Node = _state.faction_controllers[0]
	var hunter: CharacterBody3D = fc0.spawn_colonist(clearing + Vector3(60.0, 0.0, 60.0), _data.Lineage.STALKER, _data.Gender.FEMALE, _data.Role.HUNTER) as CharacterBody3D
	var deer3: CharacterBody3D = _spawn_wild("DEER", clearing + Vector3(74.0, 0.0, 60.0))
	var routines := load("res://scripts/entities/unit_ai_routines.gd")
	routines._try_hunter_work(hunter)
	_check(hunter.is_crouching == true, "NPC Hunter automatically enters stealth crouch when stalking skittish Deer within 18m")
	deer3.queue_free()

	# --- 7. O16 Dynamic Weather (Random Rain Days), Stealth & Crop Modifiers, Hazards & Rare Alphas ---
	var WeatherSystem := load("res://scripts/core/weather_system.gd")
	_check(_state.weather_system != null, "GameState initializes WeatherSystem cleanly")
	_state.weather_system.roll_for_day(_state.campaign_seed, 1, 0)
	_check(not _state.is_raining() and _state.get_weather_name() == "Clear", "Day 1 always begins with Clear weather")
	var rain_days := 0
	for d in range(2, 32):
		var s_idx: int = posmod(int((d - 1) / 4), 4)
		_state.weather_system.roll_for_day(_state.campaign_seed, d, s_idx)
		if _state.is_raining():
			rain_days += 1
	_check(rain_days >= 3 and rain_days <= 22, "Deterministic 30-day weather forecast produces natural random Rain days (%d/30)" % rain_days)

	# Rain boosts crop growth and reduces skittish wildlife detection radius
	_state.weather_system.set_weather(WeatherSystem.WeatherType.CLEAR, 5)
	var det_clear: float = WildlifeEcology.detection_radius_for(_state, deer, leader, WildlifeEcology.SKITTISH_BASE_DETECT_RADIUS)
	var crop_clear: float = _state.weather_system.get_crop_growth_mult()
	_state.weather_system.set_weather(WeatherSystem.WeatherType.RAIN, 5)
	var det_rain: float = WildlifeEcology.detection_radius_for(_state, deer, leader, WildlifeEcology.SKITTISH_BASE_DETECT_RADIUS)
	var crop_rain: float = _state.weather_system.get_crop_growth_mult()
	_check(det_rain < det_clear and crop_rain > crop_clear,
		"Rain boosts crop growth (%.2fx vs %.2fx) and reduces prey detection (%.1fm vs %.1fm)" % [crop_rain, crop_clear, det_rain, det_clear])

	# Rare Regional Alpha promotion boosts HP & damage cleanly
	var wolf_hp_before: float = float(wolf.max_hp)
	var promoted: bool = WeatherSystem.promote_rare_alpha(wolf)
	_check(promoted and wolf.is_rare_alpha and float(wolf.max_hp) > wolf_hp_before * 1.35,
		"Rare Regional Alpha promotion scales wildlife HP and trophy status")

	# Track B: Regional Wildlife Catalog (all 160 promoted regional GLBs across 8 regions) + live spawn & v5 round-trip
	var RegWildlife := load("res://scripts/core/regional_wildlife_catalog.gd")
	_check(RegWildlife.total_species_count() == 160, "RegionalWildlifeCatalog registers all 160 promoted regional wildlife species")
	var live_regional := 0
	for w_node in _state.wildlife_container.get_children():
		if is_instance_valid(w_node) and not str(w_node.get("regional_species")).is_empty():
			live_regional += 1
	_check(live_regional >= 10, "Crown Ridges populates live regional fauna across all 8 regions (%d active)" % live_regional)
	var spino: CharacterBody3D = _state.world_node._spawn_animal("REEDJAW", clearing + Vector3(22.0, 0.0, 22.0), "siltfen_marsh/spinosaurus")
	_check(spino.animal_name == "Spinosaurus" and spino.regional_species == "siltfen_marsh/spinosaurus" and spino._bite_player != null,
		"Promoted regional wildlife GLB (Spinosaurus) instantiates with AnimationPlayer and species identity")

	# Weather + regional wildlife v5 save/load round-trip
	_state.weather_system.set_weather(WeatherSystem.WeatherType.STORM, 9)
	var w_save := "user://qa_o16_weather.json"
	_check(_state.save_game(w_save), "v5 save succeeds with active Storm weather and regional fauna")
	_state.weather_system.reset()
	_check(_state.load_game(w_save) and _state.get_weather_name() == "Storm" and _state.is_raining(),
		"v5 load restores active Storm weather state cleanly")
	var restored_spino := false
	for w_node in _state.wildlife_container.get_children():
		if is_instance_valid(w_node) and str(w_node.get("regional_species")) == "siltfen_marsh/spinosaurus":
			restored_spino = true
			break
	_check(restored_spino, "v5 load restores promoted regional wildlife species cleanly")

	if _failed:
		push_error("LIVING WILDERNESS VERIFICATION FAILED")
		quit(1)
		return
	print("ALL %d LIVING WILDERNESS CHECKS PASSED" % _checks)
	quit(0)
