extends Node3D
## S1 quadtree with bounded render and collision commits and a resident coarser mesh during swaps.

const Heightfield = preload("res://scripts/core/overhaul_heightfield.gd")
const ChunkMesh = preload("res://scripts/core/overhaul_terrain_mesh.gd")
const SPLIT_DISTANCE := 2.0
const MERGE_DISTANCE := 2.25
const LOD_RESELECT_M := 3.0
const RENDER_TASK_LIMIT := 6
const COLLISION_TASK_LIMIT := 4
const RENDER_COMMIT_USEC := 1600
const COLLISION_COMMIT_USEC := 650
const COLLISION_RADIUS_CHUNKS := 2
const COLLISION_CHUNKS := (Heightfield.WORLD_QUADS + ChunkMesh.QUADS - 1) / ChunkMesh.QUADS

class Chunk:
	var origin: Vector2i
	var level: int
	var area: Rect2
	var children: Array[Chunk] = []
	var wants_children := false
	var requested := false
	var touched := -1
	var mesh := RID()
	var instance := RID()

	func _init(sample_origin: Vector2i, lod: int) -> void:
		origin = sample_origin
		level = lod
		area = Rect2(Heightfield.ORIGIN + Vector2(origin) * Heightfield.TILE_SPACING,
			Vector2(ChunkMesh.span(origin, 1 << level)) * Heightfield.TILE_SPACING)

var _field: Heightfield
var _material: Material
var _roots: Array[Chunk] = []
var _requested: Array[Chunk] = []
var _visible: Dictionary = {}
var _mesh_tasks: Dictionary = {}
var _mesh_ready: Array = []
var _collision: Dictionary = {}
var _collision_tasks: Dictionary = {}
var _collision_pending: Dictionary = {}
var _collision_ready: Array = []
var _queue_lock := Mutex.new()
var _scenario := RID()
var _space := RID()
var _frame := 0
var _last_lod_camera := Vector2.INF
var _last_collision_center := Vector2i(999999, 999999)
var _collision_settled := false
var _retired_this_frame := 0
var _metrics := {"mesh_commits": 0, "collision_commits": 0, "mesh_commit_usec_max": 0,
	"collision_commit_usec_max": 0, "stream_usec_max": 0, "lod_usec_max": 0, "retire_usec_max": 0,
	"dispatch_usec_max": 0, "collision_stream_usec_max": 0}


func start(field: Heightfield, surface: Material) -> void:
	assert(is_inside_tree() and field.is_loaded() and _roots.is_empty())
	_field = field
	_material = surface
	_frame = 0
	_last_lod_camera = Vector2.INF
	_last_collision_center = Vector2i(999999, 999999)
	_collision_settled = false
	_scenario = get_world_3d().scenario
	_space = get_world_3d().space
	for z in range(0, Heightfield.WORLD_QUADS, ChunkMesh.ROOT_QUADS):
		for x in range(0, Heightfield.WORLD_QUADS, ChunkMesh.ROOT_QUADS):
			_roots.append(Chunk.new(Vector2i(x, z), ChunkMesh.TOP_LEVEL))


func stream(camera_position: Vector3, focus: Vector3) -> void:
	if _roots.is_empty():
		return
	var started := Time.get_ticks_usec()
	stream_collision(focus)
	var mark := Time.get_ticks_usec()
	_metrics["collision_stream_usec_max"] = maxi(_metrics["collision_stream_usec_max"], mark - started)
	_collect_tasks(_mesh_tasks)
	var camera := Vector2(camera_position.x, camera_position.z)
	if _commit_meshes() or _last_lod_camera.distance_squared_to(camera) >= LOD_RESELECT_M * LOD_RESELECT_M:
		mark = Time.get_ticks_usec()
		_update_lod(camera)
		_metrics["lod_usec_max"] = maxi(_metrics["lod_usec_max"], Time.get_ticks_usec() - mark)
	mark = Time.get_ticks_usec()
	_dispatch_meshes(camera)
	_metrics["dispatch_usec_max"] = maxi(_metrics["dispatch_usec_max"], Time.get_ticks_usec() - mark)
	_metrics["stream_usec_max"] = maxi(_metrics["stream_usec_max"], Time.get_ticks_usec() - started)


func stream_collision(focus: Vector3) -> void:
	_stream_collision(_collision_key(focus))


## Put a floor under a newly spawned or restored player before their first physics tick.
func prepare_spawn_floor(focus: Vector3) -> void:
	var center := _collision_key(focus)
	for z in range(center.y - 1, center.y + 2):
		for x in range(center.x - 1, center.x + 2):
			var key := Vector2i(x, z)
			if _valid_collision_key(key) and not _collision.has(key):
				_install_collision(key, ChunkMesh.collision_data(_field, key * ChunkMesh.QUADS))


