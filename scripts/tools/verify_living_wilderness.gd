extends SceneTree
## Forward+ verification suite for Phase O16 â€” The Living Wilderness.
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

	_verify_phase_six_winter(_state.get_faction_leader(0))

	if _failed:
		push_error("LIVING WILDERNESS VERIFICATION FAILED")
		quit(1)
		return
	print("ALL %d LIVING WILDERNESS CHECKS PASSED" % _checks)
	quit(0)


func _verify_phase_six_winter(leader: CharacterBody3D) -> void:
	var seasonal: Script = load("res://scripts/systems/seasonal_surface.gd")
	var world: Node = _state.world_node
	var tree: Node3D
	var berry: Node3D
	for resource: Node3D in _state.resources_container.get_children():
		if resource.get_meta("node_type", "") == "TREE" and tree == null:
			tree = resource
		if resource.get_meta("node_type", "") == "BERRY_BUSH" and resource.get_meta("seasonal_pick", 0) % 8 != 0 and berry == null:
			berry = resource
	if not _check(tree != null and berry != null and leader != null, "Reload restores the leader and authored harvest roots"):
		return
	_verify_shared_gather_eligibility()
	var origin := tree.global_position
	var base := tree.get_child(0)
	var frost: Node3D = world._seasonal_deposits["frostcap"]
	_place(leader, frost.global_position)
	for day: int in [1, 5, 9, 13]:
		_state.day_count = day
		world._refresh_season()
		var visual := tree.get_node_or_null("SeasonVisual") as Node3D
		_check(tree.global_position == origin and tree.get_meta("node_type") == "TREE"
			and tree.get_child(0) == base and ((day == 5 and visual == null) or (day != 5 and visual != null)),
			"Day %d swaps the pine presentation in place with a stable harvest type" % day)
		if day == 9:
			world.update_signature_prompts(leader)
			_check(not frost.get_node("Prompt").visible, "Frostcap has no gather prompt in Autumn")
	_check(berry.get_node("SeasonVisual").get_meta("id") == "berry_thicket_snow", "Round 2 snow thicket is the default")
	_check(world._seasonal_deposits.size() == 8 and world._seasonal_props.size() == 4, "All season and quarry sites are in the live world")
	world.update_signature_prompts(leader)
	_check(frost.get_node("Prompt").visible, "Winter Frostcap exposes its gather prompt")
	var food: float = _state.factions[0]["resources"]["food"]
	var preferences: Node = root.get_node("Preferences")
	var interact_key: int = preferences.get_keybind("interact")
	var prompt: Label3D = frost.get_node("Prompt")
	_check(prompt.text.contains("[%s]" % preferences.keybind_text("interact")), "Seasonal prompt shows the current Interact binding")
	preferences.set_keybind("interact", KEY_L)
	world.update_signature_prompts(leader)
	_check(prompt.visible and prompt.text.contains("[L]"), "Visible seasonal prompt updates when Interact is rebound")
	var interact_event := InputEventKey.new()
	interact_event.keycode = KEY_L
	interact_event.pressed = true
	_state.player_controller._unhandled_input(interact_event)
	_check(_state.factions[0]["resources"]["food"] == food + 5.0
		and _state.seasonal_deposits_collected.get("frostcap", false), "Rebound Interact gathers Frostcap into the existing food resource")
	preferences.set_keybind("interact", interact_key)
	world.update_signature_prompts(leader)
	_check(not frost.get_node("Prompt").visible and not _state.collect_seasonal_deposit(leader, frost),
		"An exhausted deposit stops showing a gather prompt and cannot pay twice")
	var found := {}
	for animal: Node in _state.wildlife_container.get_children():
		if animal.animal_type in seasonal.WINTER_TYPES:
			found[animal.animal_type] = animal
	_check(found.size() == 2, "Winter starts both encounters on their regional routes")
	if found.size() == 2:
		var alpha: Node3D = found["WINTER_MAMMOTH_ALPHA"]
		var rhino: Node3D = found["WOOLLY_RHINOCEROS"]
		var alpha_scale := alpha.scale
		_check(alpha.is_rare_alpha and alpha.scale.is_equal_approx(Vector3.ONE * 1.2) and
			not _state.weather_system.promote_rare_alpha(alpha) and alpha.scale == alpha_scale, "Winter mammoth applies the rare-alpha scale once")
		_check(rhino._bite_player != null and rhino._bite_player.has_animation(&"Charge") and not rhino.is_rare_alpha,
			"Rhino uses its winter rig and ordinary grazer rewards")
		_verify_r2_winter_ground(found)
	_verify_r1_seasons()
	world._spawn_winter_encounters()
	_check(_state.wildlife_container.get_children().filter(func(x: Node) -> bool:
		return x.animal_type in seasonal.WINTER_TYPES).size() == 2, "Repeated winter refresh does not duplicate encounters")
	var winter_count: int = _state.wildlife_container.get_children().filter(func(x: Node) -> bool:
		return x.animal_type in seasonal.WINTER_TYPES).size()
	_state.day_count = 17
	world._refresh_season()
	var winter_alpha: Node = found.get("WINTER_MAMMOTH_ALPHA")
	var alpha_hp: float = winter_alpha.hp if winter_alpha != null else 0.0
	if winter_alpha != null:
		winter_alpha.take_damage(1.0, leader, 0)
	_check(winter_alpha != null and winter_alpha.hp < alpha_hp and not winter_alpha.is_dead,
		"Surviving winter wildlife remains huntable after the calendar leaves Winter")
	_state.day_count = 29
	world._refresh_season()
	_check(_state.winter_encounter_year == 1 and _state.wildlife_container.get_children().filter(func(x: Node) -> bool:
		return x.animal_type in seasonal.WINTER_TYPES).size() == winter_count,
		"Next Winter keeps the same two saved encounters without duplicates")


