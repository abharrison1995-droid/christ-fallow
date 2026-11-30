extends RefCounted
## Deterministic placements inside Crown Ridges' authored geography.

const World = preload("res://scripts/core/overhaul_world_layout.gd")
const Walkability = preload("res://scripts/core/overhaul_walkability.gd")
const OPPONENT_FACTION := -4
const EVENTS := {
	"bone_shrine": ["beast_onslaught", "apex_hunt"],
	"ritual_site": ["raid_waves", "hold_the_ritual"],
}
const LEGACY_SEED := 0
const MAX_SEED := 2147483647
const RESOURCE_COUNTS := {
	"home": [6, 3, 2, 3], "forest": [10, 2, 1, 4], "shore": [4, 4, 2, 6],
	"ridge": [3, 8, 5, 2], "badlands": [2, 7, 6, 1], "canyon": [3, 8, 3, 2],
	"peaks": [3, 7, 4, 2], "marsh": [6, 2, 1, 7],
}
# Fixed lairs. Each home range also supplies the species used by its Apex Hunt.
const APEXES := {
	"home": ["CROWNED_STAG", Vector2(740, 355), 65.0],
	"forest": ["SHADOW_STALKER", Vector2(-1830, -1070), 72.0],
	"shore": ["MIRE_LEVIATHAN", Vector2(1700, -570), 56.0],
	"ridge": ["IRON_AUROCHS", Vector2(530, -2330), 68.0],
	"badlands": ["EMBERCREST_RAPTOR", Vector2(-333, 2813), 63.0],
	"canyon": ["OCHRE_TERRORBIRD", Vector2(615, 1810), 78.0],
	"peaks": ["FROST_MEGACEROPS", Vector2(-1350, -1510), 62.0],
	"marsh": ["BOG_SNAPPER", Vector2(1488, 1060), 47.0],
}
const HABITATS := {
	"home": ["BOAR", "WOLF"], "forest": ["WOLF", "SABERTOOTH"], "shore": ["REEDJAW", "BOAR"],
	"ridge": ["WOLF", "SLATEBACK_BOAR"], "badlands": ["SLATEBACK_BOAR", "WOLF"],
	"canyon": ["SABERTOOTH", "WOLF"], "peaks": ["WOLF", "SLATEBACK_BOAR"], "marsh": ["REEDJAW", "BOAR"],
}
const WILD_REGIONS := ["canyon", "peaks", "marsh"]
const TRICERATOPS_HERDS := {
	"badlands": Vector2(-385.88, 2105.50),
	"ridge": Vector2(672, -2410),
}
const TRICERATOPS_PER_HERD := 3
# Ledges near the High Throat and Sky Ladder approaches, and the Painted Wall and Splitstone Gorge.
# Each anchor is on the corresponding authored rim route.
const FLYER_NEST_SITES := {
	"AZHDARCHID": {"region": "peaks", "road": [Vector2(-1059.99, -1818.68), Vector2(-815.06, -2028.97)]},
	"TERATORN": {"region": "canyon", "road": [Vector2(673.89, 1733.13), Vector2(1241.94, 1263.50)]},
}


