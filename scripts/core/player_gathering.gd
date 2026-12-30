extends RefCounted
## Player-only gathering nodes, kept apart from the seeded NPC nodes: trees and rocks the Chieftain fells by swinging,
## and loose sticks, stones and flint the Chieftain picks up by hand with Interact.
## Stateless: node classes, strike power, yields, respawn hours, stable "pn:<n>" ids, seeded placement and hit proxies.
## Live progress sits in GameState.player_resource_nodes as {id: {hits_left, respawn_at_hour}}. A missing id is a full node.
## For swing nodes hits_left counts fist strikes: a fist removes FIST_POWER and a tool removes TOOL_POWER, and every
## TOOL_POWER removed grants one yield, so a tool swing always pays and every third punch pays. A fell pays the same with
## tools or fists. A hand pickup has strength 1: one Interact with HAND_TOOL takes all of it.

const WorldPlacement = preload("res://scripts/core/world_placement.gd")
const SolidProps = preload("res://scripts/systems/solid_props.gd")
const Seasonal = preload("res://scripts/systems/seasonal_surface.gd")

const STREAM := "player_nodes"
const FIST_POWER := 1
const TOOL_POWER := 3
## The tool id Interact passes to GameState.harvest_player_node() for a hand pickup. Swing nodes refuse it.
const HAND_TOOL := "HAND"
const CLASSES := {
	"TREE": {
		"node_type": "PLAYER_TREE", "model": "TREE", "strength": 12, "resource": "wood", "yield": 5.0,
		"respawn_hours": 36.0, "label": "Wood", "verb": "Chopped", "color": Color(0.82, 0.62, 0.36),
		"impact": "WOOD", "cue": "wood_chop", "hand": false,
	},
	"STONE": {
		"node_type": "PLAYER_STONE", "model": "STONE", "strength": 15, "resource": "stone", "yield": 5.0,
		"respawn_hours": 36.0, "label": "Stone", "verb": "Mined", "color": Color(0.78, 0.78, 0.82),
		"impact": "ROCK", "cue": "stone_mine", "hand": false,
	},
	"FLINT": {
		"node_type": "PLAYER_FLINT", "model": "FLINT", "strength": 9, "resource": "flint", "yield": 3.0,
		"respawn_hours": 72.0, "label": "Flint", "verb": "Chipped", "color": Color(0.65, 0.85, 1.0),
		"impact": "ROCK", "cue": "stone_mine", "hand": false,
	},
	"FIBER": {
		"node_type": "FIBER", "strength": 1, "resource": "fiber", "yield": 4.0, "respawn_hours": 24.0,
		"label": "Fiber", "verb": "Gathered", "color": Color(0.85, 0.89, 0.51), "cue": "wood_chop", "hand": true,
		"name": "wild flax", "place_min": 6.0, "place_max": 18.0, "spacing": 2.5,
	},
	# Loose starter materials: walkable, picked up whole by hand, and back after their respawn hours.
	"LOOSE_STICKS": {
		"node_type": "LOOSE_STICKS", "strength": 1, "resource": "wood", "yield": 4.0, "respawn_hours": 36.0,
		"label": "Wood", "verb": "Gathered", "color": Color(0.82, 0.62, 0.36), "cue": "wood_chop", "hand": true,
		"name": "loose sticks", "place_min": 6.0, "place_max": 18.0, "spacing": 2.5,
	},
	"LOOSE_STONES": {
		"node_type": "LOOSE_STONES", "strength": 1, "resource": "stone", "yield": 4.0, "respawn_hours": 36.0,
		"label": "Stone", "verb": "Gathered", "color": Color(0.78, 0.78, 0.82), "cue": "stone_mine", "hand": true,
		"name": "loose stones", "place_min": 6.0, "place_max": 18.0, "spacing": 2.5,
	},
	"FLINT_NODULE": {
		"node_type": "FLINT_NODULE", "strength": 1, "resource": "flint", "yield": 3.0, "respawn_hours": 72.0,
		"label": "Flint", "verb": "Gathered", "color": Color(0.65, 0.85, 1.0), "cue": "stone_mine", "hand": true,
		"name": "a flint nodule", "place_min": 6.0, "place_max": 18.0, "spacing": 2.5,
	},
}
## pn:0 and pn:1 are the Job 1 tree and rock; pn:2–pn:6 are the Job 5 loose pickups. Later tickets append ids, an
## existing id never changes class, and placement draws in this order, so the earlier nodes never move.
const NODES := [
	{"id": "pn:0", "class": "TREE"},
	{"id": "pn:1", "class": "STONE"},
	{"id": "pn:2", "class": "LOOSE_STICKS"},
	{"id": "pn:3", "class": "LOOSE_STICKS"},
	{"id": "pn:4", "class": "LOOSE_STONES"},
	{"id": "pn:5", "class": "LOOSE_STONES"},
	{"id": "pn:6", "class": "FLINT_NODULE"},
	{"id": "pn:7", "class": "TREE", "site": "home_forest_main_01"},
	{"id": "pn:8", "class": "LOOSE_STICKS", "site": "home_forest_main_01"},
	{"id": "pn:9", "class": "STONE", "site": "home_shore_main_01"},
	{"id": "pn:10", "class": "LOOSE_STONES", "site": "home_shore_main_01"},
	{"id": "pn:11", "class": "STONE", "site": "home_ridge_main_01"},
	{"id": "pn:12", "class": "FLINT_NODULE", "site": "home_ridge_main_01"},
	{"id": "pn:13", "class": "TREE", "site": "home_badlands_main_01"},
	{"id": "pn:14", "class": "LOOSE_STICKS", "site": "home_badlands_main_01"},
	{"id": "pn:15", "class": "TREE", "site": "home_forest_main_04"},
	{"id": "pn:16", "class": "LOOSE_STICKS", "site": "home_forest_main_04"},
	{"id": "pn:17", "class": "STONE", "site": "home_shore_main_04"},
	{"id": "pn:18", "class": "LOOSE_STONES", "site": "home_shore_main_04"},
	{"id": "pn:19", "class": "STONE", "site": "home_ridge_main_04"},
	{"id": "pn:20", "class": "FLINT_NODULE", "site": "home_ridge_main_04"},
	{"id": "pn:21", "class": "TREE", "site": "home_badlands_main_04"},
	{"id": "pn:22", "class": "FLINT_NODULE", "site": "home_badlands_main_04"},
	{"id": "pn:23", "class": "FLINT"},
	{"id": "pn:24", "class": "FIBER"},
	{"id": "pn:25", "class": "FIBER"},
	{"id": "pn:26", "class": "FIBER"},
	{"id": "pn:27", "class": "FLINT", "site": "home_ridge_main_04"},
	{"id": "pn:28", "class": "FIBER", "site": "home_forest_main_04"},
	{"id": "pn:29", "class": "FIBER", "site": "home_shore_main_01"},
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
## The farthest a harvester may stand from the node it strikes or picks up.
const MAX_HARVEST_DISTANCE := 4.5
## A worn rock shrinks toward this scale, but its hit proxy stays full size until it breaks, so a level swing
## from chest height still lands on a rock that has been worked down.
const ROCK_MIN_SCALE := 0.8
## Felling: the trunk falls, settles, lies a moment, then sinks away and leaves the stump.
const FALL_SECONDS := 1.1
const LIE_SECONDS := 0.8
const SINK_SECONDS := 0.6
const FALL_DEGREES := 86.0
const REGROW_SECONDS := 0.9
# Opt-in player-only art pilot. Ground-rooted base is independent of the moving pivot.
const PLAYER_PINE_ROOT := "res://assets/models/environment/player_pine_v2/"
const PINE_CUT_Y := 0.45
## How far a struck tree sways about its base before it settles.
const SHAKE_DEGREES := 3.5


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


## True for a class picked up by hand with Interact rather than felled by swinging.
static func is_hand_class(node_class_name: String) -> bool:
	return class_data(node_class_name).get("hand", false) == true


static func is_hand_id(id: String) -> bool:
	return is_hand_class(node_class(id))


static func is_hand_node(node: Node) -> bool:
	return is_player_node(node) and is_hand_class(str(node.get_meta("player_node_class", "")))


## A standing tree or rock the Chieftain can swing at.
static func is_swing_node(node: Node) -> bool:
	return is_player_node(node) and not is_hand_class(str(node.get_meta("player_node_class", "")))


## Fists strike at one third of a tool's harvest power. Every held melee weapon harvests at full power.
static func harvest_power(tool_id: String) -> int:
	return FIST_POWER if tool_id in ["", "UNARMED"] else TOOL_POWER


## How much one action removes from this node: a hand pickup takes the whole node, a swing takes its harvest power.
## The wrong action for the class removes nothing.
static func strike_power(id: String, tool_id: String) -> int:
	if is_hand_id(id):
		return strength(id) if tool_id == HAND_TOOL else 0
	return 0 if tool_id == HAND_TOOL else harvest_power(tool_id)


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


## Seeded positions around camp 0 and resource sites on the four roads out of camp. The stream is separate, so existing placement never moves.
## A Waking Hollow mouth, when given, keeps the nodes off its cleared approach. Each class may set its own ring and
## spacing; the tree and rock keep the Job 1 ring, 12–20 m out.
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
				neighbours.append(at)
	var placed: Array[Vector3] = []
	for spec: Dictionary in NODES:
		var data := class_data(str(spec["class"]))
		var ring_min := float(data.get("place_min", PLACE_MIN))
		var ring_max := float(data.get("place_max", PLACE_MAX))
		var center := camp
		if spec.has("site"):
			var site: Dictionary = layout.source.item_by_id(layout.source.points_of_interest, spec["site"])
			if site.is_empty():
				continue
			center = layout.at(site["at"])
		var spacing := float(data.get("spacing", NODE_SPACING))
		var chosen := Vector3.INF
		for attempt in PLACE_ATTEMPTS:
			var point: Vector3 = WorldPlacement.dry_point(nav, layout, center, ring_min, ring_max, rng)
			if point == Vector3.INF or (mouth.is_finite() and in_mouth_lane(point, mouth, mouth_yaw)):
				continue
			if spec.has("site") and not state.world_node.roadside_gathering_clear(point, NEIGHBOUR_CLEARANCE):
				continue
			if _near_any(point, neighbours, NEIGHBOUR_CLEARANCE) or _near_any(point, placed, spacing):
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


## Where a weapon segment meets a standing node's proxy, or Vector3.INF. Hand pickups have no swing proxy.
static func strike_contact(node: Node3D, from: Vector3, to: Vector3) -> Vector3:
	var base := node.global_position
	match str(node.get_meta("player_node_class", "")):
		"TREE":
			var nearest := Geometry3D.get_closest_points_between_segments(from, to,
				base + Vector3.UP * TRUNK_BOTTOM, base + Vector3.UP * TRUNK_TOP)
			if nearest[0].distance_to(nearest[1]) <= TRUNK_RADIUS + BLADE_PAD:
				return nearest[0]
		"STONE", "FLINT":
			var center := base + Vector3.UP * ROCK_CENTER_Y
			var point := Geometry3D.get_closest_point_to_segment(center, from, to)
			if point.distance_to(center) <= ROCK_RADIUS + BLADE_PAD:
				return point
	return Vector3.INF


## The nearest point of the proxy to a position: the aim point for first-person inspection and guide markers.
static func aim_point(node: Node3D) -> Vector3:
	match str(node.get_meta("player_node_class", "")):
		"TREE":
			return node.global_position + Vector3.UP * 1.2
		"STONE", "FLINT":
			return node.global_position + Vector3.UP * ROCK_CENTER_Y
	return node.global_position + Vector3.UP * 0.15


## Builds the live node: a holder that carries the meta, a pivot that topples, the model and the hidden remains.
## A hand pickup builds its own small procedural pile and has no body, so it stays walkable; `model` may be null.
static func _appearance(state: String, variant: String) -> Node3D:
	if variant not in ["eden_a", "eden_b"]:
		return null
	var path := "res://assets/models/final_four/eden/%s__%s.glb" % [state, variant]
	if not ResourceLoader.exists(path, "PackedScene"):
		return null
	var scene := load(path) as PackedScene
	return scene.instantiate() as Node3D if scene != null else null


static func build_node(id: String, model: Node3D, at: Vector3, yaw: float, use_pine_pilot: bool = false, appearance: String = "") -> Node3D:
	var cls := node_class(id)
	var data := class_data(cls)
	var holder := Node3D.new()
	holder.name = "PlayerNode_%s" % id.replace(":", "_")
	holder.position = at
	holder.set_meta("node_type", str(data["node_type"]))
	holder.set_meta("player_node_id", id)
	holder.set_meta("player_node_class", cls)
	holder.set_meta("wear_scale", 1.0)
	var pine_pilot := false
	var depleted: Node3D
	if use_pine_pilot and cls == "TREE" and ResourceLoader.exists(PLAYER_PINE_ROOT + "windbent_pine.glb") and ResourceLoader.exists(PLAYER_PINE_ROOT + "windbent_pine_stump.glb"):
		var replacement := _appearance("windbent_pine_v2", appearance)
		depleted = _appearance("windbent_pine_stump", appearance)
		if replacement == null or depleted == null:
			if replacement != null:
				replacement.free()
			if depleted != null:
				depleted.free()
			appearance = ""
			replacement = (load(PLAYER_PINE_ROOT + "windbent_pine.glb") as PackedScene).instantiate() as Node3D
			depleted = (load(PLAYER_PINE_ROOT + "windbent_pine_stump.glb") as PackedScene).instantiate() as Node3D
		if replacement != null:
			if model != null:
				model.free()
			model = Node3D.new()
			model.add_child(replacement)
			model.set_meta("player_pine_v2", true)
			model.set_meta("eden_variant", appearance)
			pine_pilot = true
			holder.set_meta("player_pine_v2", true)
	var pivot := Node3D.new()
	pivot.name = "Pivot"
	holder.add_child(pivot)
	if is_hand_class(cls):
		if model != null:
			model.free()
		model = _appearance(cls, appearance)
		if model == null:
			model = _build_pickup(cls, absi(id.hash()))
	elif cls == "FLINT":
		var rock := _appearance(cls, appearance)
		depleted = _appearance("FLINT_depleted", appearance)
		if rock != null and depleted != null:
			if model != null:
				model.free()
			model = rock
		else:
			if rock != null:
				rock.free()
			if depleted != null:
				depleted.free()
			depleted = null
	model.name = "Visual"
	model.rotation.y = yaw
	model.set_meta("seasonal_pick", absi(id.hash()))
	pivot.add_child(model)
	if pine_pilot:
		pivot.position = Vector3.UP * PINE_CUT_Y
		model.position = Vector3.DOWN * PINE_CUT_Y
	var remains: Node3D
	if is_hand_class(cls):
		remains = Node3D.new()
	else:
		if cls != "FLINT":
			_add_worked_mark(model, cls)
		_add_wear_marks(holder, model, cls, yaw)
		# A standing node blocks the Chieftain like the seeded nodes do. A felled one is walkable.
		var body := SolidProps.node_body(str(data["model"]))
		if body != null:
			body.rotation.y = yaw
			holder.add_child(body)
		if depleted != null:
			remains = Node3D.new()
			remains.add_child(depleted)
		else:
			remains = _build_remains(cls)
	remains.name = "Remains"
	remains.rotation.y = yaw
	remains.visible = pine_pilot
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


## Damage that shows how far a node has been worked: a chop notch that deepens in the trunk, and stone chips that
## pile up at a rock's foot, one per yield taken. Both reuse plain materials and procedural meshes.
static func _add_wear_marks(holder: Node3D, model: Node3D, cls: String, yaw: float) -> void:
	if cls == "TREE":
		var notch_mat := StandardMaterial3D.new()
		notch_mat.albedo_color = Color(0.84, 0.70, 0.46)
		notch_mat.roughness = 0.9
		var notch := MeshInstance3D.new()
		notch.name = "ChopNotch"
		var wedge := PrismMesh.new()
		wedge.size = Vector3(0.36, 0.22, 0.2)
		wedge.material = notch_mat
		notch.mesh = wedge
		notch.position = Vector3(0.0, 0.5, 0.2)
		notch.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		notch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		notch.visible = false
		notch.set_meta("season_keep", true)
		model.add_child(notch)
		return
	var chips := Node3D.new()
	chips.name = "WearChips"
	chips.rotation.y = yaw
	var chip_mat := StandardMaterial3D.new()
	chip_mat.albedo_color = Color(0.58, 0.57, 0.54)
	chip_mat.roughness = 0.95
	for i in 4:
		var chip := MeshInstance3D.new()
		chip.name = "Chip%d" % i
		var box := BoxMesh.new()
		box.size = Vector3(0.20, 0.10, 0.16) * (1.0 - 0.12 * float(i))
		box.material = chip_mat
		chip.mesh = box
		var angle := 0.6 + float(i) * 1.55
		chip.position = Vector3(cos(angle) * 1.25, 0.05, sin(angle) * 1.25)
		chip.rotation_degrees = Vector3(12.0 * float(i), 41.0 * float(i), -9.0 * float(i))
		chip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		chip.visible = false
		chips.add_child(chip)
	holder.add_child(chips)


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


## A loose pickup's pile: crossed sticks, a few rounded stones, or a dark flint nodule with a chalky rind.
static func _build_pickup(cls: String, pick: int) -> Node3D:
	var root := Node3D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = pick
	match cls:
		"FIBER":
			var leaf := StandardMaterial3D.new()
			leaf.albedo_color = Color("849c42")
			var bloom := StandardMaterial3D.new()
			bloom.albedo_color = Color("a8bcff")
			var flower := SphereMesh.new()
			flower.radius = 0.075
			flower.height = 0.065
			flower.radial_segments = 6
			flower.rings = 3
			flower.material = bloom
			for i in 11:
				var stalk := MeshInstance3D.new()
				var blade := CylinderMesh.new()
				blade.radial_segments = 5
				blade.top_radius = 0.008
				blade.bottom_radius = 0.045
				blade.height = rng.randf_range(0.55, 0.94)
				blade.material = leaf
				stalk.mesh = blade
				stalk.rotation = Vector3(0.12 + i * 0.065, i * 2.4, 0)
				stalk.position = stalk.basis.y * blade.height * 0.5
				root.add_child(stalk)
				if i < 6:
					var bud := MeshInstance3D.new()
					bud.mesh = flower
					bud.position.y = blade.height * 0.5
					stalk.add_child(bud)
		"LOOSE_STICKS":
			var bark := StandardMaterial3D.new()
			bark.albedo_color = Color(0.42, 0.29, 0.17)
			bark.roughness = 0.95
			for i in 5:
				var stick := MeshInstance3D.new()
				stick.name = "Stick%d" % i
				var rod := CylinderMesh.new()
				rod.top_radius = 0.022
				rod.bottom_radius = 0.03
				rod.height = rng.randf_range(0.62, 0.92)
				rod.radial_segments = 5
				rod.rings = 1
				rod.material = bark
				stick.mesh = rod
				stick.position = Vector3(rng.randf_range(-0.12, 0.12), 0.03 + 0.035 * float(i % 3), rng.randf_range(-0.12, 0.12))
				stick.rotation_degrees = Vector3(90.0, float(i) * 37.0 + rng.randf_range(-12.0, 12.0), rng.randf_range(-6.0, 6.0))
				root.add_child(stick)
		"LOOSE_STONES":
			for i in 4:
				var stone_mat := StandardMaterial3D.new()
				stone_mat.albedo_color = Color(0.56, 0.55, 0.52).lerp(Color(0.70, 0.68, 0.63), 0.3 * float(i % 2))
				stone_mat.roughness = 0.95
				var stone := MeshInstance3D.new()
				stone.name = "Stone%d" % i
				var lump := SphereMesh.new()
				lump.radius = rng.randf_range(0.08, 0.13)
				lump.height = lump.radius * 1.6
				lump.radial_segments = 6
				lump.rings = 3
				lump.material = stone_mat
				stone.mesh = lump
				var angle := float(i) * 1.6 + rng.randf_range(-0.3, 0.3)
				stone.position = Vector3(cos(angle) * 0.17, lump.radius * 0.5, sin(angle) * 0.17)
				stone.scale = Vector3(1.0, 0.7, 0.85)
				root.add_child(stone)
		"FLINT_NODULE":
			var flint := StandardMaterial3D.new()
			flint.albedo_color = Color(0.20, 0.22, 0.28)
			flint.roughness = 0.4
			var rind := StandardMaterial3D.new()
			rind.albedo_color = Color(0.86, 0.83, 0.74)
			rind.roughness = 0.95
			for i in 2:
				var nodule := MeshInstance3D.new()
				nodule.name = "Nodule%d" % i
				var body := SphereMesh.new()
				body.radius = 0.12 if i == 0 else 0.08
				body.height = body.radius * 1.5
				body.radial_segments = 6
				body.rings = 3
				body.material = rind
				nodule.mesh = body
				nodule.position = Vector3(0.14 * float(i), body.radius * 0.55, -0.08 * float(i))
				nodule.scale = Vector3(1.0, 0.75, 0.9)
				root.add_child(nodule)
				var face := MeshInstance3D.new()
				face.name = "Knapped%d" % i
				var cut := SphereMesh.new()
				cut.radius = body.radius * 0.82
				cut.height = cut.radius * 1.3
				cut.radial_segments = 5
				cut.rings = 2
				cut.material = flint
				face.mesh = cut
				face.position = nodule.position + Vector3(0.0, 0.01, body.radius * 0.35)
				face.scale = Vector3(1.0, 0.8, 0.7)
				root.add_child(face)
	for part: Node in root.get_children():
		(part as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


## Shows the node's current state. With animate, a strike shakes it, a felling blow topples the tree and a pickup
## shrinks away. With regrow, a node that has just come back grows in.
static func sync_visual(node: Node3D, state, animate: bool = false, away: Vector3 = Vector3.ZERO, regrow: bool = false) -> void:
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
	_stop_tween(node)
	var pivot_home := Vector3.UP * PINE_CUT_Y if node.has_meta("player_pine_v2") else Vector3.ZERO
	pivot.position = pivot_home
	pivot.scale = Vector3.ONE
	pivot.basis = Basis.IDENTITY
	if visual != null:
		visual.position = -pivot_home
	var live := node.is_inside_tree()
	if is_hand_class(cls):
		node.set_meta("wear_scale", 1.0)
		remains.visible = false
		if felled and animate and live and pivot.visible:
			var gone := func() -> void:
				if is_instance_valid(pivot):
					pivot.visible = false
					pivot.scale = Vector3.ONE
			var shrink := node.create_tween()
			shrink.tween_property(pivot, "scale", Vector3.ONE * 0.05, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			shrink.tween_callback(gone)
			node.set_meta("visual_tween", shrink)
			return
		pivot.visible = not felled
		if regrow and not felled and live:
			_grow_in(node, pivot)
		return
	var rock_scale := lerpf(ROCK_MIN_SCALE, 1.0, float(left) / float(maxi(1, full))) if cls in ["STONE", "FLINT"] else 1.0
	node.set_meta("wear_scale", rock_scale)
	SolidProps.set_body_standing(SolidProps.body_of(node), not felled)
	if visual != null and cls in ["STONE", "FLINT"]:
		visual.scale = Vector3.ONE * rock_scale
	_sync_wear_marks(node, visual, cls, full, left)
	if not felled:
		_set_felled(visual, cls, false)
		pivot.visible = true
		remains.visible = node.has_meta("player_pine_v2")
		if animate and live:
			_shake(node, pivot, visual, cls, away)
		elif regrow and live:
			_grow_in(node, pivot)
		return
	remains.visible = true
	if not animate or cls != "TREE" or not live:
		pivot.visible = false
		_set_felled(visual, cls, true)
		return
	_topple(node, pivot, visual, away)


## The chop notch deepens with the damage taken. Each yield taken from a rock drops one chip at its foot.
static func _sync_wear_marks(node: Node3D, visual: Node3D, cls: String, full: int, left: int) -> void:
	var worked := float(full - left) / float(maxi(1, full))
	if cls == "TREE":
		var notch := visual.get_node_or_null("ChopNotch") as Node3D if visual != null else null
		if notch != null:
			notch.visible = left > 0 and left < full
			notch.scale = Vector3(1.0, 1.0, lerpf(0.35, 1.6, worked))
		return
	var chips := node.get_node_or_null("WearChips") as Node3D
	if chips == null:
		return
	var stage := yields_removed(full, full - left) if left > 0 else 0
	for i in chips.get_child_count():
		(chips.get_child(i) as Node3D).visible = i < stage


## Marks the visual felled, so a season swap never shows its art, and reapplies the tree's seasonal visibility.
static func _set_felled(visual: Node3D, cls: String, felled: bool) -> void:
	if visual == null:
		return
	visual.set_meta(Seasonal.FELLED_META, felled)
	if cls == "TREE":
		Seasonal.apply_visibility(visual)


static func _stop_tween(node: Node3D) -> void:
	if node.has_meta("visual_tween"):
		var running: Variant = node.get_meta("visual_tween")
		if running is Tween and (running as Tween).is_valid():
			(running as Tween).kill()
		node.remove_meta("visual_tween")


## A tree sways at its crown away from the blow and settles; a rock jolts.
static func _shake(node: Node3D, pivot: Node3D, visual: Node3D, cls: String, away: Vector3) -> void:
	var push := Vector3(away.x, 0.0, away.z)
	if push.length_squared() < 0.0001:
		push = Vector3.FORWARD
	push = push.normalized()
	var tween := node.create_tween()
	if cls == "TREE":
		var axis := Vector3.UP.cross(push).normalized()
		var sway := func(angle: float) -> void:
			if is_instance_valid(pivot):
				pivot.basis = Basis(axis, deg_to_rad(angle))
		tween.tween_method(sway, 0.0, SHAKE_DEGREES, 0.06).set_ease(Tween.EASE_OUT)
		tween.tween_method(sway, SHAKE_DEGREES, -SHAKE_DEGREES * 0.55, 0.12).set_trans(Tween.TRANS_SINE)
		tween.tween_method(sway, -SHAKE_DEGREES * 0.55, SHAKE_DEGREES * 0.25, 0.10).set_trans(Tween.TRANS_SINE)
		tween.tween_method(sway, SHAKE_DEGREES * 0.25, 0.0, 0.10).set_trans(Tween.TRANS_SINE)
	elif visual != null:
		var kick := push * 0.07
		tween.tween_property(visual, "position", kick, 0.05)
		tween.tween_property(visual, "position", -kick * 0.5, 0.06)
		tween.tween_property(visual, "position", Vector3.ZERO, 0.08)
	node.set_meta("visual_tween", tween)


## The felled trunk falls away from the harvester, bounces once as it lands, lies a moment and sinks into the ground,
## leaving the stump. Only then is it marked felled for the seasons.
static func _topple(node: Node3D, pivot: Node3D, visual: Node3D, away: Vector3) -> void:
	var fall := Vector3(away.x, 0.0, away.z)
	if fall.length_squared() < 0.0001:
		fall = Vector3.FORWARD
	var axis := Vector3.UP.cross(fall.normalized()).normalized()
	pivot.visible = true
	var pivot_home := Vector3.UP * PINE_CUT_Y if node.has_meta("player_pine_v2") else Vector3.ZERO
	var tilt := func(angle: float) -> void:
		if is_instance_valid(pivot):
			pivot.basis = Basis(axis, deg_to_rad(angle))
	var settle := func() -> void:
		if is_instance_valid(pivot):
			pivot.visible = false
			pivot.basis = Basis.IDENTITY
			pivot.position = pivot_home
		if is_instance_valid(visual):
			_set_felled(visual, "TREE", true)
	var topple := node.create_tween()
	topple.tween_method(tilt, 0.0, FALL_DEGREES, FALL_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	topple.tween_method(tilt, FALL_DEGREES, FALL_DEGREES - 5.0, 0.12).set_ease(Tween.EASE_OUT)
	topple.tween_method(tilt, FALL_DEGREES - 5.0, FALL_DEGREES, 0.14).set_ease(Tween.EASE_IN)
	topple.tween_interval(LIE_SECONDS)
	topple.tween_property(pivot, "position", pivot_home + Vector3.DOWN * 0.7, SINK_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	topple.tween_callback(settle)
	node.set_meta("visual_tween", topple)


static func _grow_in(node: Node3D, pivot: Node3D) -> void:
	pivot.scale = Vector3.ONE * 0.25
	var grow := node.create_tween()
	grow.tween_property(pivot, "scale", Vector3.ONE, REGROW_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	node.set_meta("visual_tween", grow)


## A player tree wears the same seasonal art as the seeded trees. The worked mark stays on every variant, and a felled
## tree keeps its art hidden.
static func sync_season(node: Node3D, season: int) -> void:
	if not is_player_node(node) or str(node.get_meta("player_node_class", "")) != "TREE":
		return
	var visual := node.get_node_or_null("Pivot/Visual") as Node3D
	if visual != null:
		Seasonal.swap_resource(visual, season, "TREE")


## True while the node's solid body blocks movement.
static func blocks_movement(node: Node3D) -> bool:
	return SolidProps.body_blocks(SolidProps.body_of(node))
