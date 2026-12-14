extends RefCounted
## The authored Crown Ridges resource and gameplay queries in world coordinates.

const World = preload("res://scripts/core/overhaul_world_layout.gd")
const Heightfield = preload("res://scripts/core/overhaul_heightfield.gd")
const SOURCE_PATH := "res://data/world/crown_ridges.tres"
const DEFAULT_ID := "crown_ridges"
const WORLD_SIZE := Vector2(6000.0, 6000.0)

const SCAN_RANGE_COMBAT := 24.0
const SCAN_RANGE_CAMP := 35.0
const SCAN_RANGE_CHARGE := 65.0
const SCAN_RANGE_GATHER := 70.0
const SCAN_RANGE_BLUEPRINT := 80.0
const SCAN_RANGE_FISH_WEIR := 128.0
const SCAN_RANGE_WOUNDED := 85.0
const SCAN_RANGE_RECRUIT := 6.5
const SCAN_RANGE_NEGOTIATE := 5.5
const SCAN_RANGE_LIVESTOCK := 4.2
const SCAN_RANGE_FIELD_AID := 5.5
const SCAN_RANGE_CONSTRUCTION_ASSIST := 4.6
const SCAN_RANGE_HARVEST := 4.8
const SCAN_RANGE_OBSIDIAN_CACHE := 3.2
const SCAN_RANGE_INSPECT := 1.5
const SCAN_RANGE_INSPECT_ENEMY := 4.2
const SCAN_RANGE_INSPECT_WILDLIFE := 4.2
const SCAN_RANGE_INSPECT_BOSS := 4.8

enum FishWeirSite { BANK, OFF_BANK, FORD }

const FISH_WEIR_COLLIDER := Vector3(4.0, 1.0, 4.0)
const FISH_WEIR_WORK_REACH := 0.75
const FISH_WEIR_BANK_STEP := 3.8
const ANTLER_BEACON_RADIUS := 0.62
const OBSIDIAN_CACHE_RADIUS := 1.25

var id := DEFAULT_ID
var ground_size := WORLD_SIZE
var blueprint_half_extent := 2996.0
var wildlife_roam_half_extent := 2998.0
var unit_half_extent := 2998.0
var camera_far := 8400.0
var camera_ray_length := 650.0
var rebel_camp_clamp := 2890.0
var settlement_radius := 62.0
var rival_building_spacing := 1.5
var river_line: PackedVector2Array
var lake_outline: PackedVector2Array
var river_width: float
var river_length: float
var river_ford_local_z: Array[float] = []
var cave_positions: Array[Vector3] = []
var antler_beacon_positions: Array[Vector3] = []
var obsidian_cache_position: Variant
var source: World
var heightfield: Heightfield
var _camps: Dictionary = {}


func _init(field: Heightfield = null) -> void:
	source = load(SOURCE_PATH) as World
	heightfield = field
	var river := source.item_by_id(source.barriers, "fallow_river")
	river_line = river["line"]
	river_width = float(river["half_width_m"]) * 2.0
	river_length = World.line_length(river_line)
	lake_outline = source.item_by_id(source.barriers, "lake")["outline"]
	for colony in source.colonies:
		_camps[colony["faction"]] = at(colony["at"])
	_camps[5] = at(source.item_by_id(source.landmarks, "hollow_bark_cave")["at"])
	_camps[6] = at(Vector2(-30.0, 10.0))
	for landmark in source.landmarks:
		if landmark["kind"] == "cave":
			cave_positions.append(at(landmark["at"]))
	obsidian_cache_position = at(source.item_by_id(source.landmarks, "obsidian_cache")["at"])
	for crossing in river_crossings():
		var frame := river_frame(crossing["pos"])
		river_ford_local_z.append(float(crossing["distance"]) - river_length * 0.5)
		for side in [-1.0, 1.0]:
			var base: Vector3 = frame.origin + frame.basis.x * (river_width * 0.5 + 8.0) * side + frame.basis.z * 8.0
			antler_beacon_positions.append(at(Vector2(base.x, base.z)))


static func has_layout(layout_id: String) -> bool:
	return layout_id == DEFAULT_ID


func at(point: Vector2) -> Vector3:
	var world := Vector3(point.x, 0.0, point.y)
	return heightfield.ground(world) if heightfield != null else world


func camp_position(faction_id: int) -> Vector3:
	return _camps.get(faction_id, _camps[0])


func river_point(local_z: float) -> Vector3:
	return at(World.point_at_distance(river_line, clampf(local_z + river_length * 0.5, 0.0, river_length)))


func river_crossings() -> Array[Dictionary]:
	var fords: Array[Dictionary] = []
	for crossing in source.crossings:
		if crossing["kind"] == "ford":
			var position := at(crossing["at"])
			fords.append({"id": crossing["id"], "pos": position, "half_width": crossing["radius_m"],
				"distance": _river_segment(position)["distance"]})
	return fords


