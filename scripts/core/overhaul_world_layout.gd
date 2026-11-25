extends Resource
## Authored geography for the 6 km world. Vector2 coordinates are world X/Z metres, north up.
## Sites carry stable string IDs. Routes join colony IDs and crossings refer to barrier IDs.

const WORLD_SIZE := 6000.0
const DEFAULT_RINGS := Vector3(1000.0, 2300.0, 4500.0)
const HEIGHTMAP_TILE_M := 1500
const HEIGHTMAP_SAMPLE_M := 2
const HEIGHTMAP_MAX_M := 800.0
const HEIGHTMAP_TILE_BYTE_LIMIT := 1500000

@export var id: String
@export var title: String
@export_multiline var summary: String
@export var height_seed: int
@export var heightmap_source: Dictionary = {
	"encoding": "r16le",
	"max_height_m": HEIGHTMAP_MAX_M,
	"sample_spacing_m": HEIGHTMAP_SAMPLE_M,
	"tile_size_m": HEIGHTMAP_TILE_M,
	"tiles_across": 4,
	"shared_edge_samples": true,
}
@export var elevation_stamps: Array[Dictionary] = []
@export var regions: Array[Dictionary] = []
@export var colonies: Array[Dictionary] = []
@export var barriers: Array[Dictionary] = []
@export var crossings: Array[Dictionary] = []
@export var outposts: Array[Dictionary] = []
@export var landmarks: Array[Dictionary] = []
@export var shrine_candidates: Array[Dictionary] = []
@export var points_of_interest: Array[Dictionary] = []
@export var routes: Array[Dictionary] = []
@export var rival_order: PackedStringArray
@export var rings_m := DEFAULT_RINGS
@export var awakening_area := Rect2()


func bounds() -> Rect2:
	return Rect2(-Vector2.ONE * WORLD_SIZE * 0.5, Vector2.ONE * WORLD_SIZE)


func colony(colony_id: String) -> Dictionary:
	return item_by_id(colonies, colony_id)


func item_by_id(items: Array[Dictionary], item_id: String) -> Dictionary:
	for site in items:
		if site["id"] == item_id:
			return site
	return {}


func region_at(point: Vector2) -> String:
	for region in regions:
		if Geometry2D.is_point_in_polygon(point, region["outline"]):
			return region["id"]
	return ""


func ring_at(point: Vector2) -> String:
	var origin := awakening_area.get_center()
	var distance := origin.distance_to(point)
	if distance <= rings_m.x:
		return "home"
	if distance <= rings_m.y:
		return "middle"
	return "outer"


func barrier_at(point: Vector2) -> String:
	for barrier in barriers:
		if barrier_contains(barrier, point) and crossing_at(barrier["id"], point).is_empty():
			return barrier["id"]
	return ""


func crossing_at(barrier_id: String, point: Vector2) -> Dictionary:
	for crossing in crossings:
		if crossing["barrier"] == barrier_id and point.distance_squared_to(crossing["at"]) <= float(crossing["radius_m"]) ** 2:
			return crossing
	return {}


## Height input for the sketch and the O2 tile baker. S1 uses 2 m intervals and unsigned 16-bit heights.
## A 1500 m tile includes 751 samples on each edge, with its final samples shared by the next tile.
func elevation_at(point: Vector2) -> float:
	var phase := float(height_seed % 100) * 0.17
	var height := 48.0 + 10.0 * sin(point.x * 0.0021 + phase) * cos(point.y * 0.0017)
	height += 6.0 * sin((point.x + point.y) * 0.0042 + phase)
	for stamp in elevation_stamps:
		var from_center: Vector2 = (point - stamp["at"]) / stamp["radii"]
		var falloff := maxf(0.0, 1.0 - from_center.length_squared())
		height += float(stamp["rise_m"]) * falloff * falloff
	return clampf(height, 0.0, HEIGHTMAP_MAX_M)


func height_sample(point: Vector2) -> int:
	return roundi(elevation_at(point) / HEIGHTMAP_MAX_M * 65535.0)


static func barrier_contains(barrier: Dictionary, point: Vector2) -> bool:
	if barrier.has("outline"):
		return Geometry2D.is_point_in_polygon(point, barrier["outline"])
	return distance_to_line(point, barrier["line"]) < float(barrier["half_width_m"])


static func distance_to_line(point: Vector2, line: PackedVector2Array) -> float:
	var closest := INF
	for i in range(1, line.size()):
		var on_line := Geometry2D.get_closest_point_to_segment(point, line[i - 1], line[i])
		closest = minf(closest, point.distance_squared_to(on_line))
	return sqrt(closest)


static func line_length(line: PackedVector2Array) -> float:
	var meters := 0.0
	for i in range(1, line.size()):
		meters += line[i - 1].distance_to(line[i])
	return meters


static func point_at_distance(line: PackedVector2Array, meters: float) -> Vector2:
	for i in range(1, line.size()):
		var length := line[i - 1].distance_to(line[i])
		if meters <= length and length > 0.0:
			return line[i - 1].lerp(line[i], meters / length)
		meters -= length
	return line[-1]
