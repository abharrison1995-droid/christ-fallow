extends RefCounted
## The Waking Hollow's art pass (Job 14, Cavern Phase 5; docs/design/OPENING_CAVERN_DESIGN.md). Stateless:
## room dressing, wall and ceiling pieces fitted to the Splitstone shell, the room lights and the daylight
## shafts. Gameplay props (gatherables, the Fallen Hunter, the hide target, the fences, the gate, the loot and
## the captive's stake) stay with opening_cavern.gd, which uses this file's asset paths for their visuals.
##
## Every dressing root sits under the interior's "Dressing" node with the `waking_dressing` meta holding its
## solid radius. Most pieces are walk-through; the few solid ones (stalagmites, totems, the brazier) stand
## off every walking route and prompt (verify_opening_cavern checks SOLID_CLEARANCE against Layout.ROUTE).

const Layout = preload("res://scripts/systems/opening_cavern_layout.gd")
const SHAFT_SHADER = preload("res://scripts/shaders/light_shaft.gdshader")

const HOLLOW := "res://assets/models/cave/waking_hollow/"
const LIGHT := "res://assets/models/cave/cave_entry_and_light/"
const LORE := "res://assets/models/cave/cave_sound_and_lore/"
const CAMP := "res://assets/models/environment/settlement/"
const ROCKFALL := "res://assets/models/cave/traversal/rockfall_scatter.glb"
const STALAGMITE := LORE + "cave_stalagmite_small.glb"
const FUNGUS := LIGHT + "cave_light_glow_fungus.glb"
const BONES := HOLLOW + "hollow_bone_pile.glb"
const TOTEM := HOLLOW + "hollow_skull_totem.glb"
const SCONCE := LIGHT + "cave_light_wall_sconce.glb"
const WORMS := LIGHT + "cave_light_glow_worm_patch.glb"

## Exact approved model replacements for this opening loader only.
const REVIEWED_OPENING_PROPS := {
	"res://assets/models/cave/cave_entry_and_light/cave_light_ember_pit.glb": "res://assets/models/review_or8/props/cave_light_ember_pit.glb",
	"res://assets/models/cave/cave_sound_and_lore/tipped_pot.glb": "res://assets/models/review_or8/props/tipped_pot.glb",
	"res://assets/models/cave/waking_hollow/hollow_sleeping_pelt.glb": "res://assets/models/review_or8/props/hollow_sleeping_pelt.glb",
	"res://assets/models/cave/waking_hollow/hollow_skull_totem.glb": "res://assets/models/review_or8/props/hollow_skull_totem.glb",
	"res://assets/models/cave/waking_hollow/hollow_flint_nodule.glb": "res://assets/models/review_or8/props/hollow_flint_nodule.glb",
	"res://assets/models/cave/waking_hollow/hollow_deadwood.glb": "res://assets/models/review_or8/props/hollow_deadwood.glb",
	"res://assets/models/cave/cave_sound_and_lore/shroom_inkcap.glb": "res://assets/models/review_or8/props/shroom_inkcap.glb",
	"res://assets/models/cave/waking_hollow/hollow_loot_bundle.glb": "res://assets/models/review_or8/props/hollow_loot_bundle.glb",
	"res://assets/models/cave/waking_hollow/hollow_hunter_remains.glb": "res://assets/models/review_or8/props/hollow_hunter_remains.glb",
	"res://assets/models/cave/waking_hollow/hollow_hide_target.glb": "res://assets/models/review_or8/props/hollow_hide_target.glb",
	"res://assets/models/cave/waking_hollow/hollow_captive_stake.glb": "res://assets/models/review_or8/props/hollow_captive_stake.glb",
	"res://assets/models/cave/waking_hollow/hollow_captive_bindings.glb": "res://assets/models/review_or8/props/hollow_captive_bindings.glb",
	"res://assets/models/cave/waking_hollow/hollow_gate_tusks.glb": "res://assets/models/review_or8/props/hollow_gate_tusks.glb",
	"res://assets/models/cave/waking_hollow/hollow_bone_fence.glb": "res://assets/models/review_or8/props/hollow_bone_fence.glb",
	"res://assets/models/cave/waking_hollow/hollow_bone_pile.glb": "res://assets/models/review_or8/props/hollow_bone_pile.glb",
	"res://assets/models/cave/traversal/rockfall_scatter.glb": "res://assets/models/review_or8/props/rockfall_scatter.glb",
	"res://assets/models/cave/cave_entry_and_light/cave_light_wall_sconce.glb": "res://assets/models/final_four/caves/cave_light_wall_sconce.glb",
	"res://assets/models/cave/cave_entry_and_light/cave_light_glow_fungus.glb": "res://assets/models/final_four/caves/cave_light_glow_fungus.glb",
	"res://assets/models/cave/cave_entry_and_light/cave_light_glow_worm_patch.glb": "res://assets/models/final_four/caves/cave_light_glow_worm_patch.glb",
	"res://assets/models/cave/cave_sound_and_lore/shroom_shelf_fungus.glb": "res://assets/models/final_four/caves/shroom_shelf_fungus.glb",
	"res://assets/models/cave/cave_sound_and_lore/cave_flint_vein.glb": "res://assets/models/final_four/caves/cave_flint_vein.glb",
	"res://assets/models/cave/cave_sound_and_lore/cave_ochre_vein.glb": "res://assets/models/final_four/caves/cave_ochre_vein.glb",
	"res://assets/models/cave/cave_sound_and_lore/shroom_ochre_bracket.glb": "res://assets/models/final_four/caves/shroom_ochre_bracket.glb",
	"res://assets/models/cave/cave_sound_and_lore/cave_stalagmite_small.glb": "res://assets/models/final_four/caves/cave_stalagmite_small.glb",
	"res://assets/models/cave/cave_sound_and_lore/cave_cavein_debris.glb": "res://assets/models/final_four/caves/cave_cavein_debris.glb",
	"res://assets/models/cave/shrine/shrine_altar.glb": "res://assets/models/final_four/caves/shrine_altar.glb",
}


