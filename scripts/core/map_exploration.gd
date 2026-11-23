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


func reset(ground_size: Vector2, snapshot: Dictionary = {}) -> void:
	_dimensions = grid_dimensions(ground_size)
	_origin = -ground_size * 0.5
	_explored.resize(_dimensions.x * _dimensions.y)
	_explored.fill(0)
	_visible.resize(_explored.size())
	_visible.fill(0)
	enabled = snapshot.get("enabled", false)
	for id in snapshot.get("sectors", []):
		_explored[int(id)] = 1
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


func serialize() -> Dictionary:
	var sectors: Array[int] = []
	for id in range(_explored.size()):
		if _explored[id] != 0:
			sectors.append(id)
	if not enabled and sectors.is_empty():
		return {}
	return {"enabled": enabled, "sectors": sectors}
