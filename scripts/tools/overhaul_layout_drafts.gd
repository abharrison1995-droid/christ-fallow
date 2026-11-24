extends RefCounted
## Fixed O1 layout alternatives. A seed only places draft landmarks and sites within authored regions.

const WorldLayout = preload("res://scripts/core/overhaul_world_layout.gd")
const CAMP_IDS := ["home", "forest", "shore", "ridge", "badlands"]
const FACTIONS := [0, 2, 3, 4, 1]
const RIVAL_ORDER := ["ridge", "shore", "badlands", "forest"]
const REGIONS := [
	["home", "Awakening Valley", "valley", "river clay", 80.0],
	["forest", "Sunbough Forest", "forest", "heartwood", 145.0],
	["shore", "Reedwater Shore", "shore", "fish and reeds", 45.0],
	["ridge", "Earthroot Highlands", "highlands", "flint and stone", 330.0],
	["badlands", "Embercrest Badlands", "volcanic", "obsidian", 260.0],
	["canyon", "Splitstone Canyon", "canyon", "red ochre", 225.0],
	["peaks", "Crown Peaks", "mountain", "chert", 490.0],
	["marsh", "Siltfen Marsh", "marsh", "bog iron", 25.0],
]
const REGION_LANDMARKS := {
	"home": [
		["First Hearth Stones", "stones"], ["Valley Crown Vista", "vista"], ["Twin Alder Stand", "tree"],
		["Ochre Wall", "cliff"], ["Hearthspring", "spring"], ["Fallow Rib Cage", "bones"],
	],
	"forest": [
		["Dawnroot", "tree"], ["Sunfall Clearing", "vista"], ["The Split Trunk", "tree"],
		["Amber Steps", "stones"], ["Hollow Bark Cave", "cave"], ["Deercall Falls", "falls"],
	],
	"shore": [
		["Reed Mirror", "lake"], ["Whitehook Bluff", "cliff"], ["Netter's Stones", "stones"],
		["Heron Lookout", "vista"], ["Driftbone Bank", "bones"], ["Ripple Spring", "spring"],
	],
	"ridge": [
		["Grand Flint Crown", "stones"], ["Wind-Torn Ledge", "vista"], ["Split Cairn", "stones"],
		["Clouddrip Falls", "falls"], ["Stonehand Cave", "cave"], ["Goatback Lookout", "vista"],
	],
	"badlands": [
		["Ashmouth Volcano", "volcano"], ["Obsidian Cache", "cache"], ["Embercrest's Lair", "apex"],
		["Red Glass Knoll", "cliff"], ["Sulphur Wells", "spring"], ["Scorched Rib Field", "bones"],
	],
	"canyon": [
		["The Splitstone Arch", "stones"], ["Hollow Jaw Bone Cave", "cave"], ["Painted Wall", "cliff"],
		["Whisper Bend", "vista"], ["Dryfall Basin", "falls"], ["Vulture's Perch", "vista"],
	],
	"peaks": [
		["The Crown Teeth", "mountain"], ["The Watcher's Cairn", "stones"], ["High Throat Bone Cave", "cave"],
		["Sky Ladder", "cliff"], ["Rime Spring", "spring"], ["Eagle's Saddle Vista", "vista"],
	],
	"marsh": [
		["Black Reed Isle", "tree"], ["Tusk Sink", "bones"], ["The Low Mist", "vista"],
		["Peat Window", "cliff"], ["Warm Mud Spring", "spring"], ["Siltfen Standing Stone", "stones"],
	],
}