## A solid piece keeps at least this far (metres, centre to the nearest leg of Layout.ROUTE) from the route.
const SOLID_CLEARANCE := 1.4
## The most lights the art pass may put in the interior, and the most that may reach one room's station.
const LIGHT_BUDGET := 20
const NEAR_LIGHT_BUDGET := 7
const DRESSING_META := "waking_dressing"
const FLAME_META := "waking_flame"

## Floor pieces: [label, asset, local XZ, scale, yaw, solid radius (0 = walk-through)]
const PROPS := [
	# 0 Mouth Tunnel: fallen rock and shelf fungus along the walls of the daylit tunnel.
	["MouthRubble", ROCKFALL, Vector2(-1.75, 57.0), 0.7, 1.2, 0.0],
	["MouthFungus", LORE + "shroom_shelf_fungus.glb", Vector2(2.0, 55.4), 0.9, -1.4, 0.0],
	# 1 Waking Hollow: the cold camp where the Chieftain woke.
	["HollowEmberPit", LIGHT + "cave_light_ember_pit.glb", Vector2(-3.0, 46.0), 0.95, 0.3, 0.0],
	["HollowBed", HOLLOW + "hollow_sleeping_pelt.glb", Vector2(-6.2, 49.2), 1.0, 0.7, 0.0],
	["HollowPot", LORE + "tipped_pot.glb", Vector2(-4.9, 47.9), 1.1, 2.2, 0.0],
	["HollowStalagmiteE", STALAGMITE, Vector2(7.6, 47.0), 2.2, 0.4, 0.32],
	["HollowStalagmiteW", STALAGMITE, Vector2(-8.2, 41.5), 2.6, 1.3, 0.38],
	["HollowStalagmiteS", STALAGMITE, Vector2(6.6, 40.0), 1.7, 2.0, 0.26],
	["HollowFungusE", FUNGUS, Vector2(8.6, 43.5), 1.3, 0.5, 0.0],
	["HollowFungusW", FUNGUS, Vector2(-7.2, 38.9), 1.1, 2.0, 0.0],
	# 2 Crawl Run: damp, lit only by fungus.
	["CrawlFungusA", FUNGUS, Vector2(9.7, 35.2), 1.0, 0.2, 0.0],
	["CrawlFungusB", FUNGUS, Vector2(10.8, 33.6), 0.9, 1.7, 0.0],
	# Whelp Nook: the lion's gnawed bones.
	["NookBones", BONES, Vector2(21.8, 20.6), 0.8, 0.9, 0.0],
	["NookBracket", LORE + "shroom_ochre_bracket.glb", Vector2(20.6, 27.3), 1.2, 2.6, 0.0],
	["NookFungus", FUNGUS, Vector2(14.0, 22.5), 1.2, 0.0, 0.0],
	["NookStalagmite", STALAGMITE, Vector2(23.0, 23.3), 2.0, 0.8, 0.3],
	["PassageFungus", FUNGUS, Vector2(21.3, 15.5), 0.9, 1.0, 0.0],
	# 3 Fallen Hunter: pale stone under a daylight crack.
	["HunterStalagmiteE", STALAGMITE, Vector2(26.3, 2.5), 2.4, 0.2, 0.34],
	["HunterStalagmiteSW", STALAGMITE, Vector2(13.0, -2.6), 2.0, 1.0, 0.3],
	["HunterDebris", LORE + "cave_cavein_debris.glb", Vector2(16.2, -5.0), 0.7, 0.3, 0.0],
	["ApproachFungus", FUNGUS, Vector2(25.9, -7.8), 1.1, 0.4, 0.0],
	# 4 Trial Gallery: tall and cold, with old kills and the glowing chasm.
	["GalleryStalagmiteW", STALAGMITE, Vector2(16.2, -20.5), 3.0, 0.0, 0.45],
	["GalleryStalagmiteNE", STALAGMITE, Vector2(34.0, -15.6), 2.4, 1.0, 0.34],
	["GalleryStalagmiteSW", STALAGMITE, Vector2(17.6, -27.4), 2.2, 2.0, 0.32],
	["GalleryBones", BONES, Vector2(34.6, -27.6), 1.0, 2.3, 0.0],
	["GalleryDebris", LORE + "cave_cavein_debris.glb", Vector2(30.5, -13.6), 0.6, 2.8, 0.0],
	["ChasmFungusA", FUNGUS, Vector2(21.0, -30.2), 1.0, 0.0, 0.0],
	["ChasmFungusB", FUNGUS, Vector2(29.2, -31.0), 1.1, 1.0, 0.0],
	# Den Approach: skull totems warn off visitors.
	["ApproachTotemN", TOTEM, Vector2(46.0, -23.0), 1.0, -PI / 2.0, 0.22],
	["ApproachTotemS", TOTEM, Vector2(39.7, -27.0), 0.95, -PI / 2.0, 0.22],
	# 5 Ash Horn's Den: his fires, bed, tanning frame and kills.
	["DenHearth", CAMP + "band_hearth.glb", Vector2(50.9, -22.4), 0.85, -0.405, 0.0],
	["DenSpit", CAMP + "roast_spit.glb", Vector2(61.3, -35.2), 1.0, 2.52, 0.0],
	["DenBed", HOLLOW + "hollow_sleeping_pelt.glb", Vector2(62.0, -24.3), 1.1, -0.6, 0.0],
	["DenFrame", CAMP + "hide_tanning_frame.glb", Vector2(57.2, -20.8), 1.0, 0.245, 0.0],
	["DenBonesW", BONES, Vector2(47.6, -33.2), 1.1, 0.4, 0.0],
	["DenBonesE", BONES, Vector2(63.0, -32.0), 0.9, 2.0, 0.0],
	["DenTotem", TOTEM, Vector2(54.4, -20.4), 0.9, PI, 0.0],
	["DenCrackRubble", ROCKFALL, Vector2(63.9, -25.9), 0.6, 2.4, 0.0],
	# The bone gate's tusk frame stays after the gate opens.
	["GateTusks", HOLLOW + "hollow_gate_tusks.glb", Vector2(53.0, -40.0), 1.0, 0.245, 0.0],
	# 6 Captive Pen: a brazier, a warning totem and old bones.
	["PenBrazier", CAMP + "outpost_brazier.glb", Vector2(35.0, -49.6), 1.0, 0.0, 0.3],
	["PenTotem", TOTEM, Vector2(42.0, -47.3), 0.9, -PI / 2.0, 0.2],
	["PenBones", BONES, Vector2(21.4, -46.0), 0.8, 1.0, 0.0],
	["PenFungus", FUNGUS, Vector2(39.0, -41.8), 1.0, 0.6, 0.0],
	# 7 Exit Slope: rubble and fungus on the climb into daylight.
	["ExitRubble", ROCKFALL, Vector2(20.0, -56.0), 0.9, 0.5, 0.0],
	["ExitFungus", LORE + "shroom_shelf_fungus.glb", Vector2(26.4, -55.5), 1.0, 1.6, 0.0],
]

