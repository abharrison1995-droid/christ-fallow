extends RefCounted
## Campaign map sight on a shared XZ grid. Current sight is rebuilt from live scouts.

const SettlementIntel = preload("res://scripts/core/settlement_map_intel.gd")
const Farming = preload("res://scripts/core/farming_rules.gd")

const SECTOR_SIZE := 20.0
const LEADER_SIGHT := 60.0
const TRIBESMAN_SIGHT := 36.0
const WATCHTOWER_SIGHT := 80.0

var enabled := false
var last_known_camps: Dictionary = {}
var _dimensions := Vector2i.ZERO
var _origin := Vector2.ZERO
var _explored := PackedByteArray()
var _visible := PackedByteArray()
var _visible_indices: Array[int] = []
var _mask: ImageTexture
var _mask_pixels := PackedByteArray()
var _mask_dirty := true
var _dim_mask: ImageTexture
var _dim_pixels := PackedByteArray()
var _dim_dirty := true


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
	_visible_indices.clear()
	last_known_camps.clear()
	enabled = bool(snapshot.get("enabled", false))
	# CampaignSave decodes the packed save data into explored_flags.
	var flags: PackedByteArray = snapshot.get("explored_flags", PackedByteArray())
	_mask_pixels.resize(_explored.size() * 2)
	_mask_pixels.fill(255)
	_dim_pixels.resize(_explored.size() * 2)
	for id in range(_explored.size()):
		_dim_pixels[id * 2] = 255
		_dim_pixels[id * 2 + 1] = 0
	if flags.size() == _explored.size():
		_explored = flags.duplicate()
		for id in range(_explored.size()):
			if _explored[id] != 0:
				_mask_pixels[id * 2 + 1] = 0
				_dim_pixels[id * 2 + 1] = 255
	var saved_camps: Variant = snapshot.get("last_known_camps")
	if saved_camps is Dictionary:
		for raw_fid in (saved_camps as Dictionary):
			var fid: int = int(raw_fid)
			var raw_entry: Variant = (saved_camps as Dictionary)[raw_fid]
			if not (raw_entry is Dictionary):
				continue
			var entry: Dictionary = raw_entry as Dictionary
			var camp_pos: Vector3 = _unpack_vec3(entry.get("camp_pos", Vector3.ZERO))
			var structs_out: Array[Dictionary] = []
			var raw_structs: Variant = entry.get("structures", [])
			if raw_structs is Array:
				for raw_s in (raw_structs as Array):
					if raw_s is Dictionary:
						var sd: Dictionary = raw_s as Dictionary
						structs_out.append({
							"type": str(sd.get("type", "")),
							"pos": _unpack_vec3(sd.get("pos", Vector3.ZERO)),
						})
			last_known_camps[fid] = {
				"day": int(entry.get("day", 1)),
				"structures": structs_out,
				"strength_band": str(entry.get("strength_band", "Small")),
				"camp_pos": camp_pos,
			}
			if entry.has("name"):
				last_known_camps[fid]["name"] = entry.name
			if entry.has("intel") and SettlementIntel.valid_snapshot(entry.intel, int(entry.day)):
				last_known_camps[fid]["intel"] = SettlementIntel.normalize_snapshot(entry.intel)
	_mask = null
	_mask_dirty = true
	_dim_mask = null
	_dim_dirty = true


static func _unpack_vec3(val: Variant) -> Vector3:
	if val is Vector3:
		return val as Vector3
	if val is Array and (val as Array).size() == 3:
		var arr: Array = val as Array
		return Vector3(float(arr[0]), float(arr[1]), float(arr[2]))
	return Vector3.ZERO


func clear_sight() -> void:
	_visible.fill(0)
	for id in _visible_indices:
		if _explored[id] != 0 and _dim_pixels[id * 2 + 1] != 255:
			_dim_pixels[id * 2 + 1] = 255
			_dim_dirty = true
	_visible_indices.clear()