## Local X crosses the river and local Z follows its nearest segment.
func river_frame(point: Vector3) -> Transform3D:
	var segment := _river_segment(point)
	var forward: Vector2 = segment["direction"]
	var along := Vector3(forward.x, 0.0, forward.y)
	return Transform3D(Basis(Vector3.UP.cross(along), Vector3.UP, along), at(segment["center"]))


func _river_segment(point: Vector3) -> Dictionary:
	var target := Vector2(point.x, point.z)
	var best := INF
	var distance := 0.0
	var result := {}
	for i in range(1, river_line.size()):
		var start := river_line[i - 1]
		var finish := river_line[i]
		var center := Geometry2D.get_closest_point_to_segment(target, start, finish)
		var squared := center.distance_squared_to(target)
		if squared < best:
			best = squared
			result = {"center": center, "direction": (finish - start).normalized(),
				"distance": distance + start.distance_to(center)}
		distance += start.distance_to(finish)
	return result


## The rotated footprint must straddle the shore and leave the ford approaches open.
func fish_weir_site(point: Vector3, yaw: float, nav_cell_size: float) -> FishWeirSite:
	var segment := _river_segment(point)
	var frame := river_frame(point)
	var local := frame.affine_inverse() * point
	var axes := frame.basis.inverse() * Basis(Vector3.UP, yaw)
	var half := FISH_WEIR_COLLIDER * 0.5
	var bank_extent := absf(axes.x.x) * half.x + absf(axes.z.x) * half.z
	var along_extent := absf(axes.x.z) * half.x + absf(axes.z.z) * half.z
	var distance: float = segment["distance"]
	if (absf(absf(local.x) - river_width * 0.5) > bank_extent - 0.6 or absf(local.z) > along_extent
			or distance < along_extent or distance > river_length - along_extent):
		return FishWeirSite.OFF_BANK
	for ford in river_crossings():
		if absf(distance - float(ford["distance"])) < float(ford["half_width"]) + along_extent + nav_cell_size:
			return FishWeirSite.FORD
	return FishWeirSite.BANK


func fish_weir_work_point(point: Vector3) -> Vector3:
	var frame := river_frame(point)
	var across := frame.basis.x
	var bank := signf(across.dot(point - frame.origin))
	var work := point + across * bank * FISH_WEIR_BANK_STEP
	return at(Vector2(work.x, work.z))


## Job 30's first route on Crown Ridges, from the owner-approved pins (docs/design/job30/route-pins.json):
## the Waking Hollow exit, camp 0, the wildlife stop and the east raider lane, as world X/Z in metres.
const ROUTE_EXIT := Vector2(101.52, -86.45)
const ROUTE_CAMP := Vector2(110.0, -90.0)
const ROUTE_WILDLIFE_VIEW := Vector2(119.0, -68.0)
const ROUTE_RAIDER_LANE := Vector2(141.0, -84.0)
## The camp boar herd keeps to the meadow south-east of the wildlife stop, in view from it and from camp.
const ROUTE_MEADOW := Vector2(126.0, -61.0)
const ROUTE_MEADOW_REACH := 7.0
## A camp founded this close to camp 0 counts as on the route, so its first raid uses the east lane.
const ROUTE_CAMP_RADIUS := 40.0


## The direction of the first raid's approach, or zero for a camp founded away from the route.
func route_raid_bearing(camp: Vector3) -> Vector3:
	if id != DEFAULT_ID or Vector2(camp.x, camp.z).distance_to(ROUTE_CAMP) > ROUTE_CAMP_RADIUS:
		return Vector3.ZERO
	var lane := ROUTE_RAIDER_LANE - ROUTE_CAMP
	return Vector3(lane.x, 0.0, lane.y).normalized()


## Each entry is [species, home, count] with an optional fourth value: the herd's reach from home in metres.
func wildlife_territories() -> Array:
	return [
		["DEER", Vector2(134, -102), 4], ["DEER", Vector2(-1510, -560), 4],
		["BOAR", ROUTE_MEADOW, 3, ROUTE_MEADOW_REACH], ["BOAR", Vector2(-1684, -520), 2],
		["SLATEBACK_BOAR", Vector2(-1676, -520), 1],
		["WOLF", Vector2(-1480, -680), 3], ["WOLF", Vector2(282, -184), 2],
		["REEDJAW", Vector2(1970, 168), 1], ["SABERTOOTH", Vector2(-1810, -1140), 2],
		["MAMMOTH", Vector2(170, -212), 1], ["MAMMOTH", Vector2(-1740, -438), 1],
		["CAVE_BEAR", Vector2(282, -2630), 1],
		["BOAR", Vector2(-988, 2310), 3], ["SLATEBACK_BOAR", Vector2(-344, 1820), 2],
		["WOLF", Vector2(510, 1480), 3], ["SABERTOOTH", Vector2(826, 1758), 2],
		["SLATEBACK_BOAR", Vector2(-1270, -1692), 3], ["WOLF", Vector2(-842, -1770), 2],
		["BOAR", Vector2(1320, 963), 3], ["REEDJAW", Vector2(1507, 1118), 2],
		["DEER", Vector2(1587, -334), 3], ["BOAR", Vector2(1110, -2130), 3],
	]
