extends RefCounted
## Connected floor cells for the Hollow Jaw playtest. A shared edge is an open portal.

const Shell = preload("res://scripts/systems/cave_shell.gd")

const ORIGIN := Vector3(12200.0, 0.0, 12000.0)
const ROCK_LAYER := 2
const PILOT_ORIGIN := Vector3(12000.0, 0.0, 12000.0)
const EXIT := Vector3(0.0, 1.595, 53.0)
const SPAWN := Vector3(0.0, 1.49, 51.0)
const FLINT := Vector3(6.1, 0.97, 40.0)
const EMBERS := Vector3(-3.0, 0.0, 10.0)
const FORD_X := -14.0
const FORD_BARRIER_Z := -26.5
const FLOOD_TABLE := Vector3(-10.0, 0.0, -11.0)
const SQUEEZE_NEAR := Vector3(-20.0, 0.04, -11.9)
const SQUEEZE_FAR := Vector3(-20.0, 0.04, -22.7)
const FORD_SOUTH := Vector3(FORD_X, 0.04, -12.0)
const FORD_NORTH := Vector3(FORD_X, 0.04, -32.3)
const SHELF_X := -5.5
const SHELF_SOUTH := Vector3(SHELF_X, 0.04, -12.3)
const SHELF_NORTH := Vector3(SHELF_X, 0.04, -32.3)
const SHELF_CREST := Vector3(SHELF_X, 1.84, -22.0)
const SHRINE := Vector3(41.0, 0.0, -62.0)
const SHORTCUT_GATE := Vector3(55.5, 0.0, -42.0)
const SHORTCUT := Vector3(59.1, 0.0, -39.2)
const BAT_PERCH := Vector3(-5.0, 7.4, 6.0)

# Sector, material tint, ceiling height and ordered XZ outline.
const SECTORS := [
	["Threshold", "78604e", 5.8, [Vector2(-4, 54), Vector2(4, 54), Vector2(4, 48), Vector2(-4, 48)]],
	["Entrance Bend", "755949", 5.8, [Vector2(-4, 48), Vector2(4, 48), Vector2(9, 40), Vector2(0, 40)]],
	["Lower Descent", "73594d", 6.3, [Vector2(0, 40), Vector2(9, 40), Vector2(4, 30), Vector2(-5, 30)]],
	["Hall Approach", "755b4d", 7.2, [Vector2(-5, 30), Vector2(4, 30), Vector2(4, 24), Vector2(-4, 24)]],
	["Bone Hall", "6e584b", 15.0, [Vector2(-22, 5), Vector2(-19, -3), Vector2(-17, -6), Vector2(-4, -6), Vector2(6, -9), Vector2(14, -5), Vector2(18, 2), Vector2(18, 8), Vector2(18, 15), Vector2(12, 22), Vector2(4, 24), Vector2(-4, 24), Vector2(-12, 23), Vector2(-20, 17)]],
	["Alcove Passage", "63554a", 6.8, [Vector2(18, 15), Vector2(18, 8), Vector2(23, 8), Vector2(28, 4), Vector2(32, 5), Vector2(31, 11), Vector2(28, 11), Vector2(24, 15)]],
	["Deep Dweller Alcove", "70624f", 9.5, [Vector2(31, 11), Vector2(32, 5), Vector2(36, 2), Vector2(46, 3), Vector2(51, 7), Vector2(53, 14), Vector2(49, 20), Vector2(39, 21), Vector2(33, 17)]],
	["South Bank", "58594f", 8.0, [Vector2(-20, -8), Vector2(-21, -13), Vector2(-19, -13), Vector2(-16, -13), Vector2(-12, -13), Vector2(-8, -13), Vector2(-3, -13), Vector2(-4, -6), Vector2(-17, -6)]],
	["Squeeze", "585349", 1.40, [Vector2(-21, -13), Vector2(-21, -21), Vector2(-19, -21), Vector2(-19, -13)]],
	["Squeeze Outlet", "57564c", 5.4, [Vector2(-21, -21), Vector2(-21, -25), Vector2(-16, -25), Vector2(-16, -21), Vector2(-19, -21)]],
	["Ford Inlet", "53615a", 7.0, [Vector2(-16, -13), Vector2(-16, -21), Vector2(-12, -21), Vector2(-12, -13)]],
	["Ford Pool", "4d5c57", 8.2, [Vector2(-16, -21), Vector2(-16, -25), Vector2(-12, -25), Vector2(-12, -21)]],
	["Ford Outlet", "495752", 8.0, [Vector2(-16, -25), Vector2(-16, -31), Vector2(-12, -31), Vector2(-12, -25)]],
	["Shelf Ascent", "6c6557", 7.5, [Vector2(-8, -13), Vector2(-8, -20), Vector2(-3, -20), Vector2(-3, -13)]],
	["Raised Shelf", "66635a", 8.5, [Vector2(-8, -20), Vector2(-8, -24), Vector2(-3, -24), Vector2(-3, -20)]],
	["Shelf Descent", "646157", 7.5, [Vector2(-8, -24), Vector2(-8, -31), Vector2(-3, -31), Vector2(-3, -24)]],
	["North Bank", "5b5a50", 8.5, [Vector2(-18, -34), Vector2(-17, -36), Vector2(-4, -36), Vector2(-2, -34), Vector2(-3, -31), Vector2(-8, -31), Vector2(-12, -31), Vector2(-16, -31)]],
	["Alpha Den", "655344", 12.5, [Vector2(-17, -36), Vector2(-23, -34), Vector2(-31, -37), Vector2(-33, -46), Vector2(-28, -54), Vector2(-17, -59), Vector2(-10, -57), Vector2(-4, -58), Vector2(0, -54), Vector2(0, -47), Vector2(-4, -40), Vector2(-4, -36)]],
	["Shrine Passage", "62534d", 7.8, [Vector2(0, -47), Vector2(0, -54), Vector2(4, -54), Vector2(8, -59), Vector2(13, -59), Vector2(13, -51), Vector2(10, -52), Vector2(6, -47)]],
	["Shrine Cavern", "6a574d", 17.5, [Vector2(13, -51), Vector2(13, -59), Vector2(22, -65), Vector2(33, -67), Vector2(43, -66), Vector2(51, -63), Vector2(57, -56), Vector2(58, -46), Vector2(57, -44), Vector2(54, -40), Vector2(53, -39), Vector2(45, -37), Vector2(36, -39), Vector2(26, -36), Vector2(17, -42)]],
	["Return Passage", "5e5d52", 6.1, [Vector2(57, -44), Vector2(63, -41), Vector2(60, -36), Vector2(54, -40)]],
]