## 6R R2: each winter encounter waits on visible snow beside its road, on gentle ground clear of dressing, at the
## same seeded spot every time it is asked for.
func _verify_r2_winter_ground(found: Dictionary) -> void:
	var seasonal: Script = load("res://scripts/systems/seasonal_surface.gd")
	var spawners: Script = load("res://scripts/systems/world_spawners.gd")
	var world: Node = _state.world_node
	var appearance: Variant = world.get("_appearance")
	var source: Resource = _state.valley_layout.source
	for i in seasonal.WINTER_TYPES.size():
		var species: String = seasonal.WINTER_TYPES[i]
		var animal: Node3D = found[species]
		var spot: Vector3 = spawners.winter_encounter_ground(world, i)
		var again: Vector3 = spawners.winter_encounter_ground(world, i)
		var xz := Vector2(spot.x, spot.z)
		var line: PackedVector2Array = source.item_by_id(source.routes, seasonal.WINTER_ROUTES[i])["line"]
		var road := INF
		for j in range(1, line.size()):
			road = minf(road, Geometry2D.get_closest_point_to_segment(xz, line[j - 1], line[j]).distance_to(xz))
		_check(spot.is_finite() and spot == again and source.region_at(xz) == seasonal.WINTER_REGIONS[i]
			and appearance.snow_coverage_at(xz, spot.y) >= seasonal.WINTER_SNOW_COVERAGE and road <= 40.0
			and str(world.footprint_obstruction(spot, seasonal.WINTER_CLEAR_M)).is_empty(),
			"%s waits on visible snow %.0f m from %s, clear of dressing, at a repeatable spot" % [species, road, seasonal.WINTER_ROUTES[i]])
		var at := Vector2(animal.global_position.x, animal.global_position.z)
		_check(at.distance_to(xz) < 30.0, "%s was restored near its winter spot (%.1f m)" % [species, at.distance_to(xz)])


