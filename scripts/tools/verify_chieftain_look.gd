extends "res://scripts/tools/verify_crag_born.gd"
## Skin, face and portraits (C2, Job 13): skin tone and face paint on every lineage's merged mesh, the look in the
## merge cache, a Create Your Chieftain look in play (third and first person), succession, the leader's live
## portrait and the review captures. Run in Forward+ with --out-dir=<absolute directory>.

const Layout = preload("res://scripts/core/world_layout.gd")
const Harness = preload("res://scripts/tools/verify_harness.gd")
const Look = preload("res://scripts/entities/unit_look.gd")
const SHOT := Vector2i(200, 232)
const HEAD := Vector2i(200, 200)
const HEAD_DISTANCE := 1.7
## [skin tone, face] for the review columns: the lineage's own look, then four looks over every tone and face.
const LOOKS := [["natural", "bare"], ["pale", "ochre_mask"], ["light", "ash_brow"], ["deep", "clay_split"], ["dark", "charcoal_jaw"]]
const PROFILE := {"body_variant": "braided", "skin_tone": "dark", "face_preset": "ochre_mask", "tribal_attire": "ash_grey"}

## Loaded at run time: villager_portraits.gd reads the GameData autoload, which a main script cannot preload.
var Portraits: GDScript
var _main: Node
var _checks := 0
var _out := ""


func _run() -> void:
	_data = root.get_node("GameData")
	_state = root.get_node("GameState")
	_factory = root.get_node("MeshFactory")
	Portraits = load("res://scripts/ui/villager_portraits.gd")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			_out = arg.trim_prefix("--out-dir=")
	if not _check(Harness.isolated_user_data(), "Set APPDATA and CHRIST_FALLOW_QA_APPDATA to the same isolated directory") \
			or not _check(_out.is_absolute_path() and DirAccess.make_dir_recursive_absolute(_out) == OK,
				"Pass a writable absolute --out-dir for the look review"):
		quit(1)
		return
	Trial.uniform_approach = _data.UNIFORM_APPROACH
	_verify_values()
	await _verify_meshes()
	await _verify_campaign()
	_state.end_campaign()
	if is_instance_valid(_main):
		root.remove_child(_main)
		_main.free()
	await process_frame
	await _review()
	if _issues.is_empty():
		print("CHIEFTAIN LOOK VERIFICATION PASSED (%d checks)" % _checks)
	quit(0 if _issues.is_empty() else 1)


func _check(condition: bool, message: String) -> bool:
	_checks += 1
	return super(condition, message)


func _verify_values() -> void:
	_check(Look.key("", "").is_empty() and Look.key("natural", "bare").is_empty() and Look.key("dark", "") == "dark/"
		and Look.key("", "ash_brow") == "/ash_brow" and Look.key("future", "ochre_mask") == "/ochre_mask",
		"The look key names only a real, non-default tone and face")
	var skin := Color("#a87554")
	_check(Look.skin_color(skin, "pale").get_luminance() > skin.get_luminance()
		and Look.skin_color(skin, "dark").get_luminance() < Look.skin_color(skin, "deep").get_luminance()
		and Look.skin_color(skin, "deep").get_luminance() < skin.get_luminance() and Look.skin_color(skin, "natural") == skin,
		"Skin tones run from pale to dark around the lineage's own skin")
	var fen := Color("#5d7a5a")
	_check(absf(Look.skin_color(fen, "dark").h - fen.h) < 0.01 and absf(Look.skin_color(fen, "pale").h - fen.h) < 0.01,
		"A skin tone keeps the lineage's hue, so a Fen-Tidal stays green")
	_check(Look.is_skin_material("Mat_Skin") and Look.is_skin_material("Mat_FenSkinShade") and Look.is_skin_material("Mat_PeakSkin")
		and not Look.is_skin_material("Mat_FinSkin") and not Look.is_skin_material("Mat_AshSkinPaint")
		and Look.is_hair_material("Mat_Auburn") and Look.is_hair_material("Mat_PeakHair"),
		"Skin and hair materials are recognised across lineages, fins and painted skin excepted")


