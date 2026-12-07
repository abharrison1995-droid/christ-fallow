extends RefCounted
## Player-only gathering nodes: trees and rocks the Chieftain fells by swinging, kept apart from the seeded NPC nodes.
## Stateless: node classes, strike power, yields, respawn hours, stable "pn:<n>" ids, seeded placement and hit proxies.
## Live progress sits in GameState.player_resource_nodes as {id: {hits_left, respawn_at_hour}}. A missing id is a full node.
## hits_left counts fist strikes: a fist removes FIST_POWER and a tool removes TOOL_POWER, and every TOOL_POWER removed
## grants one yield, so a tool swing always pays and every third punch pays. A fell pays the same with tools or fists.

const WorldPlacement = preload("res://scripts/core/world_placement.gd")
const SolidProps = preload("res://scripts/systems/solid_props.gd")
const Seasonal = preload("res://scripts/systems/seasonal_surface.gd")

const STREAM := "player_nodes"
const FIST_POWER := 1
const TOOL_POWER := 3
const CLASSES := {
	"TREE": {
		"node_type": "PLAYER_TREE", "model": "TREE", "strength": 12, "resource": "wood", "yield": 5.0,
		"respawn_hours": 36.0, "label": "Wood", "verb": "Chopped", "color": Color(0.82, 0.62, 0.36),
		"impact": "WOOD", "cue": "wood_chop",
	},
	"STONE": {
		"node_type": "PLAYER_STONE", "model": "STONE", "strength": 15, "resource": "stone", "yield": 5.0,
		"respawn_hours": 36.0, "label": "Stone", "verb": "Mined", "color": Color(0.78, 0.78, 0.82),
		"impact": "ROCK", "cue": "stone_mine",
	},
}
## The Job 1 spike: one tree and one rock beside camp 0. Later tickets append ids; an existing id never changes class.
const NODES := [
	{"id": "pn:0", "class": "TREE"},
	{"id": "pn:1", "class": "STONE"},
]
const PLACE_MIN := 12.0
const PLACE_MAX := 20.0
const PLACE_ATTEMPTS := 48
const NODE_SPACING := 4.0
const NEIGHBOUR_CLEARANCE := 2.5
## The Waking Hollow clears x <= 9 and -8 <= z <= 10.5 in front of its mouth. Player nodes keep a wider berth, so the
## nodes that clearing removes can never decide where a player node stands.
const MOUTH_LANE_HALF_WIDTH := 12.0
const MOUTH_LANE_BACK := -11.0
const MOUTH_LANE_FRONT := 13.5
## Hit proxies in metres, node-local: a trunk cylinder for trees and a sphere for rocks.
const TRUNK_BOTTOM := 0.15
const TRUNK_TOP := 2.4
const TRUNK_RADIUS := 0.5
const ROCK_CENTER_Y := 0.6
const ROCK_RADIUS := 1.2
const BLADE_PAD := 0.06
## The farthest a harvester may stand from the node it strikes.
const MAX_HARVEST_DISTANCE := 4.5
## A worn rock shrinks toward this scale, but its hit proxy stays full size until it breaks, so a level swing
## from chest height still lands on a rock that has been worked down.
const ROCK_MIN_SCALE := 0.8
const FALL_SECONDS := 1.1


static func is_known_id(id: String) -> bool:
	return not node_class(id).is_empty()


static func node_class(id: String) -> String:
	for spec: Dictionary in NODES:
		if spec["id"] == id:
			return str(spec["class"])
	return ""


static func class_data(node_class_name: String) -> Dictionary:
	return CLASSES.get(node_class_name, {})


static func strength(id: String) -> int:
	return int(class_data(node_class(id)).get("strength", 0))


static func is_player_node(node: Node) -> bool:
	return is_instance_valid(node) and node.has_meta("player_node_id")


static func is_player_node_type(node_type: String) -> bool:
	for data: Dictionary in CLASSES.values():
		if data["node_type"] == node_type:
			return true
	return false


## Fists strike at one third of a tool's harvest power. Every held melee weapon harvests at full power.
static func harvest_power(tool_id: String) -> int:
	return FIST_POWER if tool_id in ["", "UNARMED"] else TOOL_POWER


static func yields_removed(node_strength: int, removed: int) -> int:
	if removed >= node_strength:
		return ceili(float(node_strength) / float(TOOL_POWER))
	return floori(float(maxi(0, removed)) / float(TOOL_POWER))


static func yields_between(node_strength: int, hits_before: int, hits_after: int) -> int:
	return yields_removed(node_strength, node_strength - hits_after) - yields_removed(node_strength, node_strength - hits_before)


