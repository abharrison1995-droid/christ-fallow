extends RefCounted
## Seeded actor spawns for WorldGenerator: wildlife herds, regional fauna, mount herds and flyer nests, regional
## apexes, winter encounters and the daily wanderers. Stateless; every function takes the world node as `p`, and the
## world keeps `_spawn_animal()`, `spawn_daily_wanderers()` and the other methods callers and verifiers use.

const Calendar = preload("res://scripts/core/daily_cycle.gd")
const CaveExpedition = preload("res://scripts/systems/cave_expedition.gd")
const DistanceRingRules = preload("res://scripts/core/distance_ring_rules.gd")
const Layout = preload("res://scripts/core/world_layout.gd")
const WildBands = preload("res://scripts/core/wild_bands.gd")
const Placement = preload("res://scripts/core/world_placement.gd")
const RegionalWildlife = preload("res://scripts/core/regional_wildlife_catalog.gd")
const Seasonal = preload("res://scripts/systems/seasonal_surface.gd")
const Wildlife = preload("res://scripts/entities/wildlife_entity.gd")


static func spawn_winter_encounters(p) -> void:
	var year := floori(float(GameState.day_count - 1) / Calendar.DAYS_PER_YEAR)
	if GameState.winter_encounter_year >= year:
		return
	var positions: Array[Vector3] = []
	for region: String in Seasonal.WINTER_REGIONS:
		var position: Vector3 = p._seasonal_anchor(GameState.valley_layout, region, 56.0)
		if position == Vector3.INF:
			return
		positions.append(position)
	GameState.winter_encounter_year = year
	for i in Seasonal.WINTER_TYPES.size():
		var species: String = Seasonal.WINTER_TYPES[i]
		var existing := GameState.wildlife_container.get_children().any(
			func(animal: Node) -> bool: return not animal.is_dead and animal.animal_type == species)
		if existing:
			continue
		var animal := spawn_animal(p, species, positions[i])
		if i == 0:
			GameState.weather_system.promote_rare_alpha(animal)


static func spawn_wildlife(p) -> void:
	var layout := GameState.valley_layout
	var rng := Placement.seeded_rng(GameState.campaign_seed, "herds")
	for territory in layout.wildlife_territories():
		var center := layout.at(territory[1])
		var region := layout.source.region_at(territory[1])
		var herd := Placement.dry_point(GameState.valley_nav, layout, center, 4.0, 35.0, rng, region)
		if herd == Vector3.INF:
			continue
		for i in range(territory[2]):
			var point := Placement.dry_point(GameState.valley_nav, layout, herd, 2.0, 13.0, rng, region)
			if point != Vector3.INF:
				var animal := spawn_animal(p, territory[0], point)
				animal.apply_ring_scale(DistanceRingRules.wildlife_scale(DistanceRingRules.ring_at_pos(GameState, point)))
	spawn_regional_apexes(p)
	spawn_mount_wildlife(p)
	spawn_regional_fauna(p)


static func spawn_regional_fauna(p) -> void:
	var layout := GameState.valley_layout
	if layout == null or layout.source == null:
		return
	var rng := Placement.seeded_rng(GameState.campaign_seed, "regional fauna")
	for region_data: Dictionary in layout.source.regions:
		var region_id: String = str(region_data["id"])
		var center := layout.at(region_data["at"])
		var picks: Array[Dictionary] = RegionalWildlife.pick_region_fauna(region_id, rng, 2)
		for pick in picks:
			var point := Placement.dry_point(GameState.valley_nav, layout, center, 55.0, 230.0, rng, region_id)
			if point == Vector3.INF:
				continue
			var animal := spawn_animal(p, str(pick["base_type"]), point, str(pick["key"]))
			animal.apply_ring_scale(DistanceRingRules.wildlife_scale(DistanceRingRules.ring_at_pos(GameState, point)))


static func spawn_mount_wildlife(p) -> void:
	var layout := GameState.valley_layout
	var nav := GameState.get_overhaul_navigation()
	var rng := Placement.seeded_rng(GameState.campaign_seed, "triceratops herds")
	for region: String in Placement.TRICERATOPS_HERDS:
		var center := layout.at(Placement.TRICERATOPS_HERDS[region])
		for i in range(Placement.TRICERATOPS_PER_HERD):
			var point := Placement.dry_point(nav, layout, center, 4.0, 15.0, rng, region)
			if point != Vector3.INF:
				var animal := spawn_animal(p, "TRICERATOPS", point)
				animal.apply_ring_scale(DistanceRingRules.wildlife_scale(DistanceRingRules.ring_at_pos(GameState, point)))
	for site in Placement.flyer_nests(nav, layout, GameState.campaign_seed, Layout.SCAN_RANGE_LIVESTOCK):
		var point: Vector3 = site["position"]
		spawn_animal(p, site["species"], point)