func update_sight(units: Array, towers: Array) -> void:
	if not enabled:
		return
	var prev_visible: Array[int] = _visible_indices.duplicate()
	for id in prev_visible:
		_visible[id] = 0
	_visible_indices.clear()
	for unit in units:
		if unit.hp > 0.0 and not unit.is_wounded:
			var reach := Farming.FLIGHT_SIGHT if unit.get("airborne") == true else (LEADER_SIGHT if unit.is_leader else TRIBESMAN_SIGHT)
			_add_sight(unit.global_position, reach)
	for tower in towers:
		_add_sight(tower.global_position, WATCHTOWER_SIGHT)
	for id in prev_visible:
		if _visible[id] == 0 and _explored[id] != 0 and _dim_pixels[id * 2 + 1] != 255:
			_dim_pixels[id * 2 + 1] = 255
			_dim_dirty = true


func update_cave_sight(point: Vector3) -> void:
	if enabled:
		_add_sight(point, LEADER_SIGHT)


func reveal_area(point: Vector3, radius: float) -> bool:
	return _add_sight(point, radius, false) if enabled else false


func _add_sight(point: Vector3, radius: float, live: bool = true) -> bool:
	var changed := false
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
				var id := z * _dimensions.x + x
				if live and _visible[id] == 0:
					_visible[id] = 1
					_visible_indices.append(id)
					if _dim_pixels[id * 2 + 1] != 0:
						_dim_pixels[id * 2 + 1] = 0
						_dim_dirty = true
				if _explored[id] == 0:
					_explored[id] = 1
					_mask_pixels[id * 2 + 1] = 0
					_mask_dirty = true
					changed = true
					if not live and _visible[id] == 0:
						_dim_pixels[id * 2 + 1] = 255
						_dim_dirty = true
	return changed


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
		var image := Image.create_from_data(_dimensions.x, _dimensions.y, false, Image.FORMAT_LA8, _mask_pixels)
		if _mask == null:
			_mask = ImageTexture.create_from_image(image)
		else:
			_mask.update(image)
		_mask_dirty = false
	return _mask


## Alpha mask for explored-but-not-visible sectors (alpha 255); visible and unexplored sectors have 0.
func sight_dim_texture() -> Texture2D:
	if not enabled:
		return null
	if _dim_dirty:
		var image := Image.create_from_data(_dimensions.x, _dimensions.y, false, Image.FORMAT_LA8, _dim_pixels)
		if _dim_mask == null:
			_dim_mask = ImageTexture.create_from_image(image)
		else:
			_dim_mask.update(image)
		_dim_dirty = false
	return _dim_mask


