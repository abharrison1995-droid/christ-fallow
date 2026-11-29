extends Node3D
## Grounded landmarks and shrine presentation. Rules live in GameState's shrine controller.

const Placement = preload("res://scripts/core/world_placement.gd")
const World = preload("res://scripts/core/overhaul_world_layout.gd")
const ShrineFanfare = preload("res://scripts/systems/shrine_fanfare.gd")
const STONE := Color("928273")
const OCHRE := Color("a65d39")
const BONE := Color("c8bc90")
const WOOD := Color("675343")
const SHRINE_STATES := ["Armed", "Dormant", "Spent"]
const SHRINE_MODELS := {
	"bone_shrine": ["cairn", "rib_arch", "skull_pole"],
	"ritual_site": ["ring", "hearth_monolith", "timber_gate"],
}
const TAR_RADIUS := 8.0
## Region -> [rock model, tree model] for landmark and roadside blockouts without their own GLB.
const REGIONAL_SKIN := {
	"home": ["rock_outcrop_temperate_valley", "flora_valley_oak"],
	"forest": ["rock_forest_split_boulder", "flora_forest_canopy_giant"],
	"shore": ["moss_limestone", "flora_valley_forked_alder"],
	"ridge": ["moss_limestone", "windbent_pine"],
	"badlands": ["rock_badlands_broken_basalt", "flora_valley_forked_alder"],
	"canyon": ["rock_canyon_layered_ochre", "windbent_pine"],
	"peaks": ["rock_peaks_frost_chert", "windbent_pine"],
	"marsh": ["moss_limestone", "flora_valley_forked_alder"],
}
const KEEP_TONES := [Color("83b8ba"), Color("df6c2b"), Color("342c2a")]

var landmarks: Dictionary = {}
var road_features: Dictionary = {}
var shrine_models: Dictionary = {}
var _effects: Array[Dictionary] = []
var _tar_pools: Array[Vector3] = []
var _shrines: Node3D
var fanfare: Node3D


func build_landmarks(layout: RefCounted) -> void:
	for site: Dictionary in layout.source.landmarks:
		# The interactive cache and cave spawning use their existing world entry points.
		if site["kind"] in ["cache", "cave"]:
			continue
		var root := _landmark(site, layout, site.get("effect", ""))
		landmarks[site["id"]] = root
		var kind: String = site["kind"]
		if kind in ["spring", "vista"] or site.get("effect") == "tar":
			var fallback := root.get_node_or_null("Interact") as Node3D
			var effect_at := fallback.global_position if fallback != null else root.global_position
			_effects.append({"site": site, "point": effect_at})
			if site.get("effect") == "tar":
				_tar_pools.append(effect_at)
	for site: Dictionary in layout.source.points_of_interest:
		var road: Dictionary = layout.source.item_by_id(layout.source.routes, site["route"])
		var along := World.point_at_distance(road["line"], float(site["meters"]) + 4.0) \
			- World.point_at_distance(road["line"], float(site["meters"]) - 4.0)
		var offset := along.orthogonal().normalized() * 6.0
		var road_site := site.duplicate()
		road_site["at"] = (site["at"] as Vector2) + offset
		if not layout.source.barrier_at(road_site["at"]).is_empty():
			road_site["at"] = (site["at"] as Vector2) - offset
		road_features[site["id"]] = _landmark(road_site, layout)


func spawn_cave(site: Dictionary, layout: RefCounted, container: Node3D) -> void:
	var cave := _landmark(site, layout, "", container)
	cave.set_meta("node_type", "CAVEMAN_CAVE")


