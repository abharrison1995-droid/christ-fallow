extends Node3D
## Grounded landmarks and shrine presentation. Rules live in GameState's shrine controller.

const Placement = preload("res://scripts/core/world_placement.gd")
const World = preload("res://scripts/core/overhaul_world_layout.gd")
const ShrineFanfare = preload("res://scripts/systems/shrine_fanfare.gd")
const OverhaulMotion = preload("res://scripts/core/overhaul_ground_motion.gd")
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
## Cave mouth fit, in metres from the mouth's grounded centre. The mouth faces +Z.
const CAVE_BURY := 0.32
const CAVE_HEAD_ROOM := 2.3
const CAVE_LANE_HALF_WIDTH := 1.0
const CAVE_LANE_BACK := -1.3
const CAVE_THRESHOLD_BACK := -2.2
const CAVE_THRESHOLD_FRONT := 3.4
const CAVE_THRESHOLD_LIFT := 0.03
## The dark void behind the opening: a box that spans the whole gap between the shoulders and tucks up behind the
## lintel. It sits just behind the rock faces, so the rock hides its edges and nothing behind the mouth shows through.
const CAVE_VOID_WIDTH := 5.2
const CAVE_VOID_DEPTH := 0.5
const CAVE_VOID_Z := -2.3
## Raise the back face behind the fractured underside of the lintel, including the close standing sightline.
const CAVE_VOID_TUCK := 1.0
## Exterior landmarks, in metres from the mouth's grounded centre. Each entry is
## [model, centre, yaw in degrees, fitted size, kind]. A "rock" is fitted to its widest footprint, stands on the
## lowest ground under it, rises over uphill ground and blocks movement. Scree, turf and fallen wood can be walked
## through. A "tree" is fitted to its height and blocks at the trunk. Everything stays clear of the walking lane,
## the opening and the return spot.
const HOLLOW_JAW_SITE := "hollow_jaw_bone_cave"
const HOLLOW_JAW_LANDMARK := [
	["hollow_jaw_crag_crown", Vector2(0.3, -4.8), 0.0, 7.8, "rock"],
	["hollow_jaw_crag_shoulder", Vector2(-5.75, -1.1), 166.0, 4.4, "rock"],
	["hollow_jaw_crag_shoulder", Vector2(5.6, -0.6), 12.0, 4.0, "rock"],
	["hollow_jaw_boulder_cluster", Vector2(-4.3, 3.8), 28.0, 2.4, "rock"],
	["hollow_jaw_boulder_cluster", Vector2(4.8, 4.6), 206.0, 2.7, "rock"],
	["rock_canyon_sandstone_chips", Vector2(-3.1, 7.2), 40.0, 1.6, "scree"],
	["rock_canyon_sandstone_chips", Vector2(3.5, 8.4), 160.0, 1.4, "scree"],
	["rock_highlands_flint_scree", Vector2(-6.8, 1.9), 75.0, 1.8, "scree"],
	["rock_highlands_flint_scree", Vector2(7.0, 2.3), 250.0, 1.6, "scree"],
	["flora_highlands_wind_turf", Vector2(-3.9, 9.6), 0.0, 1.3, "turf"],
	["flora_highlands_wind_turf", Vector2(4.3, 10.8), 120.0, 1.2, "turf"],
	["flora_highlands_wind_turf", Vector2(-7.3, 6.1), 210.0, 1.4, "turf"],
	["flora_highlands_wind_turf", Vector2(7.5, 7.3), 300.0, 1.2, "turf"],
	["windbent_pine", Vector2(-8.7, -1.6), 20.0, 6.2, "tree"],
	["windbent_pine", Vector2(9.0, 2.6), 200.0, 5.4, "tree"],
]
const REGIONAL_CAVE_LANDMARKS := {
	"forest": [
		["hollow_jaw_crag_crown", Vector2(-0.75, -5.5), 351.0, 7.5, "rock"],
		["hollow_jaw_crag_shoulder", Vector2(-5.5, -0.8), 165.0, 3.9, "rock"],
		["hollow_jaw_crag_shoulder", Vector2(5.9, -1.1), 9.0, 4.6, "rock"],
		["hollow_jaw_boulder_cluster", Vector2(-4.5, 4.0), 50.0, 2.5, "rock"],
		["hollow_jaw_boulder_cluster", Vector2(4.6, 4.9), 236.0, 2.1, "rock"],
		["flora_forest_hollow_log", Vector2(-6.6, 6.4), 36.0, 3.5, "log"],
		["flora_forest_fern_cluster", Vector2(-3.0, 7.4), 31.0, 1.6, "turf"],
		["flora_forest_fern_cluster", Vector2(3.6, 7.1), 159.0, 1.7, "turf"],
		["flora_forest_fern_cluster", Vector2(6.8, 4.5), 100.0, 1.4, "turf"],
		["flora_forest_understory_yew", Vector2(-9.0, -1.1), 25.0, 5.3, "tree"],
		["flora_forest_understory_yew", Vector2(8.9, 3.2), 205.0, 4.3, "tree"],
	],
	"ridge": [
		["hollow_jaw_crag_crown", Vector2(-0.6, -5.1), 6.0, 8.1, "rock"],
		["hollow_jaw_crag_shoulder", Vector2(-5.8, -0.9), 171.0, 4.6, "rock"],
		["hollow_jaw_crag_shoulder", Vector2(5.4, -1.2), 7.0, 3.7, "rock"],
		["hollow_jaw_boulder_cluster", Vector2(-4.2, 3.7), 38.0, 2.4, "rock"],
		["hollow_jaw_boulder_cluster", Vector2(4.9, 5.0), 204.0, 2.7, "rock"],
		["rock_highlands_flint_scree", Vector2(-3.1, 6.9), 40.0, 1.9, "scree"],
		["rock_highlands_flint_scree", Vector2(3.2, 7.6), 168.0, 2.1, "scree"],
		["flora_highlands_wind_turf", Vector2(-3.8, 9.6), 25.0, 1.6, "turf"],
		["flora_highlands_wind_turf", Vector2(5.4, 8.2), 190.0, 1.7, "turf"],
		["windbent_pine", Vector2(-8.9, -1.6), 22.0, 6.0, "tree"],
		["windbent_pine", Vector2(8.8, 2.7), 202.0, 4.9, "tree"],
	],
	"peaks": [
		["hollow_jaw_crag_crown", Vector2(-0.4, -5.7), 5.0, 10.2, "rock"],
		["hollow_jaw_crag_shoulder", Vector2(-6.0, -1.1), 157.0, 4.9, "rock"],
		["hollow_jaw_crag_shoulder", Vector2(5.9, -0.7), 19.0, 4.3, "rock"],
		["hollow_jaw_boulder_cluster", Vector2(-4.5, 4.0), 0.0, 2.7, "rock"],
		["hollow_jaw_boulder_cluster", Vector2(4.8, 4.6), 180.0, 2.7, "rock"],
		["rock_peaks_frost_chert", Vector2(-3.6, 6.9), 57.0, 1.45, "scree"],
		["rock_peaks_frost_chert", Vector2(3.7, 7.1), 172.0, 1.2, "scree"],
		["flora_peaks_alpine_cushion", Vector2(-4.1, 8.4), 32.0, 1.45, "turf"],
		["flora_peaks_alpine_cushion", Vector2(4.0, 9.0), 190.0, 1.4, "turf"],
		["flora_peaks_alpine_cushion", Vector2(6.3, 6.9), 310.0, 1.2, "turf"],
		["windbent_pine", Vector2(9.0, 2.8), 204.0, 4.2, "tree"],
	],
}
## Keep the imported rock faces and seams, with the colours of the local stone and surface growth.
const CAVE_CRAG_MATERIALS := ["Sandstone shade", "Ochre seam", "Sandstone bright", "Rust fracture", "Bleached cap", "Grey fracture"]
const CAVE_CRAG_PALETTES := {
	"forest": [Color("585f54"), Color("4c5239"), Color("777367"), Color("474b43"), Color("657849"), Color("51584f")],
	"ridge": [Color("737c79"), Color("626e6c"), Color("8f9183"), Color("565f5d"), Color("a7a590"), Color("687271")],
	"peaks": [Color("57636c"), Color("3f4a56"), Color("7c898f"), Color("46535f"), Color("a7b2b7"), Color("60727d")],
}
const CAVE_LANDMARK_BURY := 0.35
## Squat boulders on steep ground can stretch farther than the crag to stay visible uphill.
const CAVE_LANDMARK_MAX_STRETCH := 2.3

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
	var kind: String = site["kind"]
	var region_id: String = site.get("region", "home")
	# Every cave uses the terrain-fitted mouth, including sites that had a flat prefab.
	var root: Node3D = null if kind == "cave" else MeshFactory.build_environment_mesh("landmark_" + id.replace("-", "_"))
	if root == null:
		root = Node3D.new()
		var big := 1.6 if site.get("signature") == true else 1.0
		match kind:
			"stones":
				_rock(root, Vector3(-2.3, 1.4, 0), Vector3(1.8, 2.9, 1.6) * big, STONE, true)
				_rock(root, Vector3(2.3, 1.2, 0.3), Vector3(1.7, 2.6, 1.8) * big, STONE, true)
				if site.get("signature") == true:
					_rock(root, Vector3(0, 3.2, 0.14), Vector3(4.9, 0.85, 1.7), STONE, true)
			"cave":
				var ground := cave_ground_sampler(layout, layout.at(site["at"]))
				build_cave_mouth(root, ground, region_id)
				var dressing := build_cave_landmark(ground, region_id)
				if id == HOLLOW_JAW_SITE:
					dressing.name = "HollowJawLandmark"
				root.add_child(dressing)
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
		if kind != "cave":
			_regional_skin(root, region_id)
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
	_visit_at(state, state.get_faction_leader(0), delta)
	if state.second_player_id() > 0:
		_visit_at(state, state.commander(2), delta)