## Wall pieces fitted to the shell: [label, asset, wall start, wall end, fraction along, height above floor, scale]
const WALL_PIECES := [
	["HollowOchreVein", LORE + "cave_ochre_vein.glb", Vector2(-10, 45), Vector2(-7, 52), 0.4, 0.35, 1.0],
	["HunterFlintVein", LORE + "cave_flint_vein.glb", Vector2(27, 8), Vector2(29, 1), 0.45, 0.3, 1.0],
	["GalleryOchreVein", LORE + "cave_ochre_vein.glb", Vector2(34, -14), Vector2(40, -20), 0.5, 1.1, 1.3],
]

## Ash Horn's torches: [label, wall start, wall end, fraction along, height above floor]
const SCONCES := [
	["ApproachSconce", Vector2(40, -20), Vector2(47, -22), 0.55, 1.9],
	["DenSconceE", Vector2(62, -21), Vector2(66, -28), 0.6, 2.0],
	["DenSconceW", Vector2(49, -39), Vector2(45, -30), 0.5, 2.0],
	["GateSconce", Vector2(57, -41), Vector2(44, -46), 0.45, 1.9],
	["PenSconce", Vector2(19, -48), Vector2(20, -39), 0.6, 1.9],
]

## Glow worms hung from the roof above these local XZ points: [label, point, scale]
const CEILING_WORMS := [
	["CrawlWorms", Vector2(8.5, 34.0), 1.6],
	["NookWorms", Vector2(17.5, 22.0), 1.8],
	["PassageWorms", Vector2(19.5, 14.5), 1.4],
]