func _landmark(site: Dictionary, layout: RefCounted, effect: String = "", container: Node3D = null) -> Node3D:
	var id: String = site["id"]
	var root := MeshFactory.build_environment_mesh("landmark_" + id.replace("-", "_"))
	if root == null:
		root = Node3D.new()
		var kind: String = site["kind"]
		var big := 1.6 if site.get("signature") == true else 1.0
		match kind:
			"stones":
				_rock(root, Vector3(-2.3, 1.4, 0), Vector3(1.8, 2.9, 1.6) * big, STONE, true)
				_rock(root, Vector3(2.3, 1.2, 0.3), Vector3(1.7, 2.6, 1.8) * big, STONE, true)
				if site.get("signature") == true:
					_rock(root, Vector3(0, 3.2, 0.14), Vector3(4.9, 0.85, 1.7), STONE, true)
			"cave":
				for side in [-1.0, 1.0]:
					_rock(root, Vector3(side * 2.6, 1.55, -0.24), Vector3(3.65, 3.5, 4.1), STONE.darkened(0.24), true)
					_rock(root, Vector3(side * 2.0, 0.38, 2.02), Vector3(1.0, 0.78, 0.9), BONE)
				_rock(root, Vector3(0, 3.0, -0.28), Vector3(5.3, 1.85, 3.8), STONE.darkened(0.24), true)
				_rock(root, Vector3(0, 1.3, -2.0), Vector3(4.0, 3.2, 0.95), Color("342c2a"), true)
			"vista":
				_rock(root, Vector3(0, 0.45, 0), Vector3(1.7, 1.0, 1.4), STONE)
				_rock(root, Vector3(0.16, 1.03, 0), Vector3(1.26, 0.5, 1.04), OCHRE)
				_rock(root, Vector3(-0.03, 1.45, 0.1), Vector3(0.72, 0.46, 0.66), BONE)
			"tree":
				_rock(root, Vector3(0, 2.2 * big, 0), Vector3(1.65, 5.0, 1.75) * big, WOOD, true)
				var branch := _rock(root, Vector3(1.12, 3.8 * big, 0), Vector3(0.8, 3.4, 0.85) * big, WOOD)
				branch.rotation.z = -0.65
				_rock(root, Vector3(-1.65, 0.58, 0.65), Vector3(2.25, 1.25, 1.4), STONE)
			"bones":
				if effect == "tar":
					_disc(root, 7.5, Color("241a1d"), 0.045)
				for i in range(4):
					for side in [-1.0, 1.0]:
						var rib := _rock(root, Vector3(1.4 * side, 1.35, i * 1.05 - 1.6),
							Vector3(0.25, 3.1, 0.3), BONE, true)
						rib.rotation.z = 0.44 * side
			"spring":
				_disc(root, 5.5, Color("529999"), 0.075)
				for i in range(7):
					var ring := Vector2.from_angle(i * TAU / 8.0) * 5.35
					_rock(root, Vector3(ring.x, 0.55, ring.y), Vector3(2.25, 1.3, 1.8), STONE)
			"falls":
				_rock(root, Vector3(0, 2.1, -1.15), Vector3(6.4, 5.5, 2.8), STONE, true)
				_rock(root, Vector3(0, 2.1, 0.14), Vector3(2.6, 4.3, 0.32), Color("83b8ba"))
				_disc(root, 3.5, Color("639a9d"), 0.085)
			"cliff", "mountain", "volcano":
				var tone := OCHRE if kind != "mountain" else STONE
				for i in range(3):
					_rock(root, Vector3(i * 2.45 - 2.45, (1.6 + i * 0.8) * big, 0.0),
						Vector3(3.5, 3.9 + i * 1.7, 3.0) * big, tone.darkened(i * 0.11), true)
				if kind == "volcano":
					_rock(root, Vector3(1.5, 4.3, 2.25), Vector3(0.64, 6.5, 0.4), Color("df6c2b")).rotation.z = -0.4
			"lake":
				for i in range(3):
					_rock(root, Vector3(i * 2.4 - 2.4, 0.5, 0), Vector3(1.55, 1.25, 1.3), STONE)
			"apex":
				_rock(root, Vector3(0, 0.75, 0), Vector3(2.1, 1.6, 2.0), OCHRE)
				_rock(root, Vector3(0.5, 0.34, 1.6), Vector3(2.2, 0.75, 0.61), BONE)
			"resource":
				for i in range(3):
					_rock(root, Vector3(i * 2.2 - 2.2, 0.5 + i * 0.18, 0),
						Vector3(2.0, 1.4 + i * 0.25, 1.5), OCHRE.lerp(STONE, float(i) * 0.4))
		_regional_skin(root, site.get("region", "home"))
	root.name = id
	root.position = layout.at(site["at"])
	root.set_meta("site_id", id)
	_limit_visibility(root)
	if container != null:
		container.add_child(root)
	else:
		add_child(root)
	return root


