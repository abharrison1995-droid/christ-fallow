extends "res://scripts/tools/verify_crag_born.gd"
## The shared uniform spike (C0, Job 10): approaches A and B on Crag-Born and Goliath with role gear, joining,
## captives, the attire key across warm and cold loads, and the review captures.
## Run in Forward+ with --out-dir=<absolute directory>.

const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const CampaignStorage = preload("res://scripts/core/campaign_storage.gd")
const Harness = preload("res://scripts/tools/verify_harness.gd")
const SHOT := Vector2i(288, 224)
const CLOSE := Vector2i(288, 336)
const CLOSE_DISTANCE := 7.5
const SAVE_NAME := "tribal-uniform.json"
const LEGACY_NAME := "tribal-uniform-legacy.json"

var _main: Node
## [lineage, variant, class key, weapon, armor] for the four review figures.
var _cast: Array = []
var _checks := 0


func _run() -> void:
	_data = root.get_node("GameData")
	_state = root.get_node("GameState")
	_factory = root.get_node("MeshFactory")
	var out_dir := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			out_dir = arg.trim_prefix("--out-dir=")
	if not _check(Harness.isolated_user_data(), "Set APPDATA and CHRIST_FALLOW_QA_APPDATA to the same isolated directory") \
			or not _check(out_dir.is_absolute_path() and DirAccess.make_dir_recursive_absolute(out_dir) == OK,
				"Pass a writable absolute --out-dir for the uniform review"):
		quit(1)
		return
	Trial.uniform_approach = _data.UNIFORM_APPROACH
	await _verify_campaign()
	var before := _cast.duplicate(true)
	await _verify_saves()
	var after := _cast.duplicate(true)
	_check(before == after, "The review figures rebuild from the reloaded units with the same bodies and gear")
	_state.end_campaign()
	if is_instance_valid(_main):
		root.remove_child(_main)
		_main.free()
	await process_frame
	await _review(before, after, out_dir)
	Trial.uniform_approach = _data.UNIFORM_APPROACH
	if _issues.is_empty():
		print("TRIBAL UNIFORM VERIFICATION PASSED (%d checks)" % _checks)
	quit(0 if _issues.is_empty() else 1)


func _check(condition: bool, message: String) -> bool:
	_checks += 1
	return super(condition, message)