func update_last_known_camps(state: Node) -> void:
	if not enabled or state == null:
		return
	var loop: SceneTree = Engine.get_main_loop() as SceneTree
	var gd: Node = loop.root.get_node_or_null("GameData") if loop != null else null
	var warrior_role: int = int(gd.Role.WARRIOR) if gd != null else 7
	var factions_val: Variant = state.get("factions")
	if not (factions_val is Dictionary):
		return
	var factions_dict: Dictionary = factions_val as Dictionary
	for fid_key in factions_dict:
		var fid: int = int(fid_key)
		if fid == 0 or fid == 5:
			continue
		var faction: Dictionary = factions_dict[fid_key]
		var camp_pos: Vector3 = _unpack_vec3(faction.get("camp_position", Vector3.ZERO))
		if faction.get("is_founded") != true or faction.get("is_defeated") == true:
			if faction.get("is_defeated") == true and is_visible(camp_pos):
				last_known_camps.erase(fid)
			continue
		var camp_seen: bool = is_visible(camp_pos)
		var buildings: Array = state.get_faction_buildings(fid, "", false)
		var sim: Variant = state.get("colony_simulation")
		var sim_buildings: Array = []
		if buildings.is_empty() and sim != null and sim.is_simplified(fid):
			sim_buildings = sim.get_buildings(fid)
		if not camp_seen:
			for b in buildings:
				if is_instance_valid(b) and not (b as Node).is_queued_for_deletion() and float(b.get("hp")) > 0.0:
					var b_pos: Vector3 = (b as Node3D).global_position
					if str(b.get("building_type")) != "OUTPOST" or b_pos.distance_to(camp_pos) <= 120.0:
						if is_visible(b_pos):
							camp_seen = true
							break
			if not camp_seen:
				for sb in sim_buildings:
					var bd: Dictionary = sb
					if float(bd.get("hp", 0.0)) > 0.0:
						var b_pos: Vector3 = _unpack_vec3(bd.get("pos", Vector3.ZERO))
						if str(bd.get("building_type", "")) != "OUTPOST" or b_pos.distance_to(camp_pos) <= 120.0:
							if is_visible(b_pos):
								camp_seen = true
								break
		if not camp_seen:
			continue
		var structures: Array[Dictionary] = []
		for b in buildings:
			if is_instance_valid(b) and not (b as Node).is_queued_for_deletion() and float(b.get("hp")) > 0.0:
				var b_pos: Vector3 = (b as Node3D).global_position
				var b_type: String = str(b.get("building_type"))
				if b_type != "OUTPOST" or b_pos.distance_to(camp_pos) <= 120.0:
					structures.append({"type": b_type, "pos": b_pos})
		if structures.is_empty() and not sim_buildings.is_empty():
			for sb in sim_buildings:
				var bd: Dictionary = sb
				if float(bd.get("hp", 0.0)) > 0.0:
					var b_pos: Vector3 = _unpack_vec3(bd.get("pos", Vector3.ZERO))
					var b_type: String = str(bd.get("building_type", ""))
					if b_type != "OUTPOST" or b_pos.distance_to(camp_pos) <= 120.0:
						structures.append({"type": b_type, "pos": b_pos})
		var warrior_count: int = 0
		var units: Array = state.get_faction_units(fid, true)
		if not units.is_empty():
			for u in units:
				if is_instance_valid(u) and not (u as Node).is_queued_for_deletion() and u.get("is_dead") != true and u.get("is_wounded") != true:
					if (int(u.get("role")) == warrior_role or u.get("is_leader") == true) and int(u.get("travel_group_id")) < 0:
						warrior_count += 1
		elif sim != null and sim.is_simplified(fid):
			for m in sim.get_members(fid):
				if m.get("is_wounded") != true and (int(m.role) == warrior_role or bool(m.is_leader)):
					warrior_count += 1
		var band: String = "Small" if warrior_count < 4 else ("Medium" if warrior_count <= 7 else "Large")
		var previous: Dictionary = last_known_camps.get(fid, {})
		last_known_camps[fid] = {
			"day": int(state.get("day_count")),
			"name": str(faction.get("name", "Settlement")),
			"structures": structures,
			"strength_band": band,
			"camp_pos": camp_pos,
		}
		if is_visible(camp_pos):
			last_known_camps[fid]["intel"] = SettlementIntel.live(state, fid, true)
		elif previous.has("intel"):
			last_known_camps[fid]["intel"] = previous.intel


func get_last_known_camp(fid: int) -> Dictionary:
	if last_known_camps.has(fid):
		return last_known_camps[fid] as Dictionary
	return {}


## Save version 5 form: the fog mode, the sector count, explored bitset, and optional last_known_camps.
func serialize() -> Dictionary:
	var out: Dictionary = {"enabled": enabled, "sector_count": _explored.size(), "explored": pack_flags(_explored)}
	if not last_known_camps.is_empty():
		var camps_out: Dictionary = {}
		for fid_key in last_known_camps:
			var entry: Dictionary = last_known_camps[fid_key]
			var cp: Vector3 = entry.get("camp_pos", Vector3.ZERO) as Vector3
			var structs_out: Array = []
			var raw_structs: Array = entry.get("structures", [])
			for s in raw_structs:
				var sd: Dictionary = s
				var sp: Vector3 = sd.get("pos", Vector3.ZERO) as Vector3
				structs_out.append({
					"type": str(sd.get("type", "")),
					"pos": [sp.x, sp.y, sp.z],
				})
			camps_out[str(int(fid_key))] = {
				"day": int(entry.get("day", 1)),
				"structures": structs_out,
				"strength_band": str(entry.get("strength_band", "Small")),
				"camp_pos": [cp.x, cp.y, cp.z],
			}
			if entry.has("name"):
				camps_out[str(int(fid_key))]["name"] = entry.name
			if entry.has("intel"):
				camps_out[str(int(fid_key))]["intel"] = entry.intel.duplicate(true)
		out["last_known_camps"] = camps_out
	return out


## Explored sectors as flags, for checks and tools.
func explored_flags() -> PackedByteArray:
	return _explored.duplicate()
