extends SceneTree
## Run with a Forward+ display after importing the project.

const CragBornTrial = preload("res://scripts/entities/crag_born_trial.gd")
const WorldMeshBuilder = preload("res://scripts/core/world_mesh_builder.gd")
const SkinnedTribesmanTrial = preload("res://scripts/entities/skinned_tribesman_trial.gd")
const BUILDING_SCRIPT := "res://scripts/entities/building_entity.gd"
const CHARACTER_PATH := SkinnedTribesmanTrial.MODEL_PATH
const BONES := [
	"Hips", "Spine", "Chest", "Neck", "Head",
	"UpperArm.L", "LowerArm.L", "Hand.L", "UpperArm.R", "LowerArm.R", "Hand.R",
	"UpperLeg.L", "LowerLeg.L", "Foot.L", "UpperLeg.R", "LowerLeg.R", "Foot.R",
]

var _errors := 0
var _checks := 0
var _completed_renders := 0
var _out_dir := ""
var _require_gameplay_rig := false
var _stage: Node3D
var _camera: Camera3D


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var renderer: String = ProjectSettings.get_setting("rendering/renderer/rendering_method", "forward_plus")
	if DisplayServer.get_name() == "headless" or renderer != "forward_plus" or RenderingServer.get_rendering_device() == null:
		printerr("Asset verification requires a Forward+ display.")
		quit(1)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			_out_dir = arg.trim_prefix("--out-dir=")
		elif arg == "--require-gameplay-rig":
			_require_gameplay_rig = true
	if not _out_dir.is_empty() and DirAccess.make_dir_recursive_absolute(_out_dir) != OK:
		printerr("Could not create asset render directory: %s" % _out_dir)
		quit(1)
		return

	_setup_stage()
	await _verify_building("SLEEPING_HUT", 5.4)
	await _verify_building("PALISADE_WALL", 4.6)
	await _verify_building("ARENA_PIT", 13.0)
	await _verify_building("WEAPON_BENCH", 4.6)
	_verify_blueprint()
	await _verify_character()
	_verify_curated_assets()
	_verify_phase_six_assets()
	_verify_shrine_assets()
	_verify_expedition_wildlife()
	_check(_completed_renders == 5, "All five asset views must reach the renderer")
	if _errors == 0:
		print("ASSET VERIFICATION PASSED (%d checks, %s rig contract)" % [_checks, "gameplay" if _require_gameplay_rig else "prototype"])
		quit(0)
	else:
		printerr("Asset verification failed (%d errors)." % _errors)
		quit(1)


func _verify_curated_assets() -> void:
	var generations: Script = load("res://scripts/core/generations_system.gd")
	for outfit: String in generations.CURATED_OUTFITS:
		for variant: String in ["man", "woman", "child"]:
			var gender := GameData.Gender.FEMALE if variant == "woman" else GameData.Gender.MALE
			var path := CragBornTrial.curated_body_path(outfit, gender, variant == "child")
			if not _check(not path.is_empty(), "The active outfit loader resolves %s %s" % [outfit, variant]):
				continue
			var model := _load_scene(path)
			if model != null:
				var skeleton := model.find_child("Skeleton3D", true, false) as Skeleton3D
				_check(skeleton != null and skeleton.get_bone_count() == BONES.size() and not _meshes(model).is_empty(),
					outfit + " " + variant + " has the shared skinned body")
				model.free()
	var props: Array = CragBornTrial.LINEAGE_KEYS.values()
	for i in range(props.size()):
		props[i] += "_fringe"
	props.append_array(["elder_staff", "elder_portrait_frame", "elder_rank_medallion", "child_hide_ball", "child_rag_doll"])
	for prop: String in props:
		var model := _load_scene("%s/curated/%s.glb" % [CragBornTrial.GEAR, prop])
		if model != null:
			_check(not _meshes(model).is_empty(), prop + " has rigid geometry")
			model.free()
	# Job 15b hand-authors its short mobility clips as .tres; the rest are imported .res.
	var authored := [&"Roll", &"Jump", &"DoubleJump", &"AirAttack"]
	for id: StringName in SkinnedTribesmanTrial.VILLAGE_CLIPS.values():
		var is_authored := id in authored
		var anim := load("res://assets/models/characters/moves/village/%s.%s"
			% [id, "tres" if is_authored else "res"]) as Animation
		_check(anim != null and anim.length > (0.3 if is_authored else 0.5) and anim.get_track_count() > 14
			and str(anim.track_get_path(0)).begins_with("TribesmanArmature/Skeleton3D:"),
			str(id) + (" carries the authored armature motion" if is_authored
				else " individually imports the approved armature motion"))