## Absolute game hours, so midnight and sleeping until dawn count the same as waiting.
static func absolute_hour(state) -> float:
	return float(int(state.day_count) - 1) * 24.0 + float(state.time_of_day)


static func hits_left(state, id: String) -> int:
	var entry: Dictionary = state.player_resource_nodes.get(id, {})
	return int(entry.get("hits_left", strength(id))) if not entry.is_empty() else strength(id)


static func is_felled(state, id: String) -> bool:
	return is_known_id(id) and hits_left(state, id) <= 0


## Clears the progress of every felled node whose respawn hour has passed and returns the restored ids.
static func refresh(state) -> Array[String]:
	var restored: Array[String] = []
	var now := absolute_hour(state)
	for id: String in state.player_resource_nodes.keys():
		var entry: Dictionary = state.player_resource_nodes[id]
		if int(entry.get("hits_left", 0)) <= 0 and now >= float(entry.get("respawn_at_hour", 0.0)):
			state.player_resource_nodes.erase(id)
			restored.append(id)
	return restored


## Validates and normalizes the optional save key. Returns null when any entry is malformed.
static func unpack_save(raw: Variant) -> Variant:
	if typeof(raw) != TYPE_DICTIONARY:
		return null
	var result := {}
	for raw_id: Variant in (raw as Dictionary).keys():
		var id := str(raw_id)
		if typeof(raw_id) != TYPE_STRING or not is_known_id(id):
			return null
		var entry: Variant = raw[raw_id]
		if typeof(entry) != TYPE_DICTIONARY or not (entry as Dictionary).has_all(["hits_left", "respawn_at_hour"]):
			return null
		var hits: Variant = entry["hits_left"]
		var respawn: Variant = entry["respawn_at_hour"]
		if not typeof(hits) in [TYPE_INT, TYPE_FLOAT] or not typeof(respawn) in [TYPE_INT, TYPE_FLOAT]:
			return null
		var hits_value := float(hits)
		var respawn_value := float(respawn)
		if not is_finite(hits_value) or not is_finite(respawn_value) or hits_value < 0.0 or respawn_value < 0.0:
			return null
		if hits_value != roundf(hits_value) or int(hits_value) > strength(id):
			return null
		result[id] = {"hits_left": int(hits_value), "respawn_at_hour": respawn_value}
	return result


## Seeded camp 0 positions for every node. The stream is separate, so existing placement never moves.
## A Waking Hollow mouth, when given, keeps the nodes off its cleared approach.
static func positions(state, mouth: Vector3 = Vector3.INF, mouth_yaw: float = 0.0) -> Dictionary:
	var result := {}
	var nav: Variant = state.get_overhaul_navigation()
	var layout = state.valley_layout
	if nav == null or layout == null or layout.source == null:
		return result
	var camp: Vector3 = layout.camp_position(0)
	var rng := WorldPlacement.seeded_rng(int(state.campaign_seed), STREAM)
	var neighbours: Array[Vector3] = []
	if state.resources_container != null:
		for child: Node in state.resources_container.get_children():
			if child is Node3D and not is_player_node(child) and not child.is_queued_for_deletion():
				var at: Vector3 = (child as Node3D).global_position if (child as Node3D).is_inside_tree() else (child as Node3D).position
				if Vector2(at.x - camp.x, at.z - camp.z).length() <= PLACE_MAX + NEIGHBOUR_CLEARANCE + 1.0:
					neighbours.append(at)
	var placed: Array[Vector3] = []
	for spec: Dictionary in NODES:
		var chosen := Vector3.INF
		for attempt in PLACE_ATTEMPTS:
			var point: Vector3 = WorldPlacement.dry_point(nav, layout, camp, PLACE_MIN, PLACE_MAX, rng)
			if point == Vector3.INF or (mouth.is_finite() and in_mouth_lane(point, mouth, mouth_yaw)):
				continue
			if _near_any(point, neighbours, NEIGHBOUR_CLEARANCE) or _near_any(point, placed, NODE_SPACING):
				continue
			chosen = nav.ground(point)
			break
		if chosen != Vector3.INF:
			placed.append(chosen)
			result[spec["id"]] = chosen
	return result


static func in_mouth_lane(point: Vector3, mouth: Vector3, mouth_yaw: float) -> bool:
	var local := Basis(Vector3.UP, mouth_yaw).inverse() * (point - mouth)
	return absf(local.x) <= MOUTH_LANE_HALF_WIDTH and local.z >= MOUTH_LANE_BACK and local.z <= MOUTH_LANE_FRONT


