extends RefCounted
## Imported and procedural Stone Age buildings, wildlife, resources, and projectiles.

const Dressing = preload("res://scripts/core/building_dressing.gd")
const Farming = preload("res://scripts/core/farming_rules.gd")
const RegionalWildlife = preload("res://scripts/core/regional_wildlife_catalog.gd")
const BUILDING_STAGE_NAMES := ["Stage_Intact", "Stage_Damaged", "Stage_Critical", "Stage_Rubble"]
const WINTER_WILDLIFE := {
	"WINTER_MAMMOTH_ALPHA": "winter/mammoth_alpha",
	"WOOLLY_RHINOCEROS": "winter/woolly_rhinoceros_winter",
}
const WILDLIFE_MODELS := {
	"BOAR": "tusked_boar", "SLATEBACK_BOAR": "slateback_boar",
	"SABERTOOTH": "sabertooth", "REEDJAW": "reedjaw",
	"DEER": "deer", "WOLF": "dire_wolf",
	"MAMMOTH": "mammoth", "CAVE_BEAR": "cave_bear",
	"TRICERATOPS": "triceratops_ochrefrill",
	"AZHDARCHID": "azhdarchid",
	"TERATORN": "teratorn",
	"EMBERCREST_RAPTOR": "velociraptor_embercrest",
	"SANDJAW_TYRANNOSAURUS": "tyrannosaurus_sandjaw",
	"GLASSFIN": "glassfin",
}
const TRICERATOPS_REGIONAL_MODELS := {
	"badlands": "triceratops_redshield",
	"canyon": "triceratops_redshield",
	"ridge": "triceratops_ironfrill",
	"peaks": "triceratops_ironfrill",
}
# Coat, body dimensions, body height, and silhouette for procedural regional apexes.
const APEX_BLOCKOUTS := {
	"CROWNED_STAG": [Color("94704c"), Vector3(0.9, 1.08, 2.4), 1.46, "antlers"],
	"SHADOW_STALKER": [Color("443945"), Vector3(0.8, 0.85, 2.6), 0.92, "fangs"],
	"MIRE_LEVIATHAN": [Color("577254"), Vector3(1.45, 0.68, 3.9), 0.62, "snout"],
	"IRON_AUROCHS": [Color("504b4a"), Vector3(1.4, 1.38, 2.76), 1.44, "horns"],
	"EMBERCREST_RAPTOR": [Color("b65b3d"), Vector3(0.67, 0.62, 1.5), 0.86, "beak"],
	"OCHRE_TERRORBIRD": [Color("d39445"), Vector3(0.84, 1.14, 1.56), 1.31, "beak"],
	"FROST_MEGACEROPS": [Color("a9a092"), Vector3(1.6, 1.48, 3.1), 1.45, "horns"],
	"BOG_SNAPPER": [Color("4f5941"), Vector3(1.72, 0.98, 2.85), 0.73, "shell"],
}
const RESOURCE_MODELS := {"TREE": "windbent_pine", "STONE": "moss_limestone", "BERRY_BUSH": "berry_thicket"}
static var _psx_material_cache: Dictionary = {}
## Building scenes stay loaded once used, so later spawns do not read the GLB again.
static var _building_scenes: Dictionary = {} # path -> PackedScene
static var _building_scene_requests: Dictionary = {} # path -> true while a background load runs
static var _building_paths: Dictionary = {} # building type -> resolved GLB path, or "" for procedural
## Constructed building visuals prepared once per type, faction colour, lineage and region.
## Each spawn instantiates the packed template, which shares its meshes and tinted materials.
static var _building_templates: Dictionary = {} # key -> PackedScene
const BUILDING_TEMPLATE_LIMIT := 192
static var _sling_stone: PackedScene
static var _triceratops_mesh: ArrayMesh = null


static func _instantiate_model(path: String) -> Node3D:
	if not ResourceLoader.exists(path, "PackedScene"):
		return null
	var packed := load(path) as PackedScene
	return packed.instantiate() as Node3D if packed != null else null


## Returns the staged GLB for a building type, or "" when the type uses procedural stages.
static func building_scene_path(building_type: String) -> String:
	if _building_paths.has(building_type):
		return _building_paths[building_type]
	var slug := building_type.to_lower()
	var found := ""
	for file: String in ["building_%s_o9_stages.glb" % slug, "%s_stages.glb" % slug]:
		var path := "res://assets/models/buildings/" + file
		if ResourceLoader.exists(path, "PackedScene"):
			found = path
			break
	_building_paths[building_type] = found
	return found


## Starts background loads for building scenes that are not loaded yet. Returns how many started.
static func request_building_scenes(building_types: Array) -> int:
	var started := 0
	for building_type in building_types:
		var path := building_scene_path(str(building_type))
		if path.is_empty() or _building_scenes.has(path) or _building_scene_requests.has(path):
			continue
		if ResourceLoader.has_cached(path):
			var cached := load(path) as PackedScene
			if cached != null:
				_building_scenes[path] = cached
			continue
		if ResourceLoader.load_threaded_request(path, "PackedScene") == OK:
			_building_scene_requests[path] = true
			started += 1
	return started


static func has_building_scene_requests() -> bool:
	return not _building_scene_requests.is_empty()


## Moves finished background loads into the scene cache without waiting on the rest.
static func poll_building_scene_requests() -> void:
	for path: String in _building_scene_requests.keys():
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		_take_building_request(path)


static func is_building_scene_ready(building_type: String) -> bool:
	var path := building_scene_path(building_type)
	return path.is_empty() or _building_scenes.has(path)


static func _take_building_request(path: String) -> void:
	_building_scene_requests.erase(path)
	var scene := ResourceLoader.load_threaded_get(path) as PackedScene
	if scene != null:
		_building_scenes[path] = scene


static func _building_scene(path: String) -> PackedScene:
	if _building_scenes.has(path):
		return _building_scenes[path]
	if _building_scene_requests.has(path):
		# Waits for the background load already in flight rather than reading the file twice.
		_take_building_request(path)
		if _building_scenes.has(path):
			return _building_scenes[path]
	var packed := load(path) as PackedScene
	if packed != null:
		_building_scenes[path] = packed
	return packed


static func build_environment_mesh(asset: String) -> Node3D:
	var model := _instantiate_model("res://assets/models/environment/%s.glb" % asset)
	if model != null:
		var no_shadow := asset == "berry_thicket" or asset == "riverbank_reeds"
		_apply_psx_glb_materials(model, no_shadow)
	return model


static func _make_blueprint_material(mf: Node) -> StandardMaterial3D:
	return mf.make_mat(Color(0.25, 0.85, 1.0, 0.45), 0.3, Color(0.2, 0.7, 1.0), 0.8, 0.45)


static func _instantiate_building_glb(building_type: String) -> Node3D:
	var path := building_scene_path(building_type)
	if path.is_empty():
		return null
	var packed := _building_scene(path)
	var inst := packed.instantiate() as Node3D if packed != null else null
	if inst != null and not has_building_stages(inst):
		inst.free()
		return null
	return inst


static func _template_key(building_type: String, faction_color: Color, lineage: int, region: String) -> String:
	return "%s|%s|%d|%s" % [building_type, faction_color.to_html(), lineage, region]


static func has_building_template(building_type: String, faction_color: Color, lineage: int, region: String) -> bool:
	return _building_templates.has(_template_key(building_type, faction_color, lineage, region))


## Builds the shared template for one constructed building appearance ahead of its first spawn.
## Returns false when the type has no staged GLB.
static func prepare_building_template(mf: Node, building_type: String, faction_color: Color, lineage: int,
		region: String) -> bool:
	return _building_template(mf, building_type, faction_color, lineage, region) != null


static func _building_template(mf: Node, building_type: String, faction_color: Color, lineage: int,
		region: String) -> PackedScene:
	var key := _template_key(building_type, faction_color, lineage, region)
	if _building_templates.has(key):
		return _building_templates[key]
	var glb_inst := _instantiate_building_glb(building_type)
	if glb_inst == null:
		return null
	var uses_dressing := Dressing.has_kit(glb_inst.get_node("Stage_Intact") as Node3D)
	glb_inst.set_meta("o9_dressing", uses_dressing)
	for i in range(BUILDING_STAGE_NAMES.size()):
		var stage_node := glb_inst.get_node(BUILDING_STAGE_NAMES[i]) as Node3D
		if uses_dressing:
			Dressing.select_kit(stage_node, lineage)
		stage_node.visible = (i == 0)
	_apply_glb_materials_and_tint(mf, glb_inst, faction_color, uses_dressing, region)
	# Pack as a plain scene so the removed lineage kits and colliders stay removed.
	glb_inst.scene_file_path = ""
	var template := PackedScene.new()
	var packed_ok := template.pack(glb_inst) == OK
	glb_inst.free()
	if not packed_ok:
		return null
	if _building_templates.size() >= BUILDING_TEMPLATE_LIMIT:
		_building_templates.clear()
	_building_templates[key] = template
	return template


static func build_building_mesh(mf: Node, building_type: String, faction_color: Color, is_blueprint: bool,
		damage_stage: int = 0, lineage: int = Dressing.Data.Lineage.CRAG_BORN, region: String = "home") -> Node3D:
	var root := Node3D.new()
	root.name = "BuildingVisual"
	var glb_inst := _instantiate_building_glb(building_type)
	if glb_inst != null:
		var stage_idx := 0 if is_blueprint else clampi(damage_stage, 0, BUILDING_STAGE_NAMES.size() - 1)
		var uses_dressing := Dressing.has_kit(glb_inst.get_node("Stage_Intact") as Node3D)
		var stage_node := glb_inst.get_node_or_null(str(BUILDING_STAGE_NAMES[stage_idx])) as Node3D
		if stage_node != null:
			glb_inst.remove_child(stage_node)
			stage_node.transform = glb_inst.transform * stage_node.transform
			stage_node.visible = true
			glb_inst.free()
			_strip_non_visual_nodes(stage_node, is_blueprint)
			if uses_dressing:
				Dressing.select_kit(stage_node, lineage)
			root.add_child(stage_node)
			if is_blueprint:
				_apply_material_recursive(root, _make_blueprint_material(mf))
			else:
				_apply_glb_materials_and_tint(mf, stage_node, faction_color, uses_dressing, region)
				_add_stage_gameplay_visuals(mf, building_type, stage_node, stage_idx, uses_dressing)
			return root
		glb_inst.free()

	_build_stage_geometry(root, mf, building_type, faction_color, is_blueprint, damage_stage)
	if is_blueprint:
		_apply_material_recursive(root, _make_blueprint_material(mf))
	return root


static func build_building_stages(mf: Node, building_type: String, faction_color: Color, is_blueprint: bool,
		lineage: int = Dressing.Data.Lineage.CRAG_BORN, region: String = "home") -> Node3D:
	if not is_blueprint:
		var template := _building_template(mf, building_type, faction_color, lineage, region)
		if template != null:
			var inst := template.instantiate() as Node3D
			# Report the source GLB, as a direct instance would. The template keeps its own copy of the tree.
			inst.scene_file_path = building_scene_path(building_type)
			var dressed: bool = inst.get_meta("o9_dressing", false) == true
			for i in range(3):
				_add_stage_gameplay_visuals(mf, building_type, inst.get_node(BUILDING_STAGE_NAMES[i]) as Node3D, i, dressed)
			return inst
	var glb_inst := _instantiate_building_glb(building_type) if is_blueprint else null
	if glb_inst != null:
		var uses_dressing := Dressing.has_kit(glb_inst.get_node("Stage_Intact") as Node3D)
		glb_inst.set_meta("o9_dressing", uses_dressing)
		for i in range(BUILDING_STAGE_NAMES.size()):
			var stage_node := glb_inst.get_node(BUILDING_STAGE_NAMES[i]) as Node3D
			if uses_dressing:
				Dressing.select_kit(stage_node, lineage)
			stage_node.visible = (i == 0)
		_strip_non_visual_nodes(glb_inst, true)
		for stock in ["Stock_Empty", "Stock_Half", "Stock_Full"]:
			var pile := glb_inst.get_node_or_null(stock) as Node3D
			if pile != null:
				pile.hide()
		_apply_material_recursive(glb_inst, _make_blueprint_material(mf))
		return glb_inst

	var root := Node3D.new()
	root.name = "BuildingVisual"

	var s0 := Node3D.new()
	s0.name = "Stage_Intact"
	_build_stage_geometry(s0, mf, building_type, faction_color, is_blueprint, 0)
	s0.visible = true
	root.add_child(s0)

	var s1 := Node3D.new()
	s1.name = "Stage_Damaged"
	_build_stage_geometry(s1, mf, building_type, faction_color, is_blueprint, 1)
	s1.visible = false
	root.add_child(s1)

	var s2 := Node3D.new()
	s2.name = "Stage_Critical"
	_build_stage_geometry(s2, mf, building_type, faction_color, is_blueprint, 2)
	s2.visible = false
	root.add_child(s2)

	var s3 := Node3D.new()
	s3.name = "Stage_Rubble"
	_build_stage_geometry(s3, mf, building_type, faction_color, is_blueprint, 3)
	s3.visible = false
	root.add_child(s3)

	if is_blueprint:
		_apply_material_recursive(root, _make_blueprint_material(mf))
	elif building_type == "OUTPOST":
		_add_outpost_stock_nodes(root, mf)

	return root