func _verify_phase_six_assets() -> void:
	var groups := {"environment/seasonal": 24, "environment/settlement": 31,
		"gear/mounts": 4, "gear/seasonal": 11, "wildlife/winter": 2}
	for group: String in groups:
		var directory := "res://assets/models/" + group
		var count := 0
		for file: String in DirAccess.get_files_at(directory):
			if file.get_extension() != "glb":
				continue
			count += 1
			var art := _load_scene(directory.path_join(file))
			if art == null:
				continue
			_check(not _meshes(art).is_empty() and art.find_children("*", "CollisionObject3D", true, false).is_empty(),
				file + " imports geometry without gameplay collision")
			art.free()
		_check(count == int(groups[group]), "Approved Phase 6 models only in " + group)


func _verify_shrine_assets() -> void:
	const PATH := "res://assets/models/cave/"
	# The Hollow Jaw exterior landmark: fitted and given collision by WorldSites, never by the model.
	for file: String in ["hollow_jaw_crag_crown", "hollow_jaw_crag_shoulder", "hollow_jaw_boulder_cluster"]:
		var rock := _load_scene("res://assets/models/environment/%s.glb" % file)
		if rock != null:
			_check(not _meshes(rock).is_empty() and rock.find_children("*", "CollisionObject3D", true, false).is_empty(),
				file + " imports geometry for the separately fitted landmark collision")
			rock.free()
	for file: String in ["shrine_altar", "shrine_return_gate", "shrine_splitstone_ledge", "shrine_wall_strata",
			"shrine_painted_panel", "shrine_wet_patch"]:
		var model := _load_scene(PATH + "shrine/" + file + ".glb")
		if model != null:
			_check(not _meshes(model).is_empty() and model.find_children("*", "CollisionObject3D", true, false).is_empty(),
				file + " imports geometry for the separately authored shrine collision")
			if file == "shrine_return_gate":
				_check(model.find_child("Seal", true, false) != null, "The return gate has a separately removable seal")
			if file == "shrine_altar":
				_check(model.find_child("OfferingFlint", true, false) != null, "The altar has a separately collectible offering")
			model.free()
	var bear := _load_scene(PATH + "wildlife/hollow_jaw_brown_bear.glb")
	if bear != null:
		var animation := bear.find_child("AnimationPlayer", true, false) as AnimationPlayer
		_check(animation != null and animation.has_animation(&"GroundedWalk") and animation.has_animation(&"Swipe")
			and animation.has_animation(&"Hit") and animation.has_animation(&"Death"),
			"The shrine bear imports independently keyed gait, swipe, flinch and death clips")
		_check(bear.find_children("HitZone_*", "MeshInstance3D", true, false).size() == 6,
			"The shrine bear has six anatomical hit hulls")
		bear.free()


