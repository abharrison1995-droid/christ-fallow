extends "res://scripts/tools/verify_opening_story.gd"
const Data = preload("res://scripts/core/game_data.gd")

## OR3. Use a new isolated run-case profile. Exercise the real creator and HUD.
var host: Node
var hud: Control
var player: CharacterBody3D
var pc: Node
var seen: Array[String] = []


func _bind_world() -> void:
	host = state.opening_cavern()
	hud = state.hud_controller
	player = state.get_faction_leader(0)
	pc = state.player_controller


func _card() -> void:
	var panel: Control = hud.dialogue()
	var id: String = host.story.lessons.back()
	var at := player.global_position
	var time: float = state.time_of_day
	var spot: Vector3 = host.story.companion.global_position
	_check(not seen.has(id) and panel.resume.has_focus() and state.is_paused and not paused and hud.blocks_world_input(), id + " has modal focus once")
	seen.append(id)
	await _steps(12)
	_check(panel.video.stream.resource_path.ends_with("/" + id + ".ogv") and panel.video.is_playing() and panel.video.volume_db <= -70, id + " plays muted")
	await _steps(98)
	_check(player.global_position == at and host.story.companion.global_position == spot and time == state.time_of_day, id + " holds world")
	if id == "gather":
		_click_button(panel.resume)
	else:
		_press(KEY_ENTER)
	await _steps(3)
	_check(hud.dialogue() == null and not state.is_paused, id + " releases input")


func _walk(x: float, z: float) -> bool:
	var goal := Vector2(x,z)
	for i in 320:
		if hud.dialogue() != null:
			_key(KEY_W,false)
			await _card()
		var at := player.global_position - Layout.ORIGIN
		var delta := goal - Vector2(at.x,at.z)
		if delta.length() < 0.45:
			_key(KEY_W,false)
			await _steps(6)
			return true
		pc.cam_yaw = rad_to_deg(atan2(-delta.x,-delta.y))
		if not Input.is_key_pressed(KEY_W):
			_key(KEY_W,true)
		await physics_frame
	_key(KEY_W,false)
	return _check(false, "Stalled at %s en route to %s" % [player.global_position - Layout.ORIGIN, goal])


func _story() -> void:
	for i in 2:
		_skip_story_scene()
		await _steps(6)
	_bind_world()
	if not _check(host.story.beat == "joined" and hud.dialogue() != null, "Kou-ugh joins before party lesson"):
		return
	await _card()
	var orders: int = preferences.get_keybind("orders")
	_press(orders)
	await _steps(3)
	_press(KEY_2)
	await _steps(3)
	var post: Vector3 = host.story.companion.global_position
	_check(host.story.holding, "Hold via order shortcut")
	if not await _walk(0,49):
		return
	_check(host.story.companion.global_position == post, "Guide holds through movement")
	_press(KEY_F9)
	await _steps(4)
	_check(_saved_block().has("guide_post"), "Hold saved")
	_press(KEY_F10)
	await _steps(12)
	_bind_world()
	_check(host.story.holding and host.story.companion.global_position.distance_to(post) < 1 and host.story.lessons == seen, "F10 restores guide and lessons once")
	_press(orders)
	await _steps(3)
	_click_button(hud._order_btns[Data.SquadOrder.FOLLOW])
	await _steps(55)
	_check(not host.story.holding and _flat(player,host.story.companion) < 2.2, "Follow button regroups at stationary chief")
	# Distinct centimetre target at the remote cave origin used to trip look_at.
	var foot: Vector3 = host.story.companion.global_position
	host.story.trail.clear()
	for i in 6:
		host.story.trail.append(foot + Vector3.RIGHT * 0.03)
	await _steps(3)
	_check(host.story.companion.global_basis.is_finite(), "Small step retains finite pose")
	if not await _walk(3.1,49):
		return
	_press(preferences.get_keybind("interact"))
	await _steps(6)
	_check(host.gathered.has("flint_nodule"), "Loose pickup")
	if not await _walk(2.3,39.1):
		return
	for i in 2:
		_press(preferences.get_keybind("interact"))
		await _steps(6)
	_check(host.cache_taken and player.get_equipped_offhand_id() == "WOOD_SHIELD" and state.ammo.spears == 4, "Rack and shield equipped")
	if hud.dialogue() != null:
		await _card()
	if not await _walk(5,37) or not await _walk(9.5,33.6):
		return
	if hud.dialogue() != null:
		await _card()
	_press(preferences.get_keybind("crouch"))
	await _steps(4)
	if not await _walk(11.5,30.5) or not await _walk(14,28.5) or not await _walk(17.5,24):
		return
	_press(preferences.get_keybind("crouch"))
	await _steps(45)
	_check(seen == ["party","travel","gather","gear","guard","crouch","throw"], "Every immediate lesson in route order")
	var lion := _foe(host,"waking_whelp")
	_check(_flat(player,host.story.companion) <= 3.5 and not player.is_crouching, "Guide clears low lip")
	_check(lion.hp == lion.max_hp and lion.has_meta("guide_spotted"), "Guide warns without damaging lion")
	_check(_foe(host,"waking_gallery_a") != null and _foe(host,"waking_gallery_b") != null, "Both gallery foes present")
	host.story.down_guide()
	await _steps(190)
	_check(host.story.recovery == 0 and is_instance_valid(host.story.companion), "Protected recovery")
	var skip := _button_in(hud._tutorial_panel,"Skip")
	if skip != null:
		_click_button(skip)
		await _steps(3)
		_press_button(hud._overlays._confirmation,"Skip the cave")
	await _steps(10)
	_check(host.state == "skipped" and not state.is_world_held() and not paused, "Skip through prompt exits safely")