static func _add_stage_gameplay_visuals(mf: Node, kind: String, stage: Node3D, index: int, uses_dressing: bool) -> void:
	if kind == "ARENA_PIT":
		_add_imported_arena_braziers(mf, stage, index)
	elif kind == "CROP_FIELD" and uses_dressing and index < 3 and stage.get_node_or_null("Crops") == null:
		_add_crop_rows(mf, stage, index)


static func _add_crop_rows(mf: Node, stage: Node3D, index: int) -> void:
	var crops := Node3D.new()
	crops.name = "Crops"
	crops.visible = false
	crops.position.y = 0.1
	stage.add_child(crops)
	if index >= 3:
		return
	var stalk := PrismMesh.new()
	stalk.size = Vector3(0.16, 0.64, 0.17)
	var grain := CylinderMesh.new()
	grain.top_radius = 0.035
	grain.bottom_radius = 0.10
	grain.height = 0.20
	grain.radial_segments = 4
	grain.rings = 0
	stalk.material = mf.make_mat(Color(0.55, 0.67, 0.27))
	grain.material = mf.make_mat(Color(0.56, 0.45, 0.24), 0.96, Color.BLACK, 0.0, 1.0, "hide")
	var rows := 4 if index < 2 else 2
	var meshes: Array[PrimitiveMesh] = [stalk, grain]
	var heights := [0.32, 0.67]
	for part in meshes.size():
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = meshes[part]
		batch.instance_count = rows * 5
		for row in rows:
			var x := -1.62 + float(row) * 1.08
			for patch in range(5):
				var z := -1.5 + float(patch) * 0.75
				batch.set_instance_transform(row * 5 + patch, Transform3D(Basis.IDENTITY, Vector3(x, heights[part], z)))
		var plants := MultiMeshInstance3D.new()
		plants.name = "Stalks" if part == 0 else "Grain"
		plants.multimesh = batch
		crops.add_child(plants)


static func _add_outpost_stock_nodes(root: Node3D, mf: Node) -> void:
	var wood_mat: StandardMaterial3D = mf.make_mat(Color(0.36, 0.22, 0.12), 0.94, Color.BLACK, 0.0, 1.0, "wood")
	var sack_mat: StandardMaterial3D = mf.make_mat(Color(0.62, 0.50, 0.32), 0.94, Color.BLACK, 0.0, 1.0, "hide")
	var stone_mat: StandardMaterial3D = mf.make_mat(Color(0.42, 0.41, 0.39), 0.94, Color.BLACK, 0.0, 1.0, "stone")

	var stock_empty := Node3D.new()
	stock_empty.name = "Stock_Empty"
	var pallet := BoxMesh.new()
	pallet.size = Vector3(1.5, 0.08, 1.0)
	mf.add_mesh(stock_empty, pallet, Vector3(0.0, 0.10, 0.25), wood_mat)
	root.add_child(stock_empty)

	var stock_half := Node3D.new()
	stock_half.name = "Stock_Half"
	stock_half.visible = false
	mf.add_mesh(stock_half, pallet, Vector3(0.0, 0.10, 0.25), wood_mat)
	var crate := BoxMesh.new()
	crate.size = Vector3(0.55, 0.45, 0.50)
	mf.add_mesh(stock_half, crate, Vector3(-0.35, 0.36, 0.25), sack_mat)
	var ore := SphereMesh.new()
	ore.radius = 0.24
	mf.add_mesh(stock_half, ore, Vector3(0.32, 0.28, 0.25), stone_mat)
	root.add_child(stock_half)

	var stock_full := Node3D.new()
	stock_full.name = "Stock_Full"
	stock_full.visible = false
	mf.add_mesh(stock_full, pallet, Vector3(0.0, 0.10, 0.25), wood_mat)
	for offset in [Vector3(-0.42, 0.36, 0.22), Vector3(0.28, 0.36, 0.22), Vector3(-0.08, 0.78, 0.25)]:
		mf.add_mesh(stock_full, crate, offset, sack_mat)
	mf.add_mesh(stock_full, ore, Vector3(0.48, 0.32, -0.08), stone_mat)
	root.add_child(stock_full)


static func _add_imported_arena_braziers(mf: Node, stage_node: Node3D, stage_idx: int) -> void:
	if stage_idx >= 3:
		return
	for i in range(4):
		var mount := stage_node.get_node_or_null("ArenaBrazierMount%d_%d" % [i, stage_idx]) as Node3D
		if mount != null:
			_add_arena_brazier_effect(mf, stage_node, mount.position, stage_idx, i, true)


static func _add_arena_brazier_effect(mf: Node, parent: Node3D, flame_pos: Vector3, stage: int, index: int, add_light: bool) -> void:
	var energy: float = [2.6, 1.8, 0.7][stage]
	var ember_mat: StandardMaterial3D = mf.make_mat(Color(1.0, 0.42, 0.10), 0.35, Color(1.0, 0.36, 0.06), energy)
	var flame := PrismMesh.new()
	flame.size = [Vector3(0.46, 0.62, 0.46), Vector3(0.38, 0.48, 0.38), Vector3(0.26, 0.22, 0.26)][stage]
	mf.add_mesh(parent, flame, flame_pos, ember_mat, Vector3.ZERO, "ArenaBrazierFlame%d" % index)
	if add_light and stage < 2:
		var light := OmniLight3D.new()
		light.name = "ArenaBrazierLight%d" % index
		light.light_color = Color(1.0, 0.45, 0.14)
		light.light_energy = 1.4 if stage == 0 else 0.9
		light.omni_range = 10.0
		light.position = flame_pos + Vector3.UP * 0.34
		parent.add_child(light)


static func has_building_stages(model: Node3D) -> bool:
	for stage_name in BUILDING_STAGE_NAMES:
		if not model.get_node_or_null(stage_name) is Node3D:
			return false
	return true


static func _strip_non_visual_nodes(node: Node, strip_lights: bool = false) -> void:
	for c in node.get_children():
		if c is StaticBody3D or c is CollisionShape3D or (strip_lights and c is Light3D):
			node.remove_child(c)
			if c.is_inside_tree():
				c.queue_free()
			else:
				c.free()
		else:
			_strip_non_visual_nodes(c, strip_lights)


static func _surface_has_color(mesh: Mesh, slot: int) -> bool:
	if mesh == null or slot < 0 or slot >= mesh.get_surface_count():
		return false
	# Imported GLBs expose their vertex layout without reading buffers back from the GPU.
	if mesh is ArrayMesh:
		return (mesh.surface_get_format(slot) & Mesh.ARRAY_FORMAT_COLOR) != 0
	var arrays := mesh.surface_get_arrays(slot)
	if arrays.size() <= Mesh.ARRAY_COLOR or arrays[Mesh.ARRAY_COLOR] == null:
		return false
	return not (arrays[Mesh.ARRAY_COLOR] as PackedColorArray).is_empty()


static func _apply_psx_glb_materials(node: Node, disable_shadows: bool = false) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if disable_shadows:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mi.mesh != null:
			for slot in range(mi.mesh.get_surface_count()):
				var base_mat: Material = mi.get_surface_override_material(slot)
				if base_mat == null:
					base_mat = mi.mesh.surface_get_material(slot)
				if base_mat is StandardMaterial3D:
					var has_col := _surface_has_color(mi.mesh, slot)
					var cache_key: Variant = [base_mat, has_col] if has_col else base_mat
					var mat_dup: StandardMaterial3D = _psx_material_cache.get(cache_key)
					if mat_dup == null:
						mat_dup = (base_mat as StandardMaterial3D).duplicate() as StandardMaterial3D
						mat_dup.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
						mat_dup.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
						mat_dup.roughness = maxf(mat_dup.roughness, 0.86)
						mat_dup.vertex_color_use_as_albedo = has_col
						_psx_material_cache[cache_key] = mat_dup
					mi.set_surface_override_material(slot, mat_dup)
	for c in node.get_children():
		_apply_psx_glb_materials(c, disable_shadows)