static func floor_y(point: Vector2) -> float:
	if point.y >= 24.0:
		return (point.y - 24.0) * 0.055
	if point.x >= -8.0 and point.x <= -3.0 and point.y <= -13.0 and point.y >= -31.0:
		return 1.8 * clampf(minf((-13.0 - point.y) / 7.0, (point.y + 31.0) / 7.0), 0.0, 1.0)
	return 0.0


static func sector_at(point: Vector2) -> String:
	return Shell.sector_at(SECTORS, point)


static func build(host: Node3D) -> void:
	var edges := Shell.edge_data(SECTORS)
	var floor_fn := func(point: Vector2) -> float: return floor_y(point)
	var expedition_rock := Shell.surface()
	var expedition_floor := Shell.surface()
	var shrine_rock := Shell.surface()
	var shrine_floor := Shell.surface()
	for row: Array in SECTORS:
		var outline := PackedVector2Array(row[3])
		var ceiling: float = row[2]
		var tint := Color(row[1])
		if row[0] in ["Shrine Cavern", "Return Passage"]:
			Shell.add_sector(shrine_rock, shrine_floor, outline, Color.WHITE, ceiling, edges, 1.0, floor_fn)
		else:
			# The narrow traversal and combat passages get shallow ribs. Use the same
			# triangles for the visible shell and collision, including the shelf slopes.
			var relief := 0.58 if ceiling >= 9.0 else 0.27
			Shell.add_sector(expedition_rock, expedition_floor, outline, tint, ceiling, edges, relief, floor_fn)

	Shell.add_shell(host, "ExpeditionStone", expedition_rock, Shell.splitstone_material(false, true), ROCK_LAYER)
	Shell.add_shell(host, "ExpeditionFloor", expedition_floor, Shell.splitstone_material(true, true), ROCK_LAYER)
	Shell.add_shell(host, "ShrineVault", shrine_rock, Shell.splitstone_material(false), ROCK_LAYER)
	Shell.add_shell(host, "ShrineFloor", shrine_floor, Shell.splitstone_material(true), ROCK_LAYER)
