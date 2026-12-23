extends "res://scripts/tools/verify_player_gathering.gd"
## Render the same tree on both revisions, then check the live material strip and pickup controls.

const Pieces = preload("res://scripts/core/harvest_pieces.gd")
var _out := ""


func _run() -> void:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	if scratch.is_empty() or not OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/"):
		quit(1)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out-dir="):
			_out = arg.trim_prefix("--out-dir=")
	_state = root.get_node("GameState")
	_mount()
	await process_frame
	if await _start(false):
		await _exercise()
	_unmount()
	await process_frame
	if _failures == 0:
		print("Q5A GATHERING REVIEW PASSED (%d checks)" % _checks)
	quit(int(_failures != 0))


func _exercise() -> void:
	_leader.equip_loadout("STONE_SPEAR", "NONE")
	var tree := _node("pn:0")
	await _swing_at(tree, 1.4)
	_check(PlayerGathering.hits_left(_state, "pn:0") == 9, "First-person stroke releases timber")
	await _shot("01-chop")
	_pc.set_first_person(false)
	_pc.cam_distance = 4.8
	_pc.target_cam_distance = 4.8
	_pc.cam_pitch = 34
	await _steps(35)
	await _shot("02-timber")
	if "--baseline" in OS.get_cmdline_user_args():
		return
	_pc.cam_yaw = 34.0
	_pc.cam_pitch = 44.0
	var prefs := root.get_node("Preferences")
	var hud: Node = _state.hud_controller
	_check(hud._resource_values.keys() == Data.active_resource_keys(), "HUD uses canonical resource order")
	for scale in [1.0, 1.1]:
		prefs.set_value("ui_scale", scale)
		for size in [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080)]:
			root.size = size
			await _steps(12)
			var strip: Control = hud._top_bar.find_child("ResourceStrip", true, false)
			_check(root.size == size and root.get_visible_rect().encloses(strip.get_global_rect().grow(-1)),
				"Resource strip fits %s at %d%%" % [size, roundi(scale * 100)])
			await _shot("03-hud-%d-%d" % [size.x, roundi(scale * 100)])
	root.size = Vector2i(1600, 900)
	prefs.set_value("ui_scale", 1.0)
	_key(KEY_E)
	await _steps(14)
	await _shot("04-lift")
	var plant := _node("pn:24")
	_shoo_ferals(plant.global_position)
	_place(_leader, plant.global_position + Vector3.BACK * 1.6)
	await _steps(12)
	await _shot("05-flax")
	_key(KEY_E)
	await _steps(15)
	await _shot("06-forage")
	_pc.set_first_person(true)
	var vein := _node("pn:23")
	_place(_leader, vein.global_position + Vector3.BACK * 3.2)
	_pc.fp_pitch = -15
	_pc.cam_yaw = 0
	await _steps(8)
	await _shot("07-outcrop")
	await _swing_at(vein, 1.45)
	_check(_pc._fp_viewmodel._action_name == "WORK_MINE", "First-person flint strike")
	await _shot("07-chip")
	await _steps(32)
	_pc.fp_pitch = -45
	_pc.cam_yaw = -51
	await _steps(5)
	await _shot("08-flint")
	_key(KEY_E)
	await _steps(13)
	_check(_pc._fp_viewmodel._action_name == "PICK_UP_BUNDLE", "First-person material pickup")
	await _shot("09-reach")
	_pc.cam_yaw = 0
	_shoo_ferals(_node("pn:25").global_position)
	_place(_leader, _node("pn:25").global_position + Vector3.BACK * 1.6)
	_pc.fp_pitch = -22
	_pc._harvest_cd = 0
	await _steps(6)
	_key(KEY_E)
	await _steps(14)
	_check(_pc._fp_viewmodel._action_name == "WORK_FORAGE", "First-person wild flax reach")
	await _shot("10-pluck")
	_pc.set_first_person(false)
	if not _pc.third_person_combat_look:
		_key(prefs.get_keybind("combat_look"))
	await _steps(5)
	var rock := _node("pn:1")
	_shoo_ferals(rock.global_position)
	await _swing_at(rock, 1.45)
	_check(PlayerGathering.hits_left(_state, "pn:1") == 12 and _leader._active_attack_anim == "WORK_MINE",
		"Third-person spear contact triggers a mining recovery")
	_pc.cam_yaw = -65
	await _steps(6)
	await _shot("11-mine")
	await _swing_at(tree, 1.4)
	_check(PlayerGathering.hits_left(_state, "pn:0") == 6 and _leader._active_attack_anim == "WORK_CHOP",
		"Third-person timber contact triggers a chopping recovery")
	_pc.cam_yaw = 62
	await _steps(6)
	await _shot("12-chop")
	await _check_limits(tree)


func _check_limits(tree: Node3D) -> void:
	var pool = _state.harvest_pieces
	pool.clear()
	_place(_leader, tree.global_position + Vector3.BACK * 1.5)
	var here := _leader.global_position
	var far := here + Vector3.RIGHT * 12
	pool.drop(_state, "flint", 1.5, far, far)
	for i in Pieces.LIMIT - 1:
		pool.drop(_state, "wood", 2.5, tree.global_position, here)
	var left := PlayerGathering.hits_left(_state, "pn:0")
	var blocked: Dictionary = _state.harvest_player_node("pn:0", _leader, "STONE_SPEAR")
	_check(blocked.get("reason") == "full" and PlayerGathering.hits_left(_state, "pn:0") == left,
		"A full pool preserves the next yield")
	var saved: Array = pool.snapshot()
	_check(Pieces.valid(saved) and not Pieces.valid(saved + [saved[0]]), "Reject excess save entries")
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_X
	pad.pressed = true
	root.push_input(pad, true)
	_check(pool.pieces.size() == Pieces.LIMIT - 1, "Pad X takes one piece immediately")
	await _steps(23)
	pad.pressed = false
	root.push_input(pad, true)
	_check(pool.pieces.size() == 1 and pool.pieces[0].resource == "flint", "Held X sweeps only nearby materials")
	_check(_state.harvest_player_node("pn:0", _leader, "STONE_SPEAR").ok, "Harvest resumes after collection")


func _shot(title: String) -> void:
	if _out.is_empty():
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	_check(image.save_png(_out.path_join(title + ".png")) == OK, title + " " + str(image.get_size()))
