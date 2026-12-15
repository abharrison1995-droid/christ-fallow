extends SceneTree
## O7 acceptance through live Crown Ridges, the confirmation card, and v5 restore.

const Seasonal = preload("res://scripts/systems/seasonal_surface.gd")
const Placement = preload("res://scripts/core/world_placement.gd")
const Layout = preload("res://scripts/core/world_layout.gd")
const World = preload("res://scripts/core/overhaul_world_layout.gd")
const TimeHarness = preload("res://scripts/tools/time_harness.gd")
const Farming = preload("res://scripts/core/farming_rules.gd")
const HitZones = preload("res://scripts/entities/wildlife_hit_zones.gd")
const Data = preload("res://scripts/core/game_data.gd")
const Save = preload("res://scripts/core/campaign_save.gd")
const MID_EVENT := "user://o7-mid-event.json"
const PROGRESS := "user://o7-shrine-progress.json"
const LEGACY := "user://o7-older-v5.json"

var _state: Node
var _main: Node
var _world: Node
var _failures := 0
var _passes := 0
var _out_dir := ""


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace(String.chr(92), "/").rstrip("/")
	if not _check(not scratch.is_empty() and OS.get_user_data_dir().replace(String.chr(92), "/").begins_with(scratch + "/")
			and RenderingServer.get_rendering_device() != null, "Isolated campaign data and Forward+"):
		quit(1)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			_out_dir = arg.trim_prefix("--out-dir=")
	_state = root.get_node("GameState")
	await _mount()
	var placements := _verify_placement()
	if not placements.is_empty():
		_verify_flyer_routes()
	if not placements.is_empty() and "--mount-wildlife" not in OS.get_cmdline_user_args():
		await _verify_landmarks_and_apexes()
		await _verify_shrines(placements)
		await _verify_road_cadence()
		_verify_seasonal_dressing()
	_unmount()
	await process_frame
	if _failures == 0:
		print("O7 WORLD SYSTEMS VERIFICATION PASSED (%d checks)" % _passes)
	quit(0 if _failures == 0 else 1)


