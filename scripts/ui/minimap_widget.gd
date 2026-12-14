extends Control
## Leader-centred north-up Valley Radar using shared hide-and-ochre cartography.

const Look = preload("res://scripts/ui/fallow_theme.gd")
const Cartography = preload("res://scripts/ui/hide_map_renderer.gd")
const AwakeningGuide = preload("res://scripts/core/awakening_guide.gd")

const DEFAULT_RANGE_M := 150.0
## The HUD radar sits inside the bone compass ring, which carries the rim and the cardinal letters.
var bone_bezel := false
const CLOSE_RANGE_M := 80.0
const FACTION_TAGS := {
	0: "YOU",
	1: "GOL",
	2: "SUN",
	3: "FANG",
	4: "EAR",
	6: "REB",
}

var _elapsed: float = 0.0
var _view_center: Vector2 = Vector2.ZERO
var _scale_px_per_m: float = 1.0
## Unit dots queued since the last flush: 2D transform rows, then colour, for each disc.
var _dot_buffer := PackedFloat32Array()
var _dot_batches: Array[MultiMesh] = []
var _dot_batches_used := 0

static var _dot_mesh: ArrayMesh

var _caves: Array[Node3D] = []
var _caves_layout: RefCounted
var _caves_count := -1



func _exit_tree() -> void:
	Cartography.finish_prefetch()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clip_contents = true
	if Preferences != null and Preferences.has_signal("changed"):
		Preferences.changed.connect(queue_redraw)


func _process(delta: float) -> void:
	if not is_visible_in_tree() or not GameState.game_active:
		return
	_elapsed += delta
	if _elapsed >= 0.10:
		_elapsed = 0.0
		queue_redraw()


func get_radar_range_m() -> float:
	if Preferences != null and Preferences.DEFAULTS.has("radar_range_m"):
		var val: float = float(Preferences.get_value("radar_range_m"))
		return CLOSE_RANGE_M if val < 115.0 else DEFAULT_RANGE_M
	return DEFAULT_RANGE_M


func _to_map(world_pos: Vector3) -> Vector2:
	return _project(Vector2(world_pos.x, world_pos.z))


func _project(point: Vector2) -> Vector2:
	return size * 0.5 + (point - _view_center) * _scale_px_per_m


func _is_on_radar(map_pos: Vector2, margin: float = 0.0) -> bool:
	var radius: float = minf(size.x, size.y) * 0.5 - 4.0 + margin
	return map_pos.distance_squared_to(size * 0.5) <= radius * radius