static func _near_any(point: Vector3, others: Array[Vector3], radius: float) -> bool:
	for other in others:
		if Vector2(point.x - other.x, point.z - other.z).length() < radius:
			return true
	return false


## Where a weapon segment meets a standing node's proxy, or Vector3.INF.
static func strike_contact(node: Node3D, from: Vector3, to: Vector3) -> Vector3:
	var base := node.global_position
	match str(node.get_meta("player_node_class", "")):
		"TREE":
			var nearest := Geometry3D.get_closest_points_between_segments(from, to,
				base + Vector3.UP * TRUNK_BOTTOM, base + Vector3.UP * TRUNK_TOP)
			if nearest[0].distance_to(nearest[1]) <= TRUNK_RADIUS + BLADE_PAD:
				return nearest[0]
		"STONE":
			var center := base + Vector3.UP * ROCK_CENTER_Y
			var point := Geometry3D.get_closest_point_to_segment(center, from, to)
			if point.distance_to(center) <= ROCK_RADIUS + BLADE_PAD:
				return point
	return Vector3.INF


## The nearest point of the proxy to a position: the aim point for first-person inspection and guide markers.
static func aim_point(node: Node3D) -> Vector3:
	if str(node.get_meta("player_node_class", "")) == "STONE":
		return node.global_position + Vector3.UP * ROCK_CENTER_Y
	return node.global_position + Vector3.UP * 1.2


## Builds the live node: a holder that carries the meta, a pivot that topples, the model and the hidden remains.
static func build_node(id: String, model: Node3D, at: Vector3, yaw: float) -> Node3D:
	var cls := node_class(id)
	var data := class_data(cls)
	var holder := Node3D.new()
	holder.name = "PlayerNode_%s" % id.replace(":", "_")
	holder.position = at
	holder.set_meta("node_type", str(data["node_type"]))
	holder.set_meta("player_node_id", id)
	holder.set_meta("player_node_class", cls)
	holder.set_meta("wear_scale", 1.0)
	var pivot := Node3D.new()
	pivot.name = "Pivot"
	holder.add_child(pivot)
	model.name = "Visual"
	model.rotation.y = yaw
	model.set_meta("seasonal_pick", absi(id.hash()))
	pivot.add_child(model)
	_add_worked_mark(model, cls)
	# A standing node blocks the Chieftain like the seeded nodes do. A felled one is walkable.
	var body := SolidProps.node_body(str(data["model"]))
	if body != null:
		body.rotation.y = yaw
		holder.add_child(body)
	var remains := _build_remains(cls)
	remains.name = "Remains"
	remains.rotation.y = yaw
	remains.visible = false
	holder.add_child(remains)
	return holder


## A pale blaze of stripped bark or a chalk scar marks the nodes a Chieftain works by hand.
static func _add_worked_mark(model: Node3D, cls: String) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.86, 0.78, 0.62) if cls == "TREE" else Color(0.88, 0.86, 0.80)
	mat.roughness = 0.95
	var mark := MeshInstance3D.new()
	mark.name = "WorkedMark"
	if cls == "TREE":
		var band := CylinderMesh.new()
		band.top_radius = 0.27
		band.bottom_radius = 0.29
		band.height = 0.34
		band.radial_segments = 10
		band.material = mat
		mark.mesh = band
		mark.position = Vector3(0.0, 1.05, 0.0)
	else:
		var scar := BoxMesh.new()
		scar.size = Vector3(0.75, 0.05, 0.22)
		scar.material = mat
		mark.mesh = scar
		mark.position = Vector3(0.05, 1.32, 0.1)
		mark.rotation_degrees = Vector3(0.0, 28.0, 6.0)
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.set_meta("season_keep", true)
	model.add_child(mark)