func _verify_campaign() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await process_frame
	_state.start_new_campaign("Ena", "Uniform Spike", _data.Lineage.CRAG_BORN)
	var faction: Node = _state.faction_controllers[0]
	var leader: Node3D = _state.get_faction_leader(0)
	var origin := leader.global_position + Vector3(8, 0, 6)
	_check(_state.factions[0].get("tribal_attire") == _data.DEFAULT_TRIBAL_ATTIRE
		and _state.tribal_attire() == _data.DEFAULT_TRIBAL_ATTIRE, "A new campaign records the default tribal attire")
	var stock: Dictionary = _state.factions[0]["stockpile"]
	stock[_data.WEAPON_DEFS["HUNTING_BOW"]["stock_key"]] = 4
	stock[_data.WEAPON_DEFS["STONE_SPEAR"]["stock_key"]] = 4
	stock[_data.ARMOR_DEFS["BONE_GUARD"]["stock_key"]] = 4
	for i in range(2):
		faction.spawn_building("SLEEPING_HUT", origin + Vector3(-10, 0, i * 8.0))

	var crag: Node = _spawn(faction, origin, _data.Lineage.CRAG_BORN, _data.Gender.MALE, "broad")
	var goliath: Node = _spawn(faction, origin + Vector3(2, 0, 0), _data.Lineage.GOLIATH, _data.Gender.FEMALE, "braided")
	var child: Node = _spawn(faction, origin + Vector3(4, 0, 0), _data.Lineage.GOLIATH, _data.Gender.FEMALE, "", true)
	# Job 12: the Peaksmen bodies share the torso, so the tunic must fit them too.
	var peaks: Array[Node] = [_spawn(faction, origin + Vector3(6, 0, 0), _data.Lineage.PEAKSMEN, _data.Gender.MALE, "broad"),
		_spawn(faction, origin + Vector3(8, 0, 0), _data.Lineage.PEAKSMEN, _data.Gender.FEMALE, "braided"),
		_spawn(faction, origin + Vector3(10, 0, 0), _data.Lineage.PEAKSMEN, _data.Gender.MALE, "", true)]
	_check(_state.assign_player_role(crag, _data.Role.WARRIOR, _data.WarriorClass.SPEARMAN), "Make the Crag-Born a Spearman")
	_check(_state.equip_unit_weapon(crag, "STONE_SPEAR") and _state.equip_unit_armor(crag, "BONE_GUARD"),
		"The Spearman takes a spear and the bone guard")
	_check(_state.assign_player_role(goliath, _data.Role.HUNTER) and _state.equip_unit_weapon(goliath, "HUNTING_BOW"),
		"Make the Goliath a Hunter with a bow")
	for approach in ["A", "B"]:
		Trial.uniform_approach = approach
		for unit in [leader, crag, goliath, child] + peaks:
			unit._rebuild_visual()
		_check_dressed(leader, "the Chieftain")
		_check_dressed(peaks[0], "a Peaksman")
		_check_dressed(peaks[1], "a Peakswoman")
		_check_dressed(peaks[2], "a Peaksmen child")
		_check_dressed(crag, "a Crag-Born Spearman")
		_check_dressed(goliath, "a Goliath Hunter")
		_check_dressed(child, "a Goliath child")
		_check_role_gear(crag, "SPEARMAN", ["Weapon", "Chestwear"])
		_check_role_gear(goliath, "HUNTER", ["Weapon", "Offhand", "Back", "Chestwear"])
		_report_triangles(crag, approach)
		_report_triangles(goliath, approach)
		_check_hit_flash(crag, approach)
	Trial.uniform_approach = "B"
	for unit in [leader, crag, goliath, child] + peaks:
		unit._rebuild_visual()
	_check_overlay_cache(crag, faction, origin)
	_check_first_person(leader)
	_check_outsiders(faction, origin + Vector3(0, 0, 6))
	_check(_state.set_tribal_attire("ash_grey") and _state.tribal_attire() == "ash_grey"
		and crag._skinned_trial._attire == "ash_grey" and goliath._skinned_trial._attire == "ash_grey"
		and leader._skinned_trial._attire == "ash_grey", "Changing the attire redresses every member, Chieftain included")
	_check(not _state.set_tribal_attire("future_dye") and _state.tribal_attire() == "ash_grey",
		"An unknown attire is refused")
	_check_dressed(goliath, "a redressed Goliath Hunter")
	_cast = _figures([crag, goliath])


func _spawn(faction: Node, at: Vector3, lineage: int, gender: int, variant: String, is_child := false) -> Node:
	# A fixed seed keeps the seed-picked fringe and profession-gear variants the same every run. Seed 14 gives an
	# unarmoured member the lineage fringe, the heaviest compatible state.
	var overrides := {"curated_outfit_id": "", "appearance_seed": 14}
	if not variant.is_empty():
		overrides["body_variant"] = variant
	var unit: Node = faction.spawn_colonist(at, lineage, gender, _data.Role.FORAGER, false, is_child, false, "", "", overrides)
	unit.set_physics_process(false)
	return unit