func _draw() -> void:
	if size.x <= 1.0 or size.y <= 1.0 or not GameState.game_active:
		return
	var geography := GameState.valley_layout
	if geography == null:
		return
	var exploration := GameState.map_exploration
	var leader := GameState.get_faction_leader(0) as Node3D
	var focus: Vector3 = leader.global_position if is_instance_valid(leader) else geography.camp_position(0)
	var cave_manager: Node = GameState.active_interior()
	var in_cave: bool = cave_manager != null and cave_manager.is_active()
	if in_cave:
		focus = cave_manager.map_focus()
	_view_center = Vector2(focus.x, focus.z)
	_dot_buffer.clear()
	_dot_batches_used = 0

	var half_extent: float = get_radar_range_m()
	var center: Vector2 = size * 0.5
	var compass_radius: float = minf(size.x, size.y) * 0.5 - 4.0
	_scale_px_per_m = maxf(0.001, compass_radius / half_extent)
	var view_world := Rect2(_view_center - size * 0.5 / _scale_px_per_m, size / _scale_px_per_m)

	# 1. Hide ground & high-contrast terrain/roads.
	Cartography.draw_ground(self, Rect2(Vector2.ZERO, size))
	if geography.source != null:
		var proj := Callable(self, "_project")
		Cartography.draw_crown_ridges_terrain(self, geography.source, proj, _scale_px_per_m, view_world, true)
		Cartography.draw_crown_ridges_roads(self, geography.source, proj, _scale_px_per_m, view_world, true)
	else:
		var river := PackedVector2Array()
		for pt: Vector2 in geography.river_line:
			river.append(_project(pt))
		if river.size() >= 2:
			Cartography.draw_river(self, river, maxf(2.0, geography.river_width * _scale_px_per_m), 1.6)

	var half_world: Vector2 = geography.ground_size * 0.5
	var world_bounds := Rect2(_project(-half_world), geography.ground_size * _scale_px_per_m)

	# 2. Explored-but-out-of-sight dim wash (3-state fog).
	if exploration != null and exploration.enabled and exploration.has_method("sight_dim_texture"):
		var dim_tex: Texture2D = exploration.sight_dim_texture() as Texture2D
		if dim_tex != null:
			draw_texture_rect(dim_tex, world_bounds, false, Color(0.07, 0.10, 0.08, 0.44))

	# 3. Unexplored shroud mask.
	if exploration != null and exploration.enabled:
		var mask: Texture2D = exploration.shroud_texture() as Texture2D
		if mask != null:
			draw_texture_rect(mask, world_bounds, false, Look.MAP_SHROUD)

	var font: Font = Look.body_font()
	var reduced_motion: bool = Preferences.get_value("reduced_motion") == true

	# 4. Nearest ford/pass & explored crossings inside radius.
	var nearest_crossing: Dictionary = {}
	var nearest_crossing_d2: float = INF
	var crossings_list: Array = geography.source.crossings if geography.source != null else geography.river_crossings()
	for crossing_v: Variant in crossings_list:
		var crossing: Dictionary = crossing_v as Dictionary
		var c_pos: Vector3
		var c_kind: String = str(crossing.get("kind", "ford"))
		if crossing.has("at"):
			c_pos = geography.at(crossing["at"] as Vector2)
		elif crossing.has("pos"):
			c_pos = crossing["pos"] as Vector3
		else:
			continue
		if exploration != null and not exploration.is_explored(c_pos):
			continue
		var d2: float = Vector2(c_pos.x - _view_center.x, c_pos.z - _view_center.y).length_squared()
		if d2 < nearest_crossing_d2:
			nearest_crossing_d2 = d2
			nearest_crossing = {"pos": c_pos, "kind": c_kind}
		var mp: Vector2 = _to_map(c_pos)
		if _is_on_radar(mp, 10.0):
			var icon_kind: String = "ford" if c_kind == "ford" else "pass"
			Cartography.draw_pictogram(self, icon_kind, mp, 16.0)
	if not nearest_crossing.is_empty():
		var nc_pos: Vector3 = nearest_crossing["pos"] as Vector3
		var nc_mp: Vector2 = _to_map(nc_pos)
		if _is_on_radar(nc_mp, 4.0):
			var nc_label: String = "FORD" if str(nearest_crossing["kind"]) == "ford" else "PASS"
			_draw_map_tag(font, nc_mp + Vector2(9.0, 4.0), nc_label, 10, Cartography.INK)

	# 5. Player buildings & Arena ring.
	var arena_pos: Vector3 = Vector3.ZERO
	var has_arena := false
	var home_campfire_drawn := false
	if GameState.buildings_container != null:
		for b in GameState.buildings_container.get_children():
			if not is_instance_valid(b) or float(b.get("hp")) <= 0.0 or b.get("is_destroyed") == true:
				continue
			var fid: int = int(b.get("faction_id"))
			if fid != 0:
				continue
			var point: Vector3 = (b as Node3D).global_position
			var mp: Vector2 = _to_map(point)
			var bt: String = str(b.get("building_type"))
			if bt == "ARENA_PIT":
				arena_pos = point
				has_arena = true
			if not _is_on_radar(mp, 12.0):
				continue
			var col: Color = GameData.FACTION_COLORS.get(fid, Color.WHITE)
			match bt:
				"CAMPFIRE":
					home_campfire_drawn = true
					Cartography.draw_pictogram(self, "home_camp", mp, 17.0, Cartography.CLAY)
				"ARENA_PIT":
					var arena_r: float = maxf(8.0, 5.5 * _scale_px_per_m)
					var ring_col: Color = Look.GOLD if GameState.is_arena_bout_active() else Cartography.INK
					draw_arc(mp, arena_r, 0.0, TAU, 24, Cartography.PAPER_LIGHT, 3.0, true)
					draw_arc(mp, arena_r, 0.0, TAU, 24, ring_col, 1.6, true)
					Cartography.draw_pictogram(self, "arena", mp, 16.0)
				"WATCHTOWER":
					Cartography.draw_pictogram(self, "watchtower", mp, 15.0)
				"SHAMAN_SHACK":
					Cartography.draw_pictogram(self, "shaman_shack", mp, 15.0)
				"RIVER_FISH_WEIR":
					Cartography.draw_pictogram(self, "fish_weir", mp, 15.0)
				"SKY_ROOST":
					Cartography.draw_pictogram(self, "sky_roost", mp, 15.0)
				"OUTPOST":
					Cartography.draw_pictogram(self, "outpost", mp, 15.0, col)
				"SACRED_TOTEM":
					_draw_diamond(mp, 4.2, col)
				_:
					draw_rect(Rect2(mp - Vector2(2.6, 2.6), Vector2(5.2, 5.2)), Cartography.INK, true)
					draw_rect(Rect2(mp - Vector2(1.8, 1.8), Vector2(3.6, 3.6)), col.darkened(0.1), true)

	# 6. Rival camp pictograms & tags ONLY inside radar radius.
	for fid_v: Variant in FACTION_TAGS.keys():
		var fid: int = int(fid_v)
		if not GameState.factions.has(fid):
			continue
		var fdata: Dictionary = GameState.factions[fid]
		if fdata.get("is_defeated") == true:
			continue
		if (fid == 0 or fid == 6) and fdata.get("is_founded") != true:
			continue
		var camp_pos: Vector3 = fdata.get("camp_position", Vector3.ZERO)
		if fid == 0:
			var h_mp: Vector2 = _to_map(camp_pos)
			if _is_on_radar(h_mp, 0.0):
				if not home_campfire_drawn:
					Cartography.draw_pictogram(self, "home_camp", h_mp, 16.0, Cartography.CLAY)
				_draw_map_tag(font, h_mp + Vector2(-10.0, -9.0), "YOU", 10, Cartography.INK)
			continue
		if exploration != null and not exploration.is_explored(camp_pos):
			continue
		if exploration != null and exploration.enabled and not exploration.is_visible(camp_pos) and exploration.has_method("get_last_known_camp"):
			var lkc: Dictionary = exploration.get_last_known_camp(fid)
			if lkc.has("camp_pos") and lkc["camp_pos"] is Vector3:
				camp_pos = lkc["camp_pos"] as Vector3
		var mp: Vector2 = _to_map(camp_pos)
		if not _is_on_radar(mp, 0.0):
			continue
		var col: Color = GameData.FACTION_COLORS.get(fid, Color.WHITE)
		Cartography.draw_pictogram(self, "rival_camp", mp, 16.0, col)
		_draw_map_tag(font, mp + Vector2(-12.0, -9.0), str(FACTION_TAGS[fid]), 10, Cartography.INK)

	# 7. Caveman caves ONLY inside radar radius.
	if GameState.resources_container != null:
		for cave in _cave_nodes():
			var cave_pos: Vector3 = cave.global_position
			if exploration != null and not exploration.is_explored(cave_pos):
				continue
			var mp: Vector2 = _to_map(cave_pos)
			if not _is_on_radar(mp, 0.0):
				continue
			Cartography.draw_pictogram(self, "bone_cave", mp, 16.0)
			_draw_map_tag(font, mp + Vector2(-13.0, -9.0), "CAVE", 9, Cartography.CLAY)

	# 8. Boss megafauna & Arena wildlife opponents.
	if GameState.wildlife_container != null:
		for w in GameState.wildlife_container.get_children():
			if not is_instance_valid(w) or w.get("is_dead") == true:
				continue
			var w_pos: Vector3 = (w as Node3D).global_position
			var mp: Vector2 = _to_map(w_pos)
			if not _is_on_radar(mp, 8.0):
				continue
			if w.get("is_arena_opponent") == true:
				_draw_arena_combatant_marker(mp, false)
			elif w.get("is_boss") == true and (exploration == null or exploration.is_visible(w_pos)):
				Cartography.draw_pictogram(self, "apex_creature", mp, 15.0)

	# 9. Units, Arena combatants & Raid/Attack pulses.
	var pulse: float = 6.5
	if not reduced_motion:
		pulse += 2.2 * sin(float(Time.get_ticks_msec()) * 0.008)
	var has_threat_pulse := false
	if GameState.units_container != null:
		for u in GameState.units_container.get_children():
			if not is_instance_valid(u) or u.get("is_dead") == true:
				continue
			var u3d := u as Node3D
			var fid: int = int(u.get("faction_id"))
			if fid != 0 and exploration != null and not exploration.is_visible(u3d.global_position):
				continue
			var map_position := u3d.global_position
			if in_cave and fid == 0 and u.get("is_leader") == true:
				map_position = focus
			var mp: Vector2 = _to_map(map_position)
			if not _is_on_radar(mp, 8.0):
				continue
			var is_arena_fighter: bool = (u.get("is_arena_combatant") == true or u.get("is_arena_opponent") == true)
			if is_arena_fighter:
				_flush_dots()
				_draw_arena_combatant_marker(mp, u.get("is_arena_combatant") == true)
				if fid == 0 and u.get("is_leader") == true:
					_flush_dots()
					_draw_leader_heading(u3d, mp)
			elif fid == 0 and u.get("is_leader") == true:
				_flush_dots()
				_draw_leader_heading(u3d, mp)
			elif fid == 0:
				var c := Color(0.20, 0.54, 0.88) if int(u.get("role")) == GameData.Role.WARRIOR else Color(0.24, 0.66, 0.34)
				_queue_dot(mp, 3.1, Cartography.INK)
				_queue_dot(mp, 2.2, c)
				if u.get("airborne") == true:
					_flush_dots()
					Cartography.draw_wings(self, mp, 7.0)
			elif fid == -1:
				_queue_dot(mp, 2.8, Cartography.INK)
				_queue_dot(mp, 2.0, Color(0.92, 0.82, 0.30))
			elif fid == -2:
				_queue_dot(mp, 3.4, Cartography.INK)
				_queue_dot(mp, 2.6, Color(0.95, 0.24, 0.12))
				has_threat_pulse = true
				_flush_dots()
				_draw_threat_ring(mp, pulse, reduced_motion, font)
			elif fid == -3:
				_queue_dot(mp, 3.1, Cartography.INK)
				_queue_dot(mp, 2.3, Color(0.92, 0.60, 0.16))
			elif fid == 5:
				_queue_dot(mp, 3.3, Cartography.INK)
				_queue_dot(mp, 2.5, Color(0.92, 0.18, 0.18))
				if GameState.factions.has(0) and GameState.factions[0].get("is_founded") == true:
					if u3d.global_position.distance_to(GameState.factions[0]["camp_position"] as Vector3) < 65.0:
						has_threat_pulse = true
						_flush_dots()
						_draw_threat_ring(mp, pulse, reduced_motion, font)
			else:
				var col: Color = GameData.FACTION_COLORS.get(fid, Color.RED)
				_queue_dot(mp, 3.2 if u.get("is_leader") == true else 2.6, Cartography.INK)
				_queue_dot(mp, 2.3 if u.get("is_leader") == true else 1.8, col)
				if u.get("is_raiding") == true and GameState.is_hostile(0, fid):
					has_threat_pulse = true
					_flush_dots()
					_draw_threat_ring(mp, pulse, reduced_motion, font)
	_flush_dots()

	# 9b. Active MapAlerts inside radar.
	if GameState.get("map_alerts") != null and GameState.map_alerts.has_method("get_active_alerts"):
		var alerts: Array = GameState.map_alerts.get_active_alerts(GameState.is_arena_bout_active())
		for alert_v: Variant in alerts:
			var alert: Dictionary = alert_v as Dictionary
			var apos_v: Variant = alert.get("pos")
			if not (apos_v is Vector3):
				continue
			var amp: Vector2 = _to_map(apos_v as Vector3)
			if _is_on_radar(amp, 8.0):
				has_threat_pulse = true
				_draw_threat_ring(amp, pulse, reduced_motion, font)

	if has_threat_pulse and reduced_motion:
		_draw_badge(font, Vector2(6.0, 16.0), "RAID", Color(0.76, 0.16, 0.12, 0.94), Cartography.BONE)

	# 10. Waypoint, Rally, Awakening Objective, Home Camp (on-radar or edge arrows with meter distance).
	var waypoint: Variant = GameState.hud_controller.get_world_waypoint() if is_instance_valid(GameState.hud_controller) else null
	if waypoint is Vector3:
		var wp_pos: Vector3 = waypoint as Vector3
		var wp_mp: Vector2 = _to_map(wp_pos)
		if _is_on_radar(wp_mp, 0.0):
			Cartography.draw_pictogram(self, "waypoint", wp_mp, 18.0, Cartography.OCHRE)
		else:
			_draw_edge_arrow(font, focus, wp_pos, Cartography.OCHRE, "W")

	var commands := GameState.combat_command_system
	if is_instance_valid(commands):
		var rally: Variant = commands.get_rally_position()
		if rally is Vector3:
			var rl_pos: Vector3 = rally as Vector3
			var rl_mp: Vector2 = _to_map(rl_pos)
			if _is_on_radar(rl_mp, 0.0):
				Cartography.draw_pictogram(self, "rally", rl_mp, 18.0, Cartography.RALLY_TEAL)
			else:
				_draw_edge_arrow(font, focus, rl_pos, Cartography.RALLY_TEAL, "R")

	var guide_target: Dictionary = AwakeningGuide.get_objective_target(GameState)
	if guide_target.get("active") == true and guide_target.get("has_position") == true:
		var obj_pos: Vector3 = guide_target["position"] as Vector3
		var gmp: Vector2 = _to_map(obj_pos)
		if _is_on_radar(gmp, 0.0):
			var ring_r: float = 6.5
			var ring_alpha: float = 0.92
			if not reduced_motion:
				var wave: float = 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.007)
				ring_r = 5.5 + wave * 3.5
				ring_alpha = 0.65 + wave * 0.35
			draw_arc(gmp, ring_r, 0.0, TAU, 20, Color(1.0, 0.86, 0.28, ring_alpha), 2.0, true)
			draw_arc(gmp, 3.2, 0.0, TAU, 12, Color(1.0, 0.95, 0.65, 0.95), 1.3, true)
		else:
			_draw_edge_arrow(font, focus, obj_pos, Look.GOLD, "O")

	if GameState.factions.has(0) and GameState.factions[0].get("is_founded") == true:
		var home_pos: Vector3 = GameState.factions[0].get("camp_position", Vector3.ZERO)
		var hmp: Vector2 = _to_map(home_pos)
		if not _is_on_radar(hmp, 0.0):
			_draw_edge_arrow(font, focus, home_pos, Cartography.CLAY, "H")

	# 11. Circular obsidian corner mask, bronze compass bezel, and cardinal labels.
	if bone_bezel:
		return
	_draw_circle_corner_mask(center, compass_radius)
	draw_arc(center, compass_radius, 0.0, TAU, 64, Look.EDGE, 2.5, true)
	draw_arc(center, maxf(2.0, compass_radius - 2.2), 0.0, TAU, 64, Color(0.91, 0.61, 0.31, 0.42), 1.0, true)
	for tick_i in 8:
		var ang: float = float(tick_i) * PI * 0.25
		var dir_v := Vector2(cos(ang), sin(ang))
		var inner_len: float = 5.0 if tick_i % 2 == 0 else 3.0
		draw_line(center + dir_v * (compass_radius - inner_len), center + dir_v * compass_radius, Look.GOLD if tick_i % 2 == 0 else Look.EDGE, 1.3, true)
	if font != null:
		_draw_map_tag(font, center + Vector2(-4.0, -compass_radius + 14.0), "N", 10, Cartography.INK)
		_draw_map_tag(font, center + Vector2(-3.5, compass_radius - 6.0), "S", 10, Cartography.INK)
		_draw_map_tag(font, center + Vector2(-compass_radius + 6.0, 4.0), "W", 10, Cartography.INK)
		_draw_map_tag(font, center + Vector2(compass_radius - 14.0, 4.0), "E", 10, Cartography.INK)