func _verify_expedition_wildlife() -> void:
	const WILDLIFE_PATH := "res://assets/models/cave/wildlife/"
	const SPECIES := [
		["hollow_jaw_cave_lion", 26, 6, &"Pounce", [&"Idle", &"GroundedWalk", &"GroundedRun", &"Pounce", &"Hit", &"Death"]],
		["hollow_jaw_cave_hyena", 26, 6, &"Snap", [&"Idle", &"GroundedWalk", &"GroundedRun", &"Snap", &"Hit", &"Death"]],
		["hollow_jaw_giant_bat", 14, 4, &"Swoop", [&"FlightLoop", &"Swoop", &"TorchRecoil", &"Hit", &"Death"]],
		["hollow_jaw_cave_salamander", 15, 6, &"", [&"Idle", &"Crawl", &"Hit", &"Death"]],
	]
	for entry: Array in SPECIES:
		var label: String = entry[0]
		var model := _load_scene(WILDLIFE_PATH + label + ".glb")
		if model == null:
			continue
		var rig := model.find_child("Skeleton3D", true, false) as Skeleton3D
		var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
		_check(rig != null and rig.get_bone_count() == int(entry[1]) and not _meshes(model).is_empty(),
			label + " imports its species rig and skinned geometry")
		_check(model.find_children("HitZone_*", "MeshInstance3D", true, false).size() == int(entry[2]),
			label + " imports anatomical hit hulls")
		for clip: StringName in entry[4]:
			_check(player != null and player.has_animation(clip) and player.get_animation(clip).get_track_count() > 0,
				label + " imports the " + str(clip) + " clip")
		if entry[3] != &"":
			_check(model.find_children("CaveProbe_StrikeTip", "MeshInstance3D", true, false).size() == 1,
				label + " imports an animated strike tip")
		if label == "hollow_jaw_giant_bat":
			_check(model.find_children("CaveProbe_ClearanceWing?", "MeshInstance3D", true, false).size() == 2,
				label + " imports both wing clearance markers")
		model.free()


func _verify_building(building_type: String, spacing: float) -> void:
	var slug := building_type.to_lower()
	# The staged GLB the game loads: the O9 dressed model where one exists.
	var path := WorldMeshBuilder.building_scene_path(building_type)
	var source := _load_scene(path)
	if source == null:
		return
	if not _check(WorldMeshBuilder.has_building_stages(source), "Expected four exact stage names directly under %s" % path):
		source.free()
		return
	for stage_name in WorldMeshBuilder.BUILDING_STAGE_NAMES:
		var stage_meshes := _meshes(source.get_node(stage_name))
		_check(stage_meshes.any(func(mesh: MeshInstance3D) -> bool: return mesh.mesh != null and mesh.mesh.get_surface_count() > 0),
			"%s is missing geometry in %s" % [path, stage_name])
	if building_type == "ARENA_PIT":
		_verify_arena_geometry(source)
	source.free()

	var data: Node = root.get_node("GameData")
	var tint: Color = data.FACTION_COLORS[0]
	for stage_idx in range(WorldMeshBuilder.BUILDING_STAGE_NAMES.size()):
		var pos := Vector3((float(stage_idx) - 1.5) * spacing, 0, 0)
		var building := _spawn_building(building_type, pos)
		var visual: Node3D = building.get("_visual_root")
		_check(visual.scene_file_path == path, "%s must use the imported model in gameplay" % building_type)
		match stage_idx:
			0:
				_check(_has_faction_tint(visual.get_node("Stage_Intact"), tint), "%s must apply the faction tint to FactionTrim" % building_type)
			1:
				building.take_damage(building.max_hp * 0.50, 0)
			2:
				building.take_damage(building.max_hp * 0.80, 0)
			3:
				building.take_damage(building.max_hp, 0)
		_check(building.damage_stage == stage_idx, "%s did not enter damage stage %d" % [building_type, stage_idx])
		for index in range(WorldMeshBuilder.BUILDING_STAGE_NAMES.size()):
			var node := visual.get_node(WorldMeshBuilder.BUILDING_STAGE_NAMES[index]) as Node3D
			_check(node.visible == (index == stage_idx), "%s has inconsistent stage visibility" % building_type)
		if building_type == "PALISADE_WALL":
			var collider: CollisionShape3D = building.get("_col_shape")
			var wall_shape := collider.shape as BoxShape3D
			_check(wall_shape != null and wall_shape.size.is_equal_approx(Vector3(3.2, 2.2, 0.5)), "Palisade footprint must match the authored box")
			await process_frame
			_check(collider.disabled == (stage_idx == 3), "Only rubble should have collision disabled")
		elif building_type == "WEAPON_BENCH":
			var collider: CollisionShape3D = building.get("_col_shape")
			var box := collider.shape as BoxShape3D
			_check(box != null and box.size.is_equal_approx(Vector3(2.2, 0.9, 1.3)), "Weapon bench retains the shipped runtime collision box")
			await process_frame
			_check(collider.disabled == (stage_idx == 3), "Weapon bench clears its collision in rubble")
		elif building_type == "ARENA_PIT":
			var collider: CollisionShape3D = building.get("_col_shape")
			_check(collider.disabled and visual.find_children("*", "CollisionShape3D", true, false).is_empty(),
				"Stage %d keeps the arena open and strips the authored collider at runtime" % stage_idx)
			var active := visual.get_node(WorldMeshBuilder.BUILDING_STAGE_NAMES[stage_idx])
			_check(active.find_children("ArenaBrazierFlame*", "MeshInstance3D", false, false).size() == (4 if stage_idx < 3 else 0)
				and active.find_children("ArenaBrazierLight*", "OmniLight3D", false, false).size() == (4 if stage_idx < 2 else 0),
				"Stage %d has the expected live flames and lights" % stage_idx)
		var label_at := Vector3(0, 0.55, 6.7) if building_type == "ARENA_PIT" else Vector3(0, 0.12, 2.8)
		var label_size := 0.029 if building_type == "ARENA_PIT" else 0.016
		_label(WorldMeshBuilder.BUILDING_STAGE_NAMES[stage_idx].trim_prefix("Stage_"), pos + label_at, label_size)
	await _capture("%s.png" % slug, Vector3(2.4, 9, 18), Vector3(0, 1.1, 0), spacing * 4.25)
	_clear()
	if building_type == "PALISADE_WALL":
		await _verify_wall_passage()
		_clear()


