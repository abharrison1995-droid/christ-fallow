extends SceneTree
## Structural, visual, gear-fit, look, animation and LOD verifier for
## --normal-lineage=<key> (6 roles) and --normal-roster (all 42 normal adults).
const Data = preload("res://scripts/core/game_data.gd")
const Trial = preload("res://scripts/entities/crag_born_trial.gd")

const LINEAGE_ORDER := [
	["crag_born", Data.Lineage.CRAG_BORN],
	["goliath", Data.Lineage.GOLIATH],
	["swift_kin", Data.Lineage.SWIFT_KIN],
	["stalker", Data.Lineage.STALKER],
	["ash_walker", Data.Lineage.ASH_WALKER],
	["fen_tidal", Data.Lineage.FEN_TIDAL],
	["peaksmen", Data.Lineage.PEAKSMEN],
]

const ROLES := [
	["chief_male", "broad", "LEADER"],
	["chief_female", "braided", "LEADER"],
	["broad", "broad", "SPEARMAN"],
	["braided", "braided", "SPEARMAN"],
	["cropped", "cropped", "FORAGER"],
	["twin_knots", "twin_knots", "FORAGER"],
]

const EXPECTED_TRIS := {
	"crag_born_chief_male": 8492, "crag_born_chief_female": 8500, "crag_born_broad": 8376,
	"crag_born_braided": 8264, "crag_born_cropped": 6868, "crag_born_twin_knots": 7316,
	"goliath_chief_male": 7952, "goliath_chief_female": 8010, "goliath_broad": 6818,
	"goliath_braided": 7230, "goliath_cropped": 7074, "goliath_twin_knots": 7304,
	"swift_kin_chief_male": 7706, "swift_kin_chief_female": 7824, "swift_kin_broad": 6126,
	"swift_kin_braided": 6434, "swift_kin_cropped": 6172, "swift_kin_twin_knots": 6334,
	"stalker_chief_male": 6954, "stalker_chief_female": 7322, "stalker_broad": 6348,
	"stalker_braided": 6288, "stalker_cropped": 6106, "stalker_twin_knots": 6588,
	"ash_walker_chief_male": 6884, "ash_walker_chief_female": 7236, "ash_walker_broad": 6130,
	"ash_walker_braided": 6664, "ash_walker_cropped": 6430, "ash_walker_twin_knots": 6822,
	"fen_tidal_chief_male": 7168, "fen_tidal_chief_female": 7342, "fen_tidal_broad": 6002,
	"fen_tidal_braided": 6426, "fen_tidal_cropped": 6366, "fen_tidal_twin_knots": 6642,
	"peaksmen_chief_male": 7400, "peaksmen_chief_female": 7424, "peaksmen_broad": 6812,
	"peaksmen_braided": 6808, "peaksmen_cropped": 6740, "peaksmen_twin_knots": 6710,
}

const HELMS := ["HIDE_HOOD", "BONE_HELM", "OBSIDIAN_HELM"]
var folder := ""
var failures := 0
var checks := 0
var camera: Camera3D


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL " + label)