func visit_landmarks(state: Node, delta: float) -> void:
	var leader: Node3D = state.get_faction_leader(0)
	if not is_instance_valid(leader) or leader.is_dead or leader.is_wounded or leader.is_arena_combatant:
		return
	var pos := leader.global_position
	for entry in _effects:
		var center: Vector3 = entry["point"]
		var distance := pos.distance_squared_to(center)
		var site: Dictionary = entry["site"]
		if site["kind"] == "vista" and distance <= 24.0 ** 2:
			if state.map_exploration.enabled and state.map_exploration.reveal_area(center, 240.0):
				state.push_log("Surveyed the country around %s." % site["name"], "info")
		elif site["kind"] == "spring" and distance <= 7.0 ** 2 and leader.hp < leader.max_hp:
			leader.heal(6.0 * delta)
		elif site.get("effect") == "tar" and distance <= TAR_RADIUS ** 2:
			leader.take_damage(2.5 * delta, null, -1)


func movement_multiplier(pos: Vector3) -> float:
	for pool in _tar_pools:
		if pos.distance_squared_to(pool) <= TAR_RADIUS ** 2:
			return 0.52
	return 1.0


func build_shrines(state: Node) -> void:
	shrine_models.clear()
	if is_instance_valid(_shrines):
		remove_child(_shrines)
		_shrines.queue_free()
	_shrines = Node3D.new()
	_shrines.name = "Shrines"
	add_child(_shrines)
	var layout = state.valley_layout
	for id: String in state.shrines.sites:
		var site: Dictionary = layout.source.item_by_id(layout.source.shrine_candidates, id)
		var variants: Array = SHRINE_MODELS[site["kind"]]
		var variant := int(id.hash() % variants.size())
		var root := MeshFactory.build_environment_mesh(site["kind"] + "_" + variants[variant])
		if not _has_shrine_contract(root):
			if root != null:
				root.free()
			root = _shrine_blockout(site["kind"], variant)
		root.name = id
		root.position = layout.at(site["at"])
		_limit_visibility(root)
		var prompt := Label3D.new()
		prompt.name = "Prompt"
		prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		prompt.pixel_size = 0.009
		prompt.font_size = 30
		prompt.outline_size = 7
		prompt.position.y = 2.5
		prompt.hide()
		root.get_node("Interact").add_child(prompt)
		_shrines.add_child(root)
		shrine_models[id] = root
	update_shrines(state, null)


func _has_shrine_contract(root: Node3D) -> bool:
	if root == null or not root.has_node("Interact") or not root.has_node("FX_Activate"):
		return false
	for key in SHRINE_STATES:
		if not root.get_node_or_null("State_" + key) is Node3D:
			return false
	for i in range(1, 4):
		if not root.get_node_or_null("State_Armed/TierMark_%d" % i) is Node3D:
			return false
	return true


