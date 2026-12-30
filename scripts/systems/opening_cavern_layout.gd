extends RefCounted
## Walkable blockout of the Waking Hollow opening cavern (docs/design/OPENING_CAVERN_DESIGN.md).
## Local metres from ORIGIN. The route runs from the mouth tunnel (+Z) north through seven rooms to
## the Exit Slope. A shared edge between two sectors is an open portal.

const Strata = preload("res://scripts/systems/hollow_strata.gd")
const Shell = preload("res://scripts/systems/cave_shell.gd")

## Far from the valley and 400 m from Hollow Jaw's chamber, so the two interiors never overlap.
const ORIGIN := Vector3(12600.0, 0.0, 12000.0)
const ROCK_LAYER := 2
const SPACE_RADIUS := 110.0
const CHASM_DEPTH := -4.5

const ENTRY := Vector3(0.0, 0.7, 62.6)
const SPAWN := Vector3(0.0, 0.52, 60.4)
const EMBERS := Vector3(-3.0, 0.0, 46.0)
const LIP := Vector3(12.5, 0.0, 30.5)
const NOOK := Vector3(18.5, 0.0, 23.0)
const HUNTER := Vector3(20.0, 0.0, 2.0)
const GALLERY := Vector3(27.0, 0.0, -21.0)
const DEN := Vector3(56.0, 0.0, -30.0)
const PEN := Vector3(31.0, 0.0, -45.5)
const EXIT := Vector3(23.0, 2.2, -61.6)
const GATE_A := Vector2(49.0, -39.0)
const GATE_B := Vector2(57.0, -41.0)
const CHASM_NEAR := [Vector2(20.0, -31.0), Vector2(30.0, -32.0)]
const CHASM_FAR := [Vector2(20.0, -39.0), Vector2(30.0, -40.0)]
const DEN_PILLARS := [Vector2(51.5, -26.0), Vector2(60.5, -26.5), Vector2(56.5, -35.5)]
## Phase 3: the pre-boss checkpoint in the Den Approach, the east wall crack, his loot
## bundle by the south den fire, and the far side of the bone gate.
const DEN_THRESHOLD := Vector3(43.5, 0.0, -25.0)
const DEN_CRACK := Vector3(64.6, 0.0, -28.3)
const LOOT_POINT := Vector3(58.5, 0.0, -32.0)
const GATE_THROUGH := Vector3(48.0, 0.0, -42.5)

## Room order for the objective trail and checkpoints. [label, local point]
const ROOMS := [
	["Waking Hollow", Vector3(0.0, 0.0, 44.0)],
	["Crawl Run", Vector3(9.0, 0.0, 33.0)],
	["Fallen Hunter", HUNTER],
	["Trial Gallery", GALLERY],
	["Ash Horn's Den", DEN],
	["Captive Pen", PEN],
	["Exit Slope", Vector3(23.0, 1.0, -57.0)],
]

## The walking route from the mouth tunnel to the exit, through every doorway, for the in-cave pointer.
## Straight legs between neighbours stay inside the cave. Indices of each objective's goal follow.
const ROUTE := [
	Vector3(0.0, 0.0, 60.0), Vector3(0.0, 0.0, 44.0), Vector3(6.5, 0.0, 35.5), Vector3(9.0, 0.0, 33.0),
	LIP, NOOK, Vector3(19.5, 0.0, 14.0), HUNTER, Vector3(23.5, 0.0, -9.0), GALLERY,
	Vector3(42.5, 0.0, -25.0), DEN, Vector3(53.0, 0.0, -40.0), Vector3(45.0, 0.0, -43.0), PEN,
	Vector3(23.0, 1.0, -57.0), EXIT,
]
const ROUTE_DEN := 11
const ROUTE_PEN := 14
const ROUTE_EXIT := 16