## Room lights: [name, local position, colour, energy, range, flickers]. Sconce lights are added with them.
const LIGHTS := [
	["MouthDaylight", Vector3(0.0, 3.0, 61.5), "dfe8f2", 1.8, 12.0, false],
	["HollowEmbers", Vector3(-3.0, 0.8, 46.0), "ff9a4f", 2.6, 13.0, true],
	["HollowFill", Vector3(3.3, 2.8, 38.5), "ffbd70", 1.65, 12.0, false],
	["CrawlGlow", Vector3(8.0, 1.0, 33.5), "a9d6a2", 1.3, 8.0, false],
	["LipGlow", Vector3(12.5, 0.6, 30.5), "c8d6b0", 0.9, 5.5, false],
	["NookGlow", Vector3(18.5, 2.9, 23.0), "ffdaaa", 1.85, 11.0, false],
	["HunterCrack", Vector3(20.0, 5.5, 2.0), "dbe7f2", 2.1, 15.0, false],
	["ApproachGlow", Vector3(23.0, 2.0, -9.0), "c2d4b4", 1.0, 9.0, false],
	["GalleryFill", Vector3(27.0, 7.0, -21.0), "b9b8b2", 1.6, 21.0, false],
	["ChasmGlow", Vector3(25.0, -3.0, -35.7), "6fd6e0", 1.8, 10.0, false],
	["DenFireA", Vector3(50.9, 1.0, -22.6), "ff9a4f", 2.6, 14.0, true],
	["DenFireB", Vector3(61.2, 1.1, -35.0), "ff8a3f", 2.5, 14.0, true],
	["PenBrazierLight", Vector3(35.0, 1.6, -49.6), "ffb067", 2.0, 13.0, true],
	["ExitDaylight", Vector3(23.0, 4.4, -61.6), "eef3f7", 2.6, 16.0, false],
]

## Daylight shafts: [name, top (local), bottom (local), top radius, bottom radius, strength]
const SHAFTS := [
	["MouthShaft", Vector3(0.0, 3.6, 63.6), Vector3(0.0, 0.1, 57.5), 1.2, 2.0, 0.14],
	["HunterShaft", Vector3(20.6, 6.0, 3.4), Vector3(19.6, 0.0, 1.2), 0.35, 1.5, 0.24],
	["GalleryShaft", Vector3(24.5, 8.4, -18.5), Vector3(25.5, 0.0, -22.5), 0.3, 2.0, 0.1],
	["ExitShaft", Vector3(23.0, 5.2, -62.3), Vector3(23.4, 0.1, -54.5), 1.6, 2.6, 0.18],
]


