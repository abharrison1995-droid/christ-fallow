extends RefCounted
## Campaign map sight on a shared XZ grid. Current sight is rebuilt from live scouts.

const SECTOR_SIZE := 20.0
const LEADER_SIGHT := 60.0
const TRIBESMAN_SIGHT := 36.0
const WATCHTOWER_SIGHT := 80.0

var enabled := false
var _dimensions := Vector2i.ZERO
var _origin := Vector2.ZERO
var _explored := PackedByteArray()
var _visible := PackedByteArray()
var _mask: ImageTexture
var _mask_dirty := true


static func grid_dimensions(ground_size: Vector2) -> Vector2i:
	return Vector2i((ground_size / SECTOR_SIZE).ceil())


## Packs one flag per sector into bits, lowest bit first, and encodes them as base64.
## A 6 km world has 90,000 sectors, which pack into 11,250 bytes.
static func pack_flags(flags: PackedByteArray) -> String:
	var bits := PackedByteArray()
	bits.resize((flags.size() + 7) / 8)
	for id in range(flags.size()):
		if flags[id] != 0:
			bits[id >> 3] |= 1 << (id & 7)
	return Marshalls.raw_to_base64(bits)


## The inverse of pack_flags(). Returns an empty array unless the text is the exact canonical
## encoding of count sectors, so a damaged save is rejected rather than misread.
static func unpack_flags(text: String, count: int) -> PackedByteArray:
	var byte_count := (count + 7) / 8
	var regex := RegEx.create_from_string("^[A-Za-z0-9+/]*={0,2}$")
	if count <= 0 or text.length() != 4 * ((byte_count + 2) / 3) or regex.search(text) == null:
		return PackedByteArray()
	var bits := Marshalls.base64_to_raw(text)
	if bits.size() != byte_count or Marshalls.raw_to_base64(bits) != text:
		return PackedByteArray()
	# Bits past the last sector must be clear.
	if count % 8 != 0 and (bits[byte_count - 1] >> (count % 8)) != 0:
		return PackedByteArray()
	var flags := PackedByteArray()
	flags.resize(count)
	for id in range(count):
		flags[id] = (bits[id >> 3] >> (id & 7)) & 1
	return flags


func reset(ground_size: Vector2, snapshot: Dictionary = {}) -> void:
	_dimensions = grid_dimensions(ground_size)
	_origin = -ground_size * 0.5
	_explored.resize(_dimensions.x * _dimensions.y)
	_explored.fill(0)
	_visible.resize(_explored.size())
	_visible.fill(0)
	enabled = snapshot.get("enabled", false)
	# CampaignSave normalizes v4 sector lists and v5 bitsets into explored_flags.
	var flags: PackedByteArray = snapshot.get("explored_flags", PackedByteArray())
	if flags.size() == _explored.size():
		_explored = flags.duplicate()
	_mask = null
	_mask_dirty = true


func clear_sight() -> void:
	_visible.fill(0)


func update_sight(units: Array, towers: Array) -> void:
	if not enabled:
		return
	var visible := PackedByteArray()
	visible.resize(_explored.size())
	for unit in units:
		if unit.hp > 0.0 and not unit.is_wounded:
			_add_sight(visible, unit.global_position, LEADER_SIGHT if unit.is_leader else TRIBESMAN_SIGHT)
	for tower in towers:
		_add_sight(visible, tower.global_position, WATCHTOWER_SIGHT)
	if visible == _visible:
		return
	_visible = visible
	for id in range(visible.size()):
		if visible[id] != 0 and _explored[id] == 0:
			_explored[id] = 1
			_mask_dirty = true


func _add_sight(visible: PackedByteArray, point: Vector3, radius: float) -> void:
	var origin := Vector2(point.x, point.z)
	var extent := Vector2.ONE * radius
	var first := _sector_at(origin - extent).max(Vector2i.ZERO)
	var last := _sector_at(origin + extent).min(_dimensions - Vector2i.ONE)
	var radius_squared := radius * radius
	for z in range(first.y, last.y + 1):
		var dz := _origin.y + (float(z) + 0.5) * SECTOR_SIZE - origin.y
		var reach_squared := radius_squared - dz * dz
		for x in range(first.x, last.x + 1):
			var dx := _origin.x + (float(x) + 0.5) * SECTOR_SIZE - origin.x
			if dx * dx <= reach_squared:
				visible[z * _dimensions.x + x] = 1


func _sector_at(point: Vector2) -> Vector2i:
	return Vector2i(((point - _origin) / SECTOR_SIZE).floor())


func _index_at(point: Vector3) -> int:
	var cell := _sector_at(Vector2(point.x, point.z))
	if not Rect2i(Vector2i.ZERO, _dimensions).has_point(cell):
		return -1
	return cell.y * _dimensions.x + cell.x


func is_explored(point: Vector3) -> bool:
	if not enabled:
		return true
	var id := _index_at(point)
	return id >= 0 and _explored[id] != 0


func is_visible(point: Vector3) -> bool:
	if not enabled:
		return true
	var id := _index_at(point)
	return id >= 0 and _visible[id] != 0


## One alpha mask shared by both maps. Only visits to new sectors change the texture.
func shroud_texture() -> Texture2D:
	if not enabled:
		return null
	if _mask_dirty:
		var pixels := PackedByteArray()
		pixels.resize(_explored.size() * 2)
		for id in range(_explored.size()):
			pixels[id * 2] = 255
			pixels[id * 2 + 1] = 255 if _explored[id] == 0 else 0
		var image := Image.create_from_data(_dimensions.x, _dimensions.y, false, Image.FORMAT_LA8, pixels)
		if _mask == null:
			_mask = ImageTexture.create_from_image(image)
		else:
			_mask.update(image)
		_mask_dirty = false
	return _mask


## Save version 5 form: the fog mode, the sector count and the explored sectors as a bitset.
func serialize() -> Dictionary:
	if not enabled and not 1 in _explored:
		return {}
	return {"enabled": enabled, "sector_count": _explored.size(), "explored": pack_flags(_explored)}


## Explored sectors as flags, for checks and tools.
func explored_flags() -> PackedByteArray:
	return _explored.duplicate()