static func spawn_regional_apexes(p, include_embercrest: bool = true) -> void:
	var layout := GameState.valley_layout
	for region: String in Placement.APEXES:
		var profile: Array = Placement.APEXES[region]
		if not include_embercrest and profile[0] == "EMBERCREST_RAPTOR":
			continue
		var center := layout.at(profile[1])
		if not Placement.is_dry(GameState.valley_nav, center) or layout.source.region_at(profile[1]) != region:
			var rng := Placement.seeded_rng(0, region)
			center = Placement.dry_point(GameState.valley_nav, layout, center, 0.0, 140.0, rng, region)
		if center == Vector3.INF:
			push_warning("No dry apex lair in " + region)
			continue
		var animal := spawn_animal(p, profile[0], center)
		animal.apply_ring_scale(DistanceRingRules.wildlife_scale(DistanceRingRules.ring_at_pos(GameState, center)))


static func spawn_animal(_p, animal_type: String, pos: Vector3, regional_species: String = "", cave_actor_id: String = "") -> CharacterBody3D:
	var animal := Wildlife.new()
	if not cave_actor_id.is_empty() and CaveExpedition.CAVE_ACTOR_CATALOG.has(cave_actor_id):
		animal.cave_actor_id = cave_actor_id
		animal.cave_visual_path = CaveExpedition.visual_path_for_actor(cave_actor_id)
	GameState.wildlife_container.add_child(animal)
	animal.setup(animal_type, pos, regional_species)
	return animal


static func spawn_daily_wanderers(_p, day: int) -> void:
	var layout := GameState.valley_layout
	var origin := layout.camp_position(0)
	var rng := Placement.seeded_rng(GameState.campaign_seed, "wanderers:%d" % day)
	var spread := Placement.wanderer_range(day)
	var lineages: Array = [GameState.factions[0]["primary_lineage"], GameState.factions[0]["primary_lineage"],
		GameData.Lineage.ASH_WALKER, GameData.Lineage.FEN_TIDAL, GameData.Lineage.STALKER, GameData.Lineage.CRAG_BORN]
	var remaining := lineages.size()
	if day > 1:
		# Keep the wilderness population bounded even in campaigns that never recruit.
		var waiting := 0
		for unit: Node in GameState.get_faction_units(-1):
			if str(unit.band_id).is_empty():
				waiting += 1
		remaining = mini(2, 24 - waiting)
		# Consume the two original lineage draws so existing placements retain their stream.
		rng.randi_range(0, 5)
		rng.randi_range(0, 5)
	var picked: Array[Vector3] = []
	var zone := layout.source.awakening_area if day == 1 else Rect2()
	var u_script := load("res://scripts/entities/human_unit.gd")
	for i in range(remaining):
		for attempt in range(16):
			var point := Placement.dry_point(GameState.valley_nav, layout, origin, spread.x, spread.y, rng, "", zone)
			if point == Vector3.INF or not picked.all(func(at: Vector3) -> bool: return at.distance_squared_to(point) > 2.5 ** 2):
				continue
			if day == 1 and not GameState.valley_nav.can_traverse(origin, point):
				continue
			if day > 1 and layout.source.colonies.any(func(camp: Dictionary) -> bool:
					return Vector2(point.x, point.z).distance_squared_to(camp["at"]) < 90.0 ** 2):
				continue
			picked.append(point)
			var lineage: int = lineages[i]
			if day > 1:
				var region: String = layout.source.region_at(Vector2(point.x, point.z))
				lineage = WildBands.native_lineage(region, int(GameState.factions[0]["primary_lineage"]))
			var unit := CharacterBody3D.new()
			unit.set_script(u_script)
			GameState.units_container.add_child(unit)
			unit.setup({"faction_id": -1, "pos": point, "hold_position": point, "feral_state": "roaming",
				"gender": GameData.Gender.FEMALE if i % 2 == 0 else GameData.Gender.MALE,
				"lineage": lineage, "role": GameData.Role.FORAGER})
			break