## The rig wears the tribe's attire: the overlay under approach B on adults, the recoloured body otherwise.
func _check_dressed(unit: Node, who: String) -> void:
	var rig := unit._skinned_trial as Trial
	var attire: String = _state.tribal_attire()
	if not _check(rig != null and rig._attire == attire, "%s wears the %s attire under approach %s" % [who, attire, Trial.uniform_approach]):
		return
	var spec: Dictionary = _data.TRIBAL_ATTIRES[attire]
	var variant := Trial.select_body_variant(unit.gender, unit.is_child, unit.unit_id, unit.body_variant)
	var body_path: String = rig.get_child(0).scene_file_path
	var lineage_key: String = Trial.LINEAGE_KEYS[_data.resolve_effective_lineage(unit.lineage, unit.is_caveman)]
	_check(body_path.get_file() == "%s_%s.glb" % [lineage_key, variant], "%s keeps the lineage body, head and hair" % who)
	var body := rig.get_child(0).find_child("TribesmanMesh", true, false) as MeshInstance3D
	var overlay := rig._skeleton.get_node_or_null(Trial.UNIFORM_NODE) as MeshInstance3D
	var garment := Trial.uniform_garment_path(variant)
	if Trial.uniform_approach == "B" and not garment.is_empty():
		_check(overlay != null and overlay.skin != null and overlay.get_node_or_null(overlay.skeleton) == rig._skeleton,
			"%s wears the skinned tunic bound to its own skeleton" % who)
		if overlay != null:
			_check(_wears(overlay, garment, "Mat_UniformTunic", spec["tunic"])
				and _wears(overlay, garment, "Mat_UniformKilt", spec["hide"]), "%s's tunic and kilt take the attire colours" % who)
		_check(body != null and _wears(body, body_path, "Mat_Hide", null), "%s's own body keeps its colours under the tunic" % who)
	else:
		_check(overlay == null, "%s has no overlay under approach %s" % [who, Trial.uniform_approach])
		_check(body != null and _wears(body, body_path, "Mat_Hide", spec["tunic"]) and _wears(body, body_path, "Mat_Leather", spec["leather"]),
			"%s's clothing slots take the attire colours" % who)


## True when every vertex of `material` in the merged mesh carries `srgb` (or its source albedo when null) times its baked shade.
func _wears(mesh_node: MeshInstance3D, source_path: String, material: String, srgb: Variant) -> bool:
	var source: Node = (load(source_path) as PackedScene).instantiate()
	var original := source.find_child(mesh_node.name, true, false) as MeshInstance3D
	if original == null:
		source.free()
		return false
	var geometry: Array = Trial._cached_geometry(original, original.mesh, false, true)
	source.free()
	var geo: Dictionary = geometry[0]
	var arrays := mesh_node.mesh.surface_get_arrays(0)
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var shade: PackedColorArray = geo["source_colors"]
	var cursor := 0
	var seen := false
	for r: Array in geo["ranges"]:
		var count := int(r[0])
		if r.size() > 4 and r[4] == material:
			var tint: Color = (srgb if srgb != null else r[2]) as Color
			var lin := tint.srgb_to_linear()
			for k in range(count):
				var s := shade[cursor + k] if bool(geo.get("has_source_colors", false)) else Color.WHITE
				var got := colors[cursor + k]
				if absf(got.r - lin.r * s.r) > 0.012 or absf(got.g - lin.g * s.g) > 0.012 or absf(got.b - lin.b * s.b) > 0.012:
					return false
			seen = true
		cursor += count
	return seen and cursor == colors.size()


func _check_role_gear(unit: Node, class_key: String, slots: Array) -> void:
	var rig := unit._skinned_trial as Trial
	var missing: Array = []
	for slot: String in slots:
		var mount := rig._skeleton.get_node_or_null(slot) if rig != null else null
		if mount == null or mount.get_child_count() == 0:
			missing.append(slot)
	_check(rig != null and unit._get_class_key() == class_key and missing.is_empty(),
		"%s role gear layers over the uniform under approach %s (missing %s)" % [class_key, Trial.uniform_approach, missing])