## 6R R1: the terrain ground, the broadleaf dressing and the snowline follow the calendar.
func _verify_r1_seasons() -> void:
	var world: Node = _state.world_node
	var dressing: Node = world.get("_regional_dressing")
	var material: ShaderMaterial = world.get("_terrain_material")
	var appearance: Variant = world.get("_appearance")
	var saved_day: int = _state.day_count
	var colours := []
	for day: int in [1, 5, 9, 13]:
		_state.day_count = day
		world._refresh_season()
		var ground: Vector4 = material.get_shader_parameter("season_ground")
		colours.append([dressing.season, ground, float(material.get_shader_parameter("season_rime")),
			material.get_shader_parameter("winter_snow_enabled") == true])
	_check(colours[0][0] == 0 and colours[3][0] == 3 and colours[1][1] == Vector4(1, 1, 1, 0) and colours[3][1].w > 0.4
		and colours[3][2] > 0.0 and colours[2][2] == 0.0 and colours[3][3] and not colours[2][3],
		"Seasonal ground, rime and snow follow the calendar on the terrain material")
	var summer := Color(0.18, 0.36, 0.13)
	var autumn: Color = dressing.season_color(summer, "oak", 2)
	var winter: Color = dressing.season_color(summer, "oak", 3)
	_check(dressing.seasonal_material_count() >= 6 and autumn.r > autumn.g and winter.r > winter.g
		and winter.get_luminance() < 0.35 and dressing.season_color(summer, "oak", 1) == summer,
		"Broadleaf canopies turn russet in autumn and dull brown, never pale, in winter (%d materials)" % dressing.seasonal_material_count())
	var source: Resource = _state.valley_layout.source
	var nav: RefCounted = _state.get_overhaul_navigation()
	var line: PackedVector2Array = source.item_by_id(source.routes, "home_ridge_main")["line"]
	var end: Vector2 = line[line.size() - 1]
	var end_ground: Vector3 = nav.ground(Vector3(end.x, 0.0, end.y))
	_check(appearance.snow_coverage_at(end, end_ground.y) >= 0.5,
		"Winter snow reaches the end of the camp-to-ridge road (%.0f m)" % end_ground.y)
	_state.day_count = saved_day
	world._refresh_season()


func _verify_shared_gather_eligibility() -> void:
	var gathering: Script = load("res://scripts/core/gathering_rules.gd")
	var guide: Script = load("res://scripts/core/awakening_guide.gd")
	var saved_claims: Dictionary = _state.seasonal_deposits_collected.duplicate(true)
	_state.day_count = 1
	_state.world_node._refresh_season()
	_state.seasonal_deposits_collected["fairy_ring"] = true
	var origin := Vector3(5000.0, 0.0, 5000.0)
	var scenery := Node3D.new()
	scenery.set_meta("node_type", "SEASONAL_SCENERY")
	scenery.position = origin + Vector3(1.0, 0.0, 0.0)
	_state.resources_container.add_child(scenery)
	var hidden := Node3D.new()
	hidden.set_meta("node_type", "BERRY_BUSH")
	hidden.position = origin + Vector3(2.0, 0.0, 0.0)
	_state.resources_container.add_child(hidden)
	hidden.hide()
	var out_of_season := Node3D.new()
	out_of_season.set_meta("node_type", "SEASONAL_DEPOSIT")
	out_of_season.set_meta("deposit_id", "frostcap")
	out_of_season.position = origin + Vector3(3.0, 0.0, 0.0)
	_state.resources_container.add_child(out_of_season)
	var claimed := Node3D.new()
	claimed.set_meta("node_type", "SEASONAL_DEPOSIT")
	claimed.set_meta("deposit_id", "fairy_ring")
	claimed.position = origin + Vector3(4.0, 0.0, 0.0)
	_state.resources_container.add_child(claimed)
	var queued := Node3D.new()
	queued.set_meta("node_type", "BERRY_BUSH")
	queued.position = origin + Vector3(5.0, 0.0, 0.0)
	_state.resources_container.add_child(queued)
	queued.queue_free()
	var valid := Node3D.new()
	valid.set_meta("node_type", "BERRY_BUSH")
	valid.position = origin + Vector3(8.0, 0.0, 0.0)
	_state.resources_container.add_child(valid)
	_check(not gathering.can_harvest(scenery, _state) and not gathering.can_harvest(hidden, _state)
		and not gathering.can_harvest(out_of_season, _state) and not gathering.can_harvest(claimed, _state)
		and not gathering.can_harvest(queued, _state),
		"Shared harvest rules reject scenery, hidden, out-of-season, claimed and queued nodes")
	_check(guide._find_nearest_resource(_state, origin) == valid,
		"Awakening Guide skips a closer unusable object for the nearest harvestable resource")
	_state.seasonal_deposits_collected = saved_claims
	for node: Node3D in [scenery, hidden, out_of_season, claimed, valid]:
		if is_instance_valid(node) and not node.is_queued_for_deletion():
			if node.get_parent() != null:
				node.get_parent().remove_child(node)
			node.queue_free()