func _verify_seasonal_dressing() -> void:
	var nav: RefCounted = _state.get_overhaul_navigation()
	var point: Vector3 = _state.valley_layout.camp_position(0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 614
	point = Placement.dry_point(nav, _state.valley_layout, point, 25.0, 40.0, rng)
	var outpost: StaticBody3D = _state.faction_controllers[0].spawn_building("OUTPOST", point, 0.0, true)
	var props: Node3D = outpost._settlement_props
	if not _check(props != null and props.get_child_count() == 3, "A functioning outpost has its three promoted dressing pieces"):
		return
	for prop: Node3D in props.get_children():
		var cell: Vector2i = nav.world_to_cell(prop.global_position)
		_check(not nav.is_cell_blocked(cell) and prop.position.z < outpost.physics_reach
			and prop.find_children("*", "CollisionObject3D", true, false).is_empty(),
			"%s stays clear of the approach and nav obstacles" % prop.name)
	var before := _resource_points()
	var day: int = _state.day_count
	_state.day_count = 9
	_world._refresh_season()
	_check(_resource_points() == before, "Autumn keeps authored resource IDs, positions, and facing")
	_state.day_count = day
	_world._refresh_season()


func _mount() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await process_frame
	_world = _state.world_node


func _unmount() -> void:
	_state.end_campaign()
	root.remove_child(_main)
	_main.queue_free()


func _verify_placement() -> Dictionary:
	var previous: Dictionary = {}
	for campaign_seed in [147, 793, 2041, 147]:
		if not _check(_state.start_new_campaign("Edda", "Roadkeepers", Data.Lineage.CRAG_BORN,
				Layout.DEFAULT_ID, true, campaign_seed), "Start Crown Ridges with seed %d" % campaign_seed):
			return {}
		var layout: RefCounted = _state.valley_layout
		var nav: RefCounted = _state.valley_nav
		var source: Resource = layout.source
		var sites: Dictionary = _state.shrines.sites
		var camp: Vector3 = _state.factions[5]["camp_position"]
		var nomad_zone := false
		for cave in ["hollow_jaw_bone_cave", "high_throat_bone_cave", "hollow_bark_cave"]:
			var anchor: Dictionary = source.item_by_id(source.landmarks, cave)
			var distance := Vector2(camp.x, camp.z).distance_to(anchor["at"])
			nomad_zone = nomad_zone or (distance >= 24.0 and distance <= 95.0
				and source.region_at(Vector2(camp.x, camp.z)) == anchor["region"])
		_check(nomad_zone and Placement.is_dry(nav, camp), "Seed %d nomad camp stays in an authored cave zone" % campaign_seed)
		var opening := PackedVector3Array()
		var leader: Node3D = _state.get_faction_leader(0)
		for unit in _state.get_faction_units(-1):
			opening.append(unit.global_position)
		_check(opening.size() == 6 and Array(opening).all(func(point: Vector3) -> bool:
				return source.awakening_area.has_point(Vector2(point.x, point.z)) and nav.can_traverse(leader.global_position, point)),
				"Seed %d has six reachable wanderers inside Awakening" % campaign_seed)
		var herds := _herd_points()
		var mount_wildlife := _verify_mount_wildlife(campaign_seed)
		_check(herds.size() >= 40 and herds.all(func(point: Vector3) -> bool: return _in_habitat(point)),
			"Seed %d herds populate dry ground within their regions and habitat bounds (%d animals)" % [campaign_seed, herds.size()])
		_check(_verify_scatter(), "Seed %d applies regional node counts on dry terrain" % campaign_seed)
		var events: Array = []
		var valid_sites := sites.size() >= 12 and sites.size() <= 16
		for id in sites:
			var site: Dictionary = source.item_by_id(source.shrine_candidates, id)
			var at: Vector2 = site["at"]
			events.append(sites[id]["event"])
			valid_sites = valid_sites and Placement.is_dry(nav, layout.at(at)) and source.colonies.all(func(colony: Dictionary) -> bool:
				return at.distance_to(colony["at"]) >= 300.0)
		_check(valid_sites and Placement.EVENTS.values().all(func(kinds: Array) -> bool: return events.has(kinds[0]) and events.has(kinds[1])),
			"Seed %d selects %d authored shrines ≥300 m from colonies and offers all four events" % [campaign_seed, sites.size()])
		var snapshot := {"camp": camp, "wanderers": opening, "resources": _resource_points(),
			"herds": herds, "mount wildlife": mount_wildlife, "shrines": sites.duplicate(true)}
		if previous.has(campaign_seed):
			_check(previous[campaign_seed] == snapshot, "Repeated seed reproduces camp, opening recruits, resources, herd homes and shrines")
		elif not previous.is_empty():
			for key in snapshot:
				_check(snapshot[key] != previous[147][key], "Changing seed varies %s" % key)
		previous[campaign_seed] = snapshot

	var new_recruits := PackedFloat32Array()
	for day in [2, 6, 10]:
		var before: Array = _state.get_faction_units(-1).duplicate()
		_state.day_count = day
		_state._on_new_day()
		var band := Placement.wanderer_range(day)
		var daily_count := 0
		var sum := 0.0
		var correct := true
		var origin: Vector3 = _state.valley_layout.camp_position(0)
		for unit in _state.get_faction_units(-1):
			if before.has(unit):
				continue
			var distance := Vector2(unit.global_position.x - origin.x, unit.global_position.z - origin.z).length()
			sum += distance
			daily_count += 1
			correct = correct and distance >= band.x and distance <= band.y
		new_recruits.append(sum / maxf(1.0, daily_count))
		_check(correct and daily_count == 2, "Day %d places two recruits in the %.0f–%.0f m band" % [day, band.x, band.y])
	_check(new_recruits[0] < new_recruits[1] and new_recruits[1] < new_recruits[2], "Later-day recruits spread farther from Awakening")
	# A band emptied during these midnights can re-form at a spare site, and its forage patch moves with it.
	previous[147]["resources"] = _resource_points()
	return previous[147]


func _resource_points() -> Array:
	var points: Array = []
	for resource in _state.resources_container.get_children():
		points.append([resource.get_meta("node_type"), resource.global_position, resource.rotation.y])
	return points


func _herd_points() -> Array:
	var points: Array = []
	for animal in _state.wildlife_container.get_children():
		# The Glassfin (Job 33) holds a lone marsh territory, not a herd: verify_glassfin checks its lair.
		if not animal.regional_apex and animal.regional_species.is_empty() and animal.animal_type != "GLASSFIN" \
				and not Farming.BLOCKOUT_SEATS.has(animal.animal_type) and not animal.animal_type in Seasonal.WINTER_TYPES:
			points.append(animal.home_pos)
	return points


func _verify_mount_wildlife(campaign_seed: int) -> Array:
	var layout: RefCounted = _state.valley_layout
	var nav: RefCounted = _state.get_overhaul_navigation()
	var nests := Placement.flyer_nests(nav, layout, campaign_seed, Layout.SCAN_RANGE_LIVESTOCK)
	var locations: Array = []
	var counts := {"ridge": 0, "badlands": 0, "AZHDARCHID": 0, "TERATORN": 0}
	var checked_profiles := {}
	for animal in _state.wildlife_container.get_children():
		var species: String = animal.animal_type
		if not Farming.BLOCKOUT_SEATS.has(species):
			continue
		var point: Vector3 = animal.global_position
		var region: String = layout.source.region_at(Vector2(point.x, point.z))
		locations.append([species, point])
		if species == "TRICERATOPS":
			_check(Placement.TRICERATOPS_HERDS.has(region) and Placement.is_dry(nav, point),
				"Triceratops spawns on dry Ridge or Badlands ground")
			if counts.has(region):
				counts[region] += 1
		else:
			counts[species] += 1
			var site_matches := nests.any(func(site: Dictionary) -> bool:
				return site["species"] == species and point.is_equal_approx(site["position"]))
			_check(site_matches and animal.has_node("Nest") and not animal.can_interact(0),
				"%s spawns at its grounded nest and cannot be tamed yet" % species)
		if not checked_profiles.has(species):
			_verify_mount_blockout(animal, species)
			checked_profiles[species] = true
	_check(counts == {"ridge": 3, "badlands": 3, "AZHDARCHID": 2, "TERATORN": 2},
		"Seed %d populates two Triceratops herds and two nests per flyer (%s)" % [campaign_seed, counts])
	return locations


func _verify_mount_blockout(animal: Node3D, species: String) -> void:
	var seat := animal.find_child("Seat", true, false) as Marker3D
	_check(seat != null and animal.to_local(seat.global_position).distance_to(Farming.BLOCKOUT_SEATS[species]) < 0.001,
		"%s has the approved actor-local saddle position" % species)
	var hit_zones: RefCounted = animal._hit_zones
	for zone in [HitZones.Zone.HEAD, HitZones.Zone.BODY, HitZones.Zone.LEGS]:
		var center: Vector3 = hit_zones.center(zone, Vector3.INF)
		if not _check(center != Vector3.INF, "%s has a projectile volume for zone %d" % [species, zone]):
			continue
		var hit: Dictionary = animal.projectile_contact(center - Vector3.RIGHT * 2.0, center + Vector3.RIGHT * 2.0)
		_check(hit.get("zone", -1) == zone, "%s resolves projectile zone %d (actual %s at %s)" % [species, zone, hit.get("zone"), center])


func _verify_flyer_routes() -> void:
	var nav: RefCounted = _state.get_overhaul_navigation()
	var layout: RefCounted = _state.valley_layout
	var leader: Node3D = _state.get_faction_leader(0)
	var nests := Placement.flyer_nests(nav, layout, _state.campaign_seed, Layout.SCAN_RANGE_LIVESTOCK)
	var queries: Array[int] = []
	for site in nests:
		var pos: Vector3 = site["position"]
		var approach: Vector3 = site["approach"]
		var road: Vector3 = site["road"]
		_check(pos.distance_to(approach) <= Layout.SCAN_RANGE_LIVESTOCK and Placement.is_dry(nav, approach)
			and nav.can_traverse(road, approach), "%s has a dry taming spot connected to its rim road" % site["species"])
		queries.append(nav.request_path(leader.global_position, approach))
	nav.finish_routes_in_poll = true
	nav.poll()
	nav.finish_routes_in_poll = false
	for i in range(queries.size()):
		var result: Variant = nav.take_path(queries[i])
		_check(result != null and not (result["path"] as PackedVector3Array).is_empty()
			and (result["path"] as PackedVector3Array)[-1].distance_to(nests[i]["approach"]) < 0.1,
			"%s has a complete ground route from Awakening" % nests[i]["species"])


func _in_habitat(point: Vector3) -> bool:
	var layout: RefCounted = _state.valley_layout
	var at := Vector2(point.x, point.z)
	var region: String = layout.source.region_at(at)
	for territory in layout.wildlife_territories():
		if at.distance_to(territory[1]) <= 48.01 and layout.source.region_at(territory[1]) == region:
			return Placement.is_dry(_state.valley_nav, point)
	return false


func _verify_scatter() -> bool:
	var types := ["TREE", "STONE", "FLINT", "BERRY_BUSH"]
	var layout: RefCounted = _state.valley_layout
	for region in layout.source.regions:
		var anchor: Vector2 = region["at"]
		var counts := [0, 0, 0, 0]
		for resource in _state.resources_container.get_children():
			var point: Vector3 = resource.global_position
			var xz := Vector2(point.x, point.z)
			var index := types.find(resource.get_meta("node_type"))
			var dist := xz.distance_to(anchor)
			if index >= 0 and dist >= 80.0 and dist <= 250.0 and layout.source.region_at(xz) == region["id"]:
				if not Placement.is_dry(_state.valley_nav, point):
					return false
				counts[index] += 1
		var minimum: Array = Placement.RESOURCE_COUNTS[region["id"]]
		for i in range(counts.size()):
			if counts[i] < minimum[i]:
				return false
	return true


func _verify_landmarks_and_apexes() -> void:
	var layout: RefCounted = _state.valley_layout
	var sites: Node = _world._world_sites
	var source: Resource = layout.source
	var caves: Array = _state.resources_container.get_children().filter(func(node): return node.get_meta("node_type") == "CAVEMAN_CAVE")
	_check(source.landmarks.size() == 48 and sites.landmarks.size() + caves.size() + 1 == 48,
		"All 48 named landmarks are represented in the live world")
	_check(sites.landmarks["the_splitstone_arch"].find_children("*", "CollisionShape3D", true, false).size() == 3,
		"Megalith arch has split colliders and a walkable gap")
	var beacons: Array = _world.get_node("Terrain/Landmarks").get_children().filter(func(node): return node is StaticBody3D)
	_check(beacons.size() == layout.river_crossings().size() * 2 and source.region_at(Vector2(
		layout.obsidian_cache_position.x, layout.obsidian_cache_position.z)) == "badlands",
		"Antler Beacons mark major ford banks and the cache is in the Badlands")
	_check(caves.size() == 4 and layout.cave_positions.all(func(at: Vector3) -> bool:
		return caves.any(func(cave: Node3D) -> bool:
			return cave.global_position == at and not cave.find_children("*", "CollisionShape3D", true, false).is_empty())),
		"All four authored wild-region and border cave positions have live collidable models")

	var leader: Node3D = _state.get_faction_leader(0)
	var spring: Node3D = sites.landmarks["hearthspring"]
	_place(leader, spring.global_position)
	leader.hp = leader.max_hp - 20.0
	await _frames(25)
	_check(leader.hp > leader.max_hp - 20.0, "Hearthspring restores the chieftain's HP during a visit")
	var vista: Node3D = sites.landmarks["valley_crown_vista"]
	var surveyed: Vector3 = vista.global_position + Vector3(173, 0, 0)
	_check(not _state.map_exploration.is_explored(surveyed), "Ground beyond the chieftain's view starts unexplored")
	_place(leader, vista.global_position + Vector3(0, 0, -2))
	await _frames(25)
	_check(_state.map_exploration.is_explored(surveyed) and not _state.map_exploration.is_visible(surveyed)
		and _state.factions[0]["xp_milestones"].has("landmark:valley_crown_vista"),
		"The named vista grants discovery XP and reveals explored ground without revealing live enemies")
	var tar: Node3D = sites.landmarks["tusk_sink"]
	_place(leader, tar.global_position + Vector3(0, 0, 3.2))
	var hp: float = leader.hp
	await _frames(25)
	_check(_world.landmark_movement_multiplier(leader) < 1.0 and leader.hp < hp, "Tusk Sink slows and damages a chieftain standing in the tar")

	var apexes: Array = _state.wildlife_container.get_children().filter(func(animal): return animal.regional_apex)
	_check(apexes.size() == 8, "Crown Ridges spawns eight regional apexes")
	for animal in apexes:
		var point: Vector3 = animal.home_pos
		var region: String = source.region_at(Vector2(point.x, point.z))
		var markers: Array[Node] = animal._visual_root.find_children("HitZone_*", "MeshInstance3D", true, false)
		var zones := ["Head", "Body", "Legs"]
		_check(Placement.APEXES.has(region) and Placement.APEXES[region][0] == animal.animal_type and zones.all(func(zone: String) -> bool:
				return markers.any(func(marker: Node) -> bool:
					return marker.name.begins_with("HitZone_" + zone) and marker.get_parent() is BoneAttachment3D)),
			"%s has a fixed %s lair and bone-parented head, body and leg hit zones" % [animal.animal_name, region])
	var map: Control = _state.hud_controller._world_map
	var embercrest: Node3D = apexes.filter(func(animal): return animal.animal_type == "EMBERCREST_RAPTOR").front()
	var hidden: bool = not map._shows_regional_apex(embercrest, _state.map_exploration)
	_state.map_exploration.reveal_area(embercrest.global_position, 45.0)
	var mapped_explored: bool = not map._shows_regional_apex(embercrest, _state.map_exploration)
	_place(leader, embercrest.global_position + Vector3(0, 0, 25))
	_state._refresh_map_sight()
	_check(hidden and mapped_explored and map._shows_regional_apex(embercrest, _state.map_exploration),
		"Embercrest appears on the map only in live sight")
	_check(_state.wildlife_container.get_children().all(func(animal): return animal.animal_type != "SANDJAW_TYRANNOSAURUS"),
		"Sandjaw stays out of the valley's wildlife roster")


func _verify_shrines(placements: Dictionary) -> void:
	var event_ids := {}
	for id in _state.shrines.sites:
		var record: Dictionary = _state.shrines.sites[id]
		if not event_ids.has(record["event"]):
			event_ids[record["event"]] = id
	var raid: String = event_ids["raid_waves"]
	var beast: String = event_ids["beast_onslaught"]
	var apex: String = event_ids["apex_hunt"]
	var hold: String = event_ids["hold_the_ritual"]
	var overlay: Control = _state.hud_controller._overlays
	var pos: Vector3 = _world.shrine_interact_position(raid)
	var map: Control = _state.hud_controller._world_map
	_check(map._shrine_glyph(raid, pos, _state.map_exploration).is_empty(), "Map hides unexplored selected shrines")
	var leader: Node3D = _state.get_faction_leader(0)
	_place(leader, pos)
	await _frames(10)
	var pc: Node = _state.player_controller
	pc.camera_pivot.global_position = pc._get_third_person_pivot()
	pc._update_camera(0.0)
	await _frames(12)
	_check(_state.shrines.active.is_empty() and not overlay.captures_gameplay_shortcuts(), "Walking into range leaves the shrine armed and quiet")
	_key(KEY_E)
	var card: Control = overlay._confirmation
	if not _check(is_instance_valid(card), "E opens the shrine confirmation card"):
		return
	var desc: Label = card.content.get_child(0)
	_check("Danger tier" in desc.text and "Reward" in desc.text and "Tribal XP" in desc.text
		and _state.shrines.active.is_empty(), "Card shows danger and reward while no enemies are spawned")
	await _capture("shrine-confirmation")
	_key(KEY_ESCAPE)
	_check(overlay._confirmation == null and not _state.hud_controller.blocks_world_input(),
		"Cancel closes the card and returns to world input")
	var rival: Node3D = _state.get_faction_leader(1)
	_check(not _state.shrines.start(_state, raid, rival), "A rival leader cannot activate a shrine")
	if not await _activate(raid):
		return
	_check(_state.shrines.active["enemies"].all(func(unit): return unit.is_caveman), "Raid Waves opens with cave raiders")
	var enemy: Node3D = _state.shrines.active["enemies"][0]
	var fc: Node = _state.faction_controllers[0]
	var ally: Node3D = fc.spawn_colonist(enemy.global_position + Vector3(1.2, 0, 0), Data.Lineage.CRAG_BORN,
		Data.Gender.MALE, Data.Role.WARRIOR, false)
	_state.combat_command_system.issue_player_order(Data.SquadOrder.CHARGE)
	var enemy_hp: float = enemy.hp
	for tick in range(110):
		if enemy.hp < enemy_hp:
			break
		await physics_frame
	_check(enemy.hp < enemy_hp, "A chieftain Charge order lets the live warband hit a shrine raider")
	var raid_terms: Dictionary = _state.shrines.active["terms"]
	var before := _reward(raid_terms)
	_kill_wave(ally)
	_state.shrines.tick(_state, 2.6)
	if not _check(not _state.shrines.active.is_empty() and int(_state.shrines.active["wave"]) == 2
			and _state.shrines.active["enemies"].any(func(unit): return is_instance_valid(unit) and not unit.is_dead and not unit.is_caveman),
			"Second Raid Waves wave brings nomad raiders"):
		return
	while not _state.shrines.active.is_empty():
		_kill_wave(ally)
		_state.shrines.tick(_state, 2.6)
	_check(_rewarded(raid_terms, before) and _state.shrines.status(raid, _state) == "dormant",
		"Defeating every raid wave pays reward once and makes the shrine dormant")
	await _frames(7)
	var model: Node3D = _world._world_sites.shrine_models[raid]
	_check(map._shrine_glyph(raid, pos, _state.map_exploration).ends_with("_dormant")
		and model.get_node("State_Dormant").visible, "Live World Map and model report Dormant")

	if not await _activate(beast):
		return
	var terms: Dictionary = _state.shrines.active["terms"]
	var reward := _reward(terms)
	_check(_state.shrines.active["enemies"].all(func(animal):
		return Placement.HABITATS[terms["region"]].has(animal.animal_type)), "Beast Onslaught spawns regional wildlife")
	_state.shrines.tick(_state, 0.5)
	_check(_state.shrines.active.get("id") == beast and _transients() > 0,
		"Beast Onslaught ticks while living wildlife remains")
	_place(leader, terms["pos"] + Vector3(63, 0, 0))
	_state.shrines.tick(_state, 0.01)
	_check(_state.shrines.active.is_empty() and _transients() == 0 and _reward(terms) == reward,
		"Stepping beyond 60 m fails quietly and cleans up the onslaught")
	if not await _activate(beast):
		return
	var hit_points: float = leader.hp - 9.0
	leader.hp = hit_points
	leader.combat_wounds = {"bleeding": true}
	_check(_state.save_game(MID_EVENT), "Save a live encounter with partial HP and a wound")
	_check(_state.load_game(MID_EVENT), "Warm v5 load of the mid-event save")
	leader = _state.get_faction_leader(0)
	_check(_transients() == 0 and _state.shrines.active.is_empty() and _state.shrines.status(beast, _state) == "armed"
		and is_equal_approx(leader.hp, hit_points) and leader.combat_wounds.has("bleeding") and _reward(terms) == reward,
		"Warm load re-arms the onslaught, preserves HP/wounds and grants no reward")
	_check(_resource_points() == placements["resources"], "Warm v5 load preserves seeded resource placements")
	map = _state.hud_controller._world_map
	_check(map._shrine_glyph(raid, pos, _state.map_exploration).ends_with("_dormant"),
		"Warm v5 preserves the previously cleared shrine's dormant map state")
	if not await _activate(beast):
		return
	terms = _state.shrines.active["terms"]
	reward = _reward(terms)
	_kill_wave(leader)
	_state.shrines.tick(_state, 0.01)
	_check(_rewarded(terms, reward), "Clearing the regional onslaught pays its material and XP reward")

	if not await _activate(apex):
		return
	terms = _state.shrines.active["terms"]
	reward = _reward(terms)
	_check(_state.shrines.active["enemies"].size() == 1
		and _state.shrines.active["enemies"][0].animal_type == Placement.APEXES[terms["region"]][0],
		"Apex Hunt calls one named regional apex")
	leader.hp = 0.0
	_state.shrines.tick(_state, 0.01)
	leader.hp = leader.max_hp
	leader.combat_wounds.clear()
	_check(_state.shrines.active.is_empty() and _transients() == 0 and _reward(terms) == reward,
		"Chieftain KO fails the hunt quietly without a reward")
	if not await _activate(apex):
		return
	terms = _state.shrines.active["terms"]
	reward = _reward(terms)
	_kill_wave(leader)
	_state.shrines.tick(_state, 0.01)
	_check(_rewarded(terms, reward), "Winning an Apex Hunt grants gear and Arena-scaled XP")

	var prior_danger := 0
	var level: int = _state.factions[0]["level"]
	_state.factions[0]["level"] = 1
	var preview: Dictionary = _state.shrines.offer(_state, hold)
	_state.factions[0]["level"] = 12
	var high_level: Dictionary = _state.shrines.offer(_state, hold)
	_state.factions[0]["level"] = level
	_check(int(high_level["danger"]) == int(preview["danger"]) + 1 \
		and int(high_level["xp"]) >= int(preview["xp"]), "Shrine danger and Arena-tier XP scale with Tribal Level")
	for tier in range(1, 4):
		if tier > 1:
			var dormant_until := float(_state.shrines.sites[hold]["ready_at"])
			_state.day_count = int(floorf(dormant_until)) + 1
			_state.time_of_day = 7.5
		if not await _activate(hold):
			return
		terms = _state.shrines.active["terms"]
		reward = _reward(terms)
		_check(int(terms["site_rank"]) == tier and terms["resource"] == Data.signature_resource_for(terms["region"]),
			"Hold the Ritual tier %d is armed with a regional signature reward" % tier)
		_check(int(terms["danger"]) > prior_danger, "Re-arming raises encounter difficulty for tier %d" % tier)
		prior_danger = terms["danger"]
		model = _world._world_sites.shrine_models[hold]
		_check(range(1, 4).all(func(i: int) -> bool:
			return model.get_node("State_Armed/TierMark_%d" % i).visible == (i <= tier)), "Tier markers are cumulative through tier %d" % tier)
		_state.shrines.tick(_state, float(_state.shrines.active["remaining"]) * 0.65)
		_state.shrines.tick(_state, float(_state.shrines.active["remaining"]) * 0.99)
		_check(not _state.shrines.active.is_empty() and int(_state.shrines.active["wave"]) >= 2 and _reward(terms) == reward,
			"Living enemies can remain at the hold site until its timer ends")
		_state.shrines.tick(_state, 1.0)
		_check(_rewarded(terms, reward) and _transients() == 0, "Completing the timed defense grants tier %d reward exactly once" % tier)
	_check(_state.shrines.status(hold, _state) == "spent" and not _state.shrines.start(_state, hold, leader),
		"A third clear permanently spends the shrine")
	var hold_pos: Vector3 = _world.shrine_interact_position(hold)
	_check(map._shrine_glyph(hold, hold_pos, _state.map_exploration).ends_with("_spent"), "Live map displays the spent pictogram")
	_check(_state.save_game(PROGRESS), "Save spent and re-armed shrines with regional apexes")
	var raw := FileAccess.get_file_as_string(PROGRESS)
	_verify_schema(raw, hold)

	_unmount()
	await _mount()
	_check(_state.load_game(PROGRESS), "Cold load of completed shrine progression")
	map = _state.hud_controller._world_map
	_check(map._shrine_glyph(hold, hold_pos, _state.map_exploration).ends_with("_spent")
		and _state.shrines.status(raid, _state) == "armed" and _state.shrines.sites[raid]["clears"] == 1,
		"Cold load preserves spent and higher-tier re-armed map states")
	var restored_apexes: Array = _state.wildlife_container.get_children().filter(func(animal): return animal.regional_apex)
	_check(restored_apexes.size() == 8 and _resource_points() == placements["resources"]
		and _herd_points() == placements["herds"] and _state.campaign_seed == 147, "Cold v5 restores all apexes, seed, herd homes and identical resource scatter")
	_unmount()
	await _mount()
	_check(_state.load_game(MID_EVENT), "Cold load of mid-event save")
	_check(_transients() == 0 and _state.shrines.active.is_empty() and _state.shrines.status(beast, _state) == "armed",
		"Cold mid-event load also clears enemies and re-arms")
	_check(_state.load_game(LEGACY) and _state.shrines.sites.size() >= 12 and _state.campaign_seed == Placement.LEGACY_SEED,
		"Older v5 without O7 fields loads with deterministic defaults")


func _verify_schema(raw: String, hold: String) -> void:
	var invalid: Dictionary = JSON.parse_string(raw)
	invalid["shrines"][hold]["clears"] = 3.5
	_check(Save.unpack(invalid).is_empty(), "CampaignSave rejects fractional shrine clears")
	invalid = JSON.parse_string(raw)
	invalid["shrines"][hold]["event"] = "apex_hunt"
	_check(Save.unpack(invalid).is_empty(), "CampaignSave rejects mismatched shrine event type")
	invalid = JSON.parse_string(raw)
	invalid["shrines"][hold]["ready_at"] = -1
	_check(Save.unpack(invalid).is_empty(), "CampaignSave rejects a malformed dormancy clock")
	invalid = JSON.parse_string(raw)
	invalid["campaign_seed"] = -7
	_check(Save.unpack(invalid).is_empty(), "CampaignSave rejects a malformed placement seed")
	invalid = JSON.parse_string(raw)
	invalid["wildlife"][0]["animal_type"] = "SANDJAW_TYRANNOSAURUS"
	_check(Save.unpack(invalid).is_empty(), "CampaignSave rejects Sandjaw in the valley snapshot")
	var older: Dictionary = JSON.parse_string(raw)
	older.erase("campaign_seed")
	older.erase("shrines")
	older["wildlife"] = older["wildlife"].filter(func(animal):
		return not Data.WILDLIFE_DATA[animal["animal_type"]].get("regional_apex", false) or animal["animal_type"] == "EMBERCREST_RAPTOR")
	var file := FileAccess.open(LEGACY, FileAccess.WRITE)
	file.store_string(JSON.stringify(older))


func _activate(id: String) -> bool:
	var leader: Node3D = _state.get_faction_leader(0)
	_place(leader, _world.shrine_interact_position(id))
	await _frames(7)
	_key(KEY_E)
	var card: Control = _state.hud_controller._overlays._confirmation
	if is_instance_valid(card):
		for button in card.footer.get_children():
			if button.text == "Activate Shrine":
				button.pressed.emit()
				break
	return _check(_state.shrines.active.get("id") == id, "Confirm activation for %s" % id)


func _kill_wave(attacker: Node) -> void:
	for enemy in _state.shrines.active["enemies"]:
		if not is_instance_valid(enemy) or enemy.is_dead:
			continue
		enemy.take_damage(enemy.max_hp * 20.0, attacker, 0)


func _reward(terms: Dictionary) -> Vector2:
	var f: Dictionary = _state.factions[0]
	var total := float(f.get("xp_by_source", {}).get("Shrine victory", 0.0))
	var gear: String = terms["gear"]
	var items := float(f["resources"].get(terms["resource"], 0.0)) if gear.is_empty() else float(f["stockpile"].get(gear, 0))
	return Vector2(total, items)


func _rewarded(terms: Dictionary, before: Vector2) -> bool:
	var gain := _reward(terms) - before
	return gain.is_equal_approx(Vector2(float(terms["xp"]), float(terms["amount"]) if terms["gear"].is_empty() else 1.0))


func _transients() -> int:
	var count := 0
	for container in [_state.units_container, _state.wildlife_container, _state.projectiles_container]:
		for node in container.get_children():
			if node.has_meta("shrine_opponent") or node.has_meta("shrine_shot"):
				count += 1
	return count


func _verify_road_cadence() -> void:
	_state.hud_controller.hide()
	_state.hud_controller.process_mode = Node.PROCESS_MODE_DISABLED
	await process_frame
	var layout: RefCounted = _state.valley_layout
	var source: Resource = layout.source
	var leader: Node3D = _state.get_faction_leader(0)
	for road in source.routes:
		if road["kind"] != "main":
			continue
		var line: PackedVector2Array = road["line"]
		var points: Array = source.points_of_interest.filter(func(site: Dictionary) -> bool: return site["route"] == road["id"])
		points.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["meters"] < b["meters"])
		var prior := 0.0
		var passed := not points.is_empty()
		var gaps := PackedFloat32Array()
		for point in points:
			var gap := (float(point["meters"]) - prior) / 6.0
			gaps.append(gap)
			prior = point["meters"]
			var live: Node3D = _world._world_sites.road_features.get(point["id"])
			passed = passed and gap >= 45.0 and gap <= 60.0 and is_instance_valid(live) \
				and Vector2(live.global_position.x, live.global_position.z).distance_to(point["at"]) <= 6.1
		gaps.append((World.line_length(line) - prior) / 6.0)
		passed = passed and gaps[-1] >= 45.0 and gaps[-1] <= 60.0
		_check(passed, "%s live roadside POIs at %.1f–%.1f s on the authored road" % [road["id"], Array(gaps).min(), Array(gaps).max()])
		if points.size() >= 2:
			var stops := [0.0, float(points[0]["meters"]), float(points[1]["meters"])]
			await _walk_road(road["id"], line, stops, leader)