func _verify_arena_geometry(source: Node3D) -> void:
	var colliders := source.find_children("*", "CollisionShape3D", true, false)
	if _check(colliders.size() == 1 and source.get_node_or_null("Collider") is StaticBody3D,
			"Arena GLB imports the authored Collider-convcolonly footprint"):
		var authored := (colliders[0] as CollisionShape3D).shape as ConvexPolygonShape3D
		if _check(authored != null and not authored.points.is_empty(), "Arena authored footprint is a convex floor disk"):
			var bounds := AABB(authored.points[0], Vector3.ZERO)
			for point in authored.points:
				bounds = bounds.expand(point)
			_check(absf(bounds.size.x - 10.5) < 0.02 and absf(bounds.size.z - 10.5) < 0.02
				and bounds.position.y >= -0.04 and bounds.end.y <= 0.06,
				"Authored arena floor is 10.5 m wide and flush with the terrain")
	for stage_idx in range(WorldMeshBuilder.BUILDING_STAGE_NAMES.size()):
		var stage := source.get_node(WorldMeshBuilder.BUILDING_STAGE_NAMES[stage_idx])
		var mounts := stage.find_children("ArenaBrazierMount*", "Node3D", false, false)
		_check(mounts.size() == (4 if stage_idx < 3 else 0), "Arena GLB stage %d has the expected brazier mounts" % stage_idx)
		for index in range(mounts.size()):
			var mount := stage.get_node_or_null("ArenaBrazierMount%d_%d" % [index, stage_idx]) as Node3D
			_check(mount != null and is_equal_approx(absf(mount.position.x), 4.3)
				and is_equal_approx(absf(mount.position.z), 4.3) and mount.position.y > 0.7,
				"Stage %d brazier %d is anchored above its corner bowl" % [stage_idx, index])