func _shrine_blockout(kind: String, variant: int) -> Node3D:
	var root := Node3D.new()
	var bone := kind == "bone_shrine"
	for key in SHRINE_STATES:
		var group := Node3D.new()
		group.name = "State_" + key
		root.add_child(group)
		var tone := BONE if bone else OCHRE
		if key == "Dormant":
			tone = STONE.darkened(0.27)
		elif key == "Spent":
			tone = STONE.darkened(0.45)
		for side in [-1.0, 1.0]:
			var height := 2.25 + 0.35 * variant
			var pillar := _rock(group, Vector3(side * 1.9, height * 0.5, 0),
				Vector3(0.85, height, 0.92), tone)
			pillar.rotation.z = side * 0.18
		_rock(group, Vector3(0, 0.3, 0.7), Vector3(2.1, 0.64, 1.55), STONE)
		if key == "Armed":
			for i in range(1, 4):
				var mark := _rock(group, Vector3((i - 2) * 0.47, 0.64, 0.75),
					Vector3(0.25, 0.45, 0.26), Color("e6ae53"))
				mark.name = "TierMark_%d" % i
	var interact := Marker3D.new()
	interact.name = "Interact"
	interact.position.z = 1.95
	root.add_child(interact)
	var fx := Marker3D.new()
	fx.name = "FX_Activate"
	fx.position.y = 1.1
	root.add_child(fx)
	for side in [-1.0, 1.0]:
		var collider := StaticBody3D.new()
		collider.name = "Collider_1" if side < 0.0 else "Collider_2"
		root.add_child(collider)
		collider.position.x = side * 1.9
		_add_collider(collider, Vector3(0.75, 2.2, 0.8), Vector3(0, 1.1, 0))
	return root


func update_shrines(state: Node, leader: Node3D) -> void:
	var nearest: String = state.shrines.nearby_armed(state, leader) if is_instance_valid(leader) else ""
	for id: String in shrine_models:
		var root: Node3D = shrine_models[id]
		var tag: String = state.shrines.status(id, state)
		var rank := mini(3, int(state.shrines.sites[id]["clears"]) + 1)
		var appearance := [tag, rank]
		if root.get_meta("appearance", []) != appearance:
			root.set_meta("appearance", appearance)
			for key in SHRINE_STATES:
				root.get_node("State_" + key).visible = key.to_lower() == tag
			for i in range(1, 4):
				root.get_node("State_Armed/TierMark_%d" % i).visible = i <= rank
		var prompt := root.get_node("Interact/Prompt") as Label3D
		var active: Dictionary = state.shrines.active
		if active.get("id") == id:
			var terms: Dictionary = active["terms"]
			prompt.text = terms["title"]
			if terms["event"] == "hold_the_ritual":
				prompt.text += " · %ds" % ceili(float(active["remaining"]))
			elif terms["event"] == "raid_waves":
				prompt.text += " · Wave %d" % int(active["wave"])
			prompt.show()
		elif id == nearest:
			prompt.text = "[E] Approach " + ("Bone Shrine" if Placement.EVENTS["bone_shrine"].has(state.shrines.sites[id]["event"]) else "Ritual Site")
			prompt.show()
		else:
			prompt.hide()


func interact_position(id: String) -> Vector3:
	var root: Node3D = shrine_models.get(id)
	if root == null:
		return Vector3.INF
	return root.get_node("Interact").global_position


func flash_shrine(id: String) -> void:
	var activation: Node3D = shrine_models[id].get_node("FX_Activate")
	var light := OmniLight3D.new()
	light.light_color = Color("ffc06d")
	light.light_energy = 2.25
	light.omni_range = 10.0
	activation.add_child(light)
	var tween := light.create_tween()
	tween.tween_property(light, "light_energy", 0.0, 0.6 if Preferences.get_value("reduced_motion") != true else 0.25)
	tween.tween_callback(func():
		if is_instance_valid(light) and light.get_parent() != null:
			light.get_parent().remove_child(light)
			light.queue_free())


## Plays the activation ("activate") or win ("victory") fanfare at a shrine.
func shrine_fanfare(id: String, kind: String, region_id: String) -> Dictionary:
	if not is_instance_valid(fanfare):
		fanfare = ShrineFanfare.new()
		fanfare.name = "ShrineFanfare"
		add_child(fanfare)
	var at: Vector3 = shrine_models[id].global_position if shrine_models.has(id) else Vector3.ZERO
	return fanfare.play(kind, id, at, region_id)