func _draw_circle_corner_mask(center: Vector2, radius: float) -> void:
	if radius <= 2.0:
		return
	var mask_col := Color(0.082, 0.067, 0.055, 1.0)
	const STEPS := 16
	var w: float = size.x
	var h: float = size.y
	# Four quadrants between control bounds and the circular compass bezel.
	var q_specs: Array = [
		[-PI * 0.5, 0.0, Vector2(center.x, 0.0), Vector2(w, 0.0), Vector2(w, center.y)],
		[0.0, PI * 0.5, Vector2(w, center.y), Vector2(w, h), Vector2(center.x, h)],
		[PI * 0.5, PI, Vector2(center.x, h), Vector2(0.0, h), Vector2(0.0, center.y)],
		[PI, PI * 1.5, Vector2(0.0, center.y), Vector2(0.0, 0.0), Vector2(center.x, 0.0)],
	]
	for q: Array in q_specs:
		var pts := PackedVector2Array([q[3] as Vector2, q[2] as Vector2])
		var a0: float = float(q[0])
		var a1: float = float(q[1])
		for s in range(STEPS + 1):
			var a: float = lerpf(a0, a1, float(s) / float(STEPS))
			pts.append(center + Vector2(cos(a), sin(a)) * radius)
		pts.append(q[4] as Vector2)
		draw_colored_polygon(pts, mask_col)