static func seeded_rng(campaign_seed: int, stream: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%d:%s" % [campaign_seed, stream]).hash()
	return rng


static func dry_point(nav, layout, center: Vector3, min_radius: float, max_radius: float,
		rng: RandomNumberGenerator, region: String = "", zone: Rect2 = Rect2()) -> Vector3:
	for attempt in range(64):
		var direction := Vector2.from_angle(rng.randf_range(0.0, TAU))
		var distance := sqrt(rng.randf_range(min_radius ** 2, max_radius ** 2))
		var point := Vector2(center.x, center.z) + direction * distance
		if (zone.has_area() and not zone.has_point(point)) or not layout.source.bounds().has_point(point):
			continue
		if not region.is_empty() and layout.source.region_at(point) != region:
			continue
		var world: Vector3 = layout.at(point)
		if is_dry(nav, world):
			return world
	return Vector3.INF


static func is_dry(nav, point: Vector3) -> bool:
	return (nav.terrain_flags(nav.world_to_cell(point)) & (Walkability.BLOCKING | Walkability.SHALLOWS)) == 0


static func flyer_nests(nav, layout, seed_value: int, interaction_range: float) -> Array[Dictionary]:
	var rng := seeded_rng(seed_value, "flyer nests")
	var nests: Array[Dictionary] = []
	for species: String in FLYER_NEST_SITES:
		var site: Dictionary = FLYER_NEST_SITES[species]
		for anchor: Vector2 in site["road"]:
			var road: Vector3 = layout.at(anchor)
			# Rotate the short walk from the road with the campaign seed. Check actual height
			# and dry terrain at both ends so the interaction stays inside its 3D scan radius.
			var start := rng.randi_range(0, 31)
			for i in range(32):
				var step := Vector2.from_angle(TAU * float((start + i) % 32) / 32.0)
				var at := anchor + step * 23.0
				var pos: Vector3 = layout.at(at)
				var approach: Vector3 = layout.at(at - step * 3.0)
				if layout.source.region_at(at) != site["region"] or not is_dry(nav, pos) or not is_dry(nav, approach):
					continue
				if pos.distance_to(approach) <= interaction_range and nav.can_traverse(road, approach) \
						and nav.can_traverse(approach, pos):
					nests.append({"species": species, "position": pos, "road": road, "approach": approach})
					break
	return nests


static func nomad_camp(nav, layout, seed_value: int) -> Vector3:
	var rng := seeded_rng(seed_value, "nomad camp")
	var caves := ["hollow_jaw_bone_cave", "high_throat_bone_cave", "hollow_bark_cave"]
	for i in range(caves.size()):
		var cave: Dictionary = layout.source.item_by_id(layout.source.landmarks, caves.pop_at(rng.randi_range(0, caves.size() - 1)))
		var point := dry_point(nav, layout, layout.at(cave["at"]), 24.0, 95.0, rng, cave["region"])
		if point != Vector3.INF:
			return point
	return layout.camp_position(5)


static func wanderer_range(day: int) -> Vector2:
	if day == 1:
		return Vector2(6.0, 11.0)
	var outer := minf(2450.0, 160.0 + float(day - 2) * 235.0)
	return Vector2(outer * 0.64, outer)


static func shrine_candidates(source: World, nav, layout, seed_value: int) -> Array[Dictionary]:
	var rng := seeded_rng(seed_value, "shrines")
	var ranked: Array[Dictionary] = []
	for site in source.shrine_candidates:
		var at: Vector2 = site["at"]
		if not is_dry(nav, layout.at(at)):
			continue
		var near_colony := false
		for colony in source.colonies:
			if at.distance_squared_to(colony["at"]) < 300.0 ** 2:
				near_colony = true
				break
		if near_colony:
			continue
		var weight := 2.0 if site["region"] in WILD_REGIONS else 1.0
		for route in source.routes:
			if route["kind"] in ["main", "rim"] and World.distance_to_line(at, route["line"]) < 180.0:
				weight *= 1.7
				break
		ranked.append({"site": site, "priority": pow(rng.randf(), 1.0 / weight)})
	ranked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["priority"] > b["priority"])
	var result: Array[Dictionary] = []
	var count := rng.randi_range(12, 16)
	# Both styles need at least two sites so each campaign can offer all four events.
	for kind in ["bone_shrine", "ritual_site"]:
		var taken := 0
		for entry in ranked:
			if entry["site"]["kind"] == kind:
				result.append(entry["site"])
				taken += 1
				if taken == 2:
					break
	for entry in ranked:
		if result.size() >= count:
			break
		if not result.has(entry["site"]):
			result.append(entry["site"])
	return result