func _verify_blueprint() -> void:
	var blueprint := _spawn_building("SLEEPING_HUT", Vector3.ZERO, false)
	blueprint.sync_visual_from_state()
	_check(blueprint.damage_stage == 0 and blueprint.get("_critical_particles") == null,
		"Restoring an untouched blueprint must keep its hologram and suppress critical smoke")
	for yaw in [0.0, PI * 0.5]:
		var hut := _spawn_building("SLEEPING_HUT", Vector3(12, 0, 0), true, yaw)
		var visual: Node3D = hut.get("_visual_root")
		var intact_stage := visual.get_node("Stage_Intact")
		var expected_forward := hut.global_transform.basis.z
		var door_faces_preview := false
		var is_o9: bool = visual.scene_file_path.ends_with("_o9_stages.glb")
		for mesh in _meshes(intact_stage):
			if mesh.mesh == null:
				continue
			for slot in range(mesh.mesh.get_surface_count()):
				var material := mesh.mesh.surface_get_material(slot)
				if material == null:
					continue
				if is_o9:
					if material.resource_name == "Mat_Frame":
						var o9_verts: PackedVector3Array = mesh.mesh.surface_get_arrays(slot)[Mesh.ARRAY_VERTEX]
						for vertex in o9_verts:
							if (mesh.to_global(vertex) - hut.global_position).dot(expected_forward) > 0.35:
								door_faces_preview = true
								break
					continue
				if material.resource_name != "Mat_DarkWood":
					continue
				var vertices: PackedVector3Array = mesh.mesh.surface_get_arrays(slot)[Mesh.ARRAY_VERTEX]
				door_faces_preview = not vertices.is_empty()
				for vertex in vertices:
					if (mesh.to_global(vertex) - hut.global_position).dot(expected_forward) <= 0.0:
						door_faces_preview = false
						break
		_check(door_faces_preview, "Sleeping Hut doorway must face its placement preview at yaw %f" % yaw)
		hut.free()
	var fallback := _spawn_building("CAMPFIRE", Vector3(6, 0, 0))
	_check(WorldMeshBuilder.has_building_stages(fallback.get("_visual_root")), "The procedural building fallback must provide four stages")
	_clear()


func _verify_wall_passage() -> void:
	var first := _spawn_building("PALISADE_WALL", Vector3(0, 0, -1.6), true, PI * 0.5)
	_spawn_building("PALISADE_WALL", Vector3(0, 0, 1.6), true, PI * 0.5)
	await physics_frame
	await physics_frame
	var character := CapsuleShape3D.new()
	character.radius = 0.36
	character.height = 1.65
	var beside := PhysicsShapeQueryParameters3D.new()
	beside.shape = character
	beside.transform = Transform3D(Basis.IDENTITY, Vector3(0.68, 0.84, -1.4))
	beside.motion = Vector3(0, 0, 2.8)
	var space := first.get_world_3d().direct_space_state
	var travel := space.cast_motion(beside)
	_check(travel.size() == 2 and is_equal_approx(travel[0], 1.0), "A tribesman must pass beside joined rotated palisades")
	var across := PhysicsRayQueryParameters3D.create(Vector3(1.0, 0.8, -1.6), Vector3(-1.0, 0.8, -1.6))
	_check(not space.intersect_ray(across).is_empty(), "A rotated palisade must block paths through the wall")