## Bone caves, rescanned when the world reloads, the resource count changes or a cave is freed.
func _cave_nodes() -> Array[Node3D]:
	var count := GameState.resources_container.get_child_count()
	var stale := _caves_layout != GameState.valley_layout or _caves_count != count
	for cave in _caves:
		stale = stale or not is_instance_valid(cave) or cave.is_queued_for_deletion()
	if stale:
		_caves_layout = GameState.valley_layout
		_caves_count = count
		_caves.clear()
		for n in GameState.resources_container.get_children():
			if str(n.get_meta("node_type", "")) == "CAVEMAN_CAVE":
				_caves.append(n as Node3D)
	return _caves


## Queues a filled disc. Discs paint in queue order, so each coloured dot stays above its ink rim.
func _queue_dot(at: Vector2, radius: float, color: Color) -> void:
	_dot_buffer.append_array(PackedFloat32Array([
		radius, 0.0, 0.0, at.x, 0.0, radius, 0.0, at.y,
		color.r, color.g, color.b, color.a,
	]))


## Draws the queued discs as one batch. Anything else that overlaps dots flushes first to keep paint order.
func _flush_dots() -> void:
	if _dot_buffer.is_empty():
		return
	if _dot_mesh == null:
		_dot_mesh = _build_dot_mesh()
	if _dot_batches_used == _dot_batches.size():
		var created := MultiMesh.new()
		created.transform_format = MultiMesh.TRANSFORM_2D
		created.use_colors = true
		created.mesh = _dot_mesh
		_dot_batches.append(created)
	var batch := _dot_batches[_dot_batches_used]
	_dot_batches_used += 1
	var count := int(_dot_buffer.size() / 12.0)
	if batch.instance_count != count:
		batch.instance_count = count
	batch.buffer = _dot_buffer
	draw_multimesh(batch, null)
	_dot_buffer.clear()