## Builds the dressing, wall pieces, sconces, worms, lights and shafts. Returns the lights that flicker.
static func build(host: Node3D) -> Array[OmniLight3D]:
	var dressing := Node3D.new()
	dressing.name = "Dressing"
	host.add_child(dressing)
	for row: Array in PROPS:
		var point: Vector2 = row[2]
		var piece := add_asset(dressing, row[1], row[0], Vector3(point.x, Layout.floor_y(point), point.y), row[3], row[4])
		if piece == null:
			continue
		var radius: float = row[5]
		piece.set_meta(DRESSING_META, radius)
		if radius > 0.0:
			_add_post_collision(piece, radius / maxf(float(row[3]), 0.01))
	var shell := host.get_node_or_null("HollowStone") as MeshInstance3D
	var faces := shell.mesh.get_faces() if shell != null else PackedVector3Array()
	for row: Array in WALL_PIECES:
		var mount := wall_mount(faces, row[2], row[3], row[4], row[5])
		if mount.is_empty():
			continue
		var inward: Vector2 = mount["inward"]
		var piece := add_asset(dressing, row[1], row[0], (mount["point"] as Vector3) + Vector3(inward.x, 0.0, inward.y) * 0.18,
			row[6], atan2(inward.x, inward.y))
		if piece != null:
			piece.set_meta(DRESSING_META, 0.0)
	var flames: Array[OmniLight3D] = []
	for row: Array in SCONCES:
		var mount := wall_mount(faces, row[1], row[2], row[3], row[4])
		if mount.is_empty():
			continue
		var inward: Vector2 = mount["inward"]
		var at: Vector3 = mount["point"]
		var piece := add_asset(dressing, SCONCE, row[0], at + Vector3(inward.x, 0.0, inward.y) * 0.04, 1.1, atan2(-inward.x, -inward.y))
		if piece != null:
			piece.set_meta(DRESSING_META, 0.0)
		flames.append(_add_light(host, str(row[0]) + "Light", at + Vector3(inward.x, 0.0, inward.y) * 0.4 + Vector3.UP * 0.5,
			Color("ffb46f"), 1.5, 6.5, true))
	for row: Array in CEILING_WORMS:
		var point: Vector2 = row[1]
		var roof := ceiling_point(faces, point)
		if not is_finite(roof):
			continue
		var piece := add_asset(dressing, WORMS, row[0], Vector3(point.x, roof - 0.03, point.y), row[2], 0.0)
		if piece != null:
			piece.rotation.x = PI
			piece.set_meta(DRESSING_META, 0.0)
	for row: Array in LIGHTS:
		var light := _add_light(host, row[0], row[1], Color(row[2]), row[3], row[4], row[5])
		if row[5]:
			flames.append(light)
	for row: Array in SHAFTS:
		add_shaft(host, row[0], row[1], row[2], row[3], row[4], row[5])
	return flames


## Fire and torch flicker: a cheap two-sine wobble on each flame light's base energy.
static func flicker(flames: Array[OmniLight3D], time: float) -> void:
	for i in flames.size():
		var light := flames[i]
		if not is_instance_valid(light):
			continue
		var base: float = light.get_meta(FLAME_META, light.light_energy)
		var phase := float(i) * 1.7
		light.light_energy = base * (0.9 + 0.07 * sin(time * 7.3 + phase) + 0.04 * sin(time * 17.9 + phase * 2.3))


static func add_asset(host: Node3D, path: String, label: String, at: Vector3, size: float = 1.0, yaw: float = 0.0) -> Node3D:
	var selected: String = REVIEWED_OPENING_PROPS.get(path, path) if "--legacy-opening-art" not in OS.get_cmdline_user_args() else path
	var packed := load(selected) as PackedScene if ResourceLoader.exists(selected, "PackedScene") else null
	var node := packed.instantiate() as Node3D if packed != null else null
	if node == null and selected != path:
		push_warning("Waking Hollow approved art unavailable; keeping %s" % path)
		selected = path
		packed = load(path) as PackedScene if ResourceLoader.exists(path, "PackedScene") else null
		node = packed.instantiate() as Node3D if packed != null else null
	if node == null:
		push_warning("Waking Hollow dressing is missing %s" % path)
		return null
	node.name = label
	node.position = at
	node.rotation.y = yaw
	node.scale = Vector3.ONE * size
	host.add_child(node)
	return node