func _update_lod(camera: Vector2) -> void:
	_frame += 1
	_last_lod_camera = camera
	var selected: Array[Chunk] = []
	for chunk in _roots:
		_select(chunk, camera, selected)
	var visible := {}
	for chunk in selected:
		visible[chunk] = true
		if not _visible.has(chunk):
			RenderingServer.instance_set_visible(chunk.instance, true)
	for chunk in _visible:
		if not visible.has(chunk):
			RenderingServer.instance_set_visible(chunk.instance, false)
	_visible = visible
	# Requests the new selection no longer touches would only be dropped when popped. Dropping them here keeps
	# the dispatch scan short after the camera moves a long way.
	var current: Array[Chunk] = []
	for chunk in _requested:
		if chunk.touched == _frame:
			current.append(chunk)
		else:
			chunk.requested = false
	_requested = current
	_retired_this_frame = 0
	var retire_started := Time.get_ticks_usec()
	for chunk in _roots:
		_retire_unused(chunk)
	_metrics["retire_usec_max"] = maxi(_metrics["retire_usec_max"], Time.get_ticks_usec() - retire_started)


func pending() -> int:
	_queue_lock.lock()
	var ready := _mesh_ready.size() + _collision_ready.size()
	_queue_lock.unlock()
	return _requested.size() + _mesh_tasks.size() + _collision_tasks.size() + ready


func metrics() -> Dictionary:
	var result := _metrics.duplicate()
	result["visible_chunks"] = _visible.size()
	result["colliders"] = _collision.size()
	return result


func visible_spacing_at(point: Vector2) -> int:
	for chunk: Chunk in _visible:
		if chunk.area.has_point(point):
			return Heightfield.TILE_SPACING << chunk.level
	return 0


func collision_covers(focus: Vector3, radius_chunks: int = 0) -> bool:
	var center := _collision_key(focus)
	if not _valid_collision_key(center):
		return false
	for z in range(center.y - radius_chunks, center.y + radius_chunks + 1):
		for x in range(center.x - radius_chunks, center.x + radius_chunks + 1):
			var key := Vector2i(x, z)
			if _valid_collision_key(key) and not _collision.has(key):
				return false
	return true


static func _distance_to(chunk: Chunk, camera: Vector2) -> float:
	return camera.distance_to(camera.clamp(chunk.area.position, chunk.area.end))


func _select(chunk: Chunk, camera: Vector2, picked: Array[Chunk]) -> bool:
	chunk.touched = _frame
	var boundary := MERGE_DISTANCE if chunk.wants_children else SPLIT_DISTANCE
	chunk.wants_children = chunk.level > 0 and _distance_to(chunk, camera) < boundary * float(ChunkMesh.QUADS << chunk.level) * Heightfield.TILE_SPACING
	if chunk.wants_children:
		if chunk.children.is_empty():
			var offset := ChunkMesh.QUADS << (chunk.level - 1)
			for z in range(2):
				for x in range(2):
					var origin := chunk.origin + Vector2i(x, z) * offset
					if origin.x < Heightfield.WORLD_QUADS and origin.y < Heightfield.WORLD_QUADS:
						chunk.children.append(Chunk.new(origin, chunk.level - 1))
		var descendants: Array[Chunk] = []
		var covered := true
		for child in chunk.children:
			covered = _select(child, camera, descendants) and covered
		if covered:
			picked.append_array(descendants)
			return true
		if chunk.instance.is_valid():
			picked.append(chunk)
			return true
		picked.append_array(descendants)
	elif chunk.instance.is_valid():
		picked.append(chunk)
		return true
	_request(chunk)
	if chunk.wants_children or chunk.children.is_empty():
		return false
	# A merge keeps the previous children visible while the new parent is still in flight.
	var covered := true
	for child in chunk.children:
		covered = _resident_cover(child, picked) and covered
	return covered


func _resident_cover(chunk: Chunk, picked: Array[Chunk]) -> bool:
	chunk.touched = _frame
	if chunk.instance.is_valid():
		picked.append(chunk)
		return true
	if chunk.children.is_empty():
		return false
	var covered := true
	for child in chunk.children:
		covered = _resident_cover(child, picked) and covered
	return covered


func _request(chunk: Chunk) -> void:
	if not chunk.requested:
		chunk.requested = true
		_requested.append(chunk)