static func _build_dot_mesh() -> ArrayMesh:
	const SEGMENTS := 64
	var points := PackedVector2Array()
	var indices := PackedInt32Array()
	for i in SEGMENTS:
		points.append(Vector2.from_angle(TAU * i / SEGMENTS))
		if i >= 2:
			indices.append_array(PackedInt32Array([0, i - 1, i]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	return mesh


func _draw_leader_heading(leader: Node3D, mp: Vector2) -> void:
	var fwd: Vector3 = -leader.global_transform.basis.z
	var dir := Vector2(fwd.x, fwd.z)
	if dir.length_squared() < 0.0001:
		dir = Vector2.UP
	else:
		dir = dir.normalized()
	var tip: Vector2 = mp + dir * 10.0
	draw_line(mp, tip, Cartography.INK, 3.6, true)
	draw_line(mp, tip, Color(1.0, 0.94, 0.48), 2.0, true)
	draw_circle(mp, 4.8, Cartography.INK)
	draw_circle(mp, 3.6, Color(1.0, 0.90, 0.25))
	draw_circle(mp, 1.8, Color.WHITE)
	if leader.get("airborne") == true:
		Cartography.draw_wings(self, mp, 11.0)


func _draw_arena_combatant_marker(mp: Vector2, is_ally: bool) -> void:
	draw_arc(mp, 5.2, 0.0, TAU, 16, Cartography.INK, 3.2, true)
	draw_arc(mp, 5.2, 0.0, TAU, 16, Look.GOLD, 1.8, true)
	draw_circle(mp, 2.5, Cartography.OCHRE if is_ally else Cartography.CLAY)


func _draw_threat_ring(mp: Vector2, pulse: float, reduced_motion: bool, font: Font) -> void:
	if reduced_motion:
		draw_arc(mp, 6.4, 0.0, TAU, 16, Cartography.PAPER_LIGHT, 3.4, true)
		draw_arc(mp, 6.4, 0.0, TAU, 16, Color(0.84, 0.16, 0.12, 0.96), 2.0, true)
		_draw_badge(font, mp + Vector2(5.0, -5.0), "!", Color(0.78, 0.16, 0.12, 0.95), Cartography.BONE)
	else:
		draw_arc(mp, pulse, 0.0, TAU, 16, Color(0.90, 0.20, 0.14, 0.88), 1.8, true)


func _draw_edge_arrow(font: Font, focus: Vector3, target: Vector3, color: Color, tag_prefix: String) -> void:
	var delta_xz := Vector2(target.x - _view_center.x, target.z - _view_center.y)
	if delta_xz.length_squared() < 0.01:
		return
	var dir: Vector2 = delta_xz.normalized()
	var compass_r: float = minf(size.x, size.y) * 0.5 - 12.0
	if compass_r <= 4.0:
		return
	var edge_pos: Vector2 = size * 0.5 + dir * compass_r

	var perp: Vector2 = Vector2(-dir.y, dir.x)
	var tip: Vector2 = edge_pos + dir * 6.0
	var left: Vector2 = edge_pos - dir * 5.0 + perp * 4.5
	var right: Vector2 = edge_pos - dir * 5.0 - perp * 4.5
	var tri := PackedVector2Array([tip, left, right])
	draw_colored_polygon(tri, color)
	var ring := PackedVector2Array([tip, left, right, tip])
	draw_polyline(ring, Cartography.INK, 1.4, true)

	if font != null:
		var dist_m: int = roundi(Vector2(target.x - focus.x, target.z - focus.z).length())
		var label_text: String = "%s %dm" % [tag_prefix, dist_m]
		var t_size: Vector2 = font.get_string_size(label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10)
		var inward: Vector2 = edge_pos - dir * 16.0 - Vector2(t_size.x * 0.5, -t_size.y * 0.35)
		inward.x = clampf(inward.x, 4.0, maxf(4.0, size.x - t_size.x - 4.0))
		inward.y = clampf(inward.y, t_size.y + 2.0, maxf(t_size.y + 2.0, size.y - 4.0))
		var bg_rect := Rect2(inward.x - 2.5, inward.y - t_size.y + 1.0, t_size.x + 5.0, t_size.y + 2.0)
		draw_rect(bg_rect, Color(0.10, 0.12, 0.10, 0.82), true)
		draw_string(font, inward, label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, color)


func _draw_badge(font: Font, pos: Vector2, text: String, bg: Color, fg: Color) -> void:
	if font == null:
		return
	var sz: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9)
	var rect := Rect2(pos.x - 2.0, pos.y - sz.y + 1.0, sz.x + 4.0, sz.y + 2.0)
	rect.position.x = clampf(rect.position.x, 2.0, maxf(2.0, size.x - rect.size.x - 2.0))
	rect.position.y = clampf(rect.position.y, 2.0, maxf(2.0, size.y - rect.size.y - 2.0))
	draw_rect(rect, bg, true)
	draw_rect(rect, Cartography.PAPER_LIGHT, false, 1.0)
	draw_string(font, Vector2(rect.position.x + 2.0, rect.position.y + sz.y - 1.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, fg)


func _draw_map_tag(font: Font, pos: Vector2, text: String, font_size: int, color: Color) -> void:
	if font == null:
		return
	draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 3, Cartography.PAPER_LIGHT)
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _draw_diamond(pos: Vector2, radius: float, color: Color) -> void:
	var pts := PackedVector2Array([
		pos + Vector2(0.0, -radius), pos + Vector2(radius, 0.0),
		pos + Vector2(0.0, radius), pos + Vector2(-radius, 0.0),
	])
	draw_colored_polygon(pts, color)
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, Cartography.INK, 1.2, true)