func _visit_at(state: Node, leader: Node3D, delta: float) -> void:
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
		prompt.layers = 0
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
		var threat = state.shrines.infestation
		var sign := 0
		if threat.fronts.has(id):
			sign = 1 if threat.threatened(id) else -1
		var appearance := [tag, rank, sign]
		if root.get_meta("appearance", []) != appearance:
			root.set_meta("appearance", appearance)
			_shrine_sign(root, sign)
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
			prompt.text = "[%s] Approach %s" % [Preferences.keybind_text("interact"), "Bone Shrine" if Placement.EVENTS["bone_shrine"].has(state.shrines.sites[id]["event"]) else "Ritual Site"]
			prompt.show()
		else:
			prompt.hide()


## A broken red crown above a demon shrine gives way to a complete ring
## after liberation. Ordinary tier marks and their cooldowns stay independent.
func _shrine_sign(site: Node3D, sign_code: int) -> void:
	var previous := site.get_node_or_null("ShrineSign")
	if previous != null:
		site.remove_child(previous)
		previous.queue_free()
	if sign_code == 0:
		return
	# The embedded glTF light is photometric. Its raw energy clips the
	# altar and anyone standing near it in the campaign environment.
	for light: OmniLight3D in site.find_children("*", "OmniLight3D", true, false):
		if light.name == "ShrineLight" or light.light_energy > 100.0:
			light.light_energy = 1.4
			light.light_color = Color("ff623d") if sign_code > 0 else Color("8cdac1")
	var crown := Node3D.new()
	crown.name = "ShrineSign"
	crown.position.y = 3.6
	site.add_child(crown)
	var colour := Color("ed502d") if sign_code > 0 else Color("7bd8ae")
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.emission_enabled = true
	material.emission = colour
	material.emission_energy_multiplier = 1.6
	for i in 8:
		var piece := MeshInstance3D.new()
		var angle := TAU * i / 8.0
		var outward := Vector3(cos(angle), 0, sin(angle))
		if sign_code > 0:
			var horn := CylinderMesh.new()
			horn.radial_segments = 5
			horn.rings = 0
			horn.top_radius = 0.0
			horn.bottom_radius = 0.11
			horn.height = 0.9 if i % 2 == 0 else 0.53
			piece.mesh = horn
			piece.basis = Basis(Vector3.UP.cross(outward), 0.48)
		else:
			var bone := BoxMesh.new()
			bone.size = Vector3(0.12, 0.1, 0.49)
			piece.mesh = bone
			piece.rotation.y = -angle
		piece.position = outward * 0.56
		piece.material_override = material
		piece.visibility_range_end = 130.0
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		crown.add_child(piece)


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