const DRAFTS := {
	"river_gates": {
		"title": "River Gates",
		"summary": "The eastern river separates the lakeshore clan from the Awakening valley. The western canyon offers a dry approach to the badlands.",
		"seed": 112,
		"camps": [Vector2(-150, 140), Vector2(-1840, -210), Vector2(1540, 310), Vector2(-420, -2590), Vector2(-260, 2770)],
		"wild": [Vector2(-1340, 1100), Vector2(-1150, -1610)],
		"spokes": [190, 225, 275, 390], "rim": [350, 280, 320, 490], "bypass": -790,
		"river": [Vector2(400, -3000), Vector2(540, -2100), Vector2(630, -1250), Vector2(730, -430),
			Vector2(435, 80), Vector2(590, 880), Vector2(475, 1900), Vector2(340, 3000)],
		"ridge": [Vector2(-1810, -1680), Vector2(-1010, -1530), Vector2(-320, -1500), Vector2(290, -1640),
			Vector2(780, -1750), Vector2(1450, -1530)],
		"gorge": [Vector2(-2060, 1250), Vector2(-1570, 1080), Vector2(-1180, 1370), Vector2(-880, 1890)],
		"lake": [Vector2(2320, 240), Vector2(460, 680)],
		"lava": Vector2(725, 2750),
	},
	"crown_ridges": {
		"title": "Crown Ridges",
		"summary": "The western river and the highland ridge place fords and passes on different approaches. A marsh opens a third wild region in the southeast.",
		"seed": 249,
		"camps": [Vector2(110, -90), Vector2(-1610, -590), Vector2(1840, 280), Vector2(320, -2730), Vector2(-610, 2510)],
		"wild": [Vector2(950, 1480), Vector2(-1100, -1530), Vector2(1770, 1175)],
		"spokes": [180, 170, 365, 320], "rim": [370, 315, 340, 400], "bypass": -790,
		"river": [Vector2(-920, -3000), Vector2(-770, -2100), Vector2(-660, -1380), Vector2(-410, -750),
			Vector2(-210, -200), Vector2(-315, 580), Vector2(-570, 1550), Vector2(-1000, 3000)],
		"ridge": [Vector2(-1150, -1500), Vector2(-560, -1260), Vector2(50, -1390), Vector2(830, -1690),
			Vector2(1380, -1560), Vector2(1700, -1700)],
		"gorge": [Vector2(1100, 730), Vector2(1270, 1060), Vector2(1390, 1580), Vector2(1640, 1760)],
		"lake": [Vector2(2480, 80), Vector2(425, 720)],
		"lava": Vector2(-485, 2850),
	},
	"reedwater_basin": {
		"title": "Reedwater Basin",
		"summary": "A long eastern lake follows the Swift-Fang shore. A northern bypass gives the near rivals a route along the foot of Crown Peaks.",
		"seed": 373,
		"camps": [Vector2(-20, -60), Vector2(-1800, 130), Vector2(1600, -540), Vector2(-320, -2690), Vector2(340, 2550)],
		"wild": [Vector2(-1440, 1430), Vector2(720, -1640)],
		"spokes": [170, 245, 340, 370], "rim": [320, 390, 380, 360], "bypass": 910,
		"river": [Vector2(130, -3000), Vector2(510, -2110), Vector2(740, -1350), Vector2(805, -630),
			Vector2(720, -260), Vector2(930, 340), Vector2(760, 1380), Vector2(620, 2200), Vector2(805, 3000)],
		"ridge": [Vector2(-1690, -1580), Vector2(-850, -1840), Vector2(-380, -1590), Vector2(410, -1670),
			Vector2(950, -1890), Vector2(1430, -2050)],
		"gorge": [Vector2(-1620, 900), Vector2(-1440, 1410), Vector2(-1080, 1780), Vector2(-770, 2090)],
		"lake": [Vector2(2310, -520), Vector2(515, 990)],
		"lava": Vector2(1010, 2660),
	},
}