## The rock surface behind a wall point: casts from inside the room toward the wall edge a..b at the given
## height above the floor. Returns {point, inward} in local metres, or {} if the shell is not found there.
static func wall_mount(faces: PackedVector3Array, a: Vector2, b: Vector2, along: float, lift: float) -> Dictionary:
	var direction := (b - a).normalized()
	var left := Vector2(-direction.y, direction.x)
	var line := a.lerp(b, along)
	var inward := left if not Layout.sector_at(line + left * 0.15).is_empty() else -left
	var height := Layout.floor_y(line + inward * 0.5) + lift
	var from := Vector3(line.x + inward.x * 3.0, height, line.y + inward.y * 3.0)
	var to := Vector3(line.x - inward.x * 1.5, height, line.y - inward.y * 1.5)
	var nearest := INF
	var hit_point := Vector3.ZERO
	for i in range(0, faces.size(), 3):
		var centroid := (faces[i] + faces[i + 1] + faces[i + 2]) / 3.0
		if Vector2(centroid.x, centroid.z).distance_to(line) > 6.0:
			continue
		var hit: Variant = Geometry3D.segment_intersects_triangle(from, to, faces[i], faces[i + 1], faces[i + 2])
		if hit != null and from.distance_to(hit as Vector3) < nearest:
			nearest = from.distance_to(hit as Vector3)
			hit_point = hit
	if not is_finite(nearest):
		return {}
	return {"point": hit_point, "inward": inward}


## The roof height above a local XZ point, or INF.
static func ceiling_point(faces: PackedVector3Array, point: Vector2) -> float:
	var floor := Layout.floor_y(point)
	var from := Vector3(point.x, floor + 0.5, point.y)
	var to := Vector3(point.x, floor + 16.0, point.y)
	var lowest := INF
	for i in range(0, faces.size(), 3):
		var centroid := (faces[i] + faces[i + 1] + faces[i + 2]) / 3.0
		if Vector2(centroid.x, centroid.z).distance_to(point) > 8.0:
			continue
		var hit: Variant = Geometry3D.segment_intersects_triangle(from, to, faces[i], faces[i + 1], faces[i + 2])
		if hit != null:
			lowest = minf(lowest, (hit as Vector3).y)
	return lowest


## A soft additive cone from a bright opening down to the floor. UV.y runs from the top (0) to the floor (1).
static func add_shaft(host: Node3D, label: String, top: Vector3, bottom: Vector3, top_radius: float,
		bottom_radius: float, strength: float) -> MeshInstance3D:
	var axis := bottom - top
	var ez := axis.normalized()
	var helper := Vector3.UP if absf(ez.y) < 0.95 else Vector3.RIGHT
	var ex := ez.cross(helper).normalized()
	var ey := ez.cross(ex).normalized()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 12
	var bands := 3
	for band in bands:
		for side in sides:
			var quad: Array[Vector2] = [Vector2(side, band), Vector2(side + 1, band), Vector2(side + 1, band + 1),
				Vector2(side, band), Vector2(side + 1, band + 1), Vector2(side, band + 1)]
			for corner: Vector2 in quad:
				var u := corner.x / float(sides)
				var v := corner.y / float(bands)
				var radius := lerpf(top_radius, bottom_radius, v)
				var around := (ex * cos(u * TAU) + ey * sin(u * TAU))
				tool.set_normal(around)
				tool.set_uv(Vector2(u, v))
				tool.add_vertex(top + axis * v + around * radius)
	var shaft := MeshInstance3D.new()
	shaft.name = label
	shaft.mesh = tool.commit()
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = SHAFT_SHADER
	material.set_shader_parameter("strength", strength)
	shaft.material_override = material
	host.add_child(shaft)
	return shaft


static func _add_light(host: Node3D, label: String, at: Vector3, color: Color, energy: float, reach: float, flame: bool) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.name = label
	light.position = at
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.omni_attenuation = 1.3
	light.shadow_enabled = false
	if flame:
		light.set_meta(FLAME_META, energy)
	host.add_child(light)
	return light


## A walk-blocking post for a solid floor piece, on the world layer only so rock rays and sight still pass.
static func _add_post_collision(piece: Node3D, radius: float) -> void:
	var body := StaticBody3D.new()
	body.name = "Collision"
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = radius
	cylinder.height = 2.0
	shape.shape = cylinder
	shape.position = Vector3.UP * 1.0
	body.add_child(shape)
	piece.add_child(body)