func _photo(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	if not folder.is_empty():
		_check(root.get_texture().get_image().save_png(folder.path_join(label + ".png")) == OK, "save " + label)


func _run() -> void:
	var uargs := OS.get_cmdline_user_args()
	var review := "possessed" if "--possessed-roster" in uargs else ("worshipper" if "--worshipper-roster" in uargs else "normal")
	var manifest: Dictionary = {}
	if review != "normal":
		manifest = JSON.parse_string(FileAccess.get_file_as_string("res://assets/models/characters/variants/manifest.json"))
		_check(manifest.size() == 70, "42 possessed and 28 willing worshippers")
	var filter_lineage := ""
	for arg in uargs:
		if arg.begins_with("--out-dir="):
			folder = arg.trim_prefix("--out-dir=")
		elif arg.begins_with("--normal-lineage="):
			filter_lineage = arg.trim_prefix("--normal-lineage=")

	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("b4afa1")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("ffeed8")
	env.ambient_light_energy = 0.62
	world.environment = env
	root.add_child(world)
	for angle in [Vector3(-38, 145, 0), Vector3(-24, -40, 0)]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = angle
		sun.light_energy = 1.45 if angle.y > 0 else 0.78
		root.add_child(sun)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.position = Vector3(0, 1.0, -5.0)
	root.add_child(camera)
	camera.look_at(Vector3.UP)
	var factory := root.get_node("MeshFactory")
	var verified_models := 0

	for entry in LINEAGE_ORDER:
		var lkey: String = entry[0]
		var lid: int = entry[1]
		if not filter_lineage.is_empty() and lkey != filter_lineage:
			continue
		var rigs: Array = []
		var holder := Node3D.new()
		root.add_child(holder)
		for idx in ROLES.size():
			var slot: String = ROLES[idx][0]
			var variant: String = ROLES[idx][1]
			var kit: String = ROLES[idx][2]
			var rig := Trial.new()
			holder.add_child(rig)
			rig.position.x = (2.5 - idx) * 0.96
			var tone: String = ["natural", "light", "pale", "deep", "dark", "natural"][idx]
			var face: String = ["bare", "ochre_mask", "ash_brow", "charcoal_jaw", "clay_split", "ochre_mask"][idx]
			var attire: String = "" if idx == 0 else "hearth_ochre"
			var ready: bool = rig.setup_kit(factory, Color("a85936"), variant, kit, lid, "", false, attire, tone, face)
			var tag := "%s_%s" % [lkey, slot]
			_check(ready, tag + " setup")
			if not ready:
				continue
			_check(rig.normal_pilot, tag + " normal_pilot active")
			_check(rig._skeleton.get_bone_count() == 17, tag + " 17 bones")
			rig.set_rig_scale(rig._base_scale * Vector3(-1, 1, 1))
			# Equip gear on roles 2..5 (helmets + plate + shield + spear) so bare, tunic-only, and armored are all covered.
			var armored := idx >= 2
			if armored:
				var helm: String = HELMS[(idx - 2) % HELMS.size()]
				rig.equip_gear(factory, "STONE_SPEAR", "OBSIDIAN_PLATE", 3, {
					"equipped_head_id": helm,
					"equipped_legs_id": "OBSIDIAN_GREAVES",
					"equipped_feet_id": "RIDGE_STRIDERS",
				})
			else:
				rig.equip_gear(factory, "UNARMED", "NONE", 1, {})
			var body: MeshInstance3D = rig.find_child("TribesmanMesh", true, false)
			var src_tris: int = rig._normal_source.get_faces().size() / 3
			var act_tris: int = body.mesh.get_faces().size() / 3
			var expected := "normal" if review == "worshipper" and kit == "LEADER" else review
			_check(rig.roster_set == expected, tag + " roster " + expected)
			var exp_tris: int = int(EXPECTED_TRIS[tag]) if expected == "normal" else int(manifest[expected + "_" + tag].triangles)
			if expected != "normal":
				var scene_path := "res://assets/models/characters/variants/%s_%s.scn" % [expected, tag]
				var source: Node = load(scene_path).instantiate()
				var players := source.find_children("*", "AnimationPlayer", true, false)
				_check(players.size() == 1 and players[0].get_animation_list().size() == 14, tag + " original clips")
				for clip in ["Attack", "BlockParry", "Death", "Emote_WarCry", "Guard", "HeavyCleave", "HeavyCleave1H", "Hit", "Idle", "RangedThrow", "Run", "Walk", "Work", "Wounded"]:
					_check(players[0].has_animation(clip), tag + " source " + clip)
				source.free()
			_check(src_tris == exp_tris, "%s source tris %d == %d" % [tag, src_tris, exp_tris])
			_check(act_tris <= exp_tris and act_tris > exp_tris - 2500, "%s active tris %d" % [tag, act_tris])
			_check(idx == 0 or int(body.mesh.get_meta("face_paint_triangles", 0)) > 0, tag + " face paint")
			for clip in ["Idle", "GuardIdle", "GuardWalk", "Walk", "Work", "Attack", "ga/Work_Harvest", "ga/Work_Woodchop"]:
				_check(rig._animation.has_animation(clip), tag + " clip " + clip)
			print("ROSTER ", tag, " src=", src_tris, " act=", act_tris, " far=", rig._normal_far.get_faces().size() / 3 if rig._normal_far != null else 0, " paint=", body.mesh.get_meta("face_paint_triangles", 0))
			rigs.append([tag, rig, armored])
			verified_models += 1

		# Capture Idle (bare + uniform + armored 6-role lineup) and ga/Work_Harvest
		camera.size = 6.2
		camera.position = Vector3(0, 1.0, -5.0)
		camera.look_at(Vector3.UP)
		for clip in ["Idle", "ga/Work_Harvest"]:
			for item in rigs:
				var rig = item[1]
				rig.rotation_degrees.y = 0
				rig._animation.play(clip, 0)
				rig._animation.seek(rig._animation.current_animation_length * 0.42, true)
				rig._animation.advance(0)
			await _photo("%s_%s" % [lkey, clip.replace("/", "_")])

		# Close-up head/chest 45 deg and 110 deg on armored roles
		camera.size = 3.5
		camera.position = Vector3(-0.96, 1.68, -5.0)
		camera.look_at(Vector3(-0.96, 1.68, 0.0))
		for ang in [45, 110]:
			for item in rigs:
				var rig = item[1]
				rig.rotation_degrees.y = ang
				rig._animation.play("Idle", 0)
				rig._animation.advance(0)
			await _photo("%s_head_%03d" % [lkey, ang])

		# Unequip gear restoration + LOD transition checks
		camera.position = Vector3(0, 1.0, -5.0)
		camera.look_at(Vector3.UP)
		for item in rigs:
			var tag: String = item[0]
			var rig = item[1]
			var armored: bool = item[2]
			var body: MeshInstance3D = rig.find_child("TribesmanMesh", true, false)
			var shader := body.get_surface_override_material(0)
			if armored:
				var arm_faces := body.mesh.get_faces().size()
				rig.equip_gear(factory, "UNARMED", "NONE", 1, {})
				_check(not rig._skeleton.has_node("Headgear"), tag + " headgear removed")
				_check(body.mesh.get_faces().size() >= arm_faces, tag + " hair restored")
			var near_mesh := body.mesh
			var near_faces := near_mesh.get_faces().size()
			var far_faces: int = rig._normal_far.get_faces().size() if rig._normal_far != null else near_faces
			_check(rig._normal_far != null and far_faces < near_faces, tag + " far LOD smaller")
			for span in [40.0, 30.0, 5.1]:
				camera.size = span
				rig.update_action("IDLE", 0.0, 0.016, false)
				_check(body.mesh.get_faces().size() == (far_faces if span >= 30.0 else near_faces), tag + " LOD switch")
				_check(body.get_surface_override_material(0) == shader, tag + " shader kept")
			_check(body.mesh == near_mesh, tag + " near restored")

		root.remove_child(holder)
		holder.queue_free()
		await process_frame

	_check(verified_models == (42 if filter_lineage.is_empty() else 6), "Complete roster count")
	print("ROSTER VERIFICATION ", "PASSED" if failures == 0 else "FAILED", " models=", verified_models, " checks=", checks, " failures=", failures)
	quit(0 if failures == 0 else 1)