static func build(layout_id: String) -> Resource:
	var spec: Dictionary = DRAFTS[layout_id]
	var layout := WorldLayout.new()
	layout.id = layout_id
	layout.title = spec["title"]
	layout.summary = spec["summary"]
	layout.height_seed = spec["seed"]
	var camps: Array = spec["camps"]
	var home: Vector2 = camps[0]
	layout.awakening_area = Rect2(home - Vector2.ONE * 300.0, Vector2.ONE * 600.0)
	layout.rival_order = PackedStringArray(RIVAL_ORDER)
	_build_regions(layout, camps + spec["wild"])
	_build_colonies(layout, camps)
	_build_roads(layout, spec)
	_build_barriers(layout, spec)
	_build_crossings(layout)
	_build_sites(layout)
	return layout


static func _build_regions(layout, centers: Array) -> void:
	var bounds: Rect2 = layout.bounds()
	var corners := PackedVector2Array([bounds.position, Vector2(bounds.end.x, bounds.position.y),
		bounds.end, Vector2(bounds.position.x, bounds.end.y)])
	for i in range(centers.size()):
		var outline := corners.duplicate()
		var center: Vector2 = centers[i]
		for j in range(centers.size()):
			if i != j:
				var other: Vector2 = centers[j]
				outline = _clip_half_plane(outline, (center + other) * 0.5, other - center)
		var region: Array = REGIONS[i]
		layout.regions.append({"id": region[0], "name": region[1], "biome": region[2],
			"resource": region[3], "at": center, "outline": outline})
		layout.elevation_stamps.append({"at": center, "radii": Vector2(1180, 1040), "rise_m": region[4]})


static func _clip_half_plane(poly: PackedVector2Array, middle: Vector2, normal: Vector2) -> PackedVector2Array:
	var output := PackedVector2Array()
	for i in range(poly.size()):
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var side_a := (a - middle).dot(normal)
		var side_b := (b - middle).dot(normal)
		if side_a <= 0.0:
			output.append(a)
		if (side_a < 0.0 and side_b > 0.0) or (side_a > 0.0 and side_b < 0.0):
			output.append(a.lerp(b, side_a / (side_a - side_b)))
	return output


static func _build_colonies(layout, camps: Array) -> void:
	for i in range(camps.size()):
		var faction: int = FACTIONS[i]
		var at: Vector2 = camps[i]
		layout.colonies.append({
			"id": CAMP_IDS[i], "region": CAMP_IDS[i], "faction": faction, "at": at, "ring": layout.ring_at(at),
			"name": "Awakening Camp" if faction == 0 else GameData.RIVAL_PRESETS[faction]["name"],
		})


static func _build_roads(layout, spec: Dictionary) -> void:
	for i in range(1, CAMP_IDS.size()):
		var rival: String = CAMP_IDS[i]
		var bend: float = spec["spokes"][i - 1]
		_add_road(layout, "home", rival, "main", bend, 60.0)
		_add_road(layout, "home", rival, "alternate", -bend - 245.0, -55.0)
	for i in range(RIVAL_ORDER.size()):
		_add_road(layout, RIVAL_ORDER[i], RIVAL_ORDER[(i + 1) % RIVAL_ORDER.size()], "rim", spec["rim"][i], 60.0)
	_add_road(layout, "forest", "shore", "bypass", spec["bypass"], 50.0)


static func _add_road(layout, from: String, to: String, kind: String, bend: float, twist: float) -> void:
	var start: Vector2 = layout.colony(from)["at"]
	var end: Vector2 = layout.colony(to)["at"]
	var direction := (end - start).normalized()
	var outward := Vector2(direction.y, -direction.x)
	var line := PackedVector2Array([start])
	for i in range(1, 18):
		var t := i / 18.0
		var offset := bend * sin(PI * t) + twist * sin(TAU * t)
		line.append(start.lerp(end, t) + outward * offset)
	line.append(end)
	layout.routes.append({"id": "%s_%s_%s" % [from, to, kind], "from": from, "to": to, "kind": kind, "line": line})