# Sector, material tint, ceiling height and ordered XZ outline.
const SECTORS := [
	["Mouth Tunnel", "7a604c", 4.2, [Vector2(-2.5, 64), Vector2(2.5, 64), Vector2(2.5, 54), Vector2(-2.5, 54)]],
	["Waking Hollow", "735a4b", 7.0, [Vector2(-2.5, 54), Vector2(2.5, 54), Vector2(7, 52), Vector2(10, 45), Vector2(8, 38), Vector2(4, 35), Vector2(-2, 35), Vector2(-8, 38), Vector2(-10, 45), Vector2(-7, 52)]],
	["Crawl Run", "6b5749", 3.0, [Vector2(4, 35), Vector2(8, 38), Vector2(13, 32), Vector2(10, 29)]],
	["Low Lip", "605247", 1.3, [Vector2(10, 29), Vector2(13, 32), Vector2(15, 30), Vector2(12, 27)]],
	# Short rising ceiling between the low lip and the nook. The lip's height and outline still force a crouch.
	["Nook Entry", "6c584a", 5.0, [Vector2(12, 27), Vector2(15, 30), Vector2(16.75, 29.65), Vector2(12.35, 24.9)]],
	["Whelp Nook", "6c584a", 5.0, [Vector2(12.35, 24.9), Vector2(16.75, 29.65), Vector2(20, 29), Vector2(24, 24), Vector2(22, 18), Vector2(17, 17), Vector2(13, 21)]],
	["Hunter Passage", "66564a", 3.8, [Vector2(17, 17), Vector2(22, 18), Vector2(22, 11), Vector2(17, 11)]],
	["Fallen Hunter", "70594a", 6.5, [Vector2(17, 11), Vector2(22, 11), Vector2(27, 8), Vector2(29, 1), Vector2(26, -5), Vector2(19, -7), Vector2(12, -4), Vector2(10, 3), Vector2(13, 9)]],
	["Gallery Approach", "675649", 4.2, [Vector2(19, -7), Vector2(26, -5), Vector2(27, -12), Vector2(21, -13)]],
	["Trial Gallery", "6e584b", 9.5, [Vector2(21, -13), Vector2(27, -12), Vector2(34, -14), Vector2(40, -20), Vector2(38, -28), Vector2(30, -32), Vector2(20, -31), Vector2(14, -25), Vector2(15, -17)]],
	["Chasm South", "4f4943", 11.5, [Vector2(20, -31), Vector2(30, -32), Vector2(30, -36), Vector2(20, -35.5)]],
	["Chasm North", "4f4943", 11.5, [Vector2(20, -35.5), Vector2(30, -36), Vector2(30, -40), Vector2(20, -39)]],
	["Den Approach", "675448", 4.5, [Vector2(40, -20), Vector2(38, -28), Vector2(45, -30), Vector2(47, -22)]],
	["Ash Horn's Den", "6a5344", 11.0, [Vector2(45, -30), Vector2(47, -22), Vector2(54, -19), Vector2(62, -21), Vector2(66, -28), Vector2(64, -36), Vector2(57, -41), Vector2(49, -39)]],
	["Gate Passage", "625249", 4.2, [Vector2(40, -41), Vector2(49, -39), Vector2(57, -41), Vector2(44, -46)]],
	["Captive Pen", "6b574a", 6.5, [Vector2(20, -39), Vector2(30, -40), Vector2(40, -41), Vector2(44, -46), Vector2(40, -51), Vector2(28, -52), Vector2(19, -48)]],
	["Exit Slope", "77634f", 4.5, [Vector2(19, -48), Vector2(28, -52), Vector2(27, -63), Vector2(19, -62)]],
]
const UNWALKABLE := ["Chasm South", "Chasm North"]


static func floor_y(point: Vector2) -> float:
	if point.y >= 54.0:
		return (point.y - 54.0) * 0.08
	if point.x >= 19.5 and point.x <= 30.5 and point.y <= -34.9 and point.y >= -36.6:
		return CHASM_DEPTH
	if point.x >= 17.0 and point.x <= 30.0 and point.y < -52.0:
		return clampf((-52.0 - point.y) / 10.0, 0.0, 1.0) * 2.4
	return 0.0


static func sector_at(point: Vector2) -> String:
	return Shell.sector_at(SECTORS, point)


static func walkable_sector_at(point: Vector2) -> String:
	var sector := sector_at(point)
	return "" if sector in UNWALKABLE else sector


## Index into ROOMS of the room whose anchor is nearest to a walkable local point, or -1.
static func room_index_at(local: Vector3) -> int:
	if walkable_sector_at(Vector2(local.x, local.z)).is_empty():
		return -1
	var best := -1
	var best_d := INF
	for i in ROOMS.size():
		var d := Vector2(local.x, local.z).distance_squared_to(Vector2((ROOMS[i][1] as Vector3).x, (ROOMS[i][1] as Vector3).z))
		if d < best_d:
			best_d = d
			best = i
	return best


static func build(host: Node3D) -> void:
	var edges := Shell.edge_data(SECTORS)
	var floor_fn := func(point: Vector2) -> float: return floor_y(point)
	var rock := Shell.surface()
	var ground := Shell.surface()
	for row: Array in SECTORS:
		var ceiling: float = row[2]
		Shell.add_sector(rock, ground, PackedVector2Array(row[3]), Color(row[1]), ceiling, edges,
			0.58 if ceiling >= 9.0 else 0.27, floor_fn)
	Strata.vault(host, SECTORS, edges, floor_fn)
	Shell.add_shell(host, "HollowStone", rock, hollow_material(false), ROCK_LAYER)
	Shell.add_shell(host, "HollowFloor", ground, hollow_material(true), ROCK_LAYER)


## Splitstone with the Waking Hollow's per-room zones (soot, damp, den iron, bleached exit) instead of
## Hollow Jaw's flood gallery.
static func hollow_material(for_floor: bool) -> ShaderMaterial:
	var material := Shell.splitstone_material(for_floor, true)
	material.set_shader_parameter("hollow_surface", true)
	return material