func _walk_road(road_id: String, line: PackedVector2Array, stops: Array, leader: Node3D) -> void:
	var pc: Node = _state.player_controller
	var terrain: Node = _world._terrain
	_place(leader, _state.valley_layout.at(line[0]))
	leader.combat_wounds.clear()
	for animal in _state.wildlife_container.get_children():
		animal.set_physics_process(false)
	for unit in _state.units_container.get_children():
		if unit != leader:
			unit.set_physics_process(false)
	var stream := func(): terrain.stream_collision(leader.global_position)
	process_frame.connect(stream)
	pc.set_physics_process(false)
	_world.set_process(false)
	_state.set_process(false)
	TimeHarness.apply_time_scale(16.0)
	await physics_frame
	var ticks := TimeHarness.base_physics_ticks()
	var delta := 1.0 / ticks
	_hold_key(KEY_W, true)
	for stop_index in range(1, stops.size()):
		var target_m := float(stops[stop_index - 1])
		var end_m := float(stops[stop_index])
		var steps := 0
		var last_progress := Vector2(leader.global_position.x, leader.global_position.z)
		var bypass := Vector2.INF
		var attempt := 0
		while steps < 61 * ticks:
			var point := Vector2(leader.global_position.x, leader.global_position.z)
			var gap := World.point_at_distance(line, target_m) - point
			if bypass != Vector2.INF and point.distance_to(bypass) <= 0.8:
				bypass = Vector2.INF
			if bypass != Vector2.INF:
				gap = bypass - point
			elif gap.length() <= 1.0:
				if target_m >= end_m:
					break
				target_m = minf(end_m, target_m + 5.0)
				gap = World.point_at_distance(line, target_m) - point
			if steps > 0 and steps % ticks == 0:
				if point.distance_to(last_progress) < 0.55:
					var direction := gap.normalized()
					var side := 1.0 if attempt % 2 == 0 else -1.0
					bypass = point + direction * 1.8 + direction.orthogonal() * side * 1.6
					gap = bypass - point
					attempt += 1
				last_progress = point
			pc.cam_yaw = rad_to_deg(atan2(-gap.x, -gap.y))
			pc._move_leader(delta)
			await physics_frame
			steps += 1
		var seconds := float(steps) / ticks
		_check(seconds >= 45.0 and seconds <= 60.0, "Walked %s POI gap %d in %.2f s" % [road_id, stop_index, seconds])
	_hold_key(KEY_W, false)
	TimeHarness.restore_time_scale()
	process_frame.disconnect(stream)


func _place(body: Node3D, point: Vector3) -> void:
	var grounded: Vector3 = _state.ground_for_overhaul(point)
	_world._terrain.prepare_spawn_floor(grounded)
	body.global_position = grounded + Vector3.UP * 0.035
	body.velocity = Vector3.ZERO
	_state.spatial_index.update_unit(body)


func _frames(count: int) -> void:
	for i in range(count):
		await process_frame


func _capture(label: String) -> void:
	RenderingServer.set_render_loop_enabled(true)
	if _out_dir.is_empty():
		return
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(_out_dir.path_join(label + ".png")) == OK, "Capture " + label)


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = pressed
		root.push_input(event, true)


func _hold_key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


func _check(condition: bool, label: String) -> bool:
	if condition:
		_passes += 1
		print("PASS ", label)
	else:
		_failures += 1
		push_error("FAIL " + label)
	return condition