## Starts the coarsest, then nearest, requested meshes. Only the few free task slots are filled each frame, so
## one scan picks them instead of sorting every request.
func _dispatch_meshes(camera: Vector2) -> void:
	var slots := RENDER_TASK_LIMIT - _mesh_tasks.size()
	if _requested.is_empty() or slots <= 0:
		return
	var picks: Array[int] = []
	var pick_levels: Array[int] = []
	var pick_distances: Array[float] = []
	var kept: Array[Chunk] = []
	for chunk in _requested:
		if chunk.touched != _frame:
			chunk.requested = false
			continue
		kept.append(chunk)
		var distance := _distance_to(chunk, camera)
		var at := picks.size()
		while at > 0 and (chunk.level > pick_levels[at - 1]
				or (chunk.level == pick_levels[at - 1] and distance < pick_distances[at - 1])):
			at -= 1
		if at < slots:
			picks.insert(at, kept.size() - 1)
			pick_levels.insert(at, chunk.level)
			pick_distances.insert(at, distance)
			if picks.size() > slots:
				picks.pop_back()
				pick_levels.pop_back()
				pick_distances.pop_back()
	var chosen := {}
	for index in picks:
		var chunk: Chunk = kept[index]
		chosen[chunk] = true
		_mesh_tasks[chunk] = WorkerThreadPool.add_task(_build_mesh.bind(chunk), false, "Terrain mesh")
	_requested.clear()
	for chunk in kept:
		if not chosen.has(chunk):
			_requested.append(chunk)


func _build_mesh(chunk: Chunk) -> void:
	var arrays := ChunkMesh.render_arrays(_field, chunk.origin, 1 << chunk.level)
	_queue_lock.lock()
	_mesh_ready.append([chunk, arrays])
	_queue_lock.unlock()


static func _collect_tasks(tasks: Dictionary) -> void:
	for key in tasks.keys():
		var task: int = tasks[key]
		if WorkerThreadPool.is_task_completed(task):
			WorkerThreadPool.wait_for_task_completion(task)
			tasks.erase(key)


func _commit_meshes() -> bool:
	var started := Time.get_ticks_usec()
	var changed := false
	while Time.get_ticks_usec() - started < RENDER_COMMIT_USEC:
		_queue_lock.lock()
		var result: Variant = _mesh_ready.pop_front() if not _mesh_ready.is_empty() else null
		_queue_lock.unlock()
		if result == null:
			break
		var chunk: Chunk = result[0]
		chunk.requested = false
		if chunk.touched < _frame:
			continue
		chunk.mesh = RenderingServer.mesh_create()
		RenderingServer.mesh_add_surface_from_arrays(chunk.mesh, RenderingServer.PRIMITIVE_TRIANGLES, result[1])
		RenderingServer.mesh_surface_set_material(chunk.mesh, 0, _material.get_rid())
		chunk.instance = RenderingServer.instance_create2(chunk.mesh, _scenario)
		RenderingServer.instance_geometry_set_cast_shadows_setting(chunk.instance, RenderingServer.SHADOW_CASTING_SETTING_OFF)
		var corner := chunk.area.position
		RenderingServer.instance_set_transform(chunk.instance, Transform3D(Basis.IDENTITY, Vector3(corner.x, 0.0, corner.y)))
		RenderingServer.instance_set_visible(chunk.instance, false)
		changed = true
		_metrics["mesh_commits"] += 1
	_metrics["mesh_commit_usec_max"] = maxi(_metrics["mesh_commit_usec_max"], Time.get_ticks_usec() - started)
	return changed


func _retire_unused(chunk: Chunk) -> bool:
	var can_discard := chunk.touched < _frame - 8 and not chunk.requested
	var discard_children := true
	for child in chunk.children:
		discard_children = _retire_unused(child) and discard_children
	# Siblings stay together until all can be discarded.
	if discard_children:
		chunk.children.clear()
	if can_discard and chunk.instance.is_valid() and _retired_this_frame < 12:
		_free_chunk(chunk)
		_retired_this_frame += 1
	return can_discard and not chunk.instance.is_valid() and chunk.children.is_empty()


static func _free_chunk(chunk: Chunk) -> void:
	if chunk.instance.is_valid():
		RenderingServer.free_rid(chunk.instance)
		RenderingServer.free_rid(chunk.mesh)
		chunk.instance = RID()
		chunk.mesh = RID()


static func _collision_key(focus: Vector3) -> Vector2i:
	var local := Vector2(focus.x, focus.z) - Heightfield.ORIGIN
	return Vector2i((local / float(ChunkMesh.QUADS * Heightfield.TILE_SPACING)).floor())


static func _valid_collision_key(key: Vector2i) -> bool:
	return key.x >= 0 and key.y >= 0 and key.x < COLLISION_CHUNKS and key.y < COLLISION_CHUNKS