## Every lineage, both adult bodies and a child: the look recolours skin and hair, paints the face in place and keeps
## the triangle count. Same looks share one merged mesh and different looks do not.
func _verify_meshes() -> void:
	for lineage: int in Trial.LINEAGE_KEYS:
		var lkey: String = Trial.LINEAGE_KEYS[lineage]
		for variant: String in ["broad", "braided", "child"]:
			var base := _rig(lineage, variant, "natural", "bare")
			var base_body := _body(base)
			var base_tris := _triangles(base_body)
			var base_verts := (base_body.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			_check(base.look_key.is_empty() and int(base_body.mesh.get_meta("face_paint_triangles", -1)) == 0
				and _wears_look(base, "natural", "bare"), "%s %s keeps its own skin and a bare face by default" % [lkey, variant])
			var plain := _rig(lineage, variant, "", "")
			_check(_body(plain).mesh == base_body.mesh, "%s %s: Natural and Bare share the lineage's own merged mesh" % [lkey, variant])
			plain.free()
			for look: Array in LOOKS.slice(1):
				var rig := _rig(lineage, variant, look[0], look[1])
				var body := _body(rig)
				var painted := int(body.mesh.get_meta("face_paint_triangles", -1))
				var verts := (body.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
				print("LOOK TRIANGLES lineage=%s variant=%s look=%s/%s body=%d painted=%d added=%d"
					% [lkey, variant, look[0], look[1], _triangles(body), painted, _triangles(body) - base_tris])
				_check(rig.look_key == "%s/%s" % look and body.mesh != base_body.mesh,
					"%s %s %s/%s merges its own mesh, keyed by the look" % [lkey, variant, look[0], look[1]])
				_check(_triangles(body) == base_tris and painted > 0 and verts == base_verts + painted * 3,
					"%s %s %s paints %d face triangles and adds none" % [lkey, variant, look[1], painted])
				_check(_wears_look(rig, look[0], look[1]), "%s %s takes %s skin and the %s hair tint" % [lkey, variant, look[0], look[1]])
				_check(_paint_reads(body, painted, look[1]), "%s %s wears the %s paint colour" % [lkey, variant, look[1]])
				var twin := _rig(lineage, variant, look[0], look[1])
				_check(_body(twin).mesh == body.mesh, "%s %s: the same look shares one merged mesh" % [lkey, variant])
				twin.free()
				rig.free()
			base.free()
	var scout := Trial.new()
	_check(scout.setup_kit(_factory, _data.FACTION_COLORS[0], "broad", _data.FLINTMASK_SCOUT, _data.Lineage.CRAG_BORN, "", false,
		"", "dark", "ochre_mask") and scout.look_key.is_empty(), "The Flintmask scout body keeps its mask and ignores the look")
	scout.free()
	await process_frame


func _rig(lineage: int, variant: String, tone: String, face: String) -> Trial:
	var rig := Trial.new()
	rig.setup_kit(_factory, _data.FACTION_COLORS[0], variant, "FORAGER", lineage, "", false, _data.DEFAULT_TRIBAL_ATTIRE, tone, face)
	return rig


func _body(rig: Trial) -> MeshInstance3D:
	return rig.get_child(0).find_child("TribesmanMesh", true, false) as MeshInstance3D


func _triangles(mesh_node: MeshInstance3D) -> int:
	var total := 0
	for surface in mesh_node.mesh.get_surface_count():
		total += (mesh_node.mesh.surface_get_arrays(surface)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return total


## The merged body's skin and hair vertices carry the look's colour times their baked shade; every other material
## keeps its own (the attire slots excepted). Painted copies sit after the source vertices.
func _wears_look(rig: Trial, tone: String, face: String) -> bool:
	var body := _body(rig)
	var source: Node = (load(rig.get_child(0).scene_file_path) as PackedScene).instantiate()
	var original := source.find_child(body.name, true, false) as MeshInstance3D
	var expected := Look.palette_for(source, tone, face)
	var geometry: Array = Trial._cached_geometry(original, original.mesh, false, true)
	source.free()
	var geo: Dictionary = geometry[0]
	var colors: PackedColorArray = body.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var shade: PackedColorArray = geo["source_colors"]
	var cursor := 0
	var skin_seen := false
	for r: Array in geo["ranges"]:
		var count := int(r[0])
		var material: String = str(r[4]) if r.size() > 4 else ""
		if Look.is_skin_material(material) or Look.is_hair_material(material):
			var tint: Color = expected.get(material, r[2])
			var lin := tint.srgb_to_linear()
			for k in range(count):
				var s := shade[cursor + k] if bool(geo.get("has_source_colors", false)) else Color.WHITE
				var got := colors[cursor + k]
				if absf(got.r - lin.r * s.r) > 0.012 or absf(got.g - lin.g * s.g) > 0.012 or absf(got.b - lin.b * s.b) > 0.012:
					return false
			skin_seen = skin_seen or Look.is_skin_material(material)
		cursor += count
	return skin_seen and cursor <= colors.size()


## The painted copies average close to the paint colour (each is the paint times its vertex's baked shade).
func _paint_reads(body: MeshInstance3D, painted: int, face: String) -> bool:
	var colors: PackedColorArray = body.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var paint: Color = (Look.FACE_DATA[face]["paint"] as Color).srgb_to_linear()
	var sum := Vector3.ZERO
	for i in range(colors.size() - painted * 3, colors.size()):
		sum += Vector3(colors[i].r, colors[i].g, colors[i].b)
	var mean := sum / float(maxi(painted * 3, 1))
	var target := Vector3(paint.r, paint.g, paint.b)
	# The baked shade only darkens, so compare direction and stay at or below the paint.
	return painted > 0 and mean.normalized().dot(target.normalized()) > 0.985 and mean.length() <= target.length() * 1.02


func _verify_campaign() -> void:
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await process_frame
	_check(_state.start_new_campaign("Ena", "Painted Ones", _data.Lineage.GOLIATH, Layout.DEFAULT_ID, true, 0, false, PROFILE),
		"Start a campaign with a Dark, Ochre Mask Goliath Chieftain")
	await _frames(8)
	var leader: Node = _state.get_faction_leader(0)
	var rig := leader._skinned_trial as Trial
	_check(leader.skin_tone == "dark" and leader.face_preset == "ochre_mask" and rig != null and rig.look_key == "dark/ochre_mask"
		and int(_body(rig).mesh.get_meta("face_paint_triangles", 0)) > 0 and rig._attire == "ash_grey",
		"The chosen skin tone, face and starter attire reach the Chieftain's rig")
	var faction: Node = _state.faction_controllers[0]
	var villager: Node = faction.spawn_colonist(leader.global_position + Vector3(3, 0, 2), _data.Lineage.GOLIATH,
		_data.Gender.FEMALE, _data.Role.FORAGER, false, false, false, "", "", {"body_variant": "braided", "appearance_seed": 14})
	_check(villager.skin_tone.is_empty() and villager.face_preset.is_empty() and villager._skinned_trial.look_key.is_empty()
		and _body(villager._skinned_trial).mesh != _body(rig).mesh, "Villagers keep their lineage's own look")
	await _verify_first_person(leader)
	await _verify_portrait(leader, "the Chieftain")
	await _capture_play()
	var heir: Node = faction.spawn_colonist(leader.global_position + Vector3(-3, 0, 2), _data.Lineage.PEAKSMEN,
		_data.Gender.MALE, _data.Role.WARRIOR, false, false, false, "Heir", "", {"skin_tone": "light", "face_preset": "ash_brow"})
	var old_key: String = Portraits.live_portrait_key(leader)
	leader.take_damage(99999.0, null, 5)
	_check(leader.is_dead and _state.get_faction_leader(0) == heir and heir.skin_tone == "light" and heir.face_preset == "ash_brow"
		and heir._skinned_trial.look_key == "light/ash_brow", "The successor leads with their own look")
	_check(not Portraits.wants_live_portrait(leader) and Portraits.wants_live_portrait(heir)
		and Portraits.live_portrait_key(heir) != old_key, "The live portrait passes to the successor under their own key")
	await _verify_portrait(heir, "the successor")
	_state.player_controller.set_first_person(true)
	await _frames(4)
	_check(_viewmodel_skin(heir._skinned_trial.arm_skin),
		"The successor's first-person forearms take their own skin")
	_state.player_controller.set_first_person(false)
	await _portrait_sheet(faction, heir)


func _verify_first_person(leader: Node) -> void:
	var pc: Node = _state.player_controller
	pc.set_first_person(true)
	await _frames(4)
	# The live merged body uses the imported palette, including per-body skin variation.
	var expected: Color = leader._skinned_trial.arm_skin
	_check(pc.is_first_person and _viewmodel_skin(expected), "The first-person forearms take the Chieftain's skin tone")
	leader.skin_tone = "pale"
	_check(pc._fp_viewmodel.has_stale_gear(leader), "A changed look rebuilds the first-person forearms")
	leader.skin_tone = "dark"
	pc.set_first_person(false)
	await _frames(2)


func _viewmodel_skin(expected: Color) -> bool:
	var matching := 0
	for node in (_state.player_controller._fp_viewmodel as Node).find_children("Forearm", "MeshInstance3D", true, false):
		var mesh_node := node as MeshInstance3D
		var material := mesh_node.material_override as StandardMaterial3D
		if material == null and mesh_node.mesh != null and mesh_node.mesh.get_surface_count() > 0:
			material = mesh_node.get_active_material(0) as StandardMaterial3D
		if material != null and material.albedo_color.is_equal_approx(expected):
			matching += 1
	return matching == 2 and expected.a > 0.0


func _verify_portrait(unit: Node, who: String) -> void:
	_check(Portraits.wants_live_portrait(unit) and Portraits.get_portrait(unit) != null,
		"%s asks for a live portrait and shows the stock one meanwhile" % who)
	var live := await _await_live(unit)
	_check(live != null and live.get_width() == 128 and Portraits.get_portrait(unit) == live and Portraits.live_portrait(unit) == live,
		"%s's live portrait renders once and is cached" % who)
	_check(root.find_child("LivePortraitStudio", true, false) == null, "The portrait studio frees itself after %s's render" % who)
	if live != null:
		live.get_image().save_png(_out.path_join("live-portrait-%s.png" % who.trim_prefix("the ")))


func _await_live(unit: Node) -> Texture2D:
	var live: Texture2D = null
	for _i in range(60):
		live = Portraits.live_portrait(unit)
		if live != null:
			break
		await process_frame
	return live


## The in-play Chieftain from the gameplay camera, then first person after the Z hotkey.
func _capture_play() -> void:
	var pc: Node = _state.player_controller
	var leader: Node3D = pc.leader_unit
	await _frames(20)
	# Turn the Chieftain to face the camera, so the face reads in the third-person capture.
	var eye: Vector3 = pc.camera.global_position
	leader.look_at(Vector3(eye.x, leader.global_position.y, eye.z), Vector3.UP)
	await _frames(3)
	await RenderingServer.frame_post_draw
	var third := root.get_texture().get_image()
	_check(third.save_png(_out.path_join("chieftain-in-play-third.png")) == OK, "Capture the Chieftain in third person")
	var head := Vector2i(pc.camera.unproject_position(leader.global_position + Vector3.UP * 1.7 * absf(leader._skinned_trial.scale.y)))
	var close := third.get_region(Rect2i(head - Vector2i(110, 70), Vector2i(220, 220)))
	close.resize(440, 440, Image.INTERPOLATE_NEAREST)
	_check(close.save_png(_out.path_join("chieftain-in-play-third-close.png")) == OK, "Capture a close crop of the Chieftain in play")
	_key(KEY_Z)
	await _frames(10)
	_check(pc.is_first_person, "Z switches the Chieftain to first person")
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(_out.path_join("chieftain-in-play-first.png")) == OK, "Capture the Chieftain in first person")
	# The HUD's lower panel covers the resting fist, so a second capture hides the HUD to show the forearms.
	var hud := _state.hud_controller as CanvasItem
	hud.visible = false
	await _frames(2)
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(_out.path_join("chieftain-in-play-first-no-hud.png")) == OK,
		"Capture the first-person forearms without the HUD")
	hud.visible = true
	_key(KEY_Z)
	await _frames(6)
	_check(not pc.is_first_person, "Z returns to third person")


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = pressed
		root.push_input(event, true)


## Stock portraits (top) and live renders (bottom) for one member of each lineage in a non-default look.
func _portrait_sheet(faction: Node, heir: Node) -> void:
	var lineages: Array = Trial.LINEAGE_KEYS.keys()
	var sheet := Image.create(132 * lineages.size(), 132 * 2, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("171e20"))
	var column := 0
	for lineage: int in lineages:
		var look: Array = LOOKS[1 + column % 4]
		var member: Node = faction.spawn_colonist(heir.global_position + Vector3(column * 1.5, 0, 4), lineage,
			_data.Gender.MALE if column % 2 == 0 else _data.Gender.FEMALE, _data.Role.FORAGER, false, false,
			lineage == _data.Lineage.CAVEMAN, "", "", {"skin_tone": look[0], "face_preset": look[1], "appearance_seed": 14})
		var stock: Texture2D = Portraits.get_portrait(member)
		var live := await _await_live(member)
		_check(stock != null and live != null and live != stock, "%s has a live render in %s/%s" % [Trial.LINEAGE_KEYS[lineage], look[0], look[1]])
		for row in range(2):
			var texture: Texture2D = stock if row == 0 else live
			if texture != null:
				var image := texture.get_image()
				image.convert(Image.FORMAT_RGBA8)
				image.resize(128, 128, Image.INTERPOLATE_NEAREST)
				sheet.blit_rect(image, Rect2i(0, 0, 128, 128), Vector2i(column * 132 + 2, row * 132 + 2))
		column += 1
	_check(sheet.save_png(_out.path_join("portraits-stock-live.png")) == OK, "Save the portrait sheet")


func _frames(count: int) -> void:
	for _i in range(count):
		await process_frame


## Gameplay sheet (12 m) and head sheet (1.7 m): rows are lineages, columns the looks. Even columns are the broad
## man and odd columns the braided woman.
func _review() -> void:
	_setup_stage()
	var lineages: Array = Trial.LINEAGE_KEYS.keys()
	var play := Image.create(SHOT.x * LOOKS.size(), SHOT.y * lineages.size(), false, Image.FORMAT_RGB8)
	var heads := Image.create(HEAD.x * LOOKS.size(), HEAD.y * lineages.size(), false, Image.FORMAT_RGB8)
	for row in range(lineages.size()):
		for column in range(LOOKS.size()):
			var look: Array = LOOKS[column]
			var rig := _rig(lineages[row], "broad" if column % 2 == 0 else "braided", look[0], look[1])
			_stage.add_child(rig)
			rig.equip_gear(_factory, "__KEEP__", "NONE", 1)
			await process_frame
			play.blit_rect(await _shot(rig, 12.0, SHOT), Rect2i(Vector2i.ZERO, SHOT), Vector2i(column * SHOT.x, row * SHOT.y))
			heads.blit_rect(await _shot(rig, HEAD_DISTANCE, HEAD), Rect2i(Vector2i.ZERO, HEAD), Vector2i(column * HEAD.x, row * HEAD.y))
			rig.free()
	_check(play.save_png(_out.path_join("looks-gameplay-12m.png")) == OK and heads.save_png(_out.path_join("looks-heads.png")) == OK,
		"Save the lineage look sheets")
	_stage.free()


func _shot(rig: Trial, distance: float, size: Vector2i) -> Image:
	rig._animation.stop()
	rig.update_locomotion(0.0, 0.0, true)
	rig._animation.seek(0.15, true)
	var height := absf(rig.scale.y)
	var focus := Vector3(0, 1.4 * height, 0)
	if distance < 10.0:
		await process_frame
		var head := rig._skeleton.find_bone("Head")
		focus = rig._skeleton.global_transform * rig._skeleton.get_bone_global_pose(head).origin + Vector3(0, 0.06 * height, 0)
	var pitch := deg_to_rad(lerpf(28.0, 64.0, ((12.0 - 5.5) / (42.0 - 5.5)) * 0.72)) if distance > 10.0 else deg_to_rad(6.0)
	var azimuth := deg_to_rad(-28.0)
	_camera.position = focus + distance * height * Vector3(sin(azimuth) * cos(pitch), sin(pitch), -cos(azimuth) * cos(pitch)) \
		if distance < 10.0 else focus + distance * Vector3(sin(azimuth) * cos(pitch), sin(pitch), -cos(azimuth) * cos(pitch))
	_camera.look_at(focus)
	await process_frame
	await RenderingServer.frame_post_draw
	var center := Vector2i(_camera.unproject_position(Vector3(0, 1.07 * height, 0) if distance > 10.0 else focus))
	var image := root.get_texture().get_image().get_region(Rect2i(center - size / 2, size))
	image.convert(Image.FORMAT_RGB8)
	return image