## Local terrain height under an XZ offset from a cave mouth's grounded centre.
static func cave_ground_sampler(layout: RefCounted, origin: Vector3) -> Callable:
	return func(local: Vector2) -> float:
		return layout.at(Vector2(origin.x + local.x, origin.z + local.y)).y - origin.y


## Lowest and highest local ground across a footprint, sampled on a 5 x 5 grid.
static func cave_ground_span(ground: Callable, center: Vector2, half: Vector2) -> Vector2:
	var span := Vector2(INF, -INF)
	for ix in 5:
		for iz in 5:
			var height: float = ground.call(center + Vector2(lerpf(-half.x, half.x, ix / 4.0), lerpf(-half.y, half.y, iz / 4.0)))
			span = Vector2(minf(span.x, height), maxf(span.y, height))
	return span


## Blockout pieces for a cave mouth that faces +Z, fitted to the ground beneath each piece. Grounded rocks and the
## dark opening reach below the lowest ground under their footprint, the lintel keeps head room over the highest
## point of the walking lane, and the side rocks rise to carry the lintel on uphill sites.
static func cave_mouth_plan(ground: Callable) -> Array[Dictionary]:
	var lane := cave_ground_span(ground, Vector2(0.0, (CAVE_LANE_BACK + CAVE_THRESHOLD_FRONT) * 0.5),
		Vector2(CAVE_LANE_HALF_WIDTH, (CAVE_THRESHOLD_FRONT - CAVE_LANE_BACK) * 0.5))
	var lintel_bottom := maxf(2.075, lane.y + CAVE_HEAD_ROOM)
	var pieces: Array[Dictionary] = []
	for side in [-1.0, 1.0]:
		pieces.append(_grounded_piece(ground, "CaveShoulder" + ("L" if side < 0.0 else "R"), Vector3(side * 2.6, 1.55, -0.24),
			Vector3(3.65, 3.5, 4.1), lintel_bottom + 0.6, STONE.darkened(0.24), true))
		pieces.append(_grounded_piece(ground, "CaveBone" + ("L" if side < 0.0 else "R"), Vector3(side * 2.0, 0.38, 2.02),
			Vector3(1.0, 0.78, 0.9), 0.0, BONE, false))
	pieces.append({"name": "CaveLintel", "pos": Vector3(0.0, lintel_bottom + 0.925, -0.28), "size": Vector3(5.3, 1.85, 3.8),
		"color": STONE.darkened(0.24), "solid": true})
	var opening := _grounded_piece(ground, "CaveOpening", Vector3(0.0, 1.3, -2.0), Vector3(4.0, 3.2, 0.95),
		lintel_bottom + 0.45, Color("342c2a"), true)
	# The visible void is wider than the opening's collider, so it is buried below the ground across its own width.
	var void_bottom := cave_ground_span(ground, Vector2(0.0, CAVE_VOID_Z), Vector2(CAVE_VOID_WIDTH, CAVE_VOID_DEPTH) * 0.5).x - CAVE_BURY
	var void_top := lintel_bottom + CAVE_VOID_TUCK
	var opening_pos: Vector3 = opening["pos"]
	opening["void_size"] = Vector3(CAVE_VOID_WIDTH, void_top - void_bottom, CAVE_VOID_DEPTH)
	opening["void_offset"] = Vector3(0.0, (void_top + void_bottom) * 0.5 - opening_pos.y, CAVE_VOID_Z - opening_pos.z)
	pieces.append(opening)
	return pieces