static func _build_barriers(layout, spec: Dictionary) -> void:
	layout.barriers.append({"id": "fallow_river", "name": "Fallow River", "kind": "river",
		"line": PackedVector2Array(spec["river"]), "half_width_m": 28.0, "shallows_m": 19.0, "surface_y_m": 45.0})
	layout.barriers.append({"id": "crown_wall", "name": "Crown Escarpment", "kind": "ridge",
		"line": PackedVector2Array(spec["ridge"]), "half_width_m": 82.0})
	layout.barriers.append({"id": "splitstone_wall", "name": "Splitstone Gorge", "kind": "canyon",
		"line": PackedVector2Array(spec["gorge"]), "half_width_m": 73.0})
	var lake: Array = spec["lake"]
	layout.barriers.append({"id": "lake", "name": "Lake Reedwater", "kind": "lake",
		"outline": _outline(lake[0], lake[1]), "shore": _outline(lake[0], lake[1] + Vector2.ONE * 65.0),
		"landmark_anchor": lake[0] - Vector2(lake[1].x + 75.0, 0.0), "surface_y_m": 45.0})
	var lava: Vector2 = spec["lava"]
	layout.barriers.append({"id": "lava_pool", "name": "Ashmouth Lava Pool", "kind": "lava",
		"outline": _outline(lava, Vector2(135.0, 90.0)), "landmark_anchor": lava})
	layout.barriers.append({"id": "lava_run", "name": "Ashmouth Lava Run", "kind": "lava",
		"line": PackedVector2Array([lava, lava + Vector2(85, 110), lava + Vector2(140, 175)]), "half_width_m": 24.0})
	layout.elevation_stamps.append({"at": lava, "radii": Vector2(605, 480), "rise_m": 375.0})