## Triangles in `node` and its descendants: visible ones, or every state with `heaviest` (gear that shows and hides
## with the draw, such as the nocked arrow, counts at its heaviest).
func _triangles(node: Node, heaviest := false) -> int:
	var total := 0
	var meshes: Array = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)
	for found in meshes:
		var mesh_node := found as MeshInstance3D
		if mesh_node.mesh == null or not (heaviest or mesh_node.is_visible_in_tree()):
			continue
		for surface in mesh_node.mesh.get_surface_count():
			var arrays := mesh_node.mesh.surface_get_arrays(surface)
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			total += (indices.size() if not indices.is_empty() else (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
	return total


func _report_triangles(unit: Node, approach: String) -> void:
	var rig := unit._skinned_trial as Trial
	var garment := rig._skeleton.get_node_or_null(Trial.UNIFORM_NODE)
	var overlay := _triangles(garment) if garment != null else 0
	var gear := 0
	var parts: Array = []
	for child in rig._skeleton.get_children():
		if child is BoneAttachment3D:
			gear += _triangles(child, true)
			parts.append("%s:%d" % [child.name, _triangles(child, true)])
	var body := _triangles(rig.get_child(0).find_child("TribesmanMesh", true, false))
	var who: String = unit._get_class_key()
	print("UNIFORM TRIANGLES approach=%s kit=%s body=%d overlay=%d role_gear=%d overlay_plus_gear=%d total=%d"
		% [approach, who, body, overlay, gear, overlay + gear, body + overlay + gear], " ", parts)
	_check(overlay == (160 if approach == "B" else 0), "Approach %s adds %d triangles to an adult body" % [approach, overlay])
	_check(gear > 0 and overlay + gear <= 1300,
		"The uniform and the %s role gear stay within 1,300 triangles under approach %s" % [who, approach])


func _check_hit_flash(unit: Node, approach: String) -> void:
	var rig := unit._skinned_trial as Trial
	rig.set_hit_flash(1.0)
	var lit := 0
	for material: ShaderMaterial in rig._body_materials:
		lit += 1 if float(material.get_shader_parameter("emission_energy")) > 0.0 else 0
	rig.set_hit_flash(0.0)
	var overlay := rig._skeleton.get_node_or_null(Trial.UNIFORM_NODE) as MeshInstance3D
	var overlay_lit := overlay == null
	if overlay != null:
		overlay_lit = rig._body_materials.has(overlay.get_surface_override_material(0))
	_check(lit == rig._body_materials.size() and overlay_lit, "Hit flash reaches the uniform under approach %s" % approach)


func _check_overlay_cache(crag: Node, faction: Node, origin: Vector3) -> void:
	var twin: Node = _spawn(faction, origin + Vector3(0, 0, 2), _data.Lineage.CRAG_BORN, _data.Gender.MALE, "broad")
	var first := (crag._skinned_trial as Trial)._skeleton.get_node_or_null(Trial.UNIFORM_NODE) as MeshInstance3D
	var second := (twin._skinned_trial as Trial)._skeleton.get_node_or_null(Trial.UNIFORM_NODE) as MeshInstance3D
	_check(first != null and second != null and first.mesh == second.mesh, "Members in one attire share the merged tunic mesh")
	_check(_state.set_tribal_attire("moss_wrap"), "Switch to Moss Wrap")
	second = (twin._skinned_trial as Trial)._skeleton.get_node_or_null(Trial.UNIFORM_NODE) as MeshInstance3D
	_check(second != null and first.mesh != second.mesh, "Another attire merges its own tunic, keyed by attire in the cache")
	_check(_state.set_tribal_attire(_data.DEFAULT_TRIBAL_ATTIRE), "Switch back to the default attire")
	twin.get_parent().remove_child(twin)
	twin.queue_free()


func _check_first_person(leader: Node) -> void:
	leader.set_first_person_view(true)
	var overlay := (leader._skinned_trial as Trial)._skeleton.get_node_or_null(Trial.UNIFORM_NODE) as MeshInstance3D
	_check(overlay != null and overlay.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY,
		"In first person the Chieftain's tunic only casts its shadow, like the body")
	leader.set_first_person_view(false)
	_check(overlay != null and overlay.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY,
		"Third person shows the Chieftain's tunic again")


func _check_outsiders(faction: Node, at: Vector3) -> void:
	# An outsider in a curated outfit keeps it; joining clears it and the lineage body returns in uniform.
	var outsider: Node = _spawn(faction, at, _data.Lineage.CRAG_BORN, _data.Gender.MALE, "cropped")
	outsider.faction_id = -1
	outsider.original_faction_id = -1
	outsider.curated_outfit_id = "frost_mane"
	outsider._rebuild_visual()
	_check(_body_file(outsider) == "frost_mane_man.glb" and (outsider._skinned_trial as Trial)._attire.is_empty(),
		"An outsider keeps the curated outfit and no uniform")
	outsider.convert_to_faction(0)
	_check(outsider.curated_outfit_id.is_empty() and _body_file(outsider) == "crag_born_cropped.glb"
		and (outsider._skinned_trial as Trial)._attire == _state.tribal_attire(),
		"Joining clears the curated outfit and dresses the lineage body in the uniform")
	var captive: Node = _spawn(faction, at + Vector3(2, 0, 0), _data.Lineage.GOLIATH, _data.Gender.MALE, "broad")
	captive.faction_id = -3
	captive.feral_state = "captive"
	captive._rebuild_visual()
	_check(captive._skinned_trial != null and (captive._skinned_trial as Trial)._attire.is_empty()
		and (captive._skinned_trial as Trial)._skeleton.get_node_or_null(Trial.UNIFORM_NODE) == null,
		"A captive keeps its own clothes")
	captive.cave_kin_id = "deeproot_listener"
	captive.faction_id = 0
	_check(_state.tribal_attire_for(captive).is_empty(), "Cave-Kin keep the body that carries their lineage look")
	captive.cave_kin_id = ""
	captive.faction_id = -3
	for unit in [outsider, captive]:
		unit.get_parent().remove_child(unit)
		unit.queue_free()


func _figures(units: Array) -> Array:
	var out: Array = []
	for unit: Node in units:
		out.append([unit.unit_id, unit.lineage, Trial.select_body_variant(unit.gender, false, unit.unit_id, unit.body_variant),
			unit._get_class_key(), unit.get_equipped_weapon_id(), unit.get_equipped_armor_id(), (unit._skinned_trial as Trial)._attire])
	return out


func _verify_saves() -> void:
	var path := OS.get_user_data_dir().path_join(SAVE_NAME)
	var legacy_path := OS.get_user_data_dir().path_join(LEGACY_NAME)
	if not _check(_state.save_game(path), "Save the uniform campaign"):
		return
	var snapshot: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	_check(snapshot["factions"]["0"].get("tribal_attire") == "ash_grey", "The save records the tribe's attire")
	var bad := snapshot.duplicate(true)
	bad["factions"]["0"]["tribal_attire"] = 7
	_check(CampaignSave.unpack(bad).is_empty(), "A non-string attire rejects the save")
	var unknown := snapshot.duplicate(true)
	unknown["factions"]["0"]["tribal_attire"] = "future_dye"
	var unpacked := CampaignSave.unpack(unknown)
	_check(not unpacked.is_empty() and not (unpacked["factions"][0] as Dictionary).has("tribal_attire"),
		"An unknown attire is dropped so the default applies")
	var legacy := snapshot.duplicate(true)
	legacy["factions"]["0"].erase("tribal_attire")
	_check(CampaignStorage.write_snapshot(legacy_path, legacy), "Write a save from before the attire key")

	_check(_state.load_game(path), "Warm load the uniform campaign")
	_check_reloaded("Warm load")
	_cast = _figures(_cast.map(func(row: Array) -> Node: return Harness.find_unit(_state, int(row[0]))))

	_state.end_campaign()
	root.remove_child(_main)
	_main.queue_free()
	await process_frame
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await process_frame
	if _check(_state.load_game(path), "Cold load the uniform campaign into a fresh world"):
		_check_reloaded("Cold load")
		_cast = _figures(_cast.map(func(row: Array) -> Node: return Harness.find_unit(_state, int(row[0]))))
		var crag: Node = Harness.find_unit(_state, int(_cast[0][0]))
		Trial.uniform_approach = "A"
		crag._rebuild_visual()
		_check_dressed(crag, "a reloaded Crag-Born under approach A")
		Trial.uniform_approach = "B"
		crag._rebuild_visual()
	if _check(_state.load_game(legacy_path), "Load the save from before the attire key"):
		_check(_state.tribal_attire() == _data.DEFAULT_TRIBAL_ATTIRE and _state.get_faction_leader(0)._skinned_trial._attire
			== _data.DEFAULT_TRIBAL_ATTIRE, "An older save dresses the tribe in the default attire")
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(legacy_path)


func _check_reloaded(label: String) -> void:
	_check(_state.tribal_attire() == "ash_grey", "%s keeps the tribe's attire" % label)
	for row: Array in _cast:
		var unit: Node = Harness.find_unit(_state, int(row[0]))
		if _check(unit != null, "%s restores unit %d" % [label, int(row[0])]):
			_check_dressed(unit, "%s unit %d" % [label, int(row[0])])


## Gameplay sheet (12 m, the in-play camera): rows are approach A before reload, A after, B before, B after.
## Columns: Crag-Born Spearman and Goliath Hunter from the front, the same two from the back, then the Crag-Born
## outside the tribe in its own clothes. The close sheet repeats rows A and B after reload at 7.5 m, and the attire
## strip shows the Goliath Hunter in each attire under A (top) and B (bottom).
func _review(before: Array, after: Array, out_dir: String) -> void:
	_setup_stage()
	var sheet := Image.create(SHOT.x * 5, SHOT.y * 4, false, Image.FORMAT_RGB8)
	var close := Image.create(CLOSE.x * 5, CLOSE.y * 2, false, Image.FORMAT_RGB8)
	var strip := Image.create(CLOSE.x * _data.TRIBAL_ATTIRES.size(), CLOSE.y * 2, false, Image.FORMAT_RGB8)
	var row := 0
	for approach in ["A", "B"]:
		Trial.uniform_approach = approach
		for figures: Array in [before, after]:
			for distance in ([12.0, CLOSE_DISTANCE] if figures == after else [12.0]):
				var target: Image = sheet if distance > 10.0 else close
				var size := SHOT if distance > 10.0 else CLOSE
				var y: int = row if distance > 10.0 else (0 if approach == "A" else 1)
				var column := 0
				for yaw in [-30.0, 150.0]:
					for figure: Array in figures:
						target.blit_rect(await _shoot(figure, figure[6], yaw, distance), Rect2i(Vector2i.ZERO, size),
							Vector2i(column * size.x, y * size.y))
						column += 1
				target.blit_rect(await _shoot(figures[0], "", -30.0, distance), Rect2i(Vector2i.ZERO, size),
					Vector2i(column * size.x, y * size.y))
			row += 1
		var column := 0
		for attire: String in _data.TRIBAL_ATTIRES:
			strip.blit_rect(await _shoot(after[1], attire, -30.0, CLOSE_DISTANCE), Rect2i(Vector2i.ZERO, CLOSE),
				Vector2i(column * CLOSE.x, (0 if approach == "A" else 1) * CLOSE.y))
			column += 1
	_check(sheet.save_png(out_dir.path_join("tribal-uniform-a-b.png")) == OK
		and close.save_png(out_dir.path_join("tribal-uniform-a-b-close.png")) == OK
		and strip.save_png(out_dir.path_join("tribal-uniform-attires.png")) == OK, "Save the uniform A/B review sheets")
	_stage.free()


func _shoot(figure: Array, attire: String, yaw: float, distance: float) -> Image:
	var rig := Trial.new()
	var size := SHOT if distance > 10.0 else CLOSE
	var image := Image.create(size.x, size.y, false, Image.FORMAT_RGB8)
	if _check(rig.setup_kit(_factory, _data.FACTION_COLORS[0], figure[2], figure[3], figure[1], "", false, attire),
			"Stage %s in %s" % [figure[3], attire if not attire.is_empty() else "its own clothes"]):
		_stage.add_child(rig)
		var weapon: String = figure[4] if figure[4] != "UNARMED" else "__KEEP__"
		rig.equip_gear(_factory, weapon, figure[5], 1)
		await process_frame
		image = await _frame(rig, yaw, distance)
		image.convert(Image.FORMAT_RGB8)
	rig.free()
	return image


## The verify_crag_born framing with a chosen camera distance; 12 m matches the gameplay camera.
func _frame(model: Trial, yaw: float, distance: float) -> Image:
	model._animation.stop()
	model.update_locomotion(0.0, 0.0, true)
	model._animation.seek(0.15, true)
	var focus := Vector3(0, 1.4 if distance > 10.0 else 1.05, 0)
	var pitch := deg_to_rad(lerpf(28.0, 64.0, ((12.0 - 5.5) / (42.0 - 5.5)) * 0.72))
	var azimuth := deg_to_rad(yaw)
	_camera.position = focus + distance * Vector3(sin(azimuth) * cos(pitch), sin(pitch), -cos(azimuth) * cos(pitch))
	_camera.look_at(focus)
	await process_frame
	await RenderingServer.frame_post_draw
	var size := SHOT if distance > 10.0 else CLOSE
	var center := Vector2i(_camera.unproject_position(Vector3(0, 1.07 if distance > 10.0 else 1.0, 0)))
	return root.get_texture().get_image().get_region(Rect2i(center - size / 2, size))
