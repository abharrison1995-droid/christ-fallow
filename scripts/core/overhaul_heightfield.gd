extends RefCounted
## Read-only Crown Ridges heightfield. Tile rows advance south, samples advance east.

const Layout = preload("res://scripts/core/overhaul_world_layout.gd")
const FORMAT_VERSION := 1
const TILE_SPACING := Layout.HEIGHTMAP_SAMPLE_M
const TILES_ACROSS := 4
const TILE_QUADS := Layout.HEIGHTMAP_TILE_M / TILE_SPACING
const TILE_SIDE := TILE_QUADS + 1
const TILE_BYTES := TILE_SIDE * TILE_SIDE * 2
const WORLD_QUADS := TILE_QUADS * TILES_ACROSS
const ORIGIN := Vector2.ONE * (-Layout.WORLD_SIZE * 0.5)
const HEIGHT_UNIT := Layout.HEIGHTMAP_MAX_M / 65535.0
const MANIFEST := "heightfield.json"

var _tiles: Array[PackedByteArray] = []


static func tile_name(tile: Vector2i) -> String:
	return "height_%d_%d.r16" % [tile.x, tile.y]


func load_tiles(directory: String, layout_id: String) -> Error:
	# Streamer jobs read these arrays concurrently after the initial load.
	if is_loaded():
		return ERR_ALREADY_IN_USE
	var manifest_path := directory.path_join(MANIFEST)
	if not FileAccess.file_exists(manifest_path):
		return ERR_FILE_NOT_FOUND
	var manifest: Variant = JSON.parse_string(FileAccess.get_file_as_string(manifest_path))
	if not manifest is Dictionary or manifest.get("version") != FORMAT_VERSION \
			or manifest.get("layout") != layout_id or manifest.get("encoding") != "r16le" \
			or manifest.get("tiles_across") != TILES_ACROSS or manifest.get("samples_per_side") != TILE_SIDE \
			or manifest.get("spacing_m") != TILE_SPACING or manifest.get("max_height_m") != Layout.HEIGHTMAP_MAX_M:
		return ERR_FILE_CORRUPT
	var tiles: Array[PackedByteArray] = []
	for z in range(TILES_ACROSS):
		for x in range(TILES_ACROSS):
			var path := directory.path_join(tile_name(Vector2i(x, z)))
			var file := FileAccess.open(path, FileAccess.READ)
			if file == null:
				return FileAccess.get_open_error()
			if file.get_length() != TILE_BYTES:
				return ERR_FILE_CORRUPT
			var bytes := file.get_buffer(TILE_BYTES)
			if bytes.size() != TILE_BYTES:
				return ERR_FILE_CANT_READ
			tiles.append(bytes)
	if not _seams_match(tiles):
		return ERR_FILE_CORRUPT
	_tiles = tiles
	return OK


func is_loaded() -> bool:
	return not _tiles.is_empty()


static func _seams_match(tiles: Array[PackedByteArray]) -> bool:
	for z in range(TILES_ACROSS):
		for x in range(TILES_ACROSS):
			var index := z * TILES_ACROSS + x
			var tile := tiles[index]
			if x + 1 < TILES_ACROSS:
				var east := tiles[index + 1]
				for row in range(TILE_SIDE):
					var offset := row * TILE_SIDE * 2
					if tile.decode_u16(offset + TILE_QUADS * 2) != east.decode_u16(offset):
						return false
			if z + 1 < TILES_ACROSS:
				var south := tiles[index + TILES_ACROSS]
				for column in range(TILE_SIDE):
					var offset := column * 2
					if tile.decode_u16(TILE_QUADS * TILE_SIDE * 2 + offset) != south.decode_u16(offset):
						return false
	return true


func sample(x: int, z: int) -> float:
	x = clampi(x, 0, WORLD_QUADS)
	z = clampi(z, 0, WORLD_QUADS)
	var tx := mini(x / TILE_QUADS, TILES_ACROSS - 1)
	var tz := mini(z / TILE_QUADS, TILES_ACROSS - 1)
	var local_x := x - tx * TILE_QUADS
	var local_z := z - tz * TILE_QUADS
	return _tiles[tz * TILES_ACROSS + tx].decode_u16((local_z * TILE_SIDE + local_x) * 2) * HEIGHT_UNIT


## Exact R16 samples for one complete row, with the shared tile edges emitted once.
func sample_row(z: int) -> PackedInt32Array:
	z = clampi(z, 0, WORLD_QUADS)
	var tile_z := mini(z / TILE_QUADS, TILES_ACROSS - 1)
	var row_offset := (z - tile_z * TILE_QUADS) * TILE_SIDE * 2
	var row := PackedInt32Array()
	row.resize(WORLD_QUADS + 1)
	for tile_x in range(TILES_ACROSS):
		var tile := _tiles[tile_z * TILES_ACROSS + tile_x]
		var first := tile_x * TILE_QUADS
		var count := TILE_SIDE if tile_x == TILES_ACROSS - 1 else TILE_QUADS
		for x in range(count):
			row[first + x] = tile.decode_u16(row_offset + x * 2)
	return row


## The two triangles match HeightMapShape3D and the finest render mesh.
func height_at(point: Vector2) -> float:
	var pixel := ((point - ORIGIN) / float(TILE_SPACING)).clamp(Vector2.ZERO, Vector2.ONE * WORLD_QUADS)
	var x := mini(floori(pixel.x), WORLD_QUADS - 1)
	var z := mini(floori(pixel.y), WORLD_QUADS - 1)
	var u := pixel.x - x
	var v := pixel.y - z
	# Each tile includes its east and south edges, validated when tiles are loaded.
	var tile_x := x / TILE_QUADS
	var tile_z := z / TILE_QUADS
	var tile := _tiles[tile_z * TILES_ACROSS + tile_x]
	var local_x := x - tile_x * TILE_QUADS
	var local_z := z - tile_z * TILE_QUADS
	var offset := (local_z * TILE_SIDE + local_x) * 2
	var east := tile.decode_u16(offset + 2) * HEIGHT_UNIT
	var south := tile.decode_u16(offset + TILE_SIDE * 2) * HEIGHT_UNIT
	if u + v <= 1.0:
		var start := tile.decode_u16(offset) * HEIGHT_UNIT
		return start + (east - start) * u + (south - start) * v
	var end := tile.decode_u16(offset + (TILE_SIDE + 1) * 2) * HEIGHT_UNIT
	return end + (south - end) * (1.0 - u) + (east - end) * (1.0 - v)


func ground(point: Vector3) -> Vector3:
	return Vector3(point.x, height_at(Vector2(point.x, point.z)), point.z)


## Heightfield-only ray for the terrain cursor and camera arm, including unloaded colliders.
func ray_hit(origin: Vector3, direction: Vector3, distance: float) -> Variant:
	var direction_xz := Vector2(direction.x, direction.z)
	var step := float(TILE_SPACING) * 0.5 / maxf(direction_xz.length(), 0.16)
	var last := 0.0
	var along := minf(step, distance)
	while along > last:
		var probe := origin + direction * along
		var on_ground := ground(probe)
		if probe.y <= on_ground.y:
			var near := last
			var far := along
			for i in range(10):
				var mid := (near + far) * 0.5
				probe = origin + direction * mid
				if probe.y <= ground(probe).y:
					far = mid
				else:
					near = mid
			return ground(origin + direction * far)
		last = along
		along = minf(along + step, distance)
	return null