static func _grounded_piece(ground: Callable, label: String, at: Vector3, size: Vector3, min_top: float, color: Color, solid: bool) -> Dictionary:
	var span := cave_ground_span(ground, Vector2(at.x, at.z), Vector2(size.x, size.z) * 0.5)
	var bottom := span.x - CAVE_BURY
	# Keep the authored top, stand at least nine tenths of the authored height above the uphill edge, and meet min_top.
	var top := maxf(maxf(at.y + size.y * 0.5, span.y + size.y * 0.9), min_top)
	return {"name": label, "pos": Vector3(at.x, (top + bottom) * 0.5, at.z), "size": Vector3(size.x, top - bottom, size.z),
		"color": color, "solid": solid, "grounded": true}


func build_cave_mouth(root: Node3D, ground: Callable, region_id: String = "") -> void:
	var occluders: Array[MeshInstance3D] = []
	for piece: Dictionary in cave_mouth_plan(ground):
		var rock := _rock(root, piece["pos"], piece["size"], piece["color"])
		rock.name = piece["name"]
		if piece.get("grounded", false):
			rock.set_meta("cave_grounded", true)
		if piece["solid"]:
			# Full-height colliders: the base sits under the ground and never floats beside the walking lane.
			var body := StaticBody3D.new()
			body.name = "Collision"
			rock.add_child(body)
			var size: Vector3 = piece["size"]
			_add_collider(body, Vector3(size.x * 0.72, size.y, size.z * 0.77), Vector3.ZERO)
		if piece.has("void_size"):
			# The opening's collider is unchanged; only its visible face becomes the full-width void.
			var void_box := BoxMesh.new()
			void_box.size = piece["void_size"]
			rock.mesh = null
			MeshFactory.add_mesh(rock, void_box, piece["void_offset"], MeshFactory.make_mat(piece["color"], 0.94)).name = "Void"
		if piece["solid"]:
			occluders.append(rock)
	if not region_id.is_empty():
		_regional_skin(root, region_id)
	for rock: MeshInstance3D in occluders:
		_add_camera_occluder(rock, rock)
	root.add_child(_cave_threshold(ground))