static func _outline(center: Vector2, radii: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(36):
		var angle := TAU * i / 36.0
		var irregularity := 1.0 + 0.07 * sin(angle * 3.0) + 0.04 * sin(angle * 5.0 + 0.6)
		points.append(center + Vector2.from_angle(angle) * radii * irregularity)
	return points


static func _build_crossings(layout) -> void:
	var counts := {"ford": 0, "pass": 0, "canyon_mouth": 0}
	var feature_kinds := {"river": "ford", "ridge": "pass", "canyon": "canyon_mouth"}
	var names := {"ford": "Antler Ford", "pass": "Crown Pass", "canyon_mouth": "Splitstone Mouth"}
	for barrier in layout.barriers:
		if not feature_kinds.has(barrier["kind"]):
			continue
		var centerline: PackedVector2Array = barrier["line"]
		var kind: String = feature_kinds[barrier["kind"]]
		for route in layout.routes:
			var road: PackedVector2Array = route["line"]
			for i in range(1, road.size()):
				for j in range(1, centerline.size()):
					var crossing: Variant = Geometry2D.segment_intersects_segment(road[i - 1], road[i], centerline[j - 1], centerline[j])
					if crossing == null:
						continue
					var dot := absf(road[i - 1].direction_to(road[i]).cross(centerline[j - 1].direction_to(centerline[j])))
					var radius := float(barrier["half_width_m"]) / maxf(dot, 0.42) + 22.0
					var existing: Dictionary = layout.crossing_at(barrier["id"], crossing)
					if not existing.is_empty():
						var old_at: Vector2 = existing["at"]
						existing["radius_m"] = maxf(radius + old_at.distance_to(crossing), existing["radius_m"])
						continue
					counts[kind] += 1
					layout.crossings.append({"id": "%s_%02d" % [kind, counts[kind]],
						"name": "%s %d" % [names[kind], counts[kind]], "kind": kind, "at": crossing,
						"barrier": barrier["id"], "radius_m": radius, "beacon": kind == "ford"})


static func _build_sites(layout) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = layout.height_seed
	var road_sites := {}
	for route in layout.routes:
		if route["kind"] == "alternate":
			continue
		var line: PackedVector2Array = route["line"]
		var length := WorldLayout.line_length(line)
		var intervals := roundi(length / 315.0)
		for i in range(1, intervals):
			var meters := length * i / intervals
			var at := WorldLayout.point_at_distance(line, meters)
			var region: String = layout.region_at(at)
			road_sites.get_or_add(region, []).append(at)
			layout.points_of_interest.append({"id": "%s_%02d" % [route["id"], i], "at": at, "region": region,
				"route": route["id"], "meters": meters, "kind": ["vista", "resource", "stones"][i % 3]})

	for region in layout.regions:
		var region_id: String = region["id"]
		var sites: Array = road_sites.get(region_id, [])
		var used: Array[Vector2] = []
		var names: Array = REGION_LANDMARKS[region_id]
		for i in range(names.size()):
			var source_sites := _landmark_anchors(layout, names[i][1], sites)
			var at := _choose_site(layout, region, source_sites, used, 95.0, 130.0, rng)
			used.append(at)
			layout.landmarks.append({"id": str(names[i][0]).to_snake_case().replace("'", ""),
				"name": names[i][0], "kind": names[i][1], "region": region_id, "at": at, "signature": i == 0})
		if region_id != "home":
			var at := _choose_site(layout, region, sites, used, 280.0, 170.0, rng)
			used.append(at)
			layout.outposts.append({"id": region_id + "_outpost", "name": region["resource"] + " outpost site",
				"region": region_id, "at": at, "resource": region["resource"]})
		var shrine_count := 6 if region_id not in CAMP_IDS else (2 if region_id == "home" else 3)
		for i in range(shrine_count):
			var at := _choose_site(layout, region, sites, used, 310.0, 185.0, rng)
			used.append(at)
			layout.shrine_candidates.append({"id": "%s_shrine_%02d" % [region_id, i + 1], "region": region_id,
				"at": at, "ring": layout.ring_at(at), "kind": "bone_shrine" if i % 2 == 0 else "ritual_site"})


static func _landmark_anchors(layout, kind: String, road_sites: Array) -> Array:
	var feature: String = {"lake": "lake", "volcano": "lava_pool", "apex": "lava_pool"}.get(kind, "")
	if not feature.is_empty():
		for barrier in layout.barriers:
			if barrier["id"] == feature:
				return [barrier["landmark_anchor"]]
	return road_sites


static func _choose_site(layout, region: Dictionary, road_sites: Array, used: Array[Vector2],
		colony_spacing: float, site_spacing: float, rng: RandomNumberGenerator) -> Vector2:
	var center: Vector2 = region["at"]
	var outline: PackedVector2Array = region["outline"]
	var rect := Rect2(outline[0], Vector2.ZERO)
	for vertex in outline:
		rect = rect.expand(vertex)
	for i in range(720):
		var at: Vector2
		if i < 400 and not road_sites.is_empty():
			var anchor: Vector2 = road_sites[rng.randi_range(0, road_sites.size() - 1)]
			at = anchor + Vector2.from_angle(rng.randf_range(0.0, TAU)) * rng.randf_range(45.0, 215.0)
		else:
			at = Vector2(rng.randf_range(rect.position.x, rect.end.x), rng.randf_range(rect.position.y, rect.end.y))
		at = at.round()
		if Geometry2D.is_point_in_polygon(at, outline) and layout.region_at(at) == region["id"] \
				and _open_site(layout, at, used, colony_spacing, site_spacing):
			return at
	return center


static func _open_site(layout, at: Vector2, used: Array[Vector2], colony_spacing: float, site_spacing: float) -> bool:
	if not layout.bounds().grow(-55.0).has_point(at) or not layout.barrier_at(at).is_empty():
		return false
	for site in layout.colonies:
		if at.distance_squared_to(site["at"]) < colony_spacing * colony_spacing:
			return false
	for point in used:
		if at.distance_squared_to(point) < site_spacing * site_spacing:
			return false
	return true