static func _apply_material_recursive(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = mat
	for c in node.get_children():
		_apply_material_recursive(c, mat)


static func _apply_glb_materials_and_tint(mf: Node, node: Node, faction_color: Color, uses_dressing: bool, region: String) -> void:
	# Strip any embedded static colliders from glb (-convcolonly or generated)
	if node is StaticBody3D or node is CollisionShape3D:
		var p := node.get_parent()
		if p != null:
			p.remove_child(node)
			if node.is_inside_tree():
				node.queue_free()
			else:
				node.free()
			return

	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var n_name := mi.name.to_lower()
		var node_is_trim := not uses_dressing and ("faction" in n_name or "trim" in n_name or "banner" in n_name)

		if mi.mesh != null:
			var surface_count := mi.mesh.get_surface_count()
			for slot in range(surface_count):
				var base_mat: Material = mi.get_surface_override_material(slot)
				if base_mat == null:
					base_mat = mi.mesh.surface_get_material(slot)

				var mat_name := base_mat.resource_name if base_mat != null else ""
				var lower := mat_name.to_lower()
				var tint_slot := mat_name == "FactionTrim" if uses_dressing else (
					node_is_trim or "faction" in lower or "trim" in lower or "banner" in lower)
				if tint_slot:
					var banner_mat: StandardMaterial3D = mf.make_mat(faction_color, 0.85, Color.BLACK, 0.0, 1.0, "hide")
					banner_mat.resource_name = "FactionTrim"
					if _surface_has_color(mi.mesh, slot):
						banner_mat = banner_mat.duplicate() as StandardMaterial3D
						banner_mat.vertex_color_use_as_albedo = true
					mi.set_surface_override_material(slot, banner_mat)
				elif base_mat is StandardMaterial3D:
					var mat_dup := (base_mat as StandardMaterial3D).duplicate() as StandardMaterial3D
					mat_dup.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
					mat_dup.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
					mat_dup.roughness = maxf(mat_dup.roughness, 0.86)
					mat_dup.vertex_color_use_as_albedo = _surface_has_color(mi.mesh, slot)
					if uses_dressing:
						mat_dup.albedo_color = Dressing.material_color(region, mat_name, mat_dup.albedo_color)
					mi.set_surface_override_material(slot, mat_dup)

		if node_is_trim and mi.mesh != null and mi.mesh.get_surface_count() == 0:
			var banner_mat: StandardMaterial3D = mf.make_mat(faction_color, 0.85, Color.BLACK, 0.0, 1.0, "hide")
			mi.material_override = banner_mat

	var children := node.get_children()
	for c in children:
		if is_instance_valid(c):
			_apply_glb_materials_and_tint(mf, c, faction_color, uses_dressing, region)


static func _build_stage_geometry(root: Node3D, mf: Node, building_type: String, faction_color: Color, is_blueprint: bool, stage: int) -> void:
	var wood_mat: StandardMaterial3D = mf.make_mat(Color(0.36, 0.22, 0.12), 0.94, Color.BLACK, 0.0, 1.0, "wood")
	var dark_wood_mat: StandardMaterial3D = mf.make_mat(Color(0.22, 0.14, 0.08), 0.96, Color.BLACK, 0.0, 1.0, "wood")
	var stone_mat: StandardMaterial3D = mf.make_mat(Color(0.40, 0.39, 0.37), 0.94, Color.BLACK, 0.0, 1.0, "stone")
	var thatch_mat: StandardMaterial3D = mf.make_mat(Color(0.56, 0.45, 0.24), 0.96, Color.BLACK, 0.0, 1.0, "hide")
	var hide_mat: StandardMaterial3D = mf.make_mat(Color(0.48, 0.34, 0.22), 0.92, Color.BLACK, 0.0, 1.0, "hide")
	var banner_mat: StandardMaterial3D = mf.make_mat(faction_color, 0.85, Color.BLACK, 0.0, 1.0, "hide")
	var char_mat: StandardMaterial3D = mf.make_mat(Color(0.14, 0.11, 0.09), 0.98, Color.BLACK, 0.0, 1.0, "wood")
	var ash_mat: StandardMaterial3D = mf.make_mat(Color(0.26, 0.24, 0.22), 0.96, Color.BLACK, 0.0, 1.0, "ground")

	var w_mat: StandardMaterial3D = char_mat if stage >= 2 else wood_mat
	var dw_mat: StandardMaterial3D = char_mat if stage >= 2 else dark_wood_mat
	var th_mat: StandardMaterial3D = char_mat if stage == 2 else thatch_mat
	var hd_mat: StandardMaterial3D = char_mat if stage == 2 else hide_mat

	match building_type:
		"STANDING_STONE_GATE":
			var height: float = [2.51, 2.10, 1.42, 0.23][stage]
			for side in [-1.0, 1.0]:
				var pier := BoxMesh.new()
				pier.size = Vector3(1.04, height, 1.05)
				mf.add_mesh(root, pier, Vector3(side * 1.25, height * 0.5, 0.0), stone_mat)
			if stage == 0:
				var lintel := BoxMesh.new()
				lintel.size = Vector3(4.05, 0.65, 1.15)
				mf.add_mesh(root, lintel, Vector3(0, 2.63, 0), stone_mat)
		"CAMPFIRE":
			if stage == 3:
				var ash := CylinderMesh.new()
				ash.top_radius = 0.9
				ash.bottom_radius = 1.2
				ash.height = 0.08
				mf.add_mesh(root, ash, Vector3(0.0, 0.04, 0.0), ash_mat)
				for i in range(5):
					var ang := float(i) * TAU / 5.0 + 0.3
					var rock := SphereMesh.new()
					rock.radius = 0.22
					rock.height = 0.30
					mf.add_mesh(root, rock, Vector3(cos(ang) * (1.0 + float(i % 2) * 0.35), 0.12, sin(ang) * (1.0 + float(i % 2) * 0.35)), stone_mat)
				for j in range(2):
					var log_m := CylinderMesh.new()
					log_m.top_radius = 0.10
					log_m.bottom_radius = 0.12
					log_m.height = 1.1
					mf.add_mesh(root, log_m, Vector3(float(j) * 0.4 - 0.2, 0.08, 0.1), char_mat, Vector3(88.0, float(j) * 75.0, 0.0))
			else:
				var rock_count := 8 if stage == 0 else (7 if stage == 1 else 5)
				for i in range(rock_count):
					var ang := float(i) * TAU / 8.0
					var rock := SphereMesh.new()
					rock.radius = 0.25
					rock.height = 0.35
					var offset_dist := 1.1 if stage == 0 else (1.1 + (0.3 if i % 3 == 0 else 0.0))
					mf.add_mesh(root, rock, Vector3(cos(ang) * offset_dist, 0.15, sin(ang) * offset_dist), stone_mat)
				var log_count := 3 if stage <= 1 else 2
				for j in range(log_count):
					var log_m := CylinderMesh.new()
					log_m.top_radius = 0.12
					log_m.bottom_radius = 0.14
					log_m.height = 1.6
					var log_rot := Vector3(72.0, float(j) * 60.0, 0.0)
					if stage == 1 and j == 1:
						log_rot = Vector3(85.0, 80.0, 10.0)
					mf.add_mesh(root, log_m, Vector3(0.0, 0.25, 0.0), dw_mat, log_rot)
				var flame := PrismMesh.new()
				if stage == 0:
					flame.size = Vector3(0.68, 1.15, 0.68)
				elif stage == 1:
					flame.size = Vector3(0.55, 0.90, 0.55)
				else:
					flame.size = Vector3(0.35, 0.55, 0.35)
				var flame_energy := 3.0 if stage == 0 else (2.0 if stage == 1 else 0.9)
				var flame_mat: StandardMaterial3D = mf.make_mat(Color(1.0, 0.45, 0.10), 0.3, Color(1.0, 0.38, 0.06), flame_energy)
				mf.add_mesh(root, flame, Vector3(0.0, 0.62 if stage < 2 else 0.35, 0.0), flame_mat, Vector3.ZERO, "FlameMesh")
				if not is_blueprint:
					var light := OmniLight3D.new()
					light.name = "CampfireLight"
					light.light_color = Color(1.0, 0.50, 0.16)
					light.light_energy = 3.2 if stage == 0 else (2.2 if stage == 1 else 0.8)
					light.omni_range = 16.0 if stage < 2 else 9.0
					light.shadow_enabled = (stage == 0)
					light.position = Vector3(0.0, 1.45, 0.0)
					root.add_child(light)

		"SLEEPING_HUT":
			if stage == 3:
				var mound := CylinderMesh.new()
				mound.top_radius = 1.5
				mound.bottom_radius = 2.2
				mound.height = 0.24
				mf.add_mesh(root, mound, Vector3(0.0, 0.12, 0.0), thatch_mat)
				var cap := CylinderMesh.new()
				cap.top_radius = 0.9
				cap.bottom_radius = 1.4
				cap.height = 0.14
				mf.add_mesh(root, cap, Vector3(0.1, 0.22, -0.1), char_mat)
				for k in range(3):
					var stick := CylinderMesh.new()
					stick.top_radius = 0.06
					stick.bottom_radius = 0.08
					stick.height = 1.4
					mf.add_mesh(root, stick, Vector3(float(k) * 0.6 - 0.6, 0.15, 0.2), dw_mat, Vector3(85.0, float(k) * 55.0, 0.0))
			else:
				var base := CylinderMesh.new()
				base.top_radius = 0.3
				base.bottom_radius = 2.15
				base.height = 2.4 if stage == 0 else (2.2 if stage == 1 else 1.6)
				var base_rot := Vector3.ZERO if stage == 0 else (Vector3(0.0, 0.0, 5.0) if stage == 1 else Vector3(10.0, 0.0, 16.0))
				var base_pos := Vector3(0.0, 1.2, 0.0) if stage == 0 else (Vector3(0.0, 1.1, 0.0) if stage == 1 else Vector3(0.1, 0.85, 0.0))
				mf.add_mesh(root, base, base_pos, th_mat, base_rot)

				var hide_cap := CylinderMesh.new()
				hide_cap.top_radius = 0.15
				hide_cap.bottom_radius = 1.55
				hide_cap.height = 1.4 if stage < 2 else 0.9
				var cap_pos := Vector3(0.0, 1.75, 0.0) if stage == 0 else (Vector3(0.0, 1.65, 0.0) if stage == 1 else Vector3(0.3, 1.25, 0.1))
				var cap_rot := Vector3.ZERO if stage == 0 else (Vector3(0.0, 0.0, 7.0) if stage == 1 else Vector3(-14.0, 16.0, 0.0))
				mf.add_mesh(root, hide_cap, cap_pos, hd_mat, cap_rot)

				if stage < 2:
					var doorway := BoxMesh.new()
					doorway.size = Vector3(0.85, 1.15, 0.7)
					var d_rot := Vector3.ZERO if stage == 0 else Vector3(0.0, 8.0, -4.0)
					mf.add_mesh(root, doorway, Vector3(0.0, 0.58, 1.55), dw_mat, d_rot)

					var banner := BoxMesh.new()
					banner.size = Vector3(0.45, 0.55, 0.08)
					mf.add_mesh(root, banner, Vector3(0.0, 2.55 if stage == 0 else 2.35, 0.0), banner_mat)

		"FORAGER_LODGE":
			if stage == 3:
				var flat_roof := BoxMesh.new()
				flat_roof.size = Vector3(3.2, 0.12, 2.7)
				mf.add_mesh(root, flat_roof, Vector3(0.0, 0.06, 0.0), thatch_mat)
				for x in [-1.3, 1.3]:
					for z in [-1.1, 1.1]:
						var stub := CylinderMesh.new()
						stub.top_radius = 0.10
						stub.bottom_radius = 0.12
						stub.height = 0.4
						mf.add_mesh(root, stub, Vector3(x, 0.2, z), w_mat)
			else:
				for x in [-1.4, 1.4]:
					for z in [-1.2, 1.2]:
						if stage == 2 and x < 0.0 and z < 0.0:
							var stub := CylinderMesh.new()
							stub.top_radius = 0.10
							stub.bottom_radius = 0.12
							stub.height = 0.8
							mf.add_mesh(root, stub, Vector3(x, 0.4, z), char_mat)
						else:
							var post := CylinderMesh.new()
							post.top_radius = 0.10
							post.bottom_radius = 0.12
							post.height = 2.1
							var p_rot := Vector3.ZERO
							if stage == 1 and x < 0:
								p_rot = Vector3(6.0, 0.0, -5.0)
							elif stage == 2:
								p_rot = Vector3(14.0, 0.0, 12.0) if x > 0 else Vector3(-12.0, 0.0, -8.0)
							mf.add_mesh(root, post, Vector3(x, 1.05, z), w_mat, p_rot)

				var roof := BoxMesh.new()
				roof.size = Vector3(3.3, 0.22, 2.9)
				var r_pos := Vector3(0.0, 2.15, 0.0) if stage == 0 else (Vector3(0.0, 1.95, 0.0) if stage == 1 else Vector3(0.2, 1.3, 0.0))
				var r_rot := Vector3(8.0, 0.0, 0.0) if stage == 0 else (Vector3(14.0, 0.0, -8.0) if stage == 1 else Vector3(26.0, 0.0, -18.0))
				mf.add_mesh(root, roof, r_pos, th_mat, r_rot)

				var basket := CylinderMesh.new()
				basket.top_radius = 0.45
				basket.bottom_radius = 0.35
				basket.height = 0.65
				var b1_rot := Vector3.ZERO if stage == 0 else Vector3(70.0, 20.0, 0.0)
				mf.add_mesh(root, basket, Vector3(-0.6, 0.35, 0.3), hd_mat, b1_rot)
				if stage < 2:
					mf.add_mesh(root, basket, Vector3(0.6, 0.35, -0.3), banner_mat)

		"WEAPON_BENCH":
			var slab := BoxMesh.new()
			slab.size = Vector3(2.10, 0.15, 1.09)
			var support := BoxMesh.new()
			support.size = Vector3(0.46, 0.76, 0.92)
			for x in [-0.67, 0.67]:
				mf.add_mesh(root, support, Vector3(x, 0.36 if stage < 2 else 0.16, 0.0), stone_mat)
			var top_y := 0.78 if stage < 2 else 0.34
			mf.add_mesh(root, slab, Vector3(0.0, top_y, 0.0), w_mat,
				Vector3(0.0, 0.0, 16.0) if stage >= 2 else Vector3.ZERO)
			if stage < 2:
				var cutting_stone := BoxMesh.new()
				cutting_stone.size = Vector3(0.45, 0.13, 0.33)
				mf.add_mesh(root, cutting_stone, Vector3(0.58, 0.89, -0.16), stone_mat, Vector3(0.0, -14.0, 0.0))
				var sample: Node3D = mf.make_pivot(root, "ClubOnBench", Vector3(-0.40, 0.94, 0.04), Vector3(0.0, 21.0, 90.0))
				mf.build_wooden_club(sample)

		"CRAFTING_PIT":
			if stage == 3:
				var rim := CylinderMesh.new()
				rim.top_radius = 1.8
				rim.bottom_radius = 2.0
				rim.height = 0.16
				mf.add_mesh(root, rim, Vector3(0.0, 0.08, 0.0), stone_mat)
				var ash := CylinderMesh.new()
				ash.top_radius = 1.3
				ash.bottom_radius = 1.5
				ash.height = 0.08
				mf.add_mesh(root, ash, Vector3(0.0, 0.05, 0.0), ash_mat)
				var anvil := BoxMesh.new()
				anvil.size = Vector3(0.75, 0.35, 0.65)
				mf.add_mesh(root, anvil, Vector3(0.0, 0.2, 0.0), mf.make_mat(Color(0.28, 0.28, 0.30), 0.8), Vector3(16.0, 22.0, 0.0))
			else:
				var pit_ring := CylinderMesh.new()
				pit_ring.top_radius = 1.9
				pit_ring.bottom_radius = 2.1
				pit_ring.height = 0.35 if stage < 2 else 0.22
				mf.add_mesh(root, pit_ring, Vector3(0.0, 0.18 if stage < 2 else 0.11, 0.0), stone_mat)

				var anvil := BoxMesh.new()
				anvil.size = Vector3(0.95, 0.75, 0.75)
				var a_rot := Vector3.ZERO if stage == 0 else (Vector3(5.0, 0.0, 0.0) if stage == 1 else Vector3(14.0, 18.0, 0.0))
				mf.add_mesh(root, anvil, Vector3(0.0, 0.55 if stage < 2 else 0.4, 0.0), mf.make_mat(Color(0.32, 0.32, 0.34), 0.75), a_rot)

				if stage < 2:
					var rack := BoxMesh.new()
					rack.size = Vector3(1.5, 1.2, 0.25)
					var rack_rot := Vector3.ZERO if stage == 0 else Vector3(8.0, 0.0, 0.0)
					mf.add_mesh(root, rack, Vector3(0.0, 0.85, -1.3), w_mat, rack_rot)

					var flint_slab := PrismMesh.new()
					flint_slab.size = Vector3(0.4, 0.5, 0.4)
					mf.add_mesh(root, flint_slab, Vector3(0.9, 0.45, 0.5), mf.make_mat(Color(0.2, 0.22, 0.26), 0.35))

		"WEAPON_RACK":
			if stage == 3:
				for x in [-0.8, 0.8]:
					var stub := CylinderMesh.new()
					stub.top_radius = 0.08
					stub.bottom_radius = 0.10
					stub.height = 0.4
					mf.add_mesh(root, stub, Vector3(x, 0.2, 0.0), char_mat)
				var bar := CylinderMesh.new()
				bar.top_radius = 0.05
				bar.bottom_radius = 0.05
				bar.height = 1.8
				mf.add_mesh(root, bar, Vector3(0.0, 0.08, 0.2), char_mat, Vector3(0.0, 25.0, 90.0))
			else:
				for x in [-0.9, 0.9]:
					var post := CylinderMesh.new()
					post.top_radius = 0.08
					post.bottom_radius = 0.10
					post.height = 1.8
					var p_rot := Vector3.ZERO if stage == 0 else (Vector3(0.0, 0.0, 7.0 if x > 0 else -7.0) if stage == 1 else Vector3(14.0, 0.0, 22.0 if x > 0 else -18.0))
					mf.add_mesh(root, post, Vector3(x, 0.9, 0.0), w_mat, p_rot)

				var bar := CylinderMesh.new()
				bar.top_radius = 0.06
				bar.bottom_radius = 0.06
				bar.height = 2.2
				var b_pos := Vector3(0.0, 1.45, 0.0) if stage < 2 else Vector3(0.2, 1.1, 0.0)
				var b_rot := Vector3(0.0, 0.0, 90.0) if stage == 0 else (Vector3(0.0, 0.0, 84.0) if stage == 1 else Vector3(15.0, 0.0, 65.0))
				mf.add_mesh(root, bar, b_pos, w_mat, b_rot)

				var spear_count := 3 if stage == 0 else (2 if stage == 1 else 1)
				for x_s in [-0.45, 0.0, 0.45].slice(0, spear_count):
					var sp := CylinderMesh.new()
					sp.top_radius = 0.03
					sp.bottom_radius = 0.03
					sp.height = 1.65 if stage < 2 else 0.9
					mf.add_mesh(root, sp, Vector3(x_s, 0.95 if stage < 2 else 0.55, 0.15), mf.make_mat(Color(0.6, 0.45, 0.28)), Vector3(-12.0, 0.0, 0.0))

				var shield := CylinderMesh.new()
				shield.top_radius = 0.38
				shield.bottom_radius = 0.38
				shield.height = 0.10
				var sh_pos := Vector3(0.0, 0.85, -0.18) if stage < 2 else Vector3(0.0, 0.35, -0.2)
				var sh_rot := Vector3(90.0, 0.0, 0.0) if stage == 0 else Vector3(80.0, 15.0, 0.0)
				mf.add_mesh(root, shield, sh_pos, banner_mat, sh_rot)

		"SACRED_TOTEM":
			if stage == 3:
				var plinth := CylinderMesh.new()
				plinth.top_radius = 1.35
				plinth.bottom_radius = 1.65
				plinth.height = 0.32
				mf.add_mesh(root, plinth, Vector3(0.0, 0.16, 0.0), stone_mat)
				var toppled := CylinderMesh.new()
				toppled.top_radius = 0.36
				toppled.bottom_radius = 0.46
				toppled.height = 3.6
				mf.add_mesh(root, toppled, Vector3(0.0, 0.45, 0.6), char_mat, Vector3(90.0, 15.0, 0.0))
				var sk := SphereMesh.new()
				sk.radius = 0.20
				sk.height = 0.38
				var skull_mat: StandardMaterial3D = mf.make_mat(Color(0.76, 0.68, 0.58), 0.88)
				mf.add_mesh(root, sk, Vector3(-0.7, 0.2, 1.4), skull_mat)
			else:
				var plinth := CylinderMesh.new()
				plinth.top_radius = 1.35
				plinth.bottom_radius = 1.65
				plinth.height = 0.55
				mf.add_mesh(root, plinth, Vector3(0.0, 0.28, 0.0), stone_mat)

				var pole := CylinderMesh.new()
				pole.top_radius = 0.36
				pole.bottom_radius = 0.46
				pole.height = 3.8
				var p_rot := Vector3.ZERO if stage == 0 else (Vector3(0.0, 0.0, 6.0) if stage == 1 else Vector3(0.0, 0.0, 22.0))
				var p_pos := Vector3(0.0, 2.1, 0.0) if stage < 2 else Vector3(0.4, 1.9, 0.0)
				mf.add_mesh(root, pole, p_pos, dw_mat, p_rot)

				var cross := BoxMesh.new()
				cross.size = Vector3(1.85, 0.32, 0.32)
				var c_rot := Vector3.ZERO if stage == 0 else (Vector3(0.0, 0.0, 6.0) if stage == 1 else Vector3(0.0, 0.0, 36.0))
				var c_pos := Vector3(0.0, 3.15, 0.0) if stage == 0 else (Vector3(0.1, 3.1, 0.0) if stage == 1 else Vector3(0.7, 2.7, 0.0))
				mf.add_mesh(root, cross, c_pos, w_mat, c_rot)

				var skull_mat: StandardMaterial3D = mf.make_mat(Color(0.76, 0.68, 0.58), 0.88)
				var blood_mat: StandardMaterial3D = mf.make_mat(Color(0.45, 0.06, 0.06), 0.90)
				if stage < 2:
					for sx in [-0.75, 0.75]:
						var sk := SphereMesh.new()
						sk.radius = 0.20
						sk.height = 0.38
						mf.add_mesh(root, sk, Vector3(sx, 2.95, 0.16), skull_mat)
					var altar_stain := CylinderMesh.new()
					altar_stain.top_radius = 0.85
					altar_stain.bottom_radius = 0.95
					altar_stain.height = 0.06
					mf.add_mesh(root, altar_stain, Vector3(0.0, 0.58, 0.45), blood_mat)

				var spirit_gem := SphereMesh.new()
				spirit_gem.radius = 0.38 if stage < 2 else 0.22
				spirit_gem.height = 0.76 if stage < 2 else 0.44
				var gem_energy := 2.6 if stage == 0 else (1.4 if stage == 1 else 0.6)
				var glow_mat: StandardMaterial3D = mf.make_mat(faction_color, 0.2, faction_color, gem_energy)
				var gem_pos := Vector3(0.0, 4.15, 0.0) if stage == 0 else (Vector3(0.2, 4.05, 0.0) if stage == 1 else Vector3(1.1, 3.4, 0.0))
				mf.add_mesh(root, spirit_gem, gem_pos, glow_mat, Vector3.ZERO, "TotemSpirit")

		"CROP_FIELD":
			var soil := BoxMesh.new()
			soil.size = Vector3(5.0, 0.08, 4.0)
			var soil_mat: StandardMaterial3D = mf.make_mat(Color(0.32, 0.21, 0.13), 1.0, Color.BLACK, 0.0, 1.0, "ground")
			mf.add_mesh(root, soil, Vector3(0, 0.045, 0), soil_mat)
			_add_crop_rows(mf, root, stage)
			var ridge := BoxMesh.new()
			ridge.size = Vector3(0.52, 0.08, 3.64)
			for row in range(4 if stage < 2 else 2):
				var x := -1.62 + float(row) * 1.08
				mf.add_mesh(root, ridge, Vector3(x, 0.10, 0), ash_mat)

		"ANIMAL_PEN":
			var floor := BoxMesh.new()
			floor.size = Vector3(5.8, 0.07, 5.1)
			mf.add_mesh(root, floor, Vector3(0, 0.045, 0), ash_mat)
			var post := CylinderMesh.new()
			post.top_radius = 0.09
			post.bottom_radius = 0.16
			post.height = 1.0
			post.radial_segments = 5
			var rail := BoxMesh.new()
			rail.size = Vector3(5.5, 0.16, 0.20)
			if stage == 3:
				mf.add_mesh(root, rail, Vector3(0.3, 0.17, 0.6), char_mat, Vector3(0, 35, 0))
			else:
				for x in [-2.65, 2.65]:
					for z in [-2.35, 0.0, 2.35]:
						mf.add_mesh(root, post, Vector3(x, 0.5, z), dw_mat)
					mf.add_mesh(root, rail, Vector3(x, 0.52, 0), w_mat, Vector3(0, 90, 0))
				mf.add_mesh(root, rail, Vector3(0, 0.54, -2.35), w_mat)
				var gate_rail := BoxMesh.new()
				gate_rail.size = Vector3(1.35, 0.19, 0.18)
				for x in [-1.96, 1.96]:
					mf.add_mesh(root, gate_rail, Vector3(x, 0.52 if stage < 2 else 0.26, 2.35), w_mat)
				var trough := BoxMesh.new()
				trough.size = Vector3(1.46, 0.24, 0.55)
				mf.add_mesh(root, trough, Vector3(-1.2, 0.17, -1.68), th_mat)

		"SKY_ROOST":
			_build_sky_roost(mf, root, stage, {"wood": w_mat, "dark": dw_mat, "thatch": th_mat, "hide": hd_mat,
				"ash": ash_mat, "char": char_mat, "stone": stone_mat, "banner": banner_mat})

		"STORAGE_PIT":
			if stage == 3:
				var mound := CylinderMesh.new()
				mound.top_radius = 1.6
				mound.bottom_radius = 1.85
				mound.height = 0.22
				mf.add_mesh(root, mound, Vector3(0.0, 0.11, 0.0), stone_mat)
				var ash := CylinderMesh.new()
				ash.top_radius = 1.1
				ash.bottom_radius = 1.4
				ash.height = 0.08
				mf.add_mesh(root, ash, Vector3(0.0, 0.08, 0.0), ash_mat)
			else:
				var mound := CylinderMesh.new()
				mound.top_radius = 1.15
				mound.bottom_radius = 1.75
				mound.height = 1.05 if stage < 2 else 0.55
				mf.add_mesh(root, mound, Vector3(0.0, 0.52 if stage < 2 else 0.27, 0.0), stone_mat)

				var tarp := CylinderMesh.new()
				tarp.top_radius = 0.2
				tarp.bottom_radius = 1.45
				tarp.height = 0.9 if stage < 2 else 0.45
				var t_rot := Vector3.ZERO if stage == 0 else (Vector3(0.0, 0.0, 7.0) if stage == 1 else Vector3(12.0, 18.0, 0.0))
				mf.add_mesh(root, tarp, Vector3(0.0, 1.35 if stage < 2 else 0.65, 0.0), hd_mat, t_rot)

		"PALISADE_WALL":
			if stage == 3:
				for x in [-1.2, -0.6, 0.0, 0.6, 1.2]:
					var stub := CylinderMesh.new()
					stub.top_radius = 0.16
					stub.bottom_radius = 0.24
					stub.height = 0.45
					mf.add_mesh(root, stub, Vector3(x, 0.22, 0.0), char_mat)
				var beam := BoxMesh.new()
				beam.size = Vector3(2.6, 0.18, 0.25)
				mf.add_mesh(root, beam, Vector3(0.0, 0.1, 0.3), dw_mat, Vector3(0.0, 8.0, 0.0))
			else:
				var stakes := [-1.2, -0.6, 0.0, 0.6, 1.2]
				for idx in range(stakes.size()):
					var x: float = stakes[idx]
					if stage == 2 and (idx == 2 or idx == 3):
						var stub := CylinderMesh.new()
						stub.top_radius = 0.16
						stub.bottom_radius = 0.24
						stub.height = 0.75
						mf.add_mesh(root, stub, Vector3(x, 0.37, 0.0), char_mat)
					else:
						var stake := CylinderMesh.new()
						stake.top_radius = 0.14
						stake.bottom_radius = 0.24
						stake.height = 2.75 if stage == 0 else (2.35 if idx == 1 else 2.75)
						var s_rot := Vector3.ZERO
						if stage == 1 and idx == 0:
							s_rot = Vector3(0.0, 0.0, -8.0)
						elif stage == 2:
							s_rot = Vector3(12.0, 0.0, 16.0 if x > 0 else -16.0)
						mf.add_mesh(root, stake, Vector3(x, 1.37 if stage < 2 else 1.2, 0.0), w_mat, s_rot)

				var beam := BoxMesh.new()
				beam.size = Vector3(3.1, 0.26, 0.35) if stage < 2 else Vector3(1.6, 0.22, 0.30)
				var b_pos := Vector3(0.0, 1.4, 0.0) if stage < 2 else Vector3(-0.6, 0.9, 0.0)
				var b_rot := Vector3.ZERO if stage == 0 else (Vector3(0.0, 0.0, 4.0) if stage == 1 else Vector3(8.0, 0.0, -18.0))
				mf.add_mesh(root, beam, b_pos, dw_mat, b_rot)

		"WATCHTOWER":
			if stage == 3:
				for x in [-0.9, 0.9]:
					for z in [-0.9, 0.9]:
						var stump := CylinderMesh.new()
						stump.top_radius = 0.14
						stump.bottom_radius = 0.18
						stump.height = 0.55
						mf.add_mesh(root, stump, Vector3(x, 0.27, z), char_mat)
				var fallen_post := CylinderMesh.new()
				fallen_post.top_radius = 0.14
				fallen_post.bottom_radius = 0.18
				fallen_post.height = 3.2
				mf.add_mesh(root, fallen_post, Vector3(0.3, 0.18, -0.2), char_mat, Vector3(84.0, 35.0, 0.0))
				var broken_deck := BoxMesh.new()
				broken_deck.size = Vector3(1.8, 0.20, 1.5)
				mf.add_mesh(root, broken_deck, Vector3(-0.2, 0.12, 0.2), dw_mat, Vector3(8.0, 15.0, 0.0))
			else:
				var leg_h := 4.2 if stage == 0 else (3.9 if stage == 1 else 3.2)
				var leg_y := 2.1 if stage == 0 else (1.95 if stage == 1 else 1.6)
				for x in [-0.9, 0.9]:
					for z in [-0.9, 0.9]:
						if stage == 2 and x > 0 and z > 0:
							var stump := CylinderMesh.new()
							stump.top_radius = 0.14
							stump.bottom_radius = 0.18
							stump.height = 1.2
							mf.add_mesh(root, stump, Vector3(x, 0.6, z), char_mat)
							continue
						var leg := CylinderMesh.new()
						leg.top_radius = 0.14
						leg.bottom_radius = 0.18
						leg.height = leg_h
						var l_rot := Vector3.ZERO
						if stage == 1 and x < 0:
							l_rot = Vector3(3.0, 0.0, -3.0)
						elif stage == 2:
							l_rot = Vector3(10.0, 0.0, -12.0)
						mf.add_mesh(root, leg, Vector3(x, leg_y, z), w_mat, l_rot)

				var deck := BoxMesh.new()
				deck.size = Vector3(2.4, 0.25, 2.4)
				var d_pos := Vector3(0.0, 3.6, 0.0) if stage == 0 else (Vector3(-0.1, 3.4, 0.0) if stage == 1 else Vector3(-0.3, 2.7, 0.1))
				var d_rot := Vector3.ZERO if stage == 0 else (Vector3(3.0, 0.0, -2.0) if stage == 1 else Vector3(12.0, 0.0, -15.0))
				mf.add_mesh(root, deck, d_pos, dw_mat, d_rot)

				var parapet := BoxMesh.new()
				parapet.size = Vector3(2.45, 0.75, 0.18)
				var p_rot := d_rot
				var p_y_offset := 0.45
				mf.add_mesh(root, parapet, d_pos + Vector3(0.0, p_y_offset, 1.15), banner_mat, p_rot)
				if stage < 2:
					mf.add_mesh(root, parapet, d_pos + Vector3(0.0, p_y_offset, -1.15), banner_mat, p_rot)

		"BARRACKS":
			if stage == 3:
				var ring := CylinderMesh.new()
				ring.top_radius = 2.1
				ring.bottom_radius = 2.3
				ring.height = 0.12
				mf.add_mesh(root, ring, Vector3(0.0, 0.06, 0.0), stone_mat)
				var broken_post := CylinderMesh.new()
				broken_post.top_radius = 0.10
				broken_post.bottom_radius = 0.12
				broken_post.height = 1.4
				mf.add_mesh(root, broken_post, Vector3(-0.3, 0.1, 0.2), char_mat, Vector3(85.0, 40.0, 0.0))
				var d_head := SphereMesh.new()
				d_head.radius = 0.22
				mf.add_mesh(root, d_head, Vector3(0.6, 0.18, 0.5), th_mat)
			else:
				var ring := CylinderMesh.new()
				ring.top_radius = 2.1
				ring.bottom_radius = 2.3
				ring.height = 0.22 if stage < 2 else 0.14
				mf.add_mesh(root, ring, Vector3(0.0, 0.11 if stage < 2 else 0.07, 0.0), stone_mat)

				for x in [-1.5, 1.5]:
					var post := CylinderMesh.new()
					post.top_radius = 0.10
					post.bottom_radius = 0.12
					post.height = 2.3 if stage < 2 else 1.8
					var p_rot := Vector3.ZERO if stage == 0 else (Vector3(4.0, 0.0, -5.0) if stage == 1 else Vector3(18.0, 0.0, 12.0))
					mf.add_mesh(root, post, Vector3(x, 1.15 if stage < 2 else 0.9, -1.3), w_mat, p_rot)

				var awning := BoxMesh.new()
				awning.size = Vector3(3.4, 0.18, 1.4)
				var a_pos := Vector3(0.0, 2.25, -1.2) if stage == 0 else (Vector3(0.0, 2.05, -1.2) if stage == 1 else Vector3(0.0, 1.35, -1.2))
				var a_rot := Vector3(14.0, 0.0, 0.0) if stage == 0 else (Vector3(24.0, 0.0, -8.0) if stage == 1 else Vector3(38.0, 0.0, 16.0))
				mf.add_mesh(root, awning, a_pos, hd_mat, a_rot)

				var d_post := CylinderMesh.new()
				d_post.top_radius = 0.10
				d_post.bottom_radius = 0.12
				d_post.height = 1.65 if stage < 2 else 1.1
				var dp_rot := Vector3.ZERO if stage == 0 else (Vector3(8.0, 0.0, 0.0) if stage == 1 else Vector3(45.0, 20.0, 0.0))
				mf.add_mesh(root, d_post, Vector3(-0.9, 0.85 if stage < 2 else 0.5, 0.7), dw_mat, dp_rot)

				var d_bar := BoxMesh.new()
				d_bar.size = Vector3(0.95, 0.18, 0.18)
				var db_rot := dp_rot
				mf.add_mesh(root, d_bar, Vector3(-0.9, 1.35 if stage < 2 else 0.85, 0.7), w_mat, db_rot)

				var d_head := SphereMesh.new()
				d_head.radius = 0.22
				mf.add_mesh(root, d_head, Vector3(-0.9, 1.72 if stage < 2 else 1.15, 0.7), th_mat)

				var t_leg := CylinderMesh.new()
				t_leg.top_radius = 0.08
				t_leg.bottom_radius = 0.10
				t_leg.height = 1.3
				var tl_rot := Vector3.ZERO if stage == 0 else (Vector3(12.0, 0.0, 0.0) if stage == 1 else Vector3(75.0, 30.0, 0.0))
				var tl_pos := Vector3(1.1, 0.65, 0.8) if stage < 2 else Vector3(1.1, 0.25, 0.8)
				mf.add_mesh(root, t_leg, tl_pos, w_mat, tl_rot)

				var target_disc := CylinderMesh.new()
				target_disc.top_radius = 0.55
				target_disc.bottom_radius = 0.55
				target_disc.height = 0.22
				var td_rot := Vector3(82.0, 0.0, 0.0) if stage == 0 else (Vector3(70.0, 25.0, 0.0) if stage == 1 else Vector3(10.0, 45.0, 0.0))
				var td_pos := Vector3(1.1, 1.25, 0.8) if stage < 2 else Vector3(1.1, 0.18, 0.8)
				mf.add_mesh(root, target_disc, td_pos, th_mat, td_rot)

				var bullseye := CylinderMesh.new()
				bullseye.top_radius = 0.22
				bullseye.bottom_radius = 0.22
				bullseye.height = 0.26
				mf.add_mesh(root, bullseye, td_pos, banner_mat, td_rot)

		"SHAMAN_SHACK":
			var herb_mat: StandardMaterial3D = mf.make_mat(Color(0.24, 0.42, 0.22), 0.94, Color.BLACK, 0.0, 1.0, "hide")
			if stage == 3:
				var rubble_hut := CylinderMesh.new()
				rubble_hut.top_radius = 1.4
				rubble_hut.bottom_radius = 2.0
				rubble_hut.height = 0.25
				mf.add_mesh(root, rubble_hut, Vector3(0.0, 0.12, 0.0), char_mat)
				var spilled_cauldron := CylinderMesh.new()
				spilled_cauldron.top_radius = 0.38
				spilled_cauldron.bottom_radius = 0.46
				spilled_cauldron.height = 0.55
				mf.add_mesh(root, spilled_cauldron, Vector3(0.85, 0.22, 1.35), stone_mat, Vector3(0.0, 0.0, 90.0))
				var puddle := CylinderMesh.new()
				puddle.top_radius = 0.65
				puddle.bottom_radius = 0.75
				puddle.height = 0.04
				var puddle_mat: StandardMaterial3D = mf.make_mat(Color(0.18, 0.45, 0.25), 0.5, Color(0.15, 0.4, 0.2), 0.5)
				mf.add_mesh(root, puddle, Vector3(1.25, 0.03, 1.35), puddle_mat)
			else:
				var hut := CylinderMesh.new()
				hut.top_radius = 0.35 if stage < 2 else 0.45
				hut.bottom_radius = 1.95
				hut.height = 2.2 if stage == 0 else (2.0 if stage == 1 else 1.4)
				var h_rot := Vector3.ZERO if stage == 0 else (Vector3(4.0, 0.0, -3.0) if stage == 1 else Vector3(16.0, 0.0, -14.0))
				mf.add_mesh(root, hut, Vector3(0.0, 1.1 if stage == 0 else (1.0 if stage == 1 else 0.7), 0.0), hd_mat, h_rot)

				var cap := CylinderMesh.new()
				cap.top_radius = 0.18
				cap.bottom_radius = 1.45
				cap.height = 1.1 if stage < 2 else 0.6
				var cap_mat: StandardMaterial3D = char_mat if stage == 2 else herb_mat
				var cap_pos := Vector3(0.0, 1.85 if stage == 0 else (1.7 if stage == 1 else 1.1), 0.0)
				mf.add_mesh(root, cap, cap_pos, cap_mat, h_rot)

				if stage < 2:
					var mat_pad := BoxMesh.new()
					mat_pad.size = Vector3(1.3, 0.10, 1.9)
					mf.add_mesh(root, mat_pad, Vector3(-0.7, 0.06, 1.5), th_mat)

				var cauldron := CylinderMesh.new()
				cauldron.top_radius = 0.38
				cauldron.bottom_radius = 0.46
				cauldron.height = 0.55
				var c_rot := Vector3.ZERO if stage == 0 else (Vector3(6.0, 0.0, 0.0) if stage == 1 else Vector3(18.0, 0.0, 12.0))
				mf.add_mesh(root, cauldron, Vector3(0.85, 0.28, 1.35), stone_mat, c_rot)

				var brew := SphereMesh.new()
				brew.radius = 0.32
				brew.height = 0.28
				var brew_glow := 2.2 if stage == 0 else (1.4 if stage == 1 else 0.6)
				var brew_mat: StandardMaterial3D = mf.make_mat(Color(0.28, 0.92, 0.42), 0.3, Color(0.22, 0.88, 0.38), brew_glow)
				mf.add_mesh(root, brew, Vector3(0.85, 0.54 if stage < 2 else 0.48, 1.35), brew_mat, c_rot)

				if not is_blueprint:
					var sl := OmniLight3D.new()
					sl.name = "ShamanLight"
					sl.light_color = Color(0.38, 0.95, 0.48)
					sl.light_energy = 1.8 if stage == 0 else (1.2 if stage == 1 else 0.5)
					sl.omni_range = 10.0 if stage < 2 else 5.0
					sl.position = Vector3(0.85, 1.1 if stage < 2 else 0.8, 1.35)
					root.add_child(sl)

		"OUTPOST":
			if stage == 3:
				var deck := BoxMesh.new()
				deck.size = Vector3(2.8, 0.12, 2.5)
				mf.add_mesh(root, deck, Vector3(0.0, 0.06, 0.0), char_mat)
				for x in [-1.1, 1.1]:
					var stub := CylinderMesh.new()
					stub.top_radius = 0.10
					stub.bottom_radius = 0.13
					stub.height = 0.55
					mf.add_mesh(root, stub, Vector3(x, 0.26, -0.9), char_mat, Vector3(22.0, 0.0, 18.0 * signf(x)))
			else:
				var base := BoxMesh.new()
				base.size = Vector3(3.0, 0.16, 2.7)
				mf.add_mesh(root, base, Vector3(0.0, 0.08, 0.0), stone_mat)
				for x in [-1.25, 1.25]:
					for z in [-1.1, 1.1]:
						var post := CylinderMesh.new()
						post.top_radius = 0.10
						post.bottom_radius = 0.13
						post.height = 2.25 if stage < 2 else 1.75
						var p_rot := Vector3.ZERO if stage == 0 else (Vector3(5.0, 0.0, -4.0) if stage == 1 else Vector3(14.0, 0.0, 12.0))
						mf.add_mesh(root, post, Vector3(x, post.height * 0.5, z), w_mat, p_rot)
				var roof := BoxMesh.new()
				roof.size = Vector3(3.2, 0.20, 2.9)
				var r_pos := Vector3(0.0, 2.28, 0.0) if stage == 0 else (Vector3(0.0, 2.08, 0.0) if stage == 1 else Vector3(0.15, 1.45, 0.0))
				var r_rot := Vector3(6.0, 0.0, 0.0) if stage == 0 else (Vector3(14.0, 0.0, -8.0) if stage == 1 else Vector3(24.0, 0.0, 14.0))
				mf.add_mesh(root, roof, r_pos, th_mat, r_rot)
				if stage < 2:
					var banner_pole := CylinderMesh.new()
					banner_pole.top_radius = 0.05
					banner_pole.bottom_radius = 0.06
					banner_pole.height = 2.9
					mf.add_mesh(root, banner_pole, Vector3(1.35, 1.45, 1.05), dw_mat)
					var banner := BoxMesh.new()
					banner.size = Vector3(0.10, 0.65, 0.42)
					mf.add_mesh(root, banner, Vector3(1.35, 2.55, 1.26), banner_mat, Vector3.ZERO, "FactionTrim")

		"ARENA_PIT":
			var sand_mat: StandardMaterial3D = mf.make_mat(Color(0.56, 0.45, 0.30), 0.96, Color.BLACK, 0.0, 1.0, "ground")
			var bone_mat: StandardMaterial3D = mf.make_mat(Color(0.84, 0.79, 0.68), 0.85, Color.BLACK, 0.0, 1.0, "bone")
			var rope_mat: StandardMaterial3D = mf.make_mat(Color(0.62, 0.50, 0.30), 0.94, Color.BLACK, 0.0, 1.0, "hide")
			var brazier_corners := [
				Vector3(-4.3, 0.0, -4.3),
				Vector3(4.3, 0.0, -4.3),
				Vector3(-4.3, 0.0, 4.3),
				Vector3(4.3, 0.0, 4.3),
			]
			if stage == 3:
				var rubble_floor := CylinderMesh.new()
				rubble_floor.top_radius = 5.1
				rubble_floor.bottom_radius = 5.4
				rubble_floor.height = 0.06
				mf.add_mesh(root, rubble_floor, Vector3(0.0, 0.03, 0.0), ash_mat)
				for i in range(6):
					var ang := float(i) * TAU / 6.0 + 0.35
					var fallen := CylinderMesh.new()
					fallen.top_radius = 0.12
					fallen.bottom_radius = 0.16
					fallen.height = 1.3
					mf.add_mesh(root, fallen, Vector3(cos(ang) * 5.0, 0.14, sin(ang) * 5.0), char_mat, Vector3(84.0, rad_to_deg(ang) + 25.0, 0.0))
				for c_pos in brazier_corners:
					var base := CylinderMesh.new()
					base.top_radius = 0.36
					base.bottom_radius = 0.48
					base.height = 0.42
					mf.add_mesh(root, base, c_pos + Vector3(0.0, 0.21, 0.0), stone_mat)
			else:
				var ring_floor := CylinderMesh.new()
				ring_floor.top_radius = 5.25
				ring_floor.bottom_radius = 5.45
				ring_floor.height = 0.07
				mf.add_mesh(root, ring_floor, Vector3(0.0, 0.035, 0.0), ash_mat if stage == 2 else sand_mat)

				var center_stone := CylinderMesh.new()
				center_stone.top_radius = 1.85
				center_stone.bottom_radius = 2.05
				center_stone.height = 0.08
				mf.add_mesh(root, center_stone, Vector3(0.0, 0.04, 0.0), stone_mat)

				var arcs_deg := [
					[-70.0, -42.0, -14.0, 14.0, 42.0, 70.0],
					[110.0, 138.0, 166.0, 194.0, 222.0, 250.0],
				]
				var post_radius := 5.4
				for arc_idx in range(arcs_deg.size()):
					var arc: Array = arcs_deg[arc_idx]
					var arc_pts: Array[Vector3] = []
					for i in range(arc.size()):
						var ang_rad := deg_to_rad(float(arc[i]))
						var px := cos(ang_rad) * post_radius
						var pz := sin(ang_rad) * post_radius
						arc_pts.append(Vector3(px, 0.0, pz))

						var is_broken := (stage == 2 and i % 3 == 1)
						var post_h := 0.72 if is_broken else (1.68 if stage == 0 else (1.50 if stage == 1 else 1.25))
						var post_m := CylinderMesh.new()
						post_m.top_radius = 0.13
						post_m.bottom_radius = 0.18
						post_m.height = post_h
						var p_rot := Vector3.ZERO
						if stage == 1 and i % 2 == 1:
							p_rot = Vector3(5.0, 0.0, -4.0)
						elif stage == 2:
							p_rot = Vector3(12.0 if i % 2 == 0 else -10.0, 0.0, 8.0)
						mf.add_mesh(root, post_m, Vector3(px, post_h * 0.5, pz), w_mat, p_rot)

						if (i == 0 or i == arc.size() - 1) and not is_broken:
							if stage < 2:
								var cranium := SphereMesh.new()
								cranium.radius = 0.18
								cranium.height = 0.30
								mf.add_mesh(root, cranium, Vector3(px, post_h + 0.14, pz), bone_mat)
								var horn := BoxMesh.new()
								horn.size = Vector3(0.42, 0.06, 0.08)
								mf.add_mesh(root, horn, Vector3(px, post_h + 0.22, pz), bone_mat, Vector3(0.0, rad_to_deg(-ang_rad), 0.0))
								var sash := BoxMesh.new()
								sash.size = Vector3(0.10, 0.48, 0.26)
								mf.add_mesh(root, sash, Vector3(px * 0.96, post_h * 0.62, pz * 0.96), banner_mat, Vector3(0.0, rad_to_deg(-ang_rad), 0.0))

					for i in range(arc_pts.size() - 1):
						if stage == 1 and i == 2:
							continue
						if stage == 2 and i % 2 == 1:
							continue
						var p0: Vector3 = arc_pts[i]
						var p1: Vector3 = arc_pts[i + 1]
						var diff := p1 - p0
						var span := diff.length()
						var yaw_deg := rad_to_deg(-atan2(diff.z, diff.x))
						var mid := (p0 + p1) * 0.5
						for rail_y in [0.58, 1.06]:
							if stage == 2 and rail_y > 0.9:
								continue
							var rail_m := BoxMesh.new()
							rail_m.size = Vector3(span, 0.075, 0.075)
							var rail_rot := Vector3(0.0, yaw_deg, -5.0 if stage == 1 else (10.0 if stage == 2 else 0.0))
							mf.add_mesh(root, rail_m, Vector3(mid.x, rail_y, mid.z), char_mat if stage == 2 else rope_mat, rail_rot)

				for b_idx in range(brazier_corners.size()):
					var c_pos: Vector3 = brazier_corners[b_idx]
					var ped := CylinderMesh.new()
					ped.top_radius = 0.35
					ped.bottom_radius = 0.48
					ped.height = 0.95 if stage < 2 else 0.72
					mf.add_mesh(root, ped, c_pos + Vector3(0.0, ped.height * 0.5, 0.0), stone_mat)
					var basin := CylinderMesh.new()
					basin.top_radius = 0.48
					basin.bottom_radius = 0.32
					basin.height = 0.24
					mf.add_mesh(root, basin, c_pos + Vector3(0.0, ped.height + 0.08, 0.0), stone_mat)
					_add_arena_brazier_effect(mf, root, c_pos + Vector3(0.0, ped.height + 0.34, 0.0), stage, b_idx, not is_blueprint)




static func build_wildlife_mesh(mf: Node, animal_type: String, region: String = "", regional_species: String = "") -> Node3D:
	var root := Node3D.new()
	root.name = "AnimalVisual"

	var anim_pivot := Node3D.new()
	anim_pivot.name = "AnimalPivot"
	anim_pivot.rotation_degrees.y = 180.0
	root.add_child(anim_pivot)
	if not regional_species.is_empty():
		var reg_path := RegionalWildlife.glb_path_for(regional_species)
		if not reg_path.is_empty():
			var reg_model := _instantiate_model(reg_path)
			if reg_model != null:
				var reg_player := reg_model.find_child("AnimationPlayer", true, false) as AnimationPlayer
				if reg_player != null:
					reg_player.name = "BiteAnimation"
				_apply_psx_glb_materials(reg_model)
				reg_model.rotation.y = PI
				anim_pivot.add_child(reg_model)
				return root
	var model_key: String = WINTER_WILDLIFE.get(animal_type, WILDLIFE_MODELS.get(animal_type, "apex_" + animal_type.to_lower() if APEX_BLOCKOUTS.has(animal_type) else ""))
	if animal_type == "TRICERATOPS" and TRICERATOPS_REGIONAL_MODELS.has(region):
		model_key = str(TRICERATOPS_REGIONAL_MODELS[region])
	if not model_key.is_empty():
		var model := _instantiate_model("res://assets/models/wildlife/%s.glb" % model_key)
		if model != null:
			var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
			if player != null and (player.has_animation(&"Bite") or player.has_animation(&"Idle")):
				player.name = "BiteAnimation"
				_apply_psx_glb_materials(model)
				model.rotation.y = PI  # The existing procedural pivot turns +Z models around.
				anim_pivot.add_child(model)
				if Farming.BLOCKOUT_SEATS.has(animal_type):
					var glb_seat := model.find_child("Seat", true, false)
					if glb_seat != null:
						glb_seat.name = "GlbSeat"
					var seat := Marker3D.new()
					seat.name = "Seat"
					seat.position = anim_pivot.basis.inverse() * (Farming.BLOCKOUT_SEATS[animal_type] as Vector3)
					anim_pivot.add_child(seat)
				if APEX_BLOCKOUTS.has(animal_type) and model.find_children("HitZone_*", "MeshInstance3D", true, false).is_empty():
					_add_imported_apex_zones(model)
				return root
			model.free()

	if Farming.BLOCKOUT_SEATS.has(animal_type):
		_build_mount_blockout(mf, anim_pivot, animal_type)
		return root
	if APEX_BLOCKOUTS.has(animal_type):
		_build_apex_blockout(mf, anim_pivot, animal_type)
		return root

	match animal_type:
		"DEER":
			var mat: StandardMaterial3D = mf.make_mat(Color(0.68, 0.48, 0.28), 0.85)
			var body := CapsuleMesh.new()
			body.radius = 0.32
			body.height = 1.25
			mf.add_mesh(anim_pivot, body, Vector3(0.0, 0.88, 0.0), mat, Vector3(90.0, 0.0, 0.0))
			var head := SphereMesh.new()
			head.radius = 0.22
			mf.add_mesh(anim_pivot, head, Vector3(0.0, 1.38, 0.65), mat)
			var ant_mat: StandardMaterial3D = mf.make_mat(Color(0.85, 0.80, 0.70), 0.7)
			var ant := CylinderMesh.new()
			ant.top_radius = 0.03
			ant.bottom_radius = 0.05
			ant.height = 0.55
			mf.add_mesh(anim_pivot, ant, Vector3(-0.14, 1.68, 0.62), ant_mat, Vector3(-15.0, 0.0, 22.0))
			mf.add_mesh(anim_pivot, ant, Vector3(0.14, 1.68, 0.62), ant_mat, Vector3(-15.0, 0.0, -22.0))
			for x in [-0.18, 0.18]:
				for z in [-0.36, 0.36]:
					var leg := CylinderMesh.new()
					leg.top_radius = 0.06
					leg.bottom_radius = 0.04
					leg.height = 0.72
					mf.add_mesh(anim_pivot, leg, Vector3(x, 0.36, z), mat)

		"BOAR", "SLATEBACK_BOAR":
			var mat: StandardMaterial3D = mf.make_mat(Color(0.38, 0.28, 0.24), 0.92)
			var body := SphereMesh.new()
			body.radius = 0.45
			body.height = 1.05
			mf.add_mesh(anim_pivot, body, Vector3(0.0, 0.62, 0.0), mat, Vector3(90.0, 0.0, 0.0))
			var tusk := PrismMesh.new()
			tusk.size = Vector3(0.06, 0.22, 0.06)
			var tusk_mat: StandardMaterial3D = mf.make_mat(Color(0.95, 0.92, 0.85), 0.4)
			mf.add_mesh(anim_pivot, tusk, Vector3(-0.18, 0.58, 0.56), tusk_mat, Vector3(45.0, 0.0, 0.0))
			mf.add_mesh(anim_pivot, tusk, Vector3(0.18, 0.58, 0.56), tusk_mat, Vector3(45.0, 0.0, 0.0))

		"WOLF", "REEDJAW":
			var mat: StandardMaterial3D = mf.make_mat(Color(0.45, 0.47, 0.50), 0.88)
			var body := CapsuleMesh.new()
			body.radius = 0.28
			body.height = 1.15
			mf.add_mesh(anim_pivot, body, Vector3(0.0, 0.68, 0.0), mat, Vector3(90.0, 0.0, 0.0))
			var head := BoxMesh.new()
			head.size = Vector3(0.32, 0.30, 0.46)
			mf.add_mesh(anim_pivot, head, Vector3(0.0, 0.88, 0.66), mat)

		"SABERTOOTH":
			var mat: StandardMaterial3D = mf.make_mat(Color(0.84, 0.64, 0.28), 0.82)
			var body := CapsuleMesh.new()
			body.radius = 0.38
			body.height = 1.48
			mf.add_mesh(anim_pivot, body, Vector3(0.0, 0.80, 0.0), mat, Vector3(90.0, 0.0, 0.0))
			var head := SphereMesh.new()
			head.radius = 0.30
			mf.add_mesh(anim_pivot, head, Vector3(0.0, 1.05, 0.82), mat)
			var fang := PrismMesh.new()
			fang.size = Vector3(0.05, 0.26, 0.05)
			var fang_mat: StandardMaterial3D = mf.make_mat(Color(0.98, 0.95, 0.90), 0.3)
			mf.add_mesh(anim_pivot, fang, Vector3(-0.12, 0.82, 1.05), fang_mat, Vector3(175.0, 0.0, 0.0))
			mf.add_mesh(anim_pivot, fang, Vector3(0.12, 0.82, 1.05), fang_mat, Vector3(175.0, 0.0, 0.0))

		"MAMMOTH":
			var fur: StandardMaterial3D = mf.make_mat(Color(0.34, 0.22, 0.14), 0.96)
			var body := SphereMesh.new()
			body.radius = 1.35
			body.height = 3.2
			mf.add_mesh(anim_pivot, body, Vector3(0.0, 1.95, 0.0), fur, Vector3(90.0, 0.0, 0.0))
			var head := SphereMesh.new()
			head.radius = 0.85
			mf.add_mesh(anim_pivot, head, Vector3(0.0, 2.45, 1.55), fur)
			var trunk := CylinderMesh.new()
			trunk.top_radius = 0.22
			trunk.bottom_radius = 0.12
			trunk.height = 1.55
			mf.add_mesh(anim_pivot, trunk, Vector3(0.0, 1.55, 2.25), fur, Vector3(22.0, 0.0, 0.0))
			var ivory: StandardMaterial3D = mf.make_mat(Color(0.95, 0.92, 0.84), 0.45)
			var tusk := CylinderMesh.new()
			tusk.top_radius = 0.06
			tusk.bottom_radius = 0.14
			tusk.height = 1.9
			mf.add_mesh(anim_pivot, tusk, Vector3(-0.55, 1.75, 2.35), ivory, Vector3(68.0, -18.0, 0.0))
			mf.add_mesh(anim_pivot, tusk, Vector3(0.55, 1.75, 2.35), ivory, Vector3(68.0, 18.0, 0.0))
			for x in [-0.7, 0.7]:
				for z in [-0.85, 0.85]:
					var leg := CylinderMesh.new()
					leg.top_radius = 0.34
					leg.bottom_radius = 0.30
					leg.height = 1.5
					mf.add_mesh(anim_pivot, leg, Vector3(x, 0.75, z), fur)

		"CAVE_BEAR", "SANDJAW_TYRANNOSAURUS":
			var fur: StandardMaterial3D = mf.make_mat(Color(0.28, 0.20, 0.16), 0.95)
			var body := SphereMesh.new()
			body.radius = 0.95
			body.height = 2.2
			mf.add_mesh(anim_pivot, body, Vector3(0.0, 1.25, 0.0), fur, Vector3(85.0, 0.0, 0.0))
			var head := SphereMesh.new()
			head.radius = 0.56
			mf.add_mesh(anim_pivot, head, Vector3(0.0, 1.72, 1.15), fur)
			for x in [-0.52, 0.52]:
				for z in [-0.65, 0.65]:
					var leg := CylinderMesh.new()
					leg.top_radius = 0.26
					leg.bottom_radius = 0.24
					leg.height = 1.0
					mf.add_mesh(anim_pivot, leg, Vector3(x, 0.50, z), fur)

	return root


static func _get_triceratops_mesh(mf: Node, body: Vector3, body_size: Vector3, head: Vector3, head_size: Vector3,
		coat: Material, trim: Material, ivory: Material) -> ArrayMesh:
	if _triceratops_mesh != null:
		return _triceratops_mesh
	var bulb := SphereMesh.new()
	bulb.height = 2.0
	bulb.radius = 1.0
	bulb.radial_segments = 9
	bulb.rings = 4
	var st_coat := SurfaceTool.new()
	var st_trim := SurfaceTool.new()
	var st_ivory := SurfaceTool.new()
	st_coat.begin(Mesh.PRIMITIVE_TRIANGLES)
	st_trim.begin(Mesh.PRIMITIVE_TRIANGLES)
	st_ivory.begin(Mesh.PRIMITIVE_TRIANGLES)
	var add_bulb := func(st: SurfaceTool, at: Vector3, dimensions: Vector3) -> void:
		st.append_from(bulb, 0, Transform3D(Basis.from_scale(dimensions * 0.5), at))
	var add_taper := func(st: SurfaceTool, base: Vector3, tip: Vector3, radius: float) -> void:
		var taper := CylinderMesh.new()
		taper.top_radius = 0.0
		taper.bottom_radius = radius
		taper.height = base.distance_to(tip)
		taper.radial_segments = 6
		st.append_from(taper, 0, Transform3D(Basis(Quaternion(Vector3.UP, (tip - base).normalized())), base.lerp(tip, 0.5)))
	add_bulb.call(st_coat, body, body_size)
	add_bulb.call(st_coat, head, head_size)
	for side in [-1.0, 1.0]:
		for row in [-1.0, 1.0]:
			var leg := Vector3(body_size.x * side * 0.37, body.y * 0.42, float(row) * body_size.z * 0.29)
			var leg_size := Vector3(body_size.x * 0.27, body.y * 0.88, body_size.x * 0.28)
			add_bulb.call(st_coat, leg, leg_size)
		add_taper.call(st_ivory, head + Vector3(side * 0.35, 0.27, 0.26), Vector3(side * 0.38, 1.95, 2.17), 0.15)
	add_bulb.call(st_trim, Vector3(0, 1.68, 1.06), Vector3(1.66, 1.12, 0.38))
	add_taper.call(st_ivory, Vector3(0, 1.36, 1.85), Vector3(0, 1.66, 2.16), 0.13)
	add_taper.call(st_coat, Vector3(0, 1.20, -1.07), Vector3(0, 0.77, -2.09), 0.31)
	var mesh := ArrayMesh.new()
	st_coat.commit(mesh)
	mesh.surface_set_material(0, coat)
	st_trim.commit(mesh)
	mesh.surface_set_material(1, trim)
	st_ivory.commit(mesh)
	mesh.surface_set_material(2, ivory)
	_triceratops_mesh = mesh
	return _triceratops_mesh


static func _build_mount_blockout(mf: Node, pivot: Node3D, species: String) -> void:
	var triceratops := species == "TRICERATOPS"
	var pterosaur := species == "AZHDARCHID"
	var coat: Material = mf.make_mat(Color("746e50") if triceratops else (Color("876654") if pterosaur else Color("373333")))
	var trim: Material = mf.make_mat(Color("ad775a") if triceratops else (Color("463633") if pterosaur else Color("726c65")))
	var ivory: Material = mf.make_mat(Color("cebb91"))
	var body := Vector3(0, 1.27, 0) if triceratops else (Vector3(0, 1.22, 0) if pterosaur else Vector3(0, 0.86, 0))
	var body_size := Vector3(1.60, 1.06, 2.65) if triceratops else (Vector3(1.15, 0.94, 1.65) if pterosaur else Vector3(0.86, 0.73, 1.26))
	var head := Vector3(0, 1.43, 1.51) if triceratops else (Vector3(0, 2.35, 0.86) if pterosaur else Vector3(0, 1.35, 0.55))
	var head_size := Vector3(1.16, 0.82, 0.93) if triceratops else (Vector3(0.38, 0.40, 0.65) if pterosaur else Vector3(0.31, 0.37, 0.40))
	if triceratops:
		var mi := MeshInstance3D.new()
		mi.name = "TriceratopsBody"
		mi.mesh = _get_triceratops_mesh(mf, body, body_size, head, head_size, coat, trim, ivory)
		pivot.add_child(mi)
		_add_zone_marker(pivot, "Body", body_size * 0.92, body)
		_add_zone_marker(pivot, "Head", head_size, head)
		for side in [-1.0, 1.0]:
			var side_name := "L" if side < 0.0 else "R"
			for row in [-1.0, 1.0]:
				var leg := Vector3(body_size.x * side * 0.37, body.y * 0.42, float(row) * body_size.z * 0.29)
				var leg_size := Vector3(body_size.x * 0.27, body.y * 0.88, body_size.x * 0.28)
				var limb := ("Fore_" if row > 0.0 else "Hind_") + side_name
				_add_zone_marker(pivot, "Legs_" + limb, leg_size, leg)
		var tri_seat := Marker3D.new()
		tri_seat.name = "Seat"
		tri_seat.position = pivot.basis.inverse() * (Farming.BLOCKOUT_SEATS[species] as Vector3)
		pivot.add_child(tri_seat)
		return
	_apex_shape(mf, pivot, body, body_size, coat)
	_add_zone_marker(pivot, "Body", body_size * 0.92, body)
	# A flyer stretches its neck from this hinge in the air.
	var front := pivot
	var hinge := Vector3.ZERO
	if not triceratops:
		hinge = body.lerp(head, 0.25)
		front = Node3D.new()
		front.name = "FlightNeck"
		front.position = hinge
		pivot.add_child(front)
	_apex_shape(mf, front, head - hinge, head_size, coat if triceratops else trim)
	_add_zone_marker(front, "Head", head_size, head - hinge)
	for side in [-1.0, 1.0]:
		var side_name := "L" if side < 0.0 else "R"
		for row in ([-1.0, 1.0] if triceratops or pterosaur else [0.0]):
			var leg := Vector3(body_size.x * side * 0.37, body.y * 0.42, float(row) * body_size.z * 0.29)
			var leg_size := Vector3(body_size.x * 0.27, body.y * 0.88, body_size.x * 0.28)
			_apex_shape(mf, pivot, leg, leg_size, coat)
			var limb := ("Fore_" if row > 0.0 else "Hind_") + side_name
			_add_zone_marker(pivot, "Legs_" + limb, leg_size, leg)
		if triceratops:
			_mount_taper(mf, pivot, head + Vector3(side * 0.35, 0.27, 0.26),
				Vector3(side * 0.38, 1.95, 2.17), 0.15, ivory)
		else:
			var wing := _apex_shape(mf, pivot, body + Vector3(side * body_size.x * 0.47, -0.05, -0.14),
				Vector3(0.31, 0.57, body_size.z * 1.32), trim)
			wing.rotation_degrees.z = side * 22.0
			wing.name = "FoldedWing_" + side_name
			_add_spread_wing(mf, pivot, body + Vector3(side * body_size.x * 0.36, body_size.y * 0.16, 0.0),
				side, 4.3 if pterosaur else 2.4, body_size.z * (0.86 if pterosaur else 0.96), coat, trim)
	if triceratops:
		_apex_shape(mf, pivot, Vector3(0, 1.68, 1.06), Vector3(1.66, 1.12, 0.38), trim)
		_mount_taper(mf, pivot, Vector3(0, 1.36, 1.85), Vector3(0, 1.66, 2.16), 0.13, ivory)
		_mount_taper(mf, pivot, Vector3(0, 1.20, -1.07), Vector3(0, 0.77, -2.09), 0.31, coat)
	else:
		var neck := _apex_shape(mf, front, body.lerp(head, 0.64) - hinge, Vector3(head_size.x, body.distance_to(head), head_size.x), coat)
		neck.rotation.x = atan2(head.z - body.z, head.y - body.y)
		var bill := head - hinge + Vector3(0, -0.06, head_size.z * 0.32)
		_mount_taper(mf, front, bill, bill + Vector3(0, -0.11, 0.80 if pterosaur else 0.31), 0.17 if pterosaur else 0.10, ivory)
		if pterosaur:
			_mount_taper(mf, front, head - hinge + Vector3(0, 0.10, -0.17), head - hinge + Vector3(0, 0.36, -0.59), 0.12, trim)
	var seat_offset: Vector3 = Farming.BLOCKOUT_SEATS[species]
	var seat := Marker3D.new()
	seat.name = "Seat"
	seat.position = pivot.basis.inverse() * seat_offset
	pivot.add_child(seat)


## A wing for flight, hinged at the shoulder and hidden on the ground.
static func _add_spread_wing(mf: Node, pivot: Node3D, shoulder: Vector3, side: float, span: float, chord: float,
		arm: Material, membrane: Material) -> void:
	var wing := Node3D.new()
	wing.name = "FlightWing_" + ("L" if side < 0.0 else "R")
	wing.position = shoulder
	wing.visible = false
	pivot.add_child(wing)
	_apex_shape(mf, wing, Vector3(side * span * 0.27, 0.0, 0.0), Vector3(span * 0.62, 0.12, chord), membrane)
	_apex_shape(mf, wing, Vector3(side * span * 0.71, 0.02, -chord * 0.10), Vector3(span * 0.58, 0.09, chord * 0.62), membrane)
	_mount_taper(mf, wing, Vector3(0.0, 0.05, chord * 0.30), Vector3(side * span, 0.06, chord * 0.10), 0.11, arm)


static func _build_sky_roost(mf: Node, root: Node3D, stage: int, mats: Dictionary) -> void:
	var base := CylinderMesh.new()
	base.top_radius = 2.2
	base.bottom_radius = 2.6
	base.height = 0.5
	base.radial_segments = 9
	mf.add_mesh(root, base, Vector3(0, 0.25, 0), mats["stone"])
	var mast := CylinderMesh.new()
	mast.top_radius = 0.20
	mast.bottom_radius = 0.42
	mast.height = 1.4 if stage == 3 else 5.2
	mast.radial_segments = 7
	mf.add_mesh(root, mast, Vector3(0, 0.5 + mast.height * 0.5, 0), mats["char"] if stage == 3 else mats["dark"])
	if stage == 3:
		var fallen := BoxMesh.new()
		fallen.size = Vector3(3.6, 0.22, 0.24)
		mf.add_mesh(root, fallen, Vector3(0.8, 0.62, 0.9), mats["char"], Vector3(0, 32, 6))
		return
	var arm := CylinderMesh.new()
	arm.top_radius = 0.10
	arm.bottom_radius = 0.17
	arm.height = 2.9
	arm.radial_segments = 5
	var rest := BoxMesh.new()
	rest.size = Vector3(1.5, 0.18, 0.22)
	var brace := CylinderMesh.new()
	brace.top_radius = 0.08
	brace.bottom_radius = 0.11
	brace.height = 2.5
	brace.radial_segments = 5
	var pad := CylinderMesh.new()
	pad.top_radius = 0.72
	pad.bottom_radius = 0.80
	pad.height = 0.16
	pad.radial_segments = 8
	# One perch per flyer. A badly damaged Roost has lost two of them.
	for i in range(4 if stage < 2 else 2):
		var angle := TAU * (float(i) + 0.5) / 4.0
		var out := Vector3(sin(angle), 0.0, cos(angle))
		var level := 2.5 + 0.7 * float(i % 2)
		var beam: MeshInstance3D = mf.add_mesh(root, arm, out * 1.45 + Vector3.UP * level, mats["wood"])
		beam.quaternion = Quaternion(Vector3.UP, out)
		var strut: MeshInstance3D = mf.add_mesh(root, brace, out * 1.15 + Vector3.UP * (level - 1.0), mats["dark"])
		strut.quaternion = Quaternion(Vector3.UP, (out * 1.8 + Vector3.UP * 1.6).normalized())
		mf.add_mesh(root, rest, out * 2.8 + Vector3.UP * level, mats["wood"], Vector3(0, rad_to_deg(angle), 0))
		mf.add_mesh(root, pad, out * 1.5 + Vector3.UP * 0.58, mats["thatch"])
	var crown := CylinderMesh.new()
	crown.top_radius = 0.08
	crown.bottom_radius = 0.62
	crown.height = 0.9
	crown.radial_segments = 7
	if stage < 2:
		mf.add_mesh(root, crown, Vector3(0, 6.0, 0), mats["thatch"])
	var banner := BoxMesh.new()
	banner.size = Vector3(0.06, 1.2, 0.7)
	mf.add_mesh(root, banner, Vector3(0, 4.6, 0.55), mats["banner"])


static func _mount_taper(mf: Node, parent: Node3D, base: Vector3, tip: Vector3, radius: float, material: Material) -> void:
	var taper := CylinderMesh.new()
	taper.top_radius = 0.0
	taper.bottom_radius = radius
	taper.height = base.distance_to(tip)
	taper.radial_segments = 6
	var part: MeshInstance3D = mf.add_mesh(parent, taper, base.lerp(tip, 0.5), material)
	part.quaternion = Quaternion(Vector3.UP, (tip - base).normalized())


static func build_flyer_nest(mf: Node, species: String) -> Node3D:
	var nest := Node3D.new()
	nest.name = "Nest"
	var radius := 1.26 if species == "AZHDARCHID" else 0.87
	var twigs: Material = mf.make_mat(Color("66533b"))
	var branch := BoxMesh.new()
	branch.size = Vector3(radius * 0.91, 0.12, 0.16)
	for i in range(9):
		var angle := TAU * float(i) / 9.0
		mf.add_mesh(nest, branch, Vector3(sin(angle) * radius, 0.12, cos(angle) * radius), twigs,
			Vector3(0.0, rad_to_deg(angle), 0.0))
	return nest


static func _build_apex_blockout(mf: Node, pivot: Node3D, species: String) -> void:
	var profile: Array = APEX_BLOCKOUTS[species]
	var coat: Material = mf.make_mat(profile[0], 0.93)
	var pale: Material = mf.make_mat(Color("c6ad87"), 0.87)
	var body_size: Vector3 = profile[1]
	var h: float = profile[2]
	var style: String = profile[3]
	var body := Vector3(0, h, 0)
	var head := Vector3(0, h * (1.53 if style == "antlers" or style == "beak" else 1.06), body_size.z * 0.54)
	var head_size := Vector3(body_size.x * 0.65, body_size.y * 0.57, body_size.z * 0.37)
	_apex_shape(mf, pivot, body, body_size, coat)
	_apex_shape(mf, pivot, head, head_size, coat)
	_apex_shape(mf, pivot, body.lerp(head, 0.66), head_size * 0.85, coat)
	var skeleton := Skeleton3D.new()
	pivot.add_child(skeleton)
	_apex_zone(skeleton, "Body", "Body", body, body_size * 0.80)
	_apex_zone(skeleton, "Head", "Head", head, head_size * 0.93)
	var pairs := [-0.76, 0.78] if style != "beak" else [0.0]
	for i in range(pairs.size()):
		for side in [-1.0, 1.0]:
			var leg := Vector3(body_size.x * 0.34 * side, h * 0.43, body_size.z * 0.42 * pairs[i])
			var leg_size := Vector3(body_size.x * 0.23, h * 0.89, body_size.x * 0.27)
			_apex_shape(mf, pivot, leg, leg_size, coat)
			var suffix := ("Fore." if i == 1 else "Hind.") + ("L" if side < 0 else "R")
			_apex_zone(skeleton, suffix, "Legs_" + suffix.replace(".", "_"), leg, leg_size * 1.14)
	if style == "snout" or style == "beak" or style == "shell":
		var snout := head + Vector3(0, -head_size.y * 0.18, head_size.z * 0.51)
		_apex_shape(mf, pivot, snout, head_size * Vector3(0.69, 0.57, 0.95), pale)
	if style == "shell":
		_apex_shape(mf, pivot, body + Vector3.UP * body_size.y * 0.29, body_size * Vector3(1.15, 0.83, 1.0), coat)
	elif style == "horns" or style == "antlers" or style == "fangs":
		for side in [-1.0, 1.0]:
			var horn := PrismMesh.new()
			horn.size = head_size * Vector3(0.38, 1.30, 0.32)
			var above := -1.0 if style == "fangs" else 1.0
			mf.add_mesh(pivot, horn, head + Vector3(side * head_size.x * 0.55, above * head_size.y * 0.68, 0), pale,
				Vector3(0, 0, -side * 28.0 if above > 0.0 else 180.0))
	if style in ["beak", "snout", "fangs"]:
		var tail := _apex_shape(mf, pivot, body + Vector3(0, -0.1, -body_size.z * 0.68),
			body_size * Vector3(0.34, 0.36, 0.76), coat)
		tail.rotation.x = 0.18


static func _apex_shape(mf: Node, parent: Node3D, at: Vector3, dimensions: Vector3, material: Material) -> MeshInstance3D:
	var bulb := SphereMesh.new()
	bulb.height = 2.0
	bulb.radius = 1.0
	bulb.radial_segments = 9
	bulb.rings = 4
	return mf.add_mesh(parent, bulb, at, material, Vector3.ZERO, "", dimensions * 0.5)


static func _apex_zone(skeleton: Skeleton3D, bone: String, zone: String, center: Vector3, size: Vector3) -> void:
	var index := skeleton.add_bone(bone)
	skeleton.set_bone_rest(index, Transform3D(Basis.IDENTITY, center))
	skeleton.set_bone_pose_position(index, center)
	_attach_zone(skeleton, index, zone, size)


static func _add_imported_apex_zones(model: Node3D) -> void:
	# Earlier Embercrest rigs already supply the anchors. W6 exports replace these fallback boxes.
	var skeleton := model.find_children("*", "Skeleton3D", true, false)
	if skeleton.is_empty():
		return
	var rig := skeleton[0] as Skeleton3D
	for i in range(rig.get_bone_count()):
		var key := rig.get_bone_name(i)
		if key == "Body":
			_attach_zone(rig, i, "Body", Vector3(0.66, 0.65, 1.25))
		elif key == "Head":
			_attach_zone(rig, i, "Head", Vector3(0.4, 0.44, 0.63))
		elif key.begins_with("UpperHind."):
			_attach_zone(rig, i, "Legs_" + key.replace(".", "_"), Vector3(0.29, 0.58, 0.32))


static func _attach_zone(skeleton: Skeleton3D, index: int, zone: String, size: Vector3) -> void:
	var attachment := BoneAttachment3D.new()
	skeleton.add_child(attachment)
	attachment.bone_idx = index
	_add_zone_marker(attachment, zone, size)


static func _add_zone_marker(parent: Node3D, zone: String, size: Vector3, center: Vector3 = Vector3.ZERO) -> void:
	var marker := MeshInstance3D.new()
	marker.position = center
	var box := BoxMesh.new()
	box.size = size
	marker.mesh = box
	marker.name = "HitZone_" + zone
	marker.hide()
	parent.add_child(marker)


static func build_resource_node_mesh(mf: Node, node_type: String) -> Node3D:
	var root := Node3D.new()
	root.name = "ResourceVisual"
	if RESOURCE_MODELS.has(node_type):
		var model := build_environment_mesh(RESOURCE_MODELS[node_type])
		if model != null:
			root.add_child(model)
			return root

	match node_type:
		"TREE":
			var trunk_mat: StandardMaterial3D = mf.make_mat(Color(0.42, 0.27, 0.15), 0.92)
			var leaf_mat: StandardMaterial3D = mf.make_mat(Color(0.18, 0.44, 0.19), 0.88)
			var trunk := CylinderMesh.new()
			trunk.top_radius = 0.22
			trunk.bottom_radius = 0.34
			trunk.height = 2.8
			mf.add_mesh(root, trunk, Vector3(0.0, 1.4, 0.0), trunk_mat)
			var cone1 := CylinderMesh.new()
			cone1.top_radius = 0.15
			cone1.bottom_radius = 1.65
			cone1.height = 2.4
			mf.add_mesh(root, cone1, Vector3(0.0, 3.2, 0.0), leaf_mat)
			var cone2 := CylinderMesh.new()
			cone2.top_radius = 0.05
			cone2.bottom_radius = 1.25
			cone2.height = 2.1
			mf.add_mesh(root, cone2, Vector3(0.0, 4.5, 0.0), leaf_mat)

		"STONE":
			var stone_mat: StandardMaterial3D = mf.make_mat(Color(0.52, 0.52, 0.50), 0.86)
			var rock := SphereMesh.new()
			rock.radius = 1.25
			rock.height = 1.65
			mf.add_mesh(root, rock, Vector3(0.0, 0.65, 0.0), stone_mat)
			var rock2 := BoxMesh.new()
			rock2.size = Vector3(1.1, 0.95, 1.0)
			mf.add_mesh(root, rock2, Vector3(0.7, 0.48, 0.4), stone_mat, Vector3(10.0, 28.0, -8.0))

		"FLINT":
			var flint_mat: StandardMaterial3D = mf.make_mat(Color(0.18, 0.20, 0.26), 0.35)
			for i in range(4):
				var shard := PrismMesh.new()
				shard.size = Vector3(0.85, 1.45, 0.65)
				var ang := float(i) * 1.4
				mf.add_mesh(root, shard, Vector3(cos(ang) * 0.45, 0.62, sin(ang) * 0.45), flint_mat, Vector3(12.0, float(i) * 45.0, 8.0))

		"BERRY_BUSH":
			var bush_mat: StandardMaterial3D = mf.make_mat(Color(0.22, 0.50, 0.20), 0.88)
			var berry_mat: StandardMaterial3D = mf.make_mat(Color(0.82, 0.15, 0.25), 0.4)
			var bush := SphereMesh.new()
			bush.radius = 0.85
			bush.height = 1.15
			mf.add_mesh(root, bush, Vector3(0.0, 0.52, 0.0), bush_mat)
			for b_pos in [Vector3(0.45, 0.8, 0.4), Vector3(-0.4, 0.75, 0.45), Vector3(0.15, 0.95, -0.38)]:
				var berry := SphereMesh.new()
				berry.radius = 0.14
				mf.add_mesh(root, berry, b_pos, berry_mat)

		"CAVEMAN_CAVE":
			var cave_mat: StandardMaterial3D = mf.make_mat(Color(0.24, 0.21, 0.19), 0.96, Color.BLACK, 0.0, 1.0, "stone")
			var dark_mat: StandardMaterial3D = mf.make_mat(Color(0.03, 0.02, 0.02), 1.0)
			var gore_mat: StandardMaterial3D = mf.make_mat(Color(0.42, 0.05, 0.05), 0.92)
			var bone_mat: StandardMaterial3D = mf.make_mat(Color(0.78, 0.72, 0.62), 0.85)
			var mound := SphereMesh.new()
			mound.radius = 4.2
			mound.height = 5.4
			mf.add_mesh(root, mound, Vector3(0.0, 1.6, -1.0), cave_mat)
			var mouth := BoxMesh.new()
			mouth.size = Vector3(2.4, 2.4, 1.2)
			mf.add_mesh(root, mouth, Vector3(0.0, 1.2, 2.3), dark_mat)
			var stain := CylinderMesh.new()
			stain.top_radius = 1.4
			stain.bottom_radius = 1.6
			stain.height = 0.05
			mf.add_mesh(root, stain, Vector3(0.0, 0.04, 3.2), gore_mat)
			for sx in [-1.8, -1.1, 1.2, 1.8]:
				var stake := CylinderMesh.new()
				stake.top_radius = 0.06
				stake.bottom_radius = 0.08
				stake.height = 1.75
				mf.add_mesh(root, stake, Vector3(sx, 0.85, 2.3), mf.make_mat(Color(0.28, 0.18, 0.10), 0.94, Color.BLACK, 0.0, 1.0, "wood"))
				var skull := SphereMesh.new()
				skull.radius = 0.24
				mf.add_mesh(root, skull, Vector3(sx, 1.82, 2.3), bone_mat)

	return root


static func build_projectile_mesh(mf: Node, proj_type: String, tier: int) -> Node3D:
	var root := Node3D.new()
	var shaft_mat: StandardMaterial3D = mf.make_mat(Color(0.55, 0.38, 0.20), 0.8)
	var tip_col := Color(0.75, 0.75, 0.72) if tier == 1 else (Color(0.28, 0.30, 0.35) if tier == 2 else Color(0.2, 0.12, 0.32))
	var tip_mat: StandardMaterial3D = mf.make_mat(tip_col, 0.3, tip_col * 0.3 if tier >= 3 else Color.BLACK, 0.6 if tier >= 3 else 0.0)

	if proj_type in ["SLING_STONE", "PEBBLE"]:
		if proj_type == "PEBBLE":
			root.scale = Vector3.ONE * 0.65
		# Keep the imported scene alive between volleys. Each projectile owns its nodes.
		const STONE := "res://assets/models/gear/slinger/sling_stone.glb"
		if _sling_stone == null and ResourceLoader.exists(STONE, "PackedScene"):
			_sling_stone = load(STONE) as PackedScene
		if _sling_stone != null:
			var glb_stone := _sling_stone.instantiate() as Node3D
			_apply_psx_glb_materials(glb_stone, true)
			root.add_child(glb_stone)
		else:
			var stone := SphereMesh.new()
			stone.radius = 0.085
			stone.height = 0.17
			stone.radial_segments = 8
			stone.rings = 6
			mf.add_mesh(root, stone, Vector3.ZERO, tip_mat)
	elif proj_type == "JAVELIN":
		var shaft := CylinderMesh.new()
		shaft.top_radius = 0.04
		shaft.bottom_radius = 0.04
		shaft.height = 1.45
		mf.add_mesh(root, shaft, Vector3.ZERO, shaft_mat, Vector3(90.0, 0.0, 0.0))
		var tip := PrismMesh.new()
		tip.size = Vector3(0.12, 0.26, 0.06)
		mf.add_mesh(root, tip, Vector3(0.0, 0.0, -0.78), tip_mat, Vector3(-90.0, 0.0, 0.0))
	else:
		var arrow := CylinderMesh.new()
		arrow.top_radius = 0.022
		arrow.bottom_radius = 0.022
		arrow.height = 0.85
		mf.add_mesh(root, arrow, Vector3.ZERO, shaft_mat, Vector3(90.0, 0.0, 0.0))
		var tip := PrismMesh.new()
		tip.size = Vector3(0.08, 0.18, 0.04)
		mf.add_mesh(root, tip, Vector3(0.0, 0.0, -0.46), tip_mat, Vector3(-90.0, 0.0, 0.0))

	return root