func _verify_character() -> void:
	var original := _load_scene(CHARACTER_PATH)
	if original == null:
		return
	_stage.add_child(original)
	var skeletons := original.find_children("*", "Skeleton3D", true, false)
	if not _check(not skeletons.is_empty(), "Tribesman scene requires a Skeleton3D"):
		_clear()
		return
	var skeleton := skeletons[0] as Skeleton3D
	for bone in BONES:
		_check(skeleton.find_bone(bone) >= 0, "Tribesman is missing bone %s" % bone)
	var mesh_instances := _meshes(original)
	_check(mesh_instances.any(func(mesh: MeshInstance3D) -> bool: return _uses_skin(mesh, skeleton)),
		"Tribesman requires a mesh with bone weights and a binding to its skeleton")
	var players := original.find_children("*", "AnimationPlayer", true, false)
	if _check(not players.is_empty(), "Tribesman scene requires an AnimationPlayer"):
		var player: AnimationPlayer = players[0]
		_verify_clip(player, skeleton, "Idle")
		if _require_gameplay_rig:
			_verify_clip(player, skeleton, "Walk", true)
			_verify_clip(player, skeleton, "Work", true)
			_verify_clip(player, skeleton, "Wounded", true)
			_verify_clip(player, skeleton, "Attack", false)
			_verify_clip(player, skeleton, "Hit", false)
			_verify_clip(player, skeleton, "Death", false)
		player.play(&"Idle")
		player.seek(0.0, true)
		player.pause()
	if _require_gameplay_rig:
		var has_trim := false
		for mesh in mesh_instances:
			if mesh.mesh == null:
				continue
			for slot in range(mesh.mesh.get_surface_count()):
				var arrays := mesh.mesh.surface_get_arrays(slot)
				_check(arrays[Mesh.ARRAY_TEX_UV] != null and not arrays[Mesh.ARRAY_TEX_UV].is_empty(),
					"Gameplay tribesman surfaces require UVs")
				var material := mesh.mesh.surface_get_material(slot)
				has_trim = has_trim or (material != null and material.resource_name == "FactionTrim")
		_check(has_trim, "Gameplay tribesman requires a FactionTrim surface")
	else:
		print("Tribesman checked as a prototype. Gameplay rig verification also requires Walk, looping clips, UVs and faction trim.")

	original.position.x = -1.35
	original.rotation.y = PI
	_label("Imported material", Vector3(-1.35, 0.08, 1.2), 0.008)
	var shader_model := _load_scene(CHARACTER_PATH)
	if shader_model != null:
		_stage.add_child(shader_model)
		shader_model.position.x = 1.35
		shader_model.rotation.y = PI + 0.35
		var data: Node = root.get_node("GameData")
		var tint: Color = data.FACTION_COLORS[0]
		var materials := SkinnedTribesmanTrial.apply_materials(root.get_node("MeshFactory"), shader_model, tint)
		_check(not materials.is_empty(), "Could not apply the PSX character shader")
		if _require_gameplay_rig:
			_check(_has_skinned_faction_tint(shader_model, tint), "Tribesman shader must apply the faction color to its trim")
		_label("Forward+ shader", Vector3(1.35, 0.08, 1.2), 0.008)
	await _capture("tribesman.png", Vector3(0, 2.8, 9), Vector3(0, 0.9, 0), 6.3)
	_clear()


func _verify_clip(player: AnimationPlayer, skeleton: Skeleton3D, clip_name: String, expect_loop: bool = true) -> void:
	if not _check(player.has_animation(clip_name), "Tribesman is missing the %s clip" % clip_name):
		return
	var clip := player.get_animation(clip_name)
	if _require_gameplay_rig:
		var expected_mode := Animation.LOOP_LINEAR if expect_loop else Animation.LOOP_NONE
		_check(clip.loop_mode == expected_mode,
			"%s must have %s loop mode for gameplay" % [clip_name, "linear" if expect_loop else "one-shot"])
	if not _check(clip.length > 0.0 and clip.get_track_count() > 0, "%s must contain animation tracks" % clip_name):
		return
	player.play(clip_name)
	player.seek(0.0, true)
	var initial_pose := []
	for bone in range(skeleton.get_bone_count()):
		initial_pose.append(skeleton.get_bone_pose(bone))
	var animated := false
	for sample in [0.25, 0.50, 0.75]:
		player.seek(clip.length * sample, true)
		for bone in range(skeleton.get_bone_count()):
			animated = animated or not skeleton.get_bone_pose(bone).is_equal_approx(initial_pose[bone])
	player.pause()
	_check(animated, "%s does not animate the imported skeleton" % clip_name)


