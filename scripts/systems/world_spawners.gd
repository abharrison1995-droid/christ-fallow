extends RefCounted
## Seeded actor spawns for WorldGenerator: wildlife herds, regional fauna, mount herds and flyer nests, regional
## apexes, winter encounters and the daily wanderers. Stateless; every function takes the world node as `p`, and the
## world keeps `_spawn_animal()`, `spawn_daily_wanderers()` and the other methods callers and verifiers use.

const Scaling = preload("res://scripts/core/enemy_scaling.gd")
const Calendar = preload("res://scripts/core/daily_cycle.gd")
const CaveExpedition = preload("res://scripts/systems/cave_expedition.gd")
const DistanceRingRules = preload("res://scripts/core/distance_ring_rules.gd")
const Layout = preload("res://scripts/core/world_layout.gd")
const WildBands = preload("res://scripts/core/wild_bands.gd")
const Placement = preload("res://scripts/core/world_placement.gd")
const RegionalWildlife = preload("res://scripts/core/regional_wildlife_catalog.gd")
const Seasonal = preload("res://scripts/systems/seasonal_surface.gd")
const Wildlife = preload("res://scripts/entities/wildlife_entity.gd")
const Walkability = preload("res://scripts/core/overhaul_walkability.gd")
const Glassfin = preload("res://scripts/entities/glassfin_strikes.gd")
## The Glassfin's territory stays at least this far from the Bog Snapper's lair.
const GLASSFIN_SNAPPER_GAP := 120.0


static func spawn_winter_encounters(p) -> void:
	var year := floori(float(GameState.day_count - 1) / Calendar.DAYS_PER_YEAR)
	if GameState.winter_encounter_year >= year:
		return
	var positions: Array[Vector3] = []
	for i in Seasonal.WINTER_REGIONS.size():
		var position := winter_encounter_ground(p, i)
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


## 6R R2: where encounter `index` of Seasonal.WINTER_TYPES stands. It walks its region's stretch of its road from
## the highest point down and takes the first spot beside the road that is gentle, dry, clear of dressing, well away
## from any camp or outpost and on visible winter snow. Each animal therefore waits on snow, in view of the road, at
## the same place every winter on a seed. With no snowy spot it takes the first gentle one, and with none of those
## the old outpost anchor.
static func winter_encounter_ground(p, index: int) -> Vector3:
	var layout := GameState.valley_layout
	var region: String = Seasonal.WINTER_REGIONS[index]
	var fallback: Vector3 = p._seasonal_anchor(layout, region, 56.0)
	var route: Dictionary = layout.source.item_by_id(layout.source.routes, Seasonal.WINTER_ROUTES[index])
	var nav := GameState.get_overhaul_navigation()
	if route.is_empty() or nav == null:
		return fallback
	var camps: Array[Vector2] = []
	for site: Dictionary in layout.source.outposts + layout.source.colonies:
		camps.append(site["at"])
	var line: PackedVector2Array = route["line"]
	var stations: Array[Array] = []
	for i in range(1, line.size()):
		var a := line[i - 1]
		var b := line[i]
		var steps := maxi(1, ceili(a.distance_to(b) / Seasonal.WINTER_ROUTE_STEP_M))
		for step in steps:
			var at := a.lerp(b, float(step) / steps)
			if layout.source.region_at(at) == region:
				stations.append([nav.ground(Vector3(at.x, 0.0, at.y)).y, stations.size(), at, (b - a).normalized()])
	# Highest first; ties keep road order, so the pick never depends on sort stability.
	stations.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0] or (x[0] == y[0] and x[1] < y[1]))
	var appearance: Variant = p.get("_appearance")
	var gentle := Vector3.INF
	for station: Array in stations:
		var side: Vector2 = (station[3] as Vector2).orthogonal()
		for offset: float in Seasonal.WINTER_ROAD_OFFSETS_M:
			var xz: Vector2 = station[2] + side * offset
			if layout.source.region_at(xz) != region or camps.any(func(camp: Vector2) -> bool:
					return camp.distance_to(xz) < Seasonal.WINTER_CAMP_CLEAR_M) or not _winter_footing(p, nav, xz):
				continue
			var ground: Vector3 = nav.ground(Vector3(xz.x, 0.0, xz.y))
			if appearance != null and appearance.snow_coverage_at(xz, ground.y) >= Seasonal.WINTER_SNOW_COVERAGE:
				return ground
			if gentle == Vector3.INF:
				gentle = ground
	return gentle if gentle != Vector3.INF else fallback