func _stream_collision(center: Vector2i) -> void:
	if center == _last_collision_center and _collision_settled and _collision_tasks.is_empty() and _collision_ready.is_empty():
		return
	_collect_tasks(_collision_tasks)
	_commit_collision(center)
	var needed: Array[Vector2i] = []
	for z in range(center.y - COLLISION_RADIUS_CHUNKS, center.y + COLLISION_RADIUS_CHUNKS + 1):
		for x in range(center.x - COLLISION_RADIUS_CHUNKS, center.x + COLLISION_RADIUS_CHUNKS + 1):
			var key := Vector2i(x, z)
			if _valid_collision_key(key) and not _collision.has(key) and not _collision_pending.has(key) and not _collision_tasks.has(key):
				needed.append(key)
	needed.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return (a - center).length_squared() < (b - center).length_squared())
	for key in needed:
		if _collision_tasks.size() >= COLLISION_TASK_LIMIT:
			break
		_collision_pending[key] = true
		_collision_tasks[key] = WorkerThreadPool.add_task(_build_collision.bind(key), true, "Terrain collider")
	for key: Vector2i in _collision.keys():
		if _collision_distance(key, center) > COLLISION_RADIUS_CHUNKS + 1:
			_free_collision(_collision[key])
			_collision.erase(key)
	_last_collision_center = center
	_collision_settled = needed.is_empty() and _collision_tasks.is_empty() and _collision_ready.is_empty()


static func _collision_distance(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


func _build_collision(key: Vector2i) -> void:
	var data := ChunkMesh.collision_data(_field, key * ChunkMesh.QUADS)
	_queue_lock.lock()
	_collision_ready.append([key, data])
	_queue_lock.unlock()


func _commit_collision(center: Vector2i) -> void:
	var started := Time.get_ticks_usec()
	while Time.get_ticks_usec() - started < COLLISION_COMMIT_USEC:
		_queue_lock.lock()
		var result: Variant = _collision_ready.pop_front() if not _collision_ready.is_empty() else null
		_queue_lock.unlock()
		if result == null:
			break
		var key: Vector2i = result[0]
		_collision_pending.erase(key)
		if _collision.has(key) or _collision_distance(key, center) > COLLISION_RADIUS_CHUNKS:
			continue
		_install_collision(key, result[1])
	_metrics["collision_commit_usec_max"] = maxi(_metrics["collision_commit_usec_max"], Time.get_ticks_usec() - started)


func _install_collision(key: Vector2i, data: Dictionary) -> void:
	# The triangle hierarchy narrows the faces checked by short character sweeps.
	var shape := PhysicsServer3D.concave_polygon_shape_create()
	PhysicsServer3D.shape_set_data(shape, data)
	var body := PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(body, PhysicsServer3D.BODY_MODE_STATIC)
	PhysicsServer3D.body_set_collision_layer(body, 1)
	PhysicsServer3D.body_set_collision_mask(body, 0)
	var spacing := float(Heightfield.TILE_SPACING)
	var scale := Basis.from_scale(Vector3.ONE * spacing)
	PhysicsServer3D.body_add_shape(body, shape, Transform3D(scale, Vector3.ZERO))
	var grid_center := Vector2(key * ChunkMesh.QUADS) + Vector2(data["width"] - 1, data["depth"] - 1) * 0.5
	var at := Heightfield.ORIGIN + grid_center * spacing
	PhysicsServer3D.body_set_state(body, PhysicsServer3D.BODY_STATE_TRANSFORM,
		Transform3D(Basis.IDENTITY, Vector3(at.x, 0.0, at.y)))
	PhysicsServer3D.body_set_space(body, _space)
	_collision[key] = [body, shape]
	_metrics["collision_commits"] += 1


static func _free_collision(entry: Array) -> void:
	PhysicsServer3D.free_rid(entry[0])
	PhysicsServer3D.free_rid(entry[1])


func _exit_tree() -> void:
	for tasks in [_mesh_tasks, _collision_tasks]:
		for task in tasks.values():
			WorkerThreadPool.wait_for_task_completion(task)
		tasks.clear()
	for chunk in _roots:
		_free_tree(chunk)
	for entry in _collision.values():
		_free_collision(entry)
	_roots.clear()
	_collision.clear()
	_collision_pending.clear()
	_visible.clear()
	_requested.clear()
	_mesh_ready.clear()
	_collision_ready.clear()


static func _free_tree(chunk: Chunk) -> void:
	for child in chunk.children:
		_free_tree(child)
	_free_chunk(chunk)