static func _build_remains(cls: String) -> Node3D:
	var root := Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.roughness = 0.95
	if cls == "TREE":
		mat.albedo_color = Color(0.45, 0.31, 0.18)
		var stump := MeshInstance3D.new()
		var trunk := CylinderMesh.new()
		trunk.top_radius = 0.30
		trunk.bottom_radius = 0.40
		trunk.height = 0.46
		trunk.radial_segments = 10
		trunk.material = mat
		stump.mesh = trunk
		stump.position = Vector3(0.0, 0.2, 0.0)
		root.add_child(stump)
		var cut_mat := StandardMaterial3D.new()
		cut_mat.albedo_color = Color(0.86, 0.74, 0.52)
		cut_mat.roughness = 0.9
		var cut := MeshInstance3D.new()
		var face := CylinderMesh.new()
		face.top_radius = 0.29
		face.bottom_radius = 0.29
		face.height = 0.02
		face.radial_segments = 10
		face.material = cut_mat
		cut.mesh = face
		cut.position = Vector3(0.0, 0.435, 0.0)
		root.add_child(cut)
	else:
		mat.albedo_color = Color(0.50, 0.50, 0.48)
		for i in 4:
			var chunk := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(0.42, 0.26, 0.36) * (1.0 - 0.14 * float(i))
			box.material = mat
			chunk.mesh = box
			var angle := float(i) * 1.7
			chunk.position = Vector3(cos(angle) * 0.55, 0.12, sin(angle) * 0.55)
			chunk.rotation_degrees = Vector3(8.0 * float(i), 37.0 * float(i), -6.0 * float(i))
			root.add_child(chunk)
	return root


## Shows the node's current state. With animate, a strike shakes it and a felling blow topples the tree.
static func sync_visual(node: Node3D, state, animate: bool = false, away: Vector3 = Vector3.ZERO) -> void:
	if not is_player_node(node):
		return
	var id := str(node.get_meta("player_node_id"))
	var cls := str(node.get_meta("player_node_class"))
	var pivot := node.get_node_or_null("Pivot") as Node3D
	var remains := node.get_node_or_null("Remains") as Node3D
	if pivot == null or remains == null:
		return
	var full := strength(id)
	var left := hits_left(state, id)
	var felled := left <= 0
	var visual := pivot.get_node_or_null("Visual") as Node3D
	if node.has_meta("visual_tween"):
		var running: Variant = node.get_meta("visual_tween")
		if running is Tween and (running as Tween).is_valid():
			(running as Tween).kill()
		node.remove_meta("visual_tween")
	if visual != null:
		visual.position = Vector3.ZERO
	var rock_scale := lerpf(ROCK_MIN_SCALE, 1.0, float(left) / float(maxi(1, full))) if cls == "STONE" else 1.0
	node.set_meta("wear_scale", rock_scale)
	var body := node.get_node_or_null("SolidBody") as StaticBody3D
	if body != null:
		body.collision_layer = 0 if felled else SolidProps.LAYER
	if visual != null and cls == "STONE":
		visual.scale = Vector3.ONE * rock_scale
	if not felled:
		pivot.basis = Basis.IDENTITY
		pivot.visible = true
		remains.visible = false
		if animate and visual != null and node.is_inside_tree():
			var tween := node.create_tween()
			var kick := (away if away.length_squared() > 0.0001 else Vector3.FORWARD).normalized() * 0.07
			tween.tween_property(visual, "position", kick, 0.05)
			tween.tween_property(visual, "position", -kick * 0.5, 0.06)
			tween.tween_property(visual, "position", Vector3.ZERO, 0.08)
			node.set_meta("visual_tween", tween)
		return
	remains.visible = true
	if not animate or cls != "TREE" or not node.is_inside_tree():
		pivot.basis = Basis.IDENTITY
		pivot.visible = false
		return
	var fall := Vector3(away.x, 0.0, away.z)
	if fall.length_squared() < 0.0001:
		fall = Vector3.FORWARD
	var axis := Vector3.UP.cross(fall.normalized()).normalized()
	pivot.visible = true
	var tilt := func(angle: float) -> void:
		if is_instance_valid(pivot):
			pivot.basis = Basis(axis, angle)
	var settle := func() -> void:
		if is_instance_valid(pivot):
			pivot.visible = false
			pivot.basis = Basis.IDENTITY
	var topple := node.create_tween()
	topple.tween_method(tilt, 0.0, deg_to_rad(86.0), FALL_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	topple.tween_interval(0.6)
	topple.tween_callback(settle)
	node.set_meta("visual_tween", topple)


## A player tree wears the same seasonal art as the seeded trees. The worked mark stays on every variant.
static func sync_season(node: Node3D, season: int) -> void:
	if not is_player_node(node) or str(node.get_meta("player_node_class", "")) != "TREE":
		return
	var visual := node.get_node_or_null("Pivot/Visual") as Node3D
	if visual != null:
		Seasonal.swap_resource(visual, season, "TREE")


## True while the node's solid body blocks movement.
static func blocks_movement(node: Node3D) -> bool:
	var body := node.get_node_or_null("SolidBody") as StaticBody3D if node != null else null
	return body != null and body.collision_layer == SolidProps.LAYER