## Gentle (every corner of a 4 m square within WINTER_MAX_RISE_M), dry, walkable and clear of solid dressing.
static func _winter_footing(p, nav: RefCounted, xz: Vector2) -> bool:
	var centre: Vector3 = nav.ground(Vector3(xz.x, 0.0, xz.y))
	for corner: Vector2 in [Vector2(2.0, 2.0), Vector2(-2.0, 2.0), Vector2(2.0, -2.0), Vector2(-2.0, -2.0), Vector2(4.0, 0.0),
			Vector2(-4.0, 0.0), Vector2(0.0, 4.0), Vector2(0.0, -4.0)]:
		var at: Vector3 = nav.ground(Vector3(xz.x + corner.x, 0.0, xz.y + corner.y))
		if absf(at.y - centre.y) > Seasonal.WINTER_MAX_RISE_M * corner.length() / 4.0:
			return false
		if (nav.terrain_flags(nav.world_to_cell(at)) & (Walkability.BLOCKING | Walkability.SHALLOWS)) != 0:
			return false
	return str(p.footprint_obstruction(centre, Seasonal.WINTER_CLEAR_M)).is_empty()


static func spawn_wildlife(p) -> void:
	var layout := GameState.valley_layout
	var rng := Placement.seeded_rng(GameState.campaign_seed, "herds")
	for territory in layout.wildlife_territories():
		var center := layout.at(territory[1])
		var region := layout.source.region_at(territory[1])
		# Authored herds (Job 30's meadow) stay within their reach; the rest settle up to 35 m out.
		var reach: float = float(territory[3]) if territory.size() > 3 else 35.0
		var herd := Placement.dry_point(GameState.valley_nav, layout, center, minf(4.0, reach * 0.3), reach, rng, region)
		if herd == Vector3.INF:
			continue
		for i in range(territory[2]):
			var point := Placement.dry_point(GameState.valley_nav, layout, herd, 2.0, minf(13.0, reach), rng, region)
			if point != Vector3.INF:
				var animal := spawn_animal(p, territory[0], point)
				animal.apply_ring_scale(DistanceRingRules.wildlife_scale(DistanceRingRules.ring_at_pos(GameState, point)))
	spawn_regional_apexes(p)
	spawn_mount_wildlife(p)
	spawn_regional_fauna(p)
	spawn_glassfin(p)


## Job 33: one Glassfin holds a Siltfen Marsh territory, clear of the Bog Snapper's lair. Its stream is its own,
## so every earlier placement keeps its draws. The QA route argument adds one beside the Job 30 meadow.
static func spawn_glassfin(p) -> void:
	var layout := GameState.valley_layout
	if layout == null or layout.source == null:
		return
	var rng := Placement.seeded_rng(GameState.campaign_seed, "glassfin")
	var snapper: Vector3 = layout.at(Placement.APEXES[Glassfin.REGION][1])
	for region_data: Dictionary in layout.source.regions:
		if str(region_data["id"]) != Glassfin.REGION:
			continue
		for attempt in range(16):
			var lair := Placement.dry_point(GameState.valley_nav, layout, layout.at(region_data["at"]), 40.0, 240.0, rng,
					Glassfin.REGION)
			if lair != Vector3.INF and Vector2(lair.x - snapper.x, lair.z - snapper.z).length() >= GLASSFIN_SNAPPER_GAP:
				var animal := spawn_animal(p, Glassfin.TYPE, lair)
				animal.apply_ring_scale(DistanceRingRules.wildlife_scale(DistanceRingRules.ring_at_pos(GameState, lair)))
				break
	if OS.get_cmdline_user_args().has(Glassfin.ROUTE_ARG) and layout.id == Layout.DEFAULT_ID:
		var route_rng := Placement.seeded_rng(GameState.campaign_seed, "glassfin route")
		var meadow := layout.at(Layout.ROUTE_MEADOW)
		var stand := Placement.dry_point(GameState.valley_nav, layout, meadow, 8.0, 16.0, route_rng, "")
		if stand != Vector3.INF:
			spawn_animal(p, Glassfin.TYPE, stand)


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
	if cave_actor_id.is_empty() and (animal.is_aggro or animal.is_boss):
		animal.apply_enemy_level(Scaling.at(GameState, pos))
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