func _rock(parent: Node3D, pos: Vector3, size: Vector3, color: Color, solid: bool = false) -> MeshInstance3D:
	var rock := PrismMesh.new()
	rock.size = size
	rock.left_to_right = 0.65
	var mesh := MeshFactory.add_mesh(parent, rock, pos, MeshFactory.make_mat(color, 0.94))
	mesh.set_meta("tone", color)
	if solid:
		var body := StaticBody3D.new()
		mesh.add_child(body)
		_add_collider(body, size * Vector3(0.72, 0.90, 0.77), Vector3.ZERO)
	return mesh


## Replaces stone, ochre and wood blockout prisms with the region's own rock or tree model fitted to each prism.
## Colliders stay on the original prisms, so collision, navigation and site positions are unchanged. Bone,
## water, lava and cave-mouth prisms keep their readable colours.
func _regional_skin(root: Node3D, region_id: String) -> void:
	var skin: Array = REGIONAL_SKIN.get(region_id, REGIONAL_SKIN["home"])
	for child in root.get_children():
		var prism := child as MeshInstance3D
		if prism == null or not prism.mesh is PrismMesh or not prism.has_meta("tone"):
			continue
		var tone: Color = prism.get_meta("tone")
		if tone.is_equal_approx(BONE) or tone in KEEP_TONES:
			continue
		var wood := tone.is_equal_approx(WOOD)
		if wood and prism.rotation != Vector3.ZERO:
			prism.mesh = null
			continue
		var model := MeshFactory.build_environment_mesh(skin[1] if wood else skin[0])
		if model == null:
			continue
		for body in model.find_children("*", "CollisionObject3D", true, false):
			body.get_parent().remove_child(body)
			body.free()
		var box := _model_bounds(model)
		if box.size.x <= 0.0 or box.size.y <= 0.0:
			model.free()
			continue
		var size: Vector3 = (prism.mesh as PrismMesh).size
		var fit := size / box.size
		if wood:
			# Trees keep their proportions and stand a little taller than the trunk blockout.
			fit = Vector3.ONE * size.y * 1.45 / box.size.y
		else:
			var mean := pow(fit.x * fit.y * fit.z, 1.0 / 3.0)
			fit = fit.clamp(Vector3.ONE * mean * 0.45, Vector3.ONE * mean * 2.2)
		model.scale = fit
		model.position = Vector3(-box.get_center().x * fit.x, -size.y * 0.5 - box.position.y * fit.y + 0.05,
			-box.get_center().z * fit.z)
		model.name = "RegionalSkin"
		prism.mesh = null
		prism.add_child(model)


func _model_bounds(model: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for child in model.find_children("*", "MeshInstance3D", true, false) + ([model] if model is MeshInstance3D else []):
		var mesh := child as MeshInstance3D
		if mesh.mesh == null:
			continue
		# Bounds in the model root's own space.
		var local := Transform3D.IDENTITY
		var node: Node = mesh
		while node != model and node is Node3D:
			local = (node as Node3D).transform * local
			node = node.get_parent()
		var part := local * mesh.mesh.get_aabb()
		box = part if first else box.merge(part)
		first = false
	return box


func _disc(parent: Node3D, radius: float, color: Color, height: float) -> void:
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 0.07
	disc.radial_segments = 18
	MeshFactory.add_mesh(parent, disc, Vector3.UP * height, MeshFactory.make_mat(color, 0.64))


func _add_collider(body: StaticBody3D, size: Vector3, pos: Vector3) -> void:
	body.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = pos
	body.add_child(collider)


func _limit_visibility(root: Node3D) -> void:
	for child in root.find_children("*", "MeshInstance3D", true, false):
		(child as MeshInstance3D).visibility_range_end = 520.0
