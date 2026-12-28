extends SceneTree
## Mixed-roster 60 / 1,500 render-only load test cycling across all 42 reviewed
## normal adult models (7 lineages x 6 roles), mixed skins, face paints and gear.
const Data = preload("res://scripts/core/game_data.gd")
const Trial = preload("res://scripts/entities/crag_born_trial.gd")

const LINEAGES := [
	Data.Lineage.CRAG_BORN, Data.Lineage.GOLIATH, Data.Lineage.SWIFT_KIN,
	Data.Lineage.STALKER, Data.Lineage.ASH_WALKER, Data.Lineage.FEN_TIDAL, Data.Lineage.PEAKSMEN,
]
const ROLES := [
	["broad", "LEADER"], ["braided", "LEADER"], ["broad", "SPEARMAN"],
	["braided", "SPEARMAN"], ["cropped", "FORAGER"], ["twin_knots", "FORAGER"],
]
const TONES := ["natural", "light", "pale", "deep", "dark"]
const FACES := ["bare", "ochre_mask", "ash_brow", "charcoal_jaw", "clay_split"]
const HELMS := ["HIDE_HOOD", "BONE_HELM", "OBSIDIAN_HELM", "NONE"]

var folder := ""
var failures := 0
var camera: Camera3D


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL " + label)


func _photo(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	if not folder.is_empty():
		_check(root.get_texture().get_image().save_png(folder.path_join(label + ".png")) == OK, label)


func _run() -> void:
	var uargs := OS.get_cmdline_user_args()
	for arg in uargs:
		if arg.begins_with("--out-dir="):
			folder = arg.trim_prefix("--out-dir=")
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
	camera.position = Vector3(0, 1, -5)
	root.add_child(camera)
	camera.look_at(Vector3.UP)
	var factory := root.get_node("MeshFactory")
	var rigs := []
	var roster_mode := "--normal-roster" in uargs
	for count: int in [60, 1500]:
		var cols: int = 10 if count == 60 else 50
		var rows: int = count / cols
		camera.size = cols * 1.96
		camera.position = Vector3(0, 80, -66)
		camera.look_at(Vector3.UP)
		var normal_active := 0
		var seen_slots := {}
		for i: int in count:
			var slot_idx: int = i % 42
			var lid: int = LINEAGES[slot_idx / 6]
			var role: Array = ROLES[slot_idx % 6]
			var variant: String = role[0]
			var kit: String = role[1]
			var rig := Trial.new()
			root.add_child(rig)
			rig.position = Vector3((i % cols - (cols - 1) * 0.5) * 1.9, 0, (i / cols - (rows - 1) * 0.5) * 1.85)
			rig.rotation.y = PI if i < count / 2 else 0.0
			var col := Color("a85936") if i < count / 2 else Color("3659a8")
			var attire := "" if (i % 6 == 0) else "hearth_ochre"
			var tone: String = TONES[i % TONES.size()]
			var face: String = FACES[(i / 5) % FACES.size()]
			if not rig.setup_kit(factory, col, variant, kit, lid, "", false, attire, tone, face):
				push_error("FAIL setup %d" % i)
				quit(1)
				return
			var helm: String = HELMS[i % HELMS.size()]
			var extra := {"equipped_legs_id": "OBSIDIAN_GREAVES", "equipped_feet_id": "RIDGE_STRIDERS"}
			if helm != "NONE":
				extra["equipped_head_id"] = helm
			rig.equip_gear(factory, "STONE_SPEAR", "OBSIDIAN_PLATE" if (i % 3 != 0) else "NONE", 3, extra)
			rig.set_rig_scale(rig._base_scale * Vector3(-1, 1, 1))
			if rig.normal_pilot:
				normal_active += 1
				seen_slots[slot_idx] = true
			rigs.append(rig)
			if i % 100 == 99:
				await process_frame
		_check((normal_active == count and seen_slots.size() == 42) if roster_mode else (normal_active == 0),
			"mixed_roster count=%d active=%d unique=%d" % [count, normal_active, seen_slots.size()])
		var samples := []
		var last := Time.get_ticks_usec()
		for f in 225:
			for rig in rigs:
				rig.update_action("WALK", 2.0, 1.0 / 60.0, false)
			await process_frame
			var now := Time.get_ticks_usec()
			if f >= 45:
				samples.append((now - last) / 1000.0)
			last = now
		var far_cnt := 0
		for rig in rigs:
			if rig._normal_is_far:
				far_cnt += 1
		samples.sort()
		print("MIXED_CROWD ", count, " mode=", ("roster" if roster_mode else "base"),
			" unique=", seen_slots.size(), " normal=", normal_active, " far=", far_cnt,
			" median_ms=", samples[90], " p95_ms=", samples[170],
			" prims=", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
			" objects=", Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
		await _photo("mixed_%d" % count)
		for rig in rigs:
			root.remove_child(rig)
			rig.queue_free()
		rigs.clear()
		await process_frame
	print("MIXED CROWD VERIFICATION ", "PASSED" if failures == 0 else "FAILED")
	quit(0 if failures == 0 else 1)