## Fit the approved crag and approach composition to the ground around this mouth.
func build_cave_landmark(ground: Callable, region_id: String) -> Node3D:
	var landmark := Node3D.new()
	landmark.name = "CaveLandmark"
	var plan: Array = REGIONAL_CAVE_LANDMARKS.get(region_id, HOLLOW_JAW_LANDMARK)
	var palette: Array = CAVE_CRAG_PALETTES.get(region_id, [])
	var stone_materials := {}
	for entry: Array in plan:
		var model := MeshFactory.build_environment_mesh(entry[0])
		if model == null:
			continue
		for body in model.find_children("*", "CollisionObject3D", true, false):
			body.get_parent().remove_child(body)
			body.free()
		var box := _model_bounds(model)
		if box.size.x <= 0.0 or box.size.y <= 0.0:
			model.free()
			continue
		var kind: String = entry[4]
		var center: Vector2 = entry[1]
		var yaw := deg_to_rad(float(entry[2]))
		var fit := float(entry[3]) / (box.size.y if kind == "tree" else maxf(box.size.x, box.size.z))
		# The footprint's half extents in mouth space after the yaw.
		var half := Vector2(absf(cos(yaw)) * box.size.x + absf(sin(yaw)) * box.size.z,
			absf(sin(yaw)) * box.size.x + absf(cos(yaw)) * box.size.z) * fit * 0.5
		var span := cave_ground_span(ground, center, Vector2(0.5, 0.5) if kind == "tree" else half)
		var height := box.size.y * fit
		var base := span.x - (CAVE_LANDMARK_BURY if kind == "rock" else 0.25 if kind == "tree" else 0.06)
		var stretch := 1.0
		if kind == "rock":
			# The uphill side keeps nine tenths of the authored height showing.
			stretch = clampf((span.y + height * 0.9 - base) / height, 1.0, CAVE_LANDMARK_MAX_STRETCH)
			if not palette.is_empty():
				_apply_cave_rock_palette(model, palette, stone_materials)
		var piece := Node3D.new()
		piece.name = "%s_%d" % [entry[0], landmark.get_child_count()]
		piece.position = Vector3(center.x, base, center.y)
		piece.rotation.y = yaw
		model.scale = Vector3(fit, fit * stretch, fit)
		# Rocks and dressing are centred on their footprint; trees keep their own trunk origin.
		var pivot := box.get_center() if kind != "tree" else Vector3.ZERO
		model.position = Vector3(-pivot.x * fit, -box.position.y * fit * stretch, -pivot.z * fit)
		model.name = "Model"
		piece.add_child(model)
		var top := base + height * stretch
		piece.set_meta("landmark_kind", kind)
		piece.set_meta("footprint", half)
		piece.set_meta("base_y", base)
		piece.set_meta("top_y", top)
		if kind == "rock" or kind == "tree":
			var body := StaticBody3D.new()
			body.name = "Collision"
			piece.add_child(body)
			if kind == "rock":
				_add_collider(body, Vector3(box.size.x * fit * 0.8, top - base, box.size.z * fit * 0.8), Vector3.UP * (top - base) * 0.5)
			else:
				_add_collider(body, Vector3(0.62, 3.0, 0.62), Vector3.UP * 1.5)
			piece.set_meta("collider", true)
			if kind == "rock":
				_add_camera_occluder(piece, model)
		if kind == "scree" or kind == "turf":
			for mesh in model.find_children("*", "MeshInstance3D", true, false):
				(mesh as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		landmark.add_child(piece)
	return landmark


func _apply_cave_rock_palette(model: Node3D, palette: Array, stone_materials: Dictionary) -> void:
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for slot in mesh.mesh.get_surface_count():
			var material := mesh.mesh.surface_get_material(slot)
			# Blender adds a numeric suffix when the generator exports another piece in the same scene.
			var material_name := material.resource_name.get_slice(".", 0) if material != null else ""
			var tone := CAVE_CRAG_MATERIALS.find(material_name)
			if tone < 0:
				continue
			var local_stone: StandardMaterial3D = stone_materials.get(tone)
			if local_stone == null:
				local_stone = mesh.get_active_material(slot).duplicate() as StandardMaterial3D
				local_stone.albedo_color = palette[tone]
				stone_materials[tone] = local_stone
			mesh.set_surface_override_material(slot, local_stone)


## A worn floor across the mouth that follows the terrain a few centimetres above it and runs under the opening.
func _cave_threshold(ground: Callable) -> MeshInstance3D:
	var columns := 7
	var rows := 12
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points: Array[Vector3] = []
	var colors: Array[Color] = []
	for row in rows:
		var v := row / float(rows - 1)
		var z := lerpf(CAVE_THRESHOLD_BACK, CAVE_THRESHOLD_FRONT, v)
		for column in columns:
			var u := column / float(columns - 1)
			# The apron narrows toward the approach so it reads as a trodden path rather than a slab.
			var x := lerpf(-1.0, 1.0, u) * lerpf(CAVE_LANE_HALF_WIDTH + 0.25, CAVE_LANE_HALF_WIDTH - 0.35, v)
			points.append(Vector3(x, float(ground.call(Vector2(x, z))) + CAVE_THRESHOLD_LIFT, z))
			colors.append(Color("2b221d").lerp(Color("7a6553"), smoothstep(0.0, 0.85, v)))
	for row in rows - 1:
		for column in columns - 1:
			var a := row * columns + column
			for index: int in [a, a + 1, a + columns, a + 1, a + columns + 1, a + columns]:
				surface.set_color(colors[index])
				surface.set_uv(Vector2(points[index].x, points[index].z) * 0.5)
				surface.add_vertex(points[index])
	surface.generate_normals()
	var material := MeshFactory.make_mat(Color.WHITE, 1.0)
	material.vertex_color_use_as_albedo = true
	var apron := MeshInstance3D.new()
	apron.name = "CaveThreshold"
	apron.mesh = surface.commit()
	apron.material_override = material
	apron.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return apron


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


## Camera-only body fitted to the visible mesh: convex hulls on the occluder layer, mask 0, so walking is unchanged.
func _add_camera_occluder(frame: Node3D, source: Node3D) -> void:
	var body := StaticBody3D.new()
	body.name = "CameraOccluder"
	body.collision_layer = OverhaulMotion.CAMERA_OCCLUDER_LAYER
	body.collision_mask = 0
	var meshes: Array = source.find_children("*", "MeshInstance3D", true, false)
	if source is MeshInstance3D:
		meshes.append(source)
	for node: Node in meshes:
		var mesh := node as MeshInstance3D
		if mesh.mesh == null:
			continue
		var local := Transform3D.IDENTITY
		var walk: Node = mesh
		while walk != frame and walk is Node3D:
			local = (walk as Node3D).transform * local
			walk = walk.get_parent()
		var hull: ConvexPolygonShape3D = mesh.mesh.create_convex_shape(true, false)
		if hull == null:
			continue
		var points := PackedVector3Array()
		for point: Vector3 in hull.points:
			points.append(local * point)
		hull.points = points
		var collider := CollisionShape3D.new()
		collider.shape = hull
		body.add_child(collider)
	if body.get_child_count() == 0:
		body.free()
		return
	frame.add_child(body)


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