func _setup_stage() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.14, 0.16, 0.18)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.92, 0.91, 0.88)
	environment.ambient_light_energy = 0.55
	var world := WorldEnvironment.new()
	world.environment = environment
	root.add_child(world)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-55, -28, 0)
	key.light_energy = 1.15
	key.shadow_enabled = true
	root.add_child(key)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(200, 200)
	ground.mesh = plane
	var floor_material := StandardMaterial3D.new()
	floor_material.albedo_color = Color(0.17, 0.18, 0.16)
	ground.material_override = floor_material
	ground.position.y = -0.05
	root.add_child(ground)
	_stage = Node3D.new()
	root.add_child(_stage)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.keep_aspect = Camera3D.KEEP_WIDTH
	root.add_child(_camera)
	_camera.current = true


func _capture(file_name: String, eye: Vector3, focus: Vector3, size: float) -> void:
	_camera.position = eye
	_camera.look_at(focus)
	_camera.size = size
	for frame in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	if not _out_dir.is_empty():
		var image := root.get_texture().get_image()
		_check(image != null and not image.is_empty() and image.save_png(_out_dir.path_join(file_name)) == OK,
			"Could not render %s" % file_name)
	_completed_renders += 1


func _spawn_building(kind: String, pos: Vector3, constructed := true, yaw := 0.0) -> Node3D:
	var script: Script = load(BUILDING_SCRIPT)
	var building: Node3D = script.new()
	_stage.add_child(building)
	building.setup(kind, 0, pos, yaw, constructed)
	return building


func _load_scene(path: String) -> Node3D:
	if not _check(ResourceLoader.exists(path), "Missing imported asset %s. Run Godot import first." % path):
		return null
	var packed := load(path) as PackedScene
	if not _check(packed != null, "%s must import as a PackedScene" % path):
		return null
	return packed.instantiate() as Node3D


func _meshes(node: Node) -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	if node is MeshInstance3D:
		result.append(node)
	for child in node.find_children("*", "MeshInstance3D", true, false):
		result.append(child)
	return result


func _has_faction_tint(node: Node, tint: Color) -> bool:
	for mesh in _meshes(node):
		if mesh.mesh == null:
			continue
		for slot in range(mesh.mesh.get_surface_count()):
			var material := mesh.mesh.surface_get_material(slot)
			if material == null or material.resource_name != "FactionTrim":
				continue
			var painted := mesh.get_surface_override_material(slot) as StandardMaterial3D
			if painted != null and painted.albedo_color.is_equal_approx(tint):
				return true
	return false


func _uses_skin(mesh: MeshInstance3D, skeleton: Skeleton3D) -> bool:
	if mesh.mesh == null or mesh.skin == null or mesh.get_node_or_null(mesh.skeleton) != skeleton:
		return false
	for slot in range(mesh.mesh.get_surface_count()):
		var arrays := mesh.mesh.surface_get_arrays(slot)
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS] if arrays[Mesh.ARRAY_WEIGHTS] != null else PackedFloat32Array()
		if arrays[Mesh.ARRAY_BONES] != null and arrays[Mesh.ARRAY_BONES].size() == weights.size():
			for weight in weights:
				if weight > 0.0:
					return true
	return false


func _has_skinned_faction_tint(model: Node, tint: Color) -> bool:
	for mesh in _meshes(model):
		if mesh.mesh == null:
			continue
		for slot in range(mesh.mesh.get_surface_count()):
			var surface := mesh.mesh.surface_get_material(slot)
			if surface != null and surface.resource_name == "FactionTrim":
				var material := mesh.get_surface_override_material(slot) as ShaderMaterial
				return material != null and material.get_shader_parameter("base_color") == tint
	return false


func _label(value: String, pos: Vector3, pixel_size: float) -> void:
	var label := Label3D.new()
	label.text = value
	label.position = pos
	label.pixel_size = pixel_size
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_stage.add_child(label)


func _clear() -> void:
	for child in _stage.get_children():
		_stage.remove_child(child)
		child.queue_free()


func _check(ok: bool, message: String) -> bool:
	_checks += 1
	if not ok:
		printerr("FAIL: %s" % message)
		_errors += 1
	return ok
